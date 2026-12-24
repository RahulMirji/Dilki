import { Inject, Injectable } from "@nestjs/common";
import { Prisma } from "@prisma/client";
import { createHash } from "node:crypto";
import { isUUID } from "class-validator";
import {
  bindMediaOwner,
  Database,
} from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { UserRecord } from "../../auth/index.js";
import { withCurrentLegalConsent } from "../../legal/infrastructure/current-consent.js";
import {
  InteractionGuard,
  isBlockedPair,
} from "../../blocks/application/interaction-guard.js";
import { ChatConfig } from "../domain/chat-config.js";
import { maskContact } from "../domain/contact-masker.js";
import {
  avatarPolicy,
  avatarPresets,
} from "../../uploads/domain/avatar-policy.js";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import {UsageBilling} from '../../wallet/application/usage-billing.service.js';

type Tx = Prisma.TransactionClient;
type Reader = Tx | Database;
interface Thread {
  id: string;
  user_id: string;
  host_id: string;
  state: string;
  request_expires_at: Date | null;
  next_seq: bigint;
  updated_at: Date;
}
interface Message {
  id: string;
  chat_id: string;
  sender_id: string;
  client_msg_id: string;
  seq: bigint;
  text: string;
  masked: boolean;
  created_at: Date;
  request_hash: string;
}
interface Participant {
  read_seq: bigint;
  delivered_seq: bigint;
  cleared_seq: bigint;
  hidden: boolean;
  muted_always: boolean;
  mute_until: Date | null;
}
interface PeerPhoto {
  key: string;
  version: string;
  publicObject: boolean;
}

@Injectable()
export class ChatService {
  constructor(
    @Inject(Database) readonly db: Database,
    @Inject(ChatConfig) readonly config: ChatConfig,
    @Inject(InteractionGuard) private readonly interactions: InteractionGuard,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(UsageBilling) readonly billing:UsageBilling,
  ) {}

  admit(user: UserRecord) {
    assertPostOnboardingAccess(user);
    if (user.status !== "ACTIVE") throw new ApiError("ACCOUNT_RESTRICTED", 403);
    if (!this.config.allows(user.id))
      throw new ApiError("CHAT_UNAVAILABLE", 403);
  }
  private peer(t: Thread, id: string) {
    return t.user_id === id ? t.host_id : t.user_id;
  }
  /** Realtime has no HTTP guard. Check current warning expiry on every admission. */
  async admitCurrent(user:UserRecord,tx:Reader=this.db) {
    await this.warningClear(tx,user.id);
    this.admit(user);
  }
  private async warningClear(tx:Reader,account:string,peer?:string) {
    const [warning]=await tx.$queryRaw<{account_id:string}[]>`SELECT account_id FROM account_strikes
      WHERE account_id IN(${account}::uuid,${peer??account}::uuid) AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()
      ORDER BY CASE WHEN account_id=${account}::uuid THEN 0 ELSE 1 END LIMIT 1`;
    if(warning)throw new ApiError(warning.account_id===account?'STRIKE_ACK_REQUIRED':'CHAT_HOST_NOT_ACCEPTING',403);
  }
  private async thread(
    tx: Reader,
    user: UserRecord,
    id: string,
    write = false,
  ) {
    this.admit(user);
    if (write) {
      // Match calling/profile lock order so current terms remain valid through commit.
      await (tx as Tx)
        .$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
    }
    const find = () =>
      tx.$queryRaw<
        Thread[]
      >`SELECT * FROM chat_threads WHERE id=${id}::uuid AND ${user.id}::uuid IN(user_id,host_id)`;
    let [t] = await find();
    if (!t || !this.config.samePool(user.id, this.peer(t, user.id)))
      throw new ApiError("CHAT_NOT_FOUND", 404);
    if (write) {
      await this.interactions.assertCanInteract(tx as Tx, t.user_id, t.host_id);
      await this.warningClear(tx,user.id,this.peer(t,user.id));
      [t] = await tx.$queryRaw<
        Thread[]
      >`SELECT * FROM chat_threads WHERE id=${id}::uuid FOR UPDATE`;
      const [eligible] = await tx.$queryRaw<{ ok: boolean }[]>`SELECT
        (SELECT count(*)=2 FROM users WHERE id IN(${t!.user_id}::uuid,${t!.host_id}::uuid)
          AND status='ACTIVE' AND NOT legal_acceptance_required) AND
        EXISTS(SELECT 1 FROM discovery_hosts WHERE id=${t!.host_id}::uuid) AND
        NOT EXISTS(SELECT 1 FROM users u WHERE u.id IN(${t!.user_id}::uuid,${t!.host_id}::uuid) AND NOT EXISTS(
          SELECT 1 FROM legal_acceptances a WHERE a.user_id=u.id AND a.document_id=(SELECT id FROM legal_documents
            WHERE type='terms' AND published_at<=now() AND effective_date<=(now() AT TIME ZONE 'UTC')::date
            ORDER BY published_at DESC LIMIT 1))) AS ok`;
      if (!eligible?.ok) throw new ApiError("CHAT_HOST_NOT_ACCEPTING", 403);
    }
    return t!;
  }
  private async participant(tx: Reader, chat: string, user: string) {
    const [p] = await tx.$queryRaw<
      Participant[]
    >`SELECT * FROM chat_participants WHERE chat_id=${chat}::uuid AND user_id=${user}::uuid`;
    return p!;
  }
  /** The transaction's media owner must already be bound to the server-derived peer. */
  private async selectedPhoto(tx: Tx, peer: string): Promise<PeerPhoto | null> {
    const [selected] = await tx.$queryRaw<
      {
        asset_id: string | null;
        object_key: string | null;
        avatar_preset_id: string | null;
      }[]
    >`SELECT a.id AS asset_id,a.object_key,u.avatar_preset_id FROM users u
      LEFT JOIN media_assets a ON a.id=u.avatar_asset_id AND a.user_id=u.id
        AND a.purpose='AVATAR' AND a.status='APPROVED' AND a.object_key IS NOT NULL
        AND a.purged_at IS NULL AND a.object_key ~ '^avatars/[a-zA-Z0-9-]+[.]webp$'
      WHERE u.id=${peer}::uuid AND u.status='ACTIVE'`;
    if (selected?.asset_id && selected.object_key)
      return {
        key: selected.object_key,
        version: selected.asset_id,
        publicObject: false,
      };
    if (
      selected?.avatar_preset_id &&
      avatarPresets.some((preset) => preset.id === selected.avatar_preset_id)
    )
      return {
        key: `presets/${selected.avatar_preset_id}.webp`,
        version: selected.avatar_preset_id,
        publicObject: true,
      };
    return null;
  }
  private async photoUrl(chat: string, peer: string, reader: Reader = this.db) {
    let photo: PeerPhoto | null;
    if (reader === this.db) {
      photo = await this.db.mediaOwner(peer, (tx) =>
        this.selectedPhoto(tx, peer),
      );
    } else {
      // Metadata in an existing chat transaction must not wait for a second pool connection.
      await bindMediaOwner(reader as Tx, peer);
      photo = await this.selectedPhoto(reader as Tx, peer);
    }
    return photo
      ? `/chats/${chat}/peer-photo?v=${encodeURIComponent(photo.version)}`
      : null;
  }
  private async authorizedPhoto(user: UserRecord, id: string) {
    return this.db.$transaction(async (tx) => {
      const thread = await this.thread(tx, user, id);
      await this.interactions.lock(tx, thread.user_id, thread.host_id);
      if (await isBlockedPair(tx, thread.user_id, thread.host_id))
        throw new ApiError("CHAT_PHOTO_NOT_FOUND", 404);
      const [viewer] = await tx.$queryRaw<
        { active: boolean }[]
      >`SELECT status='ACTIVE' AS active FROM users WHERE id=${user.id}::uuid`;
      if (!viewer?.active) throw new ApiError("CHAT_PHOTO_NOT_FOUND", 404);
      const peer = this.peer(thread, user.id);
      // Membership determines the media owner. Query parameters never select an owner or asset.
      await bindMediaOwner(tx, peer);
      const photo = await this.selectedPhoto(tx, peer);
      if (!photo) throw new ApiError("CHAT_PHOTO_NOT_FOUND", 404);
      return photo;
    });
  }
  async peerPhoto(user: UserRecord, id: string) {
    const photo = await this.authorizedPhoto(user, id);
    let bytes: Buffer;
    try {
      bytes = await this.storage.read(
        photo.key,
        photo.publicObject,
        avatarPolicy.maxOutputBytes,
      );
    } catch (error) {
      if (error instanceof ApiError && [404, 413].includes(error.status))
        throw new ApiError("CHAT_PHOTO_NOT_FOUND", 404);
      throw error;
    }
    if (!bytes.length || bytes.length > avatarPolicy.maxOutputBytes)
      throw new ApiError("CHAT_PHOTO_NOT_FOUND", 404);
    // Recheck after storage I/O without holding account locks across a provider request.
    const current = await this.authorizedPhoto(user, id);
    if (current.version !== photo.version || current.key !== photo.key)
      throw new ApiError("CHAT_PHOTO_NOT_FOUND", 404);
    return bytes;
  }
  private async meta(tx: Reader, t: Thread, viewer: string) {
    const peer = this.peer(t, viewer),
      p = await this.participant(tx, t.id, viewer);
    const [identity] = await tx.$queryRaw<
      { nickname: string; online: boolean }[]
    >`SELECT u.nickname,
      COALESCE((SELECT online FROM discovery_hosts WHERE id=u.id),false) AS online
      FROM users u WHERE u.id=${peer}::uuid`;
    let state = "OPEN";
    if (await isBlockedPair(tx as Tx, t.user_id, t.host_id)) state = "BLOCKED";
    else if (
      t.state === "DECLINED" ||
      t.state === "EXPIRED" ||
      (t.state === "PENDING" && t.request_expires_at! <= new Date())
    )
      state = "HOST_NOT_ACCEPTING";
    else if (
      t.state === "PENDING" ||
      (t.state === "NEW" && viewer === t.host_id)
    )
      state = "REQUEST_PENDING";
    const [ownBlock] = await tx.$queryRaw<
      { blocked: boolean }[]
    >`SELECT EXISTS(SELECT 1 FROM user_blocks
      WHERE blocker_id=${viewer}::uuid AND blocked_id=${peer}::uuid) AS blocked`;
    return {
      id: t.id,
      viewer_role: viewer === t.host_id ? "HOST" : "USER",
      state,
      peer: {
        id: peer,
        name: identity?.nickname ?? "",
        online: state === "BLOCKED" ? false : (identity?.online ?? false),
        photo_url:
          state === "BLOCKED" ? null : await this.photoUrl(t.id, peer, tx),
      },
      muted:
        p.muted_always || (p.mute_until != null && p.mute_until > new Date()),
      billing_mode: "FREE_TEST",
      ...(viewer===t.user_id?await this.billing.chatMeta(tx,viewer,t.id):null),
      can_send_intro:viewer===t.user_id&&t.state==='NEW',
      can_unblock: ownBlock?.blocked ?? false,
    };
  }
  private async present(
    tx: Reader,
    m: Message,
    viewer: string,
    receipt?: Participant,
  ) {
    const recipient =
      receipt ??
      (
        await tx.$queryRaw<
          Participant[]
        >`SELECT * FROM chat_participants WHERE chat_id=${m.chat_id}::uuid AND user_id<>${m.sender_id}::uuid`
      )[0];
    return {
      id: m.id,
      client_msg_id: m.client_msg_id,
      sequence: String(m.seq),
      from_me: m.sender_id === viewer,
      text: m.text,
      masked: m.masked,
      created_at: m.created_at.toISOString(),
      status:
        recipient!.read_seq >= m.seq
          ? "READ"
          : recipient!.delivered_seq >= m.seq
            ? "DELIVERED"
            : "SENT",
    };
  }
  async event(
    tx: Tx,
    recipient: string,
    chat: string,
    type: string,
    payload: object,
  ) {
    // Allocate IDs under a transaction-held lock so committed events cannot be skipped by a poll cursor.
    await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtextextended('dilki:chat:event-order',0))`;
    await tx.$executeRaw`INSERT INTO chat_events(recipient_id,chat_id,type,payload)
      VALUES(${recipient}::uuid,${chat}::uuid,${type},${JSON.stringify({ chat_id: chat, ...payload })}::jsonb)`;
  }
  private async changed(tx: Tx, t: Thread) {
    for (const id of [t.user_id, t.host_id])
      await this.event(tx, id, t.id, "chat.changed", {});
  }

  async open(user: UserRecord, host: string) {
    this.admit(user);
    if (user.role !== "USER" || user.id === host || !this.config.samePool(user.id, host))
      throw new ApiError("CHAT_NOT_FOUND", 404);
    return this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
      await this.interactions.assertCanInteract(tx, user.id, host);
      await this.warningClear(tx,user.id,host);
      const [viewer] = await tx.$queryRaw<
        UserRecord[]
      >`SELECT * FROM users WHERE id=${user.id}::uuid`;
      if (!viewer || viewer.role !== "USER")
        throw new ApiError("CHAT_NOT_FOUND", 404);
      this.admit(await withCurrentLegalConsent(tx, viewer));
      const [eligible] = await tx.$queryRaw<
        { id: string }[]
      >`SELECT id FROM discovery_hosts WHERE id=${host}::uuid`;
      if (!eligible) throw new ApiError("CHAT_NOT_FOUND", 404);
      const [prior] = await tx.$queryRaw<
        Thread[]
      >`SELECT * FROM chat_threads WHERE user_id=${user.id}::uuid AND host_id=${host}::uuid`;
      const [t] = prior
        ? [prior]
        : await tx.$queryRaw<Thread[]>`INSERT INTO chat_threads(user_id,host_id)
        VALUES(${user.id}::uuid,${host}::uuid) RETURNING *`;
      await tx.$executeRaw`INSERT INTO chat_participants(chat_id,user_id) VALUES(${t!.id}::uuid,${user.id}::uuid),(${t!.id}::uuid,${host}::uuid)
        ON CONFLICT DO NOTHING`;
      return { chat_id: t!.id, chat: await this.meta(tx, t!, user.id) };
    });
  }
  async messages(user: UserRecord, id: string, cursor?: string) {
    const t = await this.thread(this.db, user, id),
      p = await this.participant(this.db, id, user.id);
    const before = this.cursor(cursor);
    const rows = await this.db.$queryRaw<
      Message[]
    >`SELECT * FROM chat_messages WHERE chat_id=${id}::uuid
      AND seq>${p.cleared_seq} AND seq<${before} ORDER BY seq DESC LIMIT 51`;
    const receipts = await this.db.$queryRaw<
      (Participant & { user_id: string })[]
    >`SELECT * FROM chat_participants WHERE chat_id=${id}::uuid`;
    const receiptByRecipient = new Map(
      receipts.map((receipt) => [receipt.user_id, receipt]),
    );
    return {
      chat: await this.meta(this.db, t, user.id),
      items: await Promise.all(
        rows
          .slice(0, 50)
          .reverse()
          .map((m) =>
            this.present(
              this.db,
              m,
              user.id,
              receiptByRecipient.get(this.peer(t, m.sender_id)),
            ),
          ),
      ),
      next_cursor: rows.length > 50 ? String(rows[49]!.seq) : null,
    };
  }
  async withPeer(user: UserRecord, peer: string) {
    this.admit(user);
    const [t] = await this.db.$queryRaw<
      Thread[]
    >`SELECT * FROM chat_threads WHERE
      (user_id=${user.id}::uuid AND host_id=${peer}::uuid) OR (host_id=${user.id}::uuid AND user_id=${peer}::uuid)`;
    if (!t) throw new ApiError("CHAT_NOT_FOUND", 404);
    await this.thread(this.db, user, t.id);
    return { chat_id: t.id };
  }
  private cursor(value?: string) {
    if (value !== undefined && !/^[1-9][0-9]{0,18}$/.test(value))
      throw new ApiError("VALIDATION_FAILED", 422);
    const n = value ? BigInt(value) : 9223372036854775807n;
    if (n > 9223372036854775807n) throw new ApiError("VALIDATION_FAILED", 422);
    return n;
  }
  async send(user: UserRecord, id: string, key: string, text: string,pricingVersion?:string) {
    this.admit(user);
    const body = text.trim();
    if (!body || [...body].length > 2000)
      throw new ApiError("VALIDATION_FAILED", 422);
    const hash = createHash("sha256")
      .update(JSON.stringify([id, body]))
      .digest("hex");
    return this.db.$transaction(async (tx) => {
      const t = await this.thread(tx, user, id, true);
      const [prior] = await tx.$queryRaw<
        Message[]
      >`SELECT * FROM chat_messages WHERE sender_id=${user.id}::uuid AND client_msg_id=${key}::uuid`;
      if (prior) {
        if (prior.request_hash !== hash)
          throw new ApiError("IDEMPOTENCY_KEY_REUSED", 409);
        return {
          message: await this.present(tx, prior, user.id),
          chat: await this.meta(tx, t, user.id),
        };
      }
      if (
        ["DECLINED", "EXPIRED"].includes(t.state) ||
        (t.state === "PENDING" && t.request_expires_at! <= new Date())
      )
        throw new ApiError("CHAT_HOST_NOT_ACCEPTING", 403);
      if (user.id === t.host_id && t.state !== "ACCEPTED")
        throw new ApiError("CHAT_REQUEST_PENDING", 409);
      if(this.billing.wallet.admits(t.user_id)&&user.id===t.user_id&&t.state==='PENDING')
        throw new ApiError('CHAT_REQUEST_PENDING',409);
      const [rate] = await tx.$queryRaw<
        { count: number }[]
      >`SELECT count(*)::int AS count FROM chat_messages
        WHERE sender_id=${user.id}::uuid AND created_at>now()-interval '1 minute'`;
      if (rate!.count >= 30)
        throw new ApiError("CHAT_RATE_LIMITED", 429, null, 60);
      const masked = maskContact(body);
      if (!masked.text.trim() || [...masked.text].length > 2000)
        throw new ApiError("VALIDATION_FAILED", 422);
      const [updated] = await tx.$queryRaw<
        Thread[]
      >`UPDATE chat_threads SET next_seq=next_seq+1,updated_at=clock_timestamp(),
        state=CASE WHEN state='NEW' THEN 'PENDING' ELSE state END,
        request_expires_at=CASE WHEN state='NEW' THEN now()+interval '7 days' ELSE request_expires_at END
        WHERE id=${id}::uuid RETURNING *`;
      const [m] = await tx.$queryRaw<
        Message[]
      >`INSERT INTO chat_messages(chat_id,sender_id,client_msg_id,seq,text,masked,request_hash)
        VALUES(${id}::uuid,${user.id}::uuid,${key}::uuid,${updated!.next_seq},${masked.text},${masked.masked},${hash}) RETURNING *`;
      if(user.id===t.user_id)await this.billing.chargeMessage(tx,t.user_id,t.host_id,m!.id,t.state!=='ACCEPTED',pricingVersion);
      await tx.$executeRaw`UPDATE chat_participants SET hidden=false WHERE chat_id=${id}::uuid`;
      for (const viewer of [t.user_id, t.host_id])
        await this.event(tx, viewer, id, "message.new", {
          message: await this.present(tx, m!, viewer),
        });
      const recipient = this.peer(t, user.id),
        kind = updated!.state === "PENDING" ? "chat_requests" : "chat_messages";
      await tx.$executeRaw`INSERT INTO chat_push_deliveries(message_id,recipient_id,device_id,session_id,kind)
        SELECT ${m!.id}::uuid,${recipient}::uuid,d.id,s.id,${kind} FROM devices d JOIN sessions s ON s.device_id=d.device_id AND s.user_id=d.user_id AND s.revoked_at IS NULL AND s.expires_at>now()
        WHERE d.user_id=${recipient}::uuid AND d.push_token IS NOT NULL AND d.notifications_granted

        ON CONFLICT DO NOTHING`;
      return {
        message: await this.present(tx, m!, user.id),
        chat: await this.meta(tx, updated!, user.id),
      };
    });
  }
  async list(user: UserRecord, query?: string, cursor?: string) {
    this.admit(user);
    let boundary = "ffffffff-ffff-ffff-ffff-ffffffffffff",
      stamp = new Date("9999-01-01T00:00:00.000Z");
    if (cursor) {
      try {
        const value = JSON.parse(
          Buffer.from(cursor, "base64url").toString("utf8"),
        );
        if (
          !Array.isArray(value) ||
          value.length !== 2 ||
          !isUUID(value[1]) ||
          typeof value[0] !== "string" ||
          !Number.isFinite(Date.parse(value[0]))
        )
          throw new Error();
        stamp = new Date(value[0]);
        boundary = value[1];
      } catch {
        throw new ApiError("VALIDATION_FAILED", 422);
      }
    }
    const q = (query ?? "").trim();
    const rows = await this.db.$queryRaw<
      (Thread & {
        nickname: string;
        unread_count: number;
        preview: string | null;
        at: Date | null;
        muted: boolean;
      })[]
    >`
      SELECT t.*,u.nickname,(SELECT count(*)::int FROM chat_messages m WHERE m.chat_id=t.id AND m.sender_id<>${user.id}::uuid
        AND m.seq>GREATEST(p.read_seq,p.cleared_seq)) AS unread_count,
        last.text AS preview,last.created_at AS at,(p.muted_always OR p.mute_until>now()) IS TRUE AS muted
      FROM chat_threads t JOIN chat_participants p ON p.chat_id=t.id AND p.user_id=${user.id}::uuid
      JOIN users u ON u.id=CASE WHEN t.user_id=${user.id}::uuid THEN t.host_id ELSE t.user_id END
      LEFT JOIN LATERAL(SELECT text,created_at FROM chat_messages WHERE chat_id=t.id AND seq>p.cleared_seq ORDER BY seq DESC LIMIT 1) last ON true
      WHERE NOT p.hidden AND t.next_seq>0 AND (t.updated_at,t.id)<(${stamp},${boundary}::uuid)
        AND (${this.config.peers(user.id)}::uuid[] IS NULL OR u.id=ANY(${this.config.peers(user.id)}::uuid[]))
        AND (t.user_id=${user.id}::uuid OR t.state='ACCEPTED')
        AND NOT EXISTS(SELECT 1 FROM user_blocks b WHERE (b.blocker_id=t.user_id AND b.blocked_id=t.host_id) OR (b.blocker_id=t.host_id AND b.blocked_id=t.user_id))
        AND (${q}='' OR strpos(lower(u.nickname),lower(${q}))>0 OR EXISTS(SELECT 1 FROM chat_messages m WHERE m.chat_id=t.id AND m.seq>p.cleared_seq AND strpos(lower(m.text),lower(${q}))>0))
      ORDER BY t.updated_at DESC,t.id DESC LIMIT 51`;
    const visible = rows.slice(0, 50);
    return {
      items: await Promise.all(
        visible.map(async (t) => ({
          id: t.id,
          peer: {
            id: this.peer(t, user.id),
            name: t.nickname,
            photo_url: await this.photoUrl(t.id, this.peer(t, user.id)),
            verified: user.id === t.user_id,
          },
          last_message:
            t.preview === null
              ? null
              : { text: t.preview, at: t.at!.toISOString() },
          unread_count: t.unread_count,
          typing: false,
          muted: t.muted,
        })),
      ),
      next_cursor:
        rows.length > 50
          ? Buffer.from(
              JSON.stringify([
                rows[49]!.updated_at.toISOString(),
                rows[49]!.id,
              ]),
            ).toString("base64url")
          : null,
    };
  }
  async requests(user: UserRecord, cursor?: string) {
    this.admit(user);
    if (user.role !== "HOST") throw new ApiError("CHAT_NOT_FOUND", 404);
    let boundary = "ffffffff-ffff-ffff-ffff-ffffffffffff";
    let stamp = new Date("9999-01-01T00:00:00.000Z");
    if (cursor) {
      try {
        const value: unknown = JSON.parse(Buffer.from(cursor, "base64url").toString("utf8"));
        if (!Array.isArray(value) || value.length !== 2 || typeof value[0] !== "string" ||
          typeof value[1] !== "string" || !isUUID(value[1]) || !Number.isFinite(Date.parse(value[0]))) throw new Error("cursor");
        stamp = new Date(value[0]);
        boundary = value[1];
      } catch { throw new ApiError("VALIDATION_FAILED", 422); }
    }
    const rows = await this.db.$queryRaw<
      (Thread & { nickname: string; preview: string; at: Date })[]
    >`SELECT t.*,u.nickname,m.text AS preview,m.created_at AS at
      FROM chat_threads t JOIN users u ON u.id=t.user_id
      JOIN LATERAL(SELECT text,created_at FROM chat_messages WHERE chat_id=t.id ORDER BY seq LIMIT 1) m ON true
      WHERE t.host_id=${user.id}::uuid AND t.state='PENDING' AND t.request_expires_at>now()
        AND (${this.config.peers(user.id)}::uuid[] IS NULL OR t.user_id=ANY(${this.config.peers(user.id)}::uuid[]))
        AND (t.updated_at,t.id)<(${stamp},${boundary}::uuid)
        AND NOT EXISTS(SELECT 1 FROM user_blocks b WHERE (b.blocker_id=t.user_id AND b.blocked_id=t.host_id) OR (b.blocker_id=t.host_id AND b.blocked_id=t.user_id))
      ORDER BY t.updated_at DESC,t.id DESC LIMIT 101`;
    return {
      items: await Promise.all(
        rows
          .slice(0, 100)
          .map(async (t) => ({
            id: t.id,
            user: {
              id: t.user_id,
              name: t.nickname,
              photo_url: await this.photoUrl(t.id, t.user_id),
              verified: false,
            },
            recharged_tier: null,
            new_user: false,
            preview: t.preview,
            created_at: t.at.toISOString(),
          })),
      ),
      expiry_days: 7,
      next_cursor: rows.length > 100
        ? Buffer.from(JSON.stringify([rows[99]!.updated_at.toISOString(), rows[99]!.id])).toString("base64url")
        : null,
    };
  }
  async answer(user: UserRecord, id: string, accept: boolean) {
    return this.db.$transaction(async (tx) => {
      const t = await this.thread(tx, user, id, true);
      if (t.host_id !== user.id) throw new ApiError("CHAT_NOT_FOUND", 404);
      if (t.state === (accept ? "ACCEPTED" : "DECLINED"))
        return { chat_id: id };
      if (t.state !== "PENDING" || t.request_expires_at! <= new Date())
        throw new ApiError("CHAT_REQUEST_EXPIRED", 409);
      await tx.$executeRaw`UPDATE chat_threads SET state=${accept ? "ACCEPTED" : "DECLINED"},updated_at=clock_timestamp() WHERE id=${id}::uuid`;
      await this.changed(tx, t);
      return { chat_id: id };
    });
  }
  async update(
    user: UserRecord,
    id: string,
    body: { mute?: string; clear?: boolean },
    remove = false,
  ) {
    return this.db.$transaction(async (tx) => {
      const t = await this.thread(tx, user, id);
      await this.interactions.lock(tx, t.user_id, t.host_id);
      const durations: Record<string, number> = {
        "1h": 3600000,
        "8h": 28800000,
        "1w": 604800000,
      };
      if (body.mute !== undefined) {
        const until = durations[body.mute]
          ? new Date(Date.now() + durations[body.mute])
          : null;
        await tx.$executeRaw`UPDATE chat_participants SET muted_always=${body.mute === "always"},mute_until=${until}
          WHERE chat_id=${id}::uuid AND user_id=${user.id}::uuid`;
      }
      if (body.clear || remove)
        await tx.$executeRaw`UPDATE chat_participants p SET cleared_seq=t.next_seq,
        hidden=${remove} FROM chat_threads t WHERE p.chat_id=t.id AND t.id=${id}::uuid AND p.user_id=${user.id}::uuid`;
      await this.event(tx, user.id, id, "chat.changed", {});
      return { chat: await this.meta(tx, t, user.id) };
    });
  }
  async acknowledge(
    user: UserRecord,
    id: string,
    messageId: string,
    read: boolean,
  ) {
    return this.db.$transaction(async (tx) => {
      const t = await this.thread(tx, user, id, true);
      const [m] = await tx.$queryRaw<
        Message[]
      >`SELECT * FROM chat_messages WHERE id=${messageId}::uuid AND chat_id=${id}::uuid AND sender_id<>${user.id}::uuid`;
      if (!m) throw new ApiError("CHAT_MESSAGE_NOT_FOUND", 404);
      const p = await this.participant(tx, id, user.id),
        before = read ? p.read_seq : p.delivered_seq;
      if (m.seq <= before) return { ok: true };
      await this.billing.delivered(tx,id,user.id,m.seq);
      await tx.$executeRaw`UPDATE chat_participants SET delivered_seq=GREATEST(delivered_seq,${m.seq}),
        read_seq=CASE WHEN ${read} THEN GREATEST(read_seq,${m.seq}) ELSE read_seq END WHERE chat_id=${id}::uuid AND user_id=${user.id}::uuid`;
      const affected = await tx.$queryRaw<
        Message[]
      >`SELECT * FROM chat_messages WHERE chat_id=${id}::uuid AND sender_id<>${user.id}::uuid
        AND seq>${before} AND seq<=${m.seq} ORDER BY seq DESC LIMIT 100`;
      for (const item of affected)
        await this.event(
          tx,
          this.peer(t, user.id),
          id,
          read ? "message.read" : "message.delivered",
          { message_id: item.id },
        );
      await this.event(tx, user.id, id, "chat.changed", {});
      await this.event(tx, this.peer(t, user.id), id, "chat.changed", {});
      return { ok: true };
    });
  }
  async preferences(user: UserRecord, _enabled?: boolean) {
    this.admit(user);
    if (user.role !== "HOST" || user.onboarding_step !== "DONE")
      throw new ApiError("CHAT_NOT_FOUND", 404);
    // Retain the old endpoint for installed clients. Hosts decide each request through Accept or Decline.
    return { accept_new_requests: true };
  }
  async unread(user: UserRecord) {
    if (!this.config.allows(user.id)) return 0;
    const [row] = await this.db.$queryRaw<
      { count: number }[]
    >`SELECT count(*)::int AS count FROM chat_participants p
      JOIN chat_threads t ON t.id=p.chat_id WHERE p.user_id=${user.id}::uuid AND NOT p.hidden
      AND (t.user_id=${user.id}::uuid OR t.state='ACCEPTED' OR (t.state='PENDING' AND t.request_expires_at>now()))
      AND (${this.config.peers(user.id)}::uuid[] IS NULL OR (CASE WHEN t.user_id=${user.id}::uuid THEN t.host_id ELSE t.user_id END)=ANY(${this.config.peers(user.id)}::uuid[]))
      AND EXISTS(SELECT 1 FROM chat_messages m WHERE m.chat_id=t.id AND m.sender_id<>${user.id}::uuid AND m.seq>GREATEST(p.read_seq,p.cleared_seq))
      AND NOT EXISTS(SELECT 1 FROM user_blocks b WHERE (b.blocker_id=t.user_id AND b.blocked_id=t.host_id) OR (b.blocker_id=t.host_id AND b.blocked_id=t.user_id))`;
    return row?.count ?? 0;
  }
  async typingPeer(user: UserRecord, id: string) {
    const t = await this.thread(this.db, user, id);
    if (
      t.state !== "ACCEPTED" ||
      (await isBlockedPair(this.db, user.id, this.peer(t, user.id)))
    )
      return null;
    return this.peer(t, user.id);
  }
  /** Recheck current authorization before delayed socket delivery, including clear and block races. */
  async canDeliver(
    viewer: string,
    id: string,
    type: string,
    payload: Record<string, unknown>,
  ) {
    if (!this.config.allows(viewer)) return false;
    const [t] = await this.db.$queryRaw<
      Thread[]
    >`SELECT * FROM chat_threads WHERE id=${id}::uuid AND ${viewer}::uuid IN(user_id,host_id)`;
    if (!t || !this.config.samePool(viewer, this.peer(t, viewer))) return false;
    if (type === "chat.changed") return true;
    if (await isBlockedPair(this.db, t.user_id, t.host_id)) return false;
    const [accounts] = await this.db.$queryRaw<
      { ok: boolean }[]
    >`SELECT count(*)=2 AS ok FROM users WHERE id IN(${t.user_id}::uuid,${t.host_id}::uuid) AND status='ACTIVE'`;
    if (!accounts?.ok) return false;
    const message = payload.message as { id?: string } | undefined;
    if (message?.id) {
      const [visible] = await this.db.$queryRaw<
        { ok: boolean }[]
      >`SELECT true AS ok FROM chat_messages m JOIN chat_participants p ON p.chat_id=m.chat_id
        WHERE m.id=${message.id}::uuid AND p.user_id=${viewer}::uuid AND m.seq>p.cleared_seq AND NOT p.hidden`;
      return visible?.ok ?? false;
    }
    return true;
  }
}
