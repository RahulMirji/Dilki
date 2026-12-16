import {
  Inject,
  Injectable,
  OnApplicationBootstrap,
  OnModuleDestroy,
} from "@nestjs/common";
import { HttpAdapterHost } from "@nestjs/core";
import { WebSocketServer, WebSocket } from "ws";
import type { IncomingMessage, Server } from "node:http";
import type { Duplex } from "node:stream";
import { isUUID } from "class-validator";
import proxyaddr from "@fastify/proxy-addr";
import { Environment } from "../../../platform/config/environment.js";
import {
  TokenSigner,
  SessionRepository,
  type UserRecord,
} from "../../auth/index.js";
import { ChatService } from "../application/chat.service.js";

interface Connection {
  ws: WebSocket;
  token?: string;
  user?: UserRecord;
  sessionId?: string;
  cursor: bigint;
  busy: boolean;
  polling: boolean;
  typingAt: number;
  frames: number;
  frameWindow: number;
  alive: boolean;
  heartbeatAt: number;
}

export function chatClientAddress(
  request: IncomingMessage,
  trustedProxies: string[],
) {
  return trustedProxies.length
    ? proxyaddr(request, proxyaddr.compile(trustedProxies))
    : request.socket.remoteAddress;
}
/** Raw /ws matches Flutter's existing protocol. Durable REST state is authoritative after every reconnect. */
@Injectable()
export class ChatRealtime implements OnApplicationBootstrap, OnModuleDestroy {
  private readonly sockets = new Set<Connection>();
  private readonly server = new WebSocketServer({
    noServer: true,
    maxPayload: 4096,
    perMessageDeflate: false,
  });
  private http?: Server;
  private timer?: NodeJS.Timeout;
  constructor(
    @Inject(HttpAdapterHost) private readonly adapter: HttpAdapterHost,
    @Inject(TokenSigner) private readonly signer: TokenSigner,
    @Inject(SessionRepository) private readonly sessions: SessionRepository,
    @Inject(ChatService) private readonly chats: ChatService,
    @Inject(Environment) private readonly env: Environment,
  ) {}
  private upgrade = (
    request: IncomingMessage,
    socket: Duplex,
    head: Buffer,
  ) => {
    if (request.url !== "/ws") return;
    if ((!this.chats.config.enabled && !this.chats.billing.wallet.enabled) || this.sockets.size >= 100) {
      socket.destroy();
      return;
    }
    // Match HTTP trust-proxy handling; untrusted Forwarded-For headers never select a quota key.
    const address = chatClientAddress(request, this.env.trustedProxies);
    const same = [...this.server.clients].filter(
      (ws) =>
        (ws as WebSocket & { chatAddress?: string }).chatAddress === address,
    ).length;
    if (same >= 10) {
      socket.destroy();
      return;
    }
    this.server.handleUpgrade(request, socket, head, (ws) => {
      (ws as WebSocket & { chatAddress?: string }).chatAddress = address;
      this.connect(ws);
    });
  };
  onApplicationBootstrap() {
    this.http = this.adapter.httpAdapter.getHttpServer() as Server;
    this.http.on("upgrade", this.upgrade);
    this.timer = setInterval(() => {
      for (const c of this.sockets) {
        if (this.heartbeat(c, Date.now())) void this.poll(c);
      }
    }, 1000);
    this.timer.unref();
  }
  private send(
    c: Connection,
    type: string,
    payload: object = {},
    seq?: bigint,
  ) {
    if (c.ws.readyState !== WebSocket.OPEN) return;
    if (c.ws.bufferedAmount > 65536) {
      c.ws.close(1013);
      return;
    }
    c.ws.send(
      JSON.stringify({
        type,
        payload,
        ...(seq === undefined ? {} : { seq: Number(seq) }),
      }),
    );
  }
  private connect(ws: WebSocket) {
    const c: Connection = {
      ws,
      cursor: 0n,
      busy: false,
      polling: false,
      typingAt: 0,
      frames: 0,
      frameWindow: Date.now(),
      alive: true,
      heartbeatAt: Date.now() + 30_000,
    };
    this.sockets.add(c);
    const deadline = setTimeout(() => {
      if (!c.user) ws.close(1008);
    }, 5000);
    ws.on("close", () => {
      clearTimeout(deadline);
      this.sockets.delete(c);
    });
    ws.on("error", () => ws.close());
    ws.on("pong", () => { c.alive = true; });
    ws.on("message", (raw, isBinary) => {
      c.alive = true;
      void (async () => {
        if (isBinary) throw new Error("binary frame");
        if (Date.now() - c.frameWindow > 1000) {
          c.frameWindow = Date.now();
          c.frames = 0;
        }
        if (++c.frames > 10) throw new Error("frame limit");
        if (c.busy) return;
        const frame = JSON.parse(raw.toString()) as {
          type?: string;
          token?: unknown;
          payload?: { chat_id?: unknown; typing?: unknown };
        };
        if (!c.user) {
          if (
            c.busy ||
            frame.type !== "auth" ||
            typeof frame.token !== "string" ||
            frame.token.length > 8192
          )
            throw new Error("auth");
          c.busy = true;
          c.token = frame.token;
          await this.validate(c);
          const [last] = await this.chats.db.$queryRaw<
            { id: bigint }[]
          >`SELECT COALESCE(max(id),0) AS id FROM chat_events WHERE recipient_id=${c.user!.id}::uuid`;
          c.cursor = last!.id;
          this.send(c, "auth.ok");
          this.send(c, "resync");
          c.busy = false;
          return;
        }
        if (frame.type === "ping") {
          c.busy = true;
          try {
            await this.validate(c);
            this.send(c, "pong");
          } finally {
            c.busy = false;
          }
          return;
        }
        if (frame.type === "chat.typing") {
          if (Date.now() - c.typingAt < 1000) return;
          c.typingAt = Date.now();
          const p = frame.payload;
          if (
            typeof p?.chat_id !== "string" ||
            !isUUID(p.chat_id) ||
            typeof p.typing !== "boolean"
          )
            return;
          c.busy = true;
          try {
            await this.validate(c);
            const peer = await this.chats.typingPeer(c.user!, p.chat_id);
            if (peer)
              for (const other of this.sockets)
                if (other.user?.id === peer) {
                  try {
                    await this.validate(other);
                  } catch {
                    other.ws.close(1008);
                    continue;
                  }
                  this.send(other, "chat.typing", {
                    chat_id: p.chat_id,
                    typing: p.typing,
                  });
                }
          } finally {
            c.busy = false;
          }
        }
      })().catch(() => ws.close(1008));
    });
  }
  private heartbeat(c: Connection, now: number) {
    if (now < c.heartbeatAt) return true;
    if (!c.alive) {
      c.ws.terminate();
      return false;
    }
    c.alive = false;
    c.heartbeatAt = now + 30_000;
    try { c.ws.ping(); } catch { c.ws.terminate(); return false; }
    return true;
  }
  private async validate(c: Connection) {
    const claims = await this.signer.verify(c.token!);
    if (
      typeof claims.sub !== "string" ||
      typeof claims.sid !== "string" ||
      !isUUID(claims.sub) ||
      !isUUID(claims.sid)
    )
      throw new Error("claims");
    const principal = await this.sessions.active(claims.sid, claims.sub);
    if (claims.device_id !== principal.session.device_id)
      throw new Error("device");
    await this.chats.admitCurrent(principal.user);
    c.user = principal.user;
    c.sessionId = principal.session.id;
  }
  private async poll(c: Connection) {
    if (!c.user || c.busy || c.polling || c.ws.readyState !== WebSocket.OPEN)
      return;
    c.polling = true;
    try {
      await this.validate(c);
      const rows = await this.chats.db.$queryRaw<
        {
          id: bigint;
          chat_id: string | null;
          type: string;
          payload: Record<string, unknown>;
        }[]
      >`
        SELECT id,chat_id,type,payload FROM chat_events WHERE recipient_id=${c.user.id}::uuid AND id>${c.cursor} ORDER BY id LIMIT 100`;
      for (const row of rows) {
        if (row.type==='wallet.updated' && row.chat_id===null) {
          this.send(c,row.type,{},row.id);
        } else if (row.chat_id &&
          await this.chats.canDeliver(
            c.user.id,
            row.chat_id,
            row.type,
            row.payload,
          )
        )
          this.send(c, row.type, row.payload, row.id);
        c.cursor = row.id;
      }
    } catch {
      c.ws.close(1008);
    } finally {
      c.polling = false;
    }
  }
  onModuleDestroy() {
    clearInterval(this.timer);
    this.http?.off("upgrade", this.upgrade);
    for (const c of this.sockets) c.ws.terminate();
    this.server.close();
  }
}
