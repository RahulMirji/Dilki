import "reflect-metadata";
import assert from "node:assert/strict";
import { test } from "node:test";
import { EventEmitter } from "node:events";
import { setTimeout as delay } from "node:timers/promises";
import type { WebSocket } from "ws";
import {
  ChatRealtime,
  chatClientAddress,
} from "../src/modules/chat/api/chat-realtime.js";
import type { IncomingMessage } from "node:http";
import type { HttpAdapterHost } from "@nestjs/core";
import type {
  SessionRepository,
  TokenSigner,
} from "../src/modules/auth/index.js";
import type { ChatService } from "../src/modules/chat/application/chat.service.js";
import { Environment } from "../src/platform/config/environment.js";

class Socket extends EventEmitter {
  readyState = 1;
  bufferedAmount = 0;
  frames: { type: string }[] = [];
  closed?: number;
  pings = 0;
  ping() { this.pings++; }
  send(raw: string) {
    this.frames.push(JSON.parse(raw));
  }
  close(code: number) {
    this.closed = code;
    this.readyState = 3;
    this.emit("close");
  }
  terminate() {
    this.close(1006);
  }
  frame(value: object) {
    this.emit("message", Buffer.from(JSON.stringify(value)), false);
  }
}
const sender = "00000000-0000-4000-8000-000000000001";
const peer = "00000000-0000-4000-8000-000000000002";
const chat = "00000000-0000-4000-8000-000000000003";

test("socket IP quotas follow only configured trusted proxy hops", () => {
  const request = (remote: string, forwarded: string) =>
    ({
      socket: { remoteAddress: remote },
      headers: { "x-forwarded-for": forwarded },
    }) as unknown as IncomingMessage;
  assert.equal(
    chatClientAddress(request("127.0.0.1", "198.51.100.1"), []),
    "127.0.0.1",
  );
  assert.equal(
    chatClientAddress(request("127.0.0.1", "198.51.100.1"), ["127.0.0.1/32"]),
    "198.51.100.1",
  );
  assert.equal(
    chatClientAddress(request("198.51.100.2", "198.51.100.1"), [
      "127.0.0.1/32",
    ]),
    "198.51.100.2",
  );
});

test("typing closes only the invalid recipient socket, keeping sender and valid peer alive", async () => {
  const invalid = new Set<string>();
  const signer = {
    verify: async (token: string) => ({
      sub: token === "sender" ? sender : peer,
      sid: token === "sender" ? sender : peer,
      device_id: token,
    }),
  };
  const sessions = {
    active: async (_session: string, id: string) => {
      if (invalid.has(id)) throw new Error("revoked recipient");
      return {
        user: { id },
        session: { id, device_id: id === sender ? "sender" : "peer" },
      };
    },
  };
  const service = {
    admitCurrent: async () => {},
    typingPeer: async () => peer,
    db: { $queryRaw: async () => [{ id: 0n }] },
  };
  const realtime = new ChatRealtime(
    {} as HttpAdapterHost,
    signer as unknown as TokenSigner,
    sessions as unknown as SessionRepository,
    service as unknown as ChatService,
    { trustedProxies: [] } as unknown as Environment,
  );
  const connect = (socket: Socket) =>
    (realtime as unknown as { connect(ws: WebSocket): void }).connect(
      socket as unknown as WebSocket,
    );
  const a = new Socket(),
    b = new Socket();
  connect(a);
  connect(b);
  a.frame({ type: "auth", token: "sender" });
  b.frame({ type: "auth", token: "peer" });
  await delay(10);
  assert(a.frames.some((f) => f.type === "auth.ok"));
  assert(b.frames.some((f) => f.type === "auth.ok"));
  invalid.add(peer);
  a.frame({ type: "chat.typing", payload: { chat_id: chat, typing: true } });
  await delay(10);
  assert.equal(b.closed, 1008);
  assert.equal(a.closed, undefined);
  a.frame({ type: "ping" });
  await delay(10);
  assert(a.frames.some((f) => f.type === "pong"));
  realtime.onModuleDestroy();
});

test("server heartbeat reclaims a silent socket and retains a responding peer", async () => {
  const realtime = new ChatRealtime({} as HttpAdapterHost, {} as TokenSigner,
    {} as SessionRepository, {} as ChatService, { trustedProxies: [] } as unknown as Environment);
  type State = { ws: WebSocket; heartbeatAt: number; alive: boolean };
  const internals = realtime as unknown as {
    connect(ws: WebSocket): void; sockets: Set<State>; heartbeat(c: State, now: number): boolean;
  };
  const silent = new Socket(), live = new Socket();
  internals.connect(silent as unknown as WebSocket);
  internals.connect(live as unknown as WebSocket);
  const [a, b] = [...internals.sockets];
  try {
    assert.equal(internals.heartbeat(a!, a!.heartbeatAt), true);
    assert.equal(internals.heartbeat(b!, b!.heartbeatAt), true);
    assert.equal(silent.pings, 1);
    live.emit("pong");
    assert.equal(internals.heartbeat(a!, a!.heartbeatAt), false);
    assert.equal(silent.closed, 1006);
    assert.equal(internals.sockets.has(a!), false);
    assert.equal(internals.heartbeat(b!, b!.heartbeatAt), true);
    assert.equal(live.closed, undefined);
    assert.equal(live.pings, 2);
  } finally { realtime.onModuleDestroy(); }
});
