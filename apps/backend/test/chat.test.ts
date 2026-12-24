import "reflect-metadata";
import { before, after, test } from "node:test";
import assert from "node:assert/strict";
import { createHash, createHmac, randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { config } from "dotenv";
import { Pool } from "pg";
import sharp from "sharp";
import { WebSocket } from "ws";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { createApp } from "../src/bootstrap.js";
import { Environment, backendRoot } from "../src/platform/config/environment.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { OtpProvider } from "../src/modules/auth/application/ports.js";
import { FakeOtpProvider } from "../src/modules/auth/infrastructure/fake-otp.provider.js";
import { OtpPolicy } from "../src/modules/auth/domain/otp-policy.js";
import { PurgeExpiredSessionsJob } from "../src/modules/auth/jobs/purge-expired-sessions.job.js";
import { ChatConfig } from "../src/modules/chat/domain/chat-config.js";
import { ChatService } from "../src/modules/chat/application/chat.service.js";
import type { UserRecord } from "../src/modules/auth/application/ports.js";
import { ChatMaintenanceJob } from "../src/modules/chat/jobs/chat-maintenance.job.js";
import {WalletService} from '../src/modules/wallet/application/wallet.service.js';
import { Database } from "../src/platform/database/prisma.service.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import { NotificationPreferencesService } from "../src/modules/notifications/application/notification-preferences.service.js";
import {
  FcmCallSender,
  PushSendError,
} from "../src/modules/calls/infrastructure/fcm-call-sender.js";
import { seedLegalSamples } from "../scripts/seed-legal-samples.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
let app: NestFastifyApplication, admin: Pool, owner: Pool, redis: ValkeyClient;
let fake: FakeOtpProvider, policy: OtpPolicy;
const databaseName = `dilki_chat_test_${process.pid}`;
const namespace = `chat-test-${randomUUID()}:`;
const admitted = new Set<string>([randomUUID()]);
let created = false,
  nextPhone = 6500000000;
type Account = { id: string; auth: Record<string, string>; phone: string };

const request = (
  method: "GET" | "POST" | "PATCH" | "DELETE",
  path: string,
  account: Account,
  payload?: object,
) =>
  app.inject({
    method,
    url: "/v1" + path,
    headers: account.auth,
    ...(payload ? { payload } : {}),
  });
const get = (path: string, account: Account) => request("GET", path, account);
const post = (path: string, account: Account, payload: object = {}) =>
  request("POST", path, account, payload);
const patch = (path: string, account: Account, payload: object) =>
  request("PATCH", path, account, payload);
const message = (
  chat: string,
  account: Account,
  text = "Hello there",
  key = randomUUID(),
) => post(`/chats/${chat}/messages`, account, { client_msg_id: key, text });

interface SocketFrame {
  type: string;
  payload: Record<string, unknown>;
  seq?: number;
}
class SocketProbe {
  readonly frames: SocketFrame[] = [];
  closeCode?: number;
  constructor(readonly socket: WebSocket) {
    socket.on("message", (raw) =>
      this.frames.push(JSON.parse(raw.toString()) as SocketFrame),
    );
    socket.on("close", (code) => {
      this.closeCode = code;
    });
  }
  async frame(
    type: string,
    after = 0,
    predicate: (frame: SocketFrame) => boolean = () => true,
  ) {
    const deadline = Date.now() + 4000;
    while (true) {
      const frame = this.frames
        .slice(after)
        .find((frame) => frame.type === type && predicate(frame));
      if (frame) return frame;
      assert(Date.now() < deadline, `WebSocket did not receive ${type}`);
      assert(
        this.closeCode === undefined,
        `WebSocket closed with ${this.closeCode}`,
      );
      await delay(10);
    }
  }
  async closed() {
    const deadline = Date.now() + 4000;
    while (this.closeCode === undefined) {
      assert(Date.now() < deadline, "WebSocket did not close");
      await delay(10);
    }
    return this.closeCode;
  }
}

async function socketFor(
  account: Account,
  token = account.auth.authorization.slice(7),
) {
  if (!app.getHttpServer().listening) await app.listen(0, "127.0.0.1");
  const url = (await app.getUrl()).replace("http:", "ws:") + "/ws";
  const socket = new WebSocket(url);
  const probe = new SocketProbe(socket);
  await new Promise<void>((resolve, reject) => {
    socket.once("open", resolve);
    socket.once("error", reject);
  });
  socket.send(JSON.stringify({ type: "auth", token, last_seq: 0 }));
  return probe;
}

async function pushDevice(account: Account, token: string) {
  const registered = await post("/devices", account, {
    device_id: account.auth["x-device-id"],
    platform: "ANDROID",
    app_version: "1.0.0+1",
    push_token: token,
  });
  assert.equal(registered.statusCode, 200, registered.body);
  await owner.query(
    "UPDATE devices SET notifications_granted=true WHERE user_id=$1 AND device_id=$2",
    [account.id, account.auth["x-device-id"]],
  );
  return (
    await owner.query(
      "SELECT id FROM devices WHERE user_id=$1 AND device_id=$2",
      [account.id, account.auth["x-device-id"]],
    )
  ).rows[0].id as string;
}

async function loginDevice(account: Account): Promise<Account> {
  const headers = { "x-device-id": randomUUID(), "x-app-version": "1.0.0+1" };
  await redis.redis.del(
    namespace + "otp:cooldown:" + policy.hashPhone(account.phone),
  );
  const sent = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/send",
    headers,
    payload: { phone: account.phone },
  });
  assert.equal(sent.statusCode, 200, sent.body);
  const code = fake.outbox.findLast(
    (item) => item.phone === account.phone,
  )!.code;
  const verified = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/verify",
    headers,
    payload: {
      phone: account.phone,
      code,
      device: {
        id: headers["x-device-id"],
        platform: "ANDROID",
        app_version: "1.0.0+1",
      },
    },
  });
  assert.equal(verified.statusCode, 200, verified.body);
  return {
    ...account,
    auth: {
      ...headers,
      authorization: `Bearer ${verified.json().access_token}`,
    },
  };
}

function worker(
  handler: (
    token: string,
    data: Parameters<FcmCallSender["sendChat"]>[1],
  ) => Promise<boolean>,
) {
  const sender = { sendChat: handler } as unknown as FcmCallSender;
  return new ChatMaintenanceJob(
    app.get(Database),
    app.get(ChatConfig),
    app.get(NotificationPreferencesService),
    sender,
  );
}

async function delivery(messageId: string) {
  const rows = await owner.query(
    "SELECT * FROM chat_push_deliveries WHERE message_id=$1",
    [messageId],
  );
  assert.equal(rows.rowCount, 1);
  return rows.rows[0] as {
    id: string;
    state: string;
    attempts: number;
    claim_id: string | null;
    lease_until: Date | null;
    available_at: Date;
  };
}

async function selectAvatar(account: Account, color: string) {
  const asset = randomUUID();
  const bytes = await sharp({
    create: { width: 4, height: 4, channels: 3, background: color },
  })
    .webp()
    .toBuffer();
  const sha = createHash("sha256").update(bytes).digest("hex");
  await app.get(StorageProvider).publish(`avatars/${asset}.webp`, bytes);
  await owner.query(
    `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size,url)
    VALUES($1,$2,'AVATAR','APPROVED','image/webp',$3,$4,$5,$6,$4,$3,'http://127.0.0.1/fixture.webp')`,
    [
      asset,
      account.id,
      bytes.length,
      sha,
      `quarantine/${asset}.bin`,
      `avatars/${asset}.webp`,
    ],
  );
  await owner.query(
    "UPDATE users SET avatar_asset_id=$2,avatar_preset_id=NULL WHERE id=$1",
    [account.id, asset],
  );
  return { asset, bytes };
}

function photoRoute(url: string, chat: string) {
  const parsed = new URL(url, "http://api.test/v1");
  assert(
    parsed.pathname === `/chats/${chat}/peer-photo` ||
      parsed.pathname === `/v1/chats/${chat}/peer-photo`,
    url,
  );
  assert(
    parsed.searchParams.get("v"),
    "Peer photo URL must carry the selected avatar version",
  );
  return parsed.pathname.replace(/^\/v1/, "") + parsed.search;
}

function allow(account: Account) {
  admitted.add(account.id);
  app.get(ChatConfig).accounts.add(account.id);
  process.env.LOCAL_CHAT_ACCOUNT_IDS = [...admitted].join(",");
}

async function startApp() {
  app = await createApp(false);
  redis = app.get(ValkeyClient);
  fake = app.get(OtpProvider);
  policy = app.get(OtpPolicy);
  await redis.connect();
}

/** Auth and normal onboarding use the real endpoints; no session or legal checks are bypassed. */
async function user(allowChat = true): Promise<Account> {
  const phone = "+91" + nextPhone++;
  const headers = { "x-device-id": randomUUID(), "x-app-version": "1.0.0+1" };
  const sent = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/send",
    headers,
    payload: { phone },
  });
  assert.equal(sent.statusCode, 200, sent.body);
  const code = fake.outbox.findLast((item) => item.phone === phone)!.code;
  const verified = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/verify",
    headers,
    payload: {
      phone,
      code,
      device: {
        id: headers["x-device-id"],
        platform: "ANDROID",
        app_version: "1.0.0+1",
      },
    },
  });
  assert.equal(verified.statusCode, 200, verified.body);
  const auth = {
    ...headers,
    authorization: `Bearer ${verified.json().access_token}`,
  };
  const me = await app.inject({ url: "/v1/users/me", headers: auth });
  const account: Account = { id: me.json().id, auth, phone };
  const terms = (await app.inject("/v1/legal/terms")).json();
  assert.equal(
    (
      await post("/legal/accept", account, {
        type: "terms",
        version: terms.version,
      })
    ).statusCode,
    200,
  );
  assert.equal(
    (await post("/users/gender", account, { gender: "MALE" })).statusCode,
    200,
  );
  const suffix = [...String(nextPhone).slice(-5)]
    .map((n) => "abcdefghij"[Number(n)])
    .join("");
  const profile = await post("/users/profile", account, {
    nickname: `Chat_${suffix}`,
    date_of_birth: "1998-03-12",
    state: "KA",
    languages: ["hi", "en"],
    avatar_preset_id: "v1-male-01",
  });
  assert.equal(profile.statusCode, 200, profile.body);
  assert.equal(
    (
      await post("/users/permissions", account, {
        camera: false,
        microphone: false,
        notifications: false,
      })
    ).statusCode,
    200,
  );
  if (allowChat) allow(account);
  return account;
}

/** Verification mechanics have separate suites. This fixture seeds an eligible, deliberately offline host. */
async function host(): Promise<Account> {
  const account = await user();
  await owner.query(
    "UPDATE users SET role='HOST',intended_role='HOST',gender='FEMALE' WHERE id=$1",
    [account.id],
  );
  await owner.query(
    `INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash)
    SELECT $1,id,$2,$3 FROM legal_documents WHERE type='host_terms' AND published_at<=now()
      AND effective_date<=(now() AT TIME ZONE 'UTC')::date`,
    [account.id, account.auth["x-device-id"], policy.hashIp("127.0.0.1")],
  );
  const asset = randomUUID(),
    challenge = randomUUID();
  await owner.query(
    `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size)
    VALUES($1,$2,'HOST_VERIFICATION_VIDEO','APPROVED','video/mp4',1,$3,$4,$5,$3,1)`,
    [
      asset,
      account.id,
      "a".repeat(64),
      `quarantine/${asset}`,
      `verification/${asset}.mp4`,
    ],
  );
  await owner.query(
    `INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at)
    VALUES($1,$2,'en',ARRAY['one','two','three'],now())`,
    [challenge, account.id],
  );
  await owner.query(
    `INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,status,decided_at,reviewer_id)
    VALUES($1,$2,$3,$4,'APPROVED',now(),'chat-test-reviewer')`,
    [randomUUID(), account.id, asset, challenge],
  );
  await owner.query(
    `INSERT INTO host_profiles(user_id,languages,languages_confirmed_at,activated_at,online_until)
    VALUES($1,ARRAY['en'],now(),now(),NULL)`,
    [account.id],
  );
  const eligible = await owner.query(
    "SELECT online FROM discovery_hosts WHERE id=$1",
    [account.id],
  );
  assert.deepEqual(eligible.rows, [{ online: false }]);
  return account;
}

async function pair(accepted = false) {
  const viewer = await user(),
    target = await host();
  const opened = await post("/chats", viewer, { host_id: target.id });
  assert.equal(opened.statusCode, 200, opened.body);
  const chat: string = opened.json().chat_id;
  if (accepted) {
    assert.equal((await message(chat, viewer)).statusCode, 200);
    const result = await post(`/host/chat-requests/${chat}/accept`, target);
    assert.equal(result.statusCode, 200, result.body);
  }
  return { viewer, target, chat };
}

before(async () => {
  const migrate = new URL(process.env.MIGRATE_DATABASE_URL!),
    runtime = new URL(process.env.DATABASE_URL!);
  admin = new Pool({ connectionString: migrate.toString() });
  await admin.query(`CREATE DATABASE ${databaseName} OWNER dilki_owner`);
  created = true;
  migrate.pathname = runtime.pathname = "/" + databaseName;
  owner = new Pool({ connectionString: migrate.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migrate.toString(),
    DATABASE_URL: runtime.toString(),
    APP_ENV: "test",
    MEDIA_LOCAL_ROOT: resolve(tmpdir(), databaseName),
    MEDIA_API_BASE_URL: "http://127.0.0.1:8080/v1",
    MEDIA_PUBLIC_BASE_URL: "http://127.0.0.1:8080/v1/media",
    MEDIA_STORAGE_DRIVER: "local",
    MEDIA_SCANNER: "stub",
    MEDIA_MODERATION: "stub",
    OTP_PROVIDER: "fake",
    OTP_TEST_NUMBERS: "",
    APP_CHECK_MODE: "off",
    HOST: "127.0.0.1",
    REDIS_KEY_PREFIX: namespace,
    LOCAL_VOICE_CALLS_ENABLED: "false",
    LOCAL_VOICE_RTC_CONFIG_PATH: "",
    CALL_PUSH_ENABLED: "false",
    LOCAL_CHAT_ENABLED: "true",
    LOCAL_CHAT_ACCOUNT_IDS: [...admitted].join(","),
    PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
    PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
    AUTH_REQUESTS_PER_USER_PER_MIN: "10000",
    OTP_SEND_PER_IP_PER_H: "10000",
    OTP_SEND_PER_SUBNET_PER_H: "10000",
    OTP_SEND_PER_DEVICE_PER_H: "10000",
    OTP_SEND_PER_PHONE_PER_H: "10000",
    OTP_VERIFY_PER_IP_PER_MIN: "10000",
    OTP_HOURLY_SEND_CAP: "10000",
    OTP_DAILY_SEND_CAP: "10000",
  });
  execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
    cwd: backendRoot,
    env: process.env,
    stdio: "pipe",
  });
  await seedLegalSamples(owner, "test");
  await startApp();
});

after(async () => {
  if (redis) {
    const keys = await redis.redis.keys(namespace + "*");
    if (keys.length) await redis.redis.del(...keys);
  }
  await Promise.all([app?.close(), owner?.end()]);
  await rm(resolve(tmpdir(), databaseName), { recursive: true, force: true });
  try {
    if (created) {
      const deadline = Date.now() + 5000;
      while (true) {
        const {
          rows: [row],
        } = await admin.query(
          "SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1",
          [databaseName],
        );
        if (!row.count) break;
        assert(
          Date.now() < deadline,
          "Chat test database connections did not drain",
        );
        await delay(10);
      }
      await admin.query(`DROP DATABASE ${databaseName}`);
    }
  } finally {
    await admin?.end();
  }
});

test("offline host receives durable requests after an API restart and can reply without going online", async () => {
  const { viewer, target, chat } = await pair();
  const first = await message(chat, viewer, "I hope your day is going well");
  assert.equal(first.statusCode, 200, first.body);
  assert.equal(first.json().chat.peer.online, false);
  assert.equal(first.json().chat.billing_mode, "FREE_TEST");
  assert.equal(first.json().chat.state, "REQUEST_PENDING");
  const second = await message(chat, viewer, "Read this whenever you return");
  assert.equal(second.statusCode, 200, second.body);
  const ids = [first.json().message.id, second.json().message.id];
  await app.close();
  await startApp();
  const requests = await get("/host/chat-requests", target);
  assert.equal(requests.statusCode, 200, requests.body);
  assert(
    requests.json().items.some((item: { id: string }) => item.id === chat),
  );
  const before = await get(`/chats/${chat}/messages`, target);
  assert.equal(before.statusCode, 200, before.body);
  assert.deepEqual(
    before.json().items.map((item: { id: string }) => item.id),
    ids,
  );
  assert(
    before
      .json()
      .items.every(
        (item: { from_me: boolean; status: string }) =>
          !item.from_me && item.status === "SENT",
      ),
  );
  assert.equal(
    (await post(`/host/chat-requests/${chat}/accept`, target)).statusCode,
    200,
  );
  const sender = await get(`/chats/${chat}/messages`, viewer);
  assert.equal(
    sender.json().chat.state,
    "OPEN",
    "Acceptance opens the sender composer before any reply",
  );
  const reply = await message(chat, target, "Thank you, I can read these now");
  assert.equal(reply.statusCode, 200, reply.body);
  const state = await owner.query(
    "SELECT online_until,background_until FROM host_profiles WHERE user_id=$1",
    [target.id],
  );
  assert.deepEqual(state.rows, [
    { online_until: null, background_until: null },
  ]);
  const inbox = await get("/chats", target);
  assert.equal(inbox.statusCode, 200, inbox.body);
  assert(inbox.json().items.some((item: { id: string }) => item.id === chat));
});

test("chat requires explicit local/test account admission on both sides", async () => {
  const stranger = await user(false),
    target = await host(),
    viewer = await user();
  const denied = await post("/chats", stranger, { host_id: target.id });
  assert.equal(denied.statusCode, 403, denied.body);
  assert.equal(denied.json().error.code, "CHAT_UNAVAILABLE");
  app.get(ChatConfig).accounts.delete(target.id);
  const unavailable = await post("/chats", viewer, { host_id: target.id });
  assert.equal(unavailable.statusCode, 404, unavailable.body);
  allow(target);
  const opened = await post("/chats", viewer, { host_id: target.id });
  assert.equal(opened.statusCode, 200, opened.body);
  assert.equal(
    (await post("/chats", target, { host_id: viewer.id })).statusCode,
    404,
    "Hosts cannot initiate outbound threads",
  );
});

test("an empty thread keeps the host composer pending while its initiating user can send", async () => {
  const { viewer, target, chat } = await pair();
  const hostView = await get(`/chats/${chat}/messages`, target);
  assert.equal(hostView.statusCode, 200, hostView.body);
  assert.equal(hostView.json().chat.viewer_role, "HOST");
  assert.equal(hostView.json().chat.state, "REQUEST_PENDING");
  assert.deepEqual(hostView.json().items, []);
  const userView = await get(`/chats/${chat}/messages`, viewer);
  assert.equal(userView.statusCode, 200, userView.body);
  assert.equal(userView.json().chat.state, "OPEN");
  const prematureReply = await message(
    chat,
    target,
    "No request to answer yet",
  );
  assert.equal(prematureReply.statusCode, 409, prematureReply.body);
  assert.equal(prematureReply.json().error.code, "CHAT_REQUEST_PENDING");
  assert.equal(
    (await post(`/host/chat-requests/${chat}/accept`, target)).statusCode,
    409,
  );
  assert.equal(
    (await message(chat, viewer, "The actual request starts here")).statusCode,
    200,
  );
  assert.equal(
    (await get(`/chats/${chat}/messages`, target)).json().chat.state,
    "REQUEST_PENDING",
  );
  assert.equal(
    (await post(`/host/chat-requests/${chat}/accept`, target)).statusCode,
    200,
  );
  assert.equal(
    (await get(`/chats/${chat}/messages`, target)).json().chat.state,
    "OPEN",
  );
});

test("inbox pagination excludes removed allowlist peers before filling each page", async () => {
  const target = await host();
  // Seed only historical inbox rows. Authentication and the viewing host still use real endpoints.
  const historical = Array.from({ length: 103 }, (_, index) => {
    const id = randomUUID();
    const phone = "+91" + nextPhone++;
    if (index >= 51) app.get(ChatConfig).accounts.add(id);
    return {
      id,
      chat: randomUUID(),
      phone,
      hash: createHash("sha256").update(phone).digest("hex"),
      index,
    };
  });
  const payload = JSON.stringify(historical);
  await owner.query(
    `INSERT INTO users(id,phone_e164,phone_hash,status,role,onboarding_step,nickname,profile_completed_at,legal_acceptance_required)
    SELECT (entry->>'id')::uuid,entry->>'phone',entry->>'hash','ACTIVE','USER','DONE','Historical inbox peer',now(),false
    FROM jsonb_array_elements($1::jsonb) entry`,
    [payload],
  );
  await owner.query(
    `INSERT INTO chat_threads(id,user_id,host_id,state,next_seq,updated_at)
    SELECT (entry->>'chat')::uuid,(entry->>'id')::uuid,$2,'ACCEPTED',1,
      now()-((entry->>'index')::int+1)*interval '1 second' FROM jsonb_array_elements($1::jsonb) entry`,
    [payload, target.id],
  );
  await owner.query(
    `INSERT INTO chat_participants(chat_id,user_id)
    SELECT (entry->>'chat')::uuid,(entry->>'id')::uuid FROM jsonb_array_elements($1::jsonb) entry
    UNION ALL SELECT (entry->>'chat')::uuid,$2::uuid FROM jsonb_array_elements($1::jsonb) entry`,
    [payload, target.id],
  );
  await owner.query(
    `INSERT INTO chat_messages(chat_id,sender_id,client_msg_id,seq,text,request_hash)
    SELECT (entry->>'chat')::uuid,(entry->>'id')::uuid,gen_random_uuid(),1,'Historical message',repeat('a',64)
    FROM jsonb_array_elements($1::jsonb) entry`,
    [payload],
  );
  try {
    const first = await get("/chats", target);
    assert.equal(first.statusCode, 200, first.body);
    const expected = historical.slice(51).map((entry) => entry.chat);
    assert.deepEqual(
      first.json().items.map((item: { id: string }) => item.id),
      expected.slice(0, 50),
    );
    assert.equal(typeof first.json().next_cursor, "string");
    const second = await get(
      `/chats?cursor=${encodeURIComponent(first.json().next_cursor)}`,
      target,
    );
    assert.equal(second.statusCode, 200, second.body);
    assert.deepEqual(
      second.json().items.map((item: { id: string }) => item.id),
      expected.slice(50),
    );
    assert.equal(second.json().next_cursor, null);
  } finally {
    for (const entry of historical)
      app.get(ChatConfig).accounts.delete(entry.id);
  }
});

test("unrelated accounts cannot read, send, acknowledge or accept another conversation", async () => {
  const { viewer, target, chat } = await pair();
  const outsider = await user(),
    otherHost = await host();
  const sent = await message(chat, viewer);
  assert.equal(sent.statusCode, 200, sent.body);
  for (const intruder of [outsider, otherHost]) {
    assert.equal(
      (await get(`/chats/${chat}/messages`, intruder)).statusCode,
      404,
    );
    assert.equal(
      (await message(chat, intruder, "Forged message")).statusCode,
      404,
    );
    assert.equal(
      (
        await post(`/chats/${chat}/read`, intruder, {
          up_to_message_id: sent.json().message.id,
        })
      ).statusCode,
      404,
    );
    assert.equal(
      (await post(`/host/chat-requests/${chat}/accept`, intruder)).statusCode,
      404,
    );
  }
  assert.equal(
    (await post(`/host/chat-requests/${chat}/accept`, viewer)).statusCode,
    404,
  );
  assert.equal(
    (await message(chat, target, "Cannot reply before accepting")).statusCode,
    409,
  );
  assert.equal(
    (await get(`/chats/${target.id}/messages`, viewer)).statusCode,
    404,
    "Host IDs are never treated as chat IDs",
  );
});

test("concurrent retried sends commit one message and conflicting retry contents are refused", async () => {
  const { viewer, target, chat } = await pair();
  const key = randomUUID();
  const results = await Promise.all(
    Array.from({ length: 8 }, () =>
      message(chat, viewer, "One durable attempt", key),
    ),
  );
  for (const result of results)
    assert.equal(result.statusCode, 200, result.body);
  assert.equal(
    new Set(results.map((result) => result.json().message.id)).size,
    1,
  );
  const conflict = await message(chat, viewer, "Different contents", key);
  assert.equal(conflict.statusCode, 409, conflict.body);
  assert.equal(conflict.json().error.code, "IDEMPOTENCY_KEY_REUSED");
  const messages = await get(`/chats/${chat}/messages`, target);
  assert.equal(messages.json().items.length, 1);
  const counts = await owner.query(
    `SELECT t.next_seq,(SELECT count(*)::int FROM chat_messages m WHERE m.chat_id=t.id) AS messages,
    (SELECT count(*)::int FROM chat_events e WHERE e.chat_id=t.id AND e.type='message.new') AS events FROM chat_threads t WHERE t.id=$1`,
    [chat],
  );
  assert.equal(counts.rows[0].next_seq, "1");
  assert.equal(counts.rows[0].messages, 1);
  assert.equal(counts.rows[0].events, 2, "One committed event per participant");
});

test("same client message ID cannot be replayed into another host conversation", async () => {
  const viewer = await user(),
    a = await host(),
    b = await host();
  const first = await post("/chats", viewer, { host_id: a.id });
  const second = await post("/chats", viewer, { host_id: b.id });
  const key = randomUUID();
  assert.equal(
    (await message(first.json().chat_id, viewer, "Same attempt", key))
      .statusCode,
    200,
  );
  const conflict = await message(
    second.json().chat_id,
    viewer,
    "Same attempt",
    key,
  );
  assert.equal(conflict.statusCode, 409, conflict.body);
  assert.equal(
    (await get(`/chats/${second.json().chat_id}/messages`, b)).json().items
      .length,
    0,
  );
});

test("hosts receive requests by default despite legacy flags without changing call leases", async () => {
  const { viewer, target, chat } = await pair(true);
  const other = await user();
  const openedBeforeFlag = await post("/chats", other, { host_id: target.id });
  assert.equal(openedBeforeFlag.statusCode, 200, openedBeforeFlag.body);
  const existingNew = openedBeforeFlag.json().chat_id as string;
  await owner.query(
    "UPDATE host_profiles SET chat_enabled=false WHERE user_id=$1",
    [target.id],
  );
  const before = (
    await owner.query(
      "SELECT chat_enabled,presence_version,online_until,background_until FROM host_profiles WHERE user_id=$1",
      [target.id],
    )
  ).rows[0];
  assert.equal(before.chat_enabled, false);
  assert.equal(before.online_until, null);
  for (const result of [
    await get("/host/chat-preferences", target),
    await patch("/host/chat-preferences", target, {
      accept_new_requests: false,
    }),
  ]) {
    assert.equal(result.statusCode, 200, result.body);
    assert.equal(result.json().accept_new_requests, true);
  }
  const metadata = await get(`/chats/${existingNew}/messages`, other);
  assert.equal(metadata.statusCode, 200, metadata.body);
  assert.equal(metadata.json().chat.state, "OPEN");
  const first = await message(
    existingNew,
    other,
    "Offline request remains available",
  );
  assert.equal(first.statusCode, 200, first.body);
  const pendingReply = await message(
    existingNew,
    target,
    "Reply before consent",
  );
  assert.equal(pendingReply.statusCode, 409, pendingReply.body);
  assert.equal(pendingReply.json().error.code, "CHAT_REQUEST_PENDING");
  assert(
    (await get("/host/chat-requests", target))
      .json()
      .items.some((item: { id: string }) => item.id === existingNew),
  );

  const newcomer = await user();
  const openedAfterFlag = await post("/chats", newcomer, {
    host_id: target.id,
  });
  assert.equal(openedAfterFlag.statusCode, 200, openedAfterFlag.body);
  const fresh = openedAfterFlag.json().chat_id as string;
  assert.equal(
    (await message(fresh, newcomer, "New request while host is offline"))
      .statusCode,
    200,
  );
  assert.equal(
    (await post(`/host/chat-requests/${fresh}/decline`, target)).statusCode,
    200,
  );
  assert.equal(
    (await message(fresh, newcomer, "Declined requests stay closed"))
      .statusCode,
    403,
  );
  assert.equal(
    (await post(`/host/chat-requests/${existingNew}/accept`, target))
      .statusCode,
    200,
  );
  assert.equal(
    (await message(existingNew, target, "Accepted reply")).statusCode,
    200,
  );
  assert.equal(
    (await message(chat, viewer, "Existing conversation still works"))
      .statusCode,
    200,
  );
  assert.equal(
    (await message(chat, target, "And the host can answer")).statusCode,
    200,
  );

  const profile = await get(`/hosts/${target.id}`, newcomer);
  assert.equal(profile.statusCode, 200, profile.body);
  assert.equal(profile.json().chat_enabled, true);
  const feed = await get("/hosts", newcomer);
  assert.equal(feed.statusCode, 200, feed.body);
  assert.equal(
    feed.json().items.find((item: { id: string }) => item.id === target.id)
      ?.chat_enabled,
    true,
  );
  assert.deepEqual(
    (
      await owner.query(
        "SELECT chat_enabled,presence_version,online_until,background_until FROM host_profiles WHERE user_id=$1",
        [target.id],
      )
    ).rows[0],
    before,
  );
  assert.equal(
    (
      await patch("/host/chat-preferences", viewer, {
        accept_new_requests: true,
      })
    ).statusCode,
    404,
  );
});

test("receipts require recipient acknowledgement and never move backward", async () => {
  const { viewer, target, chat } = await pair(true);
  const a = await message(chat, viewer, "First unread message"),
    b = await message(chat, viewer, "Second unread message");
  assert.equal(a.statusCode, 200, a.body);
  assert.equal(b.statusCode, 200, b.body);
  const aId = a.json().message.id,
    bId = b.json().message.id;
  assert.equal(
    (await get(`/chats/${chat}/messages`, target)).json().items.at(-1).status,
    "SENT",
    "Fetching does not fake delivery",
  );
  assert.equal(
    (await post(`/chats/${chat}/delivered`, target, { up_to_message_id: bId }))
      .statusCode,
    200,
  );
  assert.equal(
    (await get(`/chats/${chat}/messages`, viewer)).json().items.at(-1).status,
    "DELIVERED",
  );
  assert.equal(
    (await post(`/chats/${chat}/read`, target, { up_to_message_id: bId }))
      .statusCode,
    200,
  );
  assert.equal(
    (await post(`/chats/${chat}/delivered`, target, { up_to_message_id: aId }))
      .statusCode,
    200,
  );
  assert.equal(
    (await post(`/chats/${chat}/read`, target, { up_to_message_id: aId }))
      .statusCode,
    200,
  );
  const read = await get(`/chats/${chat}/messages`, viewer);
  assert(
    read
      .json()
      .items.every((item: { status: string }) => item.status === "READ"),
  );
  const inbox = await get("/chats", target);
  assert.equal(
    inbox.json().items.find((item: { id: string }) => item.id === chat)
      .unread_count,
    0,
  );
  assert.equal(
    (await post(`/chats/${chat}/read`, viewer, { up_to_message_id: bId }))
      .statusCode,
    404,
    "Senders cannot mark their own messages read",
  );
  assert.equal(
    (
      await post(`/chats/${chat}/read`, target, {
        up_to_message_id: randomUUID(),
      })
    ).statusCode,
    404,
  );
  const reply = await message(
    chat,
    target,
    "A reply has the opposite receipt owner",
  );
  assert.equal(reply.statusCode, 200, reply.body);
  assert.equal(
    (await get(`/chats/${chat}/messages`, viewer)).json().items.at(-1).status,
    "SENT",
  );
  assert.equal(
    (
      await post(`/chats/${chat}/delivered`, viewer, {
        up_to_message_id: reply.json().message.id,
      })
    ).statusCode,
    200,
  );
  for (const participant of [viewer, target]) {
    const page = await get(`/chats/${chat}/messages`, participant);
    assert.equal(page.statusCode, 200, page.body);
    const statuses = page
      .json()
      .items.map((item: { id: string; status: string }) => [
        item.id,
        item.status,
      ]);
    assert.equal(statuses.at(-1)[1], "DELIVERED");
    assert(
      statuses
        .slice(0, -1)
        .every(([, status]: [string, string]) => status === "READ"),
    );
  }
});

test("mute and clear affect only their participant; deleting never removes the peer history", async () => {
  const { viewer, target, chat } = await pair(true);
  assert.equal(
    (await message(chat, target, "Keep this on the other phone")).statusCode,
    200,
  );
  const muted = await patch(`/chats/${chat}`, viewer, { mute: "always" });
  assert.equal(muted.statusCode, 200, muted.body);
  assert.equal(muted.json().chat.muted, true);
  assert.equal(
    (await get(`/chats/${chat}/messages`, target)).json().chat.muted,
    false,
  );
  const readBeforeClear = (
    await owner.query(
      "SELECT read_seq FROM chat_participants WHERE chat_id=$1 AND user_id=$2",
      [chat, viewer.id],
    )
  ).rows[0].read_seq;
  const cleared = await patch(`/chats/${chat}`, viewer, { clear: true });
  assert.equal(cleared.statusCode, 200, cleared.body);
  assert.equal(
    (
      await owner.query(
        "SELECT read_seq FROM chat_participants WHERE chat_id=$1 AND user_id=$2",
        [chat, viewer.id],
      )
    ).rows[0].read_seq,
    readBeforeClear,
    "Clear changes visibility without claiming a read",
  );
  assert.equal(
    (await get(`/chats/${chat}/messages`, viewer)).json().items.length,
    0,
  );
  assert.equal(
    (await get(`/chats/${chat}/messages`, target)).json().items.length,
    2,
  );
  assert.equal(
    (await get(`/chats/${chat}/messages`, target)).json().items.at(-1).status,
    "SENT",
  );
  assert.equal(
    (await request("DELETE", `/chats/${chat}`, viewer)).statusCode,
    200,
  );
  assert(
    !(await get("/chats", viewer))
      .json()
      .items.some((item: { id: string }) => item.id === chat),
  );
  assert.equal(
    (await message(chat, target, "New message after local deletion"))
      .statusCode,
    200,
  );
  const visible = await get(`/chats/${chat}/messages`, viewer);
  assert.deepEqual(
    visible.json().items.map((item: { text: string }) => item.text),
    ["New message after local deletion"],
  );
  assert(
    (await get("/chats", viewer))
      .json()
      .items.some((item: { id: string }) => item.id === chat),
  );
});

test("blocks in either direction reject sends and hide the conversation from inboxes", async () => {
  for (const hostBlocks of [false, true]) {
    const { viewer, target, chat } = await pair(true);
    const blocker = hostBlocks ? target : viewer,
      blocked = hostBlocks ? viewer : target;
    const result = await post("/blocks", blocker, { user_id: blocked.id });
    assert.equal(result.statusCode, 200, result.body);
    for (const sender of [viewer, target]) {
      const refused = await message(chat, sender, "This must not be delivered");
      assert.equal(refused.statusCode, 403, refused.body);
      assert.equal(refused.json().error.code, "INTERACTION_BLOCKED");
      assert(
        !(await get("/chats", sender))
          .json()
          .items.some((item: { id: string }) => item.id === chat),
      );
    }
    const meta = await get(`/chats/${chat}/messages`, viewer);
    assert.equal(meta.json().chat.state, "BLOCKED");
    assert.equal(
      (
        await owner.query(
          "SELECT count(*)::int AS n FROM chat_messages WHERE chat_id=$1",
          [chat],
        )
      ).rows[0].n,
      1,
    );
  }
});

test("declined and expired requests refuse new sends and cannot be accepted later", async () => {
  const declined = await pair();
  assert.equal((await message(declined.chat, declined.viewer)).statusCode, 200);
  assert.equal(
    (await get("/shell/summary", declined.target)).json().unread_chats,
    1,
  );
  assert.equal(
    (
      await post(
        `/host/chat-requests/${declined.chat}/decline`,
        declined.target,
      )
    ).statusCode,
    200,
  );
  assert.equal(
    (await get("/shell/summary", declined.target)).json().unread_chats,
    0,
    "Declined requests leave no stuck unread badge",
  );
  assert.equal(
    (await message(declined.chat, declined.viewer, "After decline")).statusCode,
    403,
  );
  assert.equal(
    (await post(`/host/chat-requests/${declined.chat}/accept`, declined.target))
      .statusCode,
    409,
  );
  const expired = await pair();
  assert.equal((await message(expired.chat, expired.viewer)).statusCode, 200);
  assert.equal(
    (await get("/shell/summary", expired.target)).json().unread_chats,
    1,
  );
  await owner.query(
    "UPDATE chat_threads SET request_expires_at=now()-interval '1 second' WHERE id=$1",
    [expired.chat],
  );
  assert.equal(
    (await get("/shell/summary", expired.target)).json().unread_chats,
    0,
    "Expired requests leave no stuck unread badge",
  );
  assert.equal(
    (await message(expired.chat, expired.viewer, "After expiry")).statusCode,
    403,
  );
  assert.equal(
    (await post(`/host/chat-requests/${expired.chat}/accept`, expired.target))
      .statusCode,
    409,
  );
  assert(
    !(await get("/host/chat-requests", expired.target))
      .json()
      .items.some((item: { id: string }) => item.id === expired.chat),
  );
});

test("server masks contact details before persistence, inbox preview and durable events", async () => {
  const { viewer, target, chat } = await pair();
  const sent = await message(
    chat,
    viewer,
    "Email me at person@example.com or call ९८७६५४३२१०",
  );
  assert.equal(sent.statusCode, 200, sent.body);
  assert.equal(sent.json().message.masked, true);
  assert(!sent.json().message.text.includes("person@example.com"));
  assert(!sent.json().message.text.includes("९८७६५४३२१०"));
  const stored = await owner.query(
    "SELECT text FROM chat_messages WHERE chat_id=$1",
    [chat],
  );
  assert.equal(stored.rows[0].text, sent.json().message.text);
  const requestPreview = (await get("/host/chat-requests", target))
    .json()
    .items.find((item: { id: string }) => item.id === chat).preview;
  assert.equal(requestPreview, sent.json().message.text);
  const events = await owner.query(
    "SELECT payload->'message'->>'text' AS text FROM chat_events WHERE chat_id=$1 AND type='message.new'",
    [chat],
  );
  assert(events.rows.every((row) => row.text === sent.json().message.text));
});

test("short contact masking does not reject an otherwise valid 2000-character message", async () => {
  const { viewer, target, chat } = await pair();
  const text = "x".repeat(1997) + " @a";
  assert.equal([...text].length, 2000);
  const sent = await message(chat, viewer, text);
  assert.equal(sent.statusCode, 200, sent.body);
  assert.equal(sent.json().message.masked, true);
  assert(!sent.json().message.text.includes("@a"));
  assert([...sent.json().message.text].length <= 2000);
  const received = await get(`/chats/${chat}/messages`, target);
  assert.equal(received.statusCode, 200, received.body);
  assert.equal(received.json().items[0].text, sent.json().message.text);
});

test("CHAT reports resolve only durable participants and report creation blocks future sends", async () => {
  const { viewer, target, chat } = await pair(true);
  const outsider = await user();
  const targetPath = `/reports/target?context=CHAT&id=${chat}`;
  const resolved = await get(targetPath, viewer);
  assert.equal(resolved.statusCode, 200, resolved.body);
  assert.equal(resolved.json().target.id, target.id);
  assert.equal((await get(targetPath, target)).json().target.id, viewer.id);
  assert.equal((await get(targetPath, outsider)).statusCode, 404);
  const body = {
    target_id: target.id,
    reason: "HARASSMENT",
    comment: "Unwanted chat content",
    context: { kind: "CHAT", id: chat },
    evidence_asset_ids: [],
  };
  const idempotency = randomUUID();
  const file = (account: Account, payload: object) =>
    app.inject({
      method: "POST",
      url: "/v1/reports",
      headers: { ...account.auth, "idempotency-key": idempotency },
      payload,
    });
  assert.equal((await file(outsider, body)).statusCode, 404);
  assert.equal(
    (await file(viewer, { ...body, target_id: outsider.id })).statusCode,
    422,
  );
  const filed = await file(viewer, body);
  assert.equal(filed.statusCode, 200, filed.body);
  const retry = await file(viewer, body);
  assert.equal(retry.statusCode, 200, retry.body);
  assert.equal(retry.json().case_id, filed.json().case_id);
  assert.equal(
    (await message(chat, target, "After the report")).statusCode,
    403,
  );
});

test("invalid input is refused before creating messages", async () => {
  const { viewer, chat } = await pair();
  for (const text of ["", "   ", "x".repeat(2001)]) {
    const refused = await message(chat, viewer, text);
    assert.equal(refused.statusCode, 422, refused.body);
  }
  assert.equal(
    (
      await post(`/chats/${chat}/messages`, viewer, {
        client_msg_id: "invalid",
        text: "Hi",
      })
    ).statusCode,
    422,
  );
  assert.equal(
    (
      await post(`/chats/${chat}/messages`, viewer, {
        client_msg_id: randomUUID(),
        text: "Hi",
        sender_id: randomUUID(),
      })
    ).statusCode,
    422,
  );
  assert.equal(
    (await get(`/chats/${chat}/messages?cursor=not-a-cursor`, viewer))
      .statusCode,
    422,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int AS n FROM chat_messages WHERE chat_id=$1",
        [chat],
      )
    ).rows[0].n,
    0,
  );
});

test("real WebSocket authenticates, isolates participants and publishes acceptance before a reply", async () => {
  const { viewer, target, chat } = await pair();
  const outsider = await user();
  const a = await socketFor(viewer),
    b = await socketFor(target),
    unrelated = await socketFor(outsider);
  try {
    for (const probe of [a, b, unrelated]) {
      await probe.frame("auth.ok");
      await probe.frame("resync");
    }
    const offsets = [a.frames.length, b.frames.length, unrelated.frames.length];
    const sent = await message(
      chat,
      viewer,
      "Only participants may receive this socket message",
    );
    assert.equal(sent.statusCode, 200, sent.body);
    const fromSender = await a.frame(
      "message.new",
      offsets[0],
      (frame) => frame.payload.chat_id === chat,
    );
    const fromRecipient = await b.frame(
      "message.new",
      offsets[1],
      (frame) => frame.payload.chat_id === chat,
    );
    assert.equal(
      (fromSender.payload.message as { from_me: boolean }).from_me,
      true,
    );
    assert.equal(
      (fromRecipient.payload.message as { from_me: boolean }).from_me,
      false,
    );
    assert(
      !unrelated.frames
        .slice(offsets[2])
        .some((frame) => frame.payload.chat_id === chat),
    );
    const beforeAccept = a.frames.length;
    assert.equal(
      (await post(`/host/chat-requests/${chat}/accept`, target)).statusCode,
      200,
    );
    await a.frame(
      "chat.changed",
      beforeAccept,
      (frame) => frame.payload.chat_id === chat,
    );
    assert.equal(
      (await get(`/chats/${chat}/messages`, viewer)).json().chat.state,
      "OPEN",
    );
    assert.equal(
      (
        await owner.query(
          "SELECT count(*)::int AS n FROM chat_messages WHERE chat_id=$1",
          [chat],
        )
      ).rows[0].n,
      1,
    );
  } finally {
    a.socket.terminate();
    b.socket.terminate();
    unrelated.socket.terminate();
  }
});

test("WebSocket reconnect requests canonical resync and revoked sessions close", async () => {
  const { viewer, target, chat } = await pair(true);
  const first = await socketFor(target);
  await first.frame("auth.ok");
  await first.frame("resync");
  first.socket.terminate();
  await first.closed();
  assert.equal(
    (await message(chat, viewer, "Sent while recipient socket is disconnected"))
      .statusCode,
    200,
  );
  const resumed = await socketFor(target);
  try {
    await resumed.frame("auth.ok");
    await resumed.frame("resync");
    const canonical = await get(`/chats/${chat}/messages`, target);
    assert(
      canonical
        .json()
        .items.some(
          (m: { text: string }) =>
            m.text === "Sent while recipient socket is disconnected",
        ),
    );
    await owner.query(
      "UPDATE sessions SET revoked_at=clock_timestamp() WHERE user_id=$1 AND device_id=$2 AND revoked_at IS NULL",
      [target.id, target.auth["x-device-id"]],
    );
    assert.equal(await resumed.closed(), 1008);
    assert.equal(
      (await get(`/chats/${chat}/messages`, target)).statusCode,
      401,
    );
  } finally {
    resumed.socket.terminate();
  }
  const forged = await socketFor(viewer, "not-a-signed-token");
  assert.equal(await forged.closed(), 1008);
});

test("a block suppresses a queued socket message before delayed dispatch", async () => {
  const { viewer, target, chat } = await pair(true);
  const sent = await message(chat, viewer, "Queued before a later block");
  assert.equal(sent.statusCode, 200, sent.body);
  const recipient = await socketFor(target);
  try {
    await recipient.frame("auth.ok");
    await recipient.frame("resync");
    assert.equal(
      (await post("/blocks", target, { user_id: viewer.id })).statusCode,
      200,
    );
    const after = recipient.frames.length;
    const payload = {
      chat_id: chat,
      message: { ...sent.json().message, from_me: false },
    };
    // Deliberately enqueue an old committed message after the connection cursor. Dispatch must reauthorize it.
    await owner.query(
      `INSERT INTO chat_events(recipient_id,chat_id,type,payload) VALUES($1,$2,'message.new',$3::jsonb)`,
      [target.id, chat, JSON.stringify(payload)],
    );
    await delay(2100);
    assert(
      !recipient.frames
        .slice(after)
        .some(
          (frame) =>
            frame.type === "message.new" && frame.payload.chat_id === chat,
        ),
    );
    recipient.socket.send(JSON.stringify({ type: "ping" }));
    await recipient.frame("pong", after);
  } finally {
    recipient.socket.terminate();
  }
});

test("chat worker claims once and sends only a generic session-bound notification", async () => {
  const { viewer, target, chat } = await pair(true);
  await pushDevice(target, "chat-worker-token");
  const sent = await message(
    chat,
    viewer,
    "Private message never sent in the FCM payload",
  );
  assert.equal(sent.statusCode, 200, sent.body);
  const calls: {
    token: string;
    data: Parameters<FcmCallSender["sendChat"]>[1];
  }[] = [];
  let release!: () => void, started!: () => void;
  const gate = new Promise<void>((resolve) => {
    release = resolve;
  });
  const sending = new Promise<void>((resolve) => {
    started = resolve;
  });
  const handler = async (
    token: string,
    data: Parameters<FcmCallSender["sendChat"]>[1],
  ) => {
    calls.push({ token, data });
    started();
    await gate;
    return true;
  };
  const job = worker(handler),
    otherWorker = worker(handler);
  const firstRun = job.run();
  await sending;
  // Independent worker instances must honor the database lease while the provider is slow.
  try {
    await otherWorker.run();
    assert.equal(calls.length, 1);
  } finally {
    release();
  }
  await firstRun;
  assert.equal(calls.length, 1);
  assert.equal(calls[0]!.token, "chat-worker-token");
  assert.deepEqual(Object.keys(calls[0]!.data).sort(), [
    "chat_id",
    "event",
    "kind",
    "recipient_session_id",
    "schema",
  ]);
  assert.equal(calls[0]!.data.chat_id, chat);
  assert.equal(calls[0]!.data.kind, "chat_messages");
  assert.equal(calls[0]!.data.event, "chat");
  const session = (
    await owner.query(
      "SELECT id FROM sessions WHERE user_id=$1 AND device_id=$2 AND revoked_at IS NULL",
      [target.id, target.auth["x-device-id"]],
    )
  ).rows[0].id;
  assert.equal(calls[0]!.data.recipient_session_id, session);
  const row = await delivery(sent.json().message.id);
  assert.equal(row.state, "SENT");
  assert.equal(row.attempts, 1);
  assert.equal(row.claim_id, null);
  assert.equal(row.lease_until, null);
  await job.run();
  assert.equal(calls.length, 1);
});

test("request delivery defers other devices until an in-flight provider failure is known", async () => {
  for (const result of ["INVALID_TOKEN", "PERMANENT"] as const) {
    const { viewer, target, chat } = await pair();
    const second = await loginDevice(target);
    const firstToken = `request-first-${result}`,
      secondToken = `request-second-${result}`;
    const firstDevice = await pushDevice(target, firstToken),
      secondDevice = await pushDevice(second, secondToken);
    const sent = await message(
      chat,
      viewer,
      "One pending request reaches a working device",
    );
    assert.equal(sent.statusCode, 200, sent.body);
    const messageId = sent.json().message.id;
    await owner.query(
      `UPDATE chat_push_deliveries SET created_at=now()-CASE WHEN device_id=$2 THEN interval '2 seconds' ELSE interval '1 second' END WHERE message_id=$1`,
      [messageId, firstDevice],
    );
    let started!: () => void, release!: () => void;
    const sending = new Promise<void>((resolve) => {
      started = resolve;
    });
    const gate = new Promise<void>((resolve) => {
      release = resolve;
    });
    const calls: string[] = [];
    const job = worker(async (token) => {
      calls.push(token);
      if (token === firstToken) {
        started();
        await gate;
        throw new PushSendError(result);
      }
      return true;
    });
    const running = job.run();
    await sending;
    try {
      const deadline = Date.now() + 4000;
      while (true) {
        const row = (
          await owner.query(
            "SELECT state,attempts,claim_id,lease_until FROM chat_push_deliveries WHERE message_id=$1 AND device_id=$2",
            [messageId, secondDevice],
          )
        ).rows[0];
        if (row.state === "PENDING" && row.claim_id === null) {
          assert.equal(
            row.attempts,
            0,
            "Provider retry budget must not count waiting for another delivery",
          );
          assert.equal(row.lease_until, null);
          break;
        }
        assert(
          Date.now() < deadline,
          "Second device was not deferred while the earlier delivery was in flight",
        );
        await delay(10);
      }
      assert.deepEqual(calls, [firstToken]);
    } finally {
      release();
    }
    await running;
    await owner.query(
      "UPDATE chat_push_deliveries SET available_at=now()-interval '1 second' WHERE message_id=$1 AND device_id=$2",
      [messageId, secondDevice],
    );
    await job.run();
    assert.deepEqual(calls, [firstToken, secondToken]);
    const rows = (
      await owner.query(
        "SELECT device_id,state,attempts FROM chat_push_deliveries WHERE message_id=$1",
        [messageId],
      )
    ).rows;
    assert.equal(
      rows.find((row) => row.device_id === firstDevice).state,
      result === "INVALID_TOKEN" ? "SKIPPED" : "FAILED",
    );
    assert.deepEqual(
      rows.find((row) => row.device_id === secondDevice),
      { device_id: secondDevice, state: "SENT", attempts: 1 },
    );
  }
});

test("request delivery suppresses a deferred device only after another device succeeds", async () => {
  const { viewer, target, chat } = await pair();
  const second = await loginDevice(target);
  const firstDevice = await pushDevice(target, "request-success-first"),
    secondDevice = await pushDevice(second, "request-success-second");
  const sent = await message(
    chat,
    viewer,
    "A confirmed notification suppresses duplicates",
  );
  assert.equal(sent.statusCode, 200, sent.body);
  const messageId = sent.json().message.id;
  await owner.query(
    `UPDATE chat_push_deliveries SET created_at=now()-CASE WHEN device_id=$2 THEN interval '2 seconds' ELSE interval '1 second' END WHERE message_id=$1`,
    [messageId, firstDevice],
  );
  let started!: () => void, release!: () => void;
  const sending = new Promise<void>((resolve) => {
    started = resolve;
  });
  const gate = new Promise<void>((resolve) => {
    release = resolve;
  });
  const calls: string[] = [];
  const job = worker(async (token) => {
    calls.push(token);
    started();
    await gate;
    return true;
  });
  const running = job.run();
  await sending;
  try {
    const deadline = Date.now() + 4000;
    while (true) {
      const row = (
        await owner.query(
          "SELECT state,attempts,claim_id FROM chat_push_deliveries WHERE message_id=$1 AND device_id=$2",
          [messageId, secondDevice],
        )
      ).rows[0];
      if (row.state === "PENDING" && row.claim_id === null) {
        assert.equal(row.attempts, 0);
        break;
      }
      assert(
        Date.now() < deadline,
        "Duplicate device must remain pending while provider result is unknown",
      );
      await delay(10);
    }
    assert.deepEqual(calls, ["request-success-first"]);
  } finally {
    release();
  }
  await running;
  await owner.query(
    "UPDATE chat_push_deliveries SET available_at=now()-interval '1 second' WHERE message_id=$1 AND device_id=$2",
    [messageId, secondDevice],
  );
  await job.run();
  assert.deepEqual(calls, ["request-success-first"]);
  assert.equal(
    (
      await owner.query(
        "SELECT state FROM chat_push_deliveries WHERE message_id=$1 AND device_id=$2",
        [messageId, secondDevice],
      )
    ).rows[0].state,
    "SKIPPED",
  );
});

test("purging an old revoked session removes retained push deliveries without deleting chat history or live sessions", async () => {
  const { viewer, target, chat } = await pair(true);
  await pushDevice(target, "request-purge-old-session");
  const second = await loginDevice(target);
  const sent = await message(
    chat,
    viewer,
    "History survives obsolete delivery cleanup",
  );
  assert.equal(sent.statusCode, 200, sent.body);
  const messageId = sent.json().message.id;
  const oldSession = (
    await owner.query(
      "SELECT session_id FROM chat_push_deliveries WHERE message_id=$1",
      [messageId],
    )
  ).rows[0].session_id;
  const liveSession = (
    await owner.query(
      "SELECT id FROM sessions WHERE user_id=$1 AND device_id=$2 AND revoked_at IS NULL",
      [target.id, second.auth["x-device-id"]],
    )
  ).rows[0].id;
  await owner.query(
    "UPDATE chat_push_deliveries SET state='SENT' WHERE message_id=$1",
    [messageId],
  );
  await owner.query(
    "UPDATE sessions SET revoked_at=now()-interval '2 days' WHERE id=$1",
    [oldSession],
  );
  await new PurgeExpiredSessionsJob(app.get(Database)).run();
  assert.equal(
    (await owner.query("SELECT id FROM sessions WHERE id=$1", [oldSession]))
      .rowCount,
    0,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT id FROM chat_push_deliveries WHERE message_id=$1",
        [messageId],
      )
    ).rowCount,
    0,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT id FROM chat_messages WHERE id=$1 AND chat_id=$2",
        [messageId, chat],
      )
    ).rowCount,
    1,
  );
  assert.equal(
    (await owner.query("SELECT id FROM chat_threads WHERE id=$1", [chat]))
      .rowCount,
    1,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT id FROM sessions WHERE id=$1 AND revoked_at IS NULL",
        [liveSession],
      )
    ).rowCount,
    1,
  );
  assert.equal((await get(`/chats/${chat}/messages`, second)).statusCode, 200);
});

test("worker rechecks preferences, mute, clear, blocks and revoked token ownership at dispatch time", async () => {
  for (const reason of [
    "preference",
    "mute",
    "clear",
    "block",
    "token-owner",
    "revoked-session",
  ] as const) {
    const { viewer, target, chat } = await pair(true);
    const token = `chat-suppression-${reason}`;
    await pushDevice(target, token);
    const sent = await message(chat, viewer, `Suppressed for ${reason}`);
    assert.equal(sent.statusCode, 200, sent.body);
    if (reason === "preference")
      assert.equal(
        (
          await patch("/notification-preferences", target, {
            categories: { chat_messages: false },
          })
        ).statusCode,
        200,
      );
    if (reason === "mute")
      assert.equal(
        (await patch(`/chats/${chat}`, target, { mute: "always" })).statusCode,
        200,
      );
    if (reason === "clear")
      assert.equal(
        (await patch(`/chats/${chat}`, target, { clear: true })).statusCode,
        200,
      );
    if (reason === "block")
      assert.equal(
        (await post("/blocks", target, { user_id: viewer.id })).statusCode,
        200,
      );
    if (reason === "token-owner") {
      const other = await user();
      await pushDevice(other, token);
    }
    if (reason === "revoked-session")
      await owner.query(
        "UPDATE sessions SET revoked_at=now() WHERE user_id=$1 AND revoked_at IS NULL",
        [target.id],
      );
    let calls = 0;
    await worker(async () => {
      calls++;
      return true;
    }).run();
    assert.equal(calls, 0, reason);
    assert.equal(
      (await delivery(sent.json().message.id)).state,
      "SKIPPED",
      reason,
    );
  }
});

test("worker retries failed network sends, reclaims expired leases and fences rotated tokens", async () => {
  const { viewer, target, chat } = await pair(true);
  const device = await pushDevice(target, "chat-retry-token");
  const sent = await message(chat, viewer, "Retry this delivery");
  assert.equal(sent.statusCode, 200, sent.body);
  let calls = 0;
  const job = worker(async () => {
    calls++;
    if (calls === 1) throw new PushSendError("RETRY");
    return true;
  });
  await job.run();
  let row = await delivery(sent.json().message.id);
  assert.equal(row.state, "PENDING");
  assert.equal(row.attempts, 1);
  assert.equal(row.claim_id, null);
  assert(row.available_at.getTime() > Date.now());
  await owner.query(
    "UPDATE chat_push_deliveries SET available_at=now()-interval '1 second',lease_until=now()-interval '1 second',claim_id=$2 WHERE id=$1",
    [row.id, randomUUID()],
  );
  await job.run();
  row = await delivery(sent.json().message.id);
  assert.equal(calls, 2);
  assert.equal(row.state, "SENT");
  assert.equal(row.attempts, 2);
  const rotated = await message(
    chat,
    viewer,
    "Invalid-token reply arrives after token rotation",
  );
  assert.equal(rotated.statusCode, 200, rotated.body);
  await worker(async () => {
    await owner.query(
      "UPDATE devices SET push_token='chat-new-token' WHERE id=$1",
      [device],
    );
    throw new PushSendError("INVALID_TOKEN");
  }).run();
  assert.equal(
    (await owner.query("SELECT push_token FROM devices WHERE id=$1", [device]))
      .rows[0].push_token,
    "chat-new-token",
  );
  assert.equal((await delivery(rotated.json().message.id)).state, "SKIPPED");
});

test("worker respects live leases, expires old alerts and durably expires pending requests", async () => {
  const { viewer, target, chat } = await pair();
  await pushDevice(target, "chat-expiry-token");
  const sent = await message(chat, viewer, "Expires without notifying later");
  assert.equal(sent.statusCode, 200, sent.body);
  const row = await delivery(sent.json().message.id);
  await owner.query(
    "UPDATE chat_push_deliveries SET lease_until=now()+interval '1 minute',claim_id=$2 WHERE id=$1",
    [row.id, randomUUID()],
  );
  let calls = 0;
  const job = worker(async () => {
    calls++;
    return true;
  });
  await job.run();
  assert.equal(calls, 0);
  assert.equal((await delivery(sent.json().message.id)).attempts, 0);
  await owner.query(
    "UPDATE chat_push_deliveries SET created_at=now()-interval '2 days',lease_until=now()-interval '1 second' WHERE id=$1",
    [row.id],
  );
  await owner.query(
    "UPDATE chat_threads SET request_expires_at=now()-interval '1 second' WHERE id=$1",
    [chat],
  );
  await job.run();
  assert.equal(calls, 0);
  assert.equal((await delivery(sent.json().message.id)).state, "SKIPPED");
  assert.equal(
    (await owner.query("SELECT state FROM chat_threads WHERE id=$1", [chat]))
      .rows[0].state,
    "EXPIRED",
  );
  const changes = await owner.query(
    "SELECT recipient_id FROM chat_events WHERE chat_id=$1 AND type='chat.changed'",
    [chat],
  );
  assert(changes.rows.some((row) => row.recipient_id === viewer.id));
  assert(changes.rows.some((row) => row.recipient_id === target.id));
  assert.equal(
    (await post(`/host/chat-requests/${chat}/accept`, target)).statusCode,
    409,
  );
});

test("participant photo serves the actual selected peer avatar in metadata, requests and inbox", async () => {
  const { viewer, target, chat } = await pair();
  await owner.query(
    "UPDATE users SET avatar_preset_id='v1-female-02',avatar_asset_id=NULL WHERE id=$1",
    [target.id],
  );
  const own = await selectAvatar(viewer, "#fb7385");
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int AS n FROM discovery_hosts WHERE id=$1",
        [viewer.id],
      )
    ).rows[0].n,
    0,
    "A normal user avatar must not require discovery-host eligibility",
  );
  const viewerMeta = await get(`/chats/${chat}/messages`, viewer);
  const hostPhotoUrl = viewerMeta.json().chat.peer.photo_url;
  assert.equal(
    new URL(hostPhotoUrl, "http://api.test").searchParams.get("v"),
    "v1-female-02",
  );
  const hostPhoto = await get(photoRoute(hostPhotoUrl, chat), viewer);
  assert.equal(hostPhoto.statusCode, 200, hostPhoto.body);
  assert.equal(hostPhoto.headers["content-type"], "image/webp");
  assert.match(String(hostPhoto.headers["cache-control"]), /private/);
  assert.match(String(hostPhoto.headers["cache-control"]), /no-store/);
  assert(hostPhoto.rawPayload.length <= 100000);
  assert.deepEqual(
    hostPhoto.rawPayload,
    await readFile(
      resolve(backendRoot, "../../packages/media/avatars/v1-female-02.webp"),
    ),
  );
  assert.equal(
    (await message(chat, viewer, "A pending request with my real avatar"))
      .statusCode,
    200,
  );
  const pending = await get("/host/chat-requests", target);
  const requestAvatar = pending
    .json()
    .items.find((item: { id: string }) => item.id === chat).user
    .photo_url as string;
  assert.equal(
    new URL(requestAvatar, "http://api.test").searchParams.get("v"),
    own.asset,
  );
  const userPhoto = await get(photoRoute(requestAvatar, chat), target);
  assert.equal(userPhoto.statusCode, 200, userPhoto.body);
  assert.deepEqual(userPhoto.rawPayload, own.bytes);
  const hostMeta = await get(`/chats/${chat}/messages`, target);
  assert.equal(hostMeta.json().chat.peer.photo_url, requestAvatar);
  assert.equal(
    (await post(`/host/chat-requests/${chat}/accept`, target)).statusCode,
    200,
  );
  const hostInbox = (await get("/chats", target))
    .json()
    .items.find((item: { id: string }) => item.id === chat);
  assert.equal(hostInbox.peer.photo_url, requestAvatar);
  const userInbox = (await get("/chats", viewer))
    .json()
    .items.find((item: { id: string }) => item.id === chat);
  assert.equal(userInbox.peer.photo_url, hostPhotoUrl);

  const changed = await selectAvatar(viewer, "#5b7cfa");
  const updated = (await get(`/chats/${chat}/messages`, target)).json().chat
    .peer.photo_url as string;
  assert.notEqual(
    updated,
    requestAvatar,
    "Avatar replacement must invalidate the image cache key",
  );
  assert.equal(
    new URL(updated, "http://api.test").searchParams.get("v"),
    changed.asset,
  );
  const historicalVersion = await get(
    `/chats/${chat}/peer-photo?v=${own.asset}`,
    target,
  );
  assert.equal(historicalVersion.statusCode, 200, historicalVersion.body);
  assert.deepEqual(
    historicalVersion.rawPayload,
    changed.bytes,
    "v is a cache hint, never a selector for stale or foreign media",
  );
  const forgedOwner = await get(
    `/chats/${chat}/peer-photo?v=${changed.asset}`,
    viewer,
  );
  assert.equal(forgedOwner.statusCode, 200, forgedOwner.body);
  assert.deepEqual(
    forgedOwner.rawPayload,
    hostPhoto.rawPayload,
    "Thread membership alone determines the peer",
  );
});

test("participant photos reject unauthenticated, unrelated and blocked viewers", async () => {
  const { viewer, target, chat } = await pair(true);
  const outsider = await user();
  const path = `/chats/${chat}/peer-photo?v=v1-male-01`;
  const anonymous = await app.inject({
    url: "/v1" + path,
    headers: {
      "x-device-id": viewer.auth["x-device-id"],
      "x-app-version": "1.0.0+1",
    },
  });
  assert.equal(anonymous.statusCode, 401, anonymous.body);
  assert.equal((await get(path, outsider)).statusCode, 404);
  assert.equal(
    (await get(`/chats/${target.id}/peer-photo`, viewer)).statusCode,
    404,
  );
  const blocked = await post("/blocks", viewer, { user_id: target.id });
  assert.equal(blocked.statusCode, 200, blocked.body);
  assert.equal((await get(path, viewer)).statusCode, 404);
  assert.equal((await get(path, target)).statusCode, 404);
});

test("participant photos never expose rejected, purged, verification or cross-owner assets", async () => {
  const { viewer, target, chat } = await pair(true);
  const selected = await selectAvatar(viewer, "#58b091");
  const path = `/chats/${chat}/peer-photo?v=${selected.asset}`;
  assert.equal((await get(path, target)).statusCode, 200);
  await owner.query("UPDATE media_assets SET status='REJECTED' WHERE id=$1", [
    selected.asset,
  ]);
  assert.equal((await get(path, target)).statusCode, 404);
  await owner.query(
    "UPDATE media_assets SET status='APPROVED',purged_at=now() WHERE id=$1",
    [selected.asset],
  );
  assert.equal((await get(path, target)).statusCode, 404);
  await owner.query(
    "UPDATE media_assets SET purged_at=NULL,purpose='HOST_VERIFICATION_VIDEO',content_type='video/mp4',url=NULL WHERE id=$1",
    [selected.asset],
  );
  assert.equal((await get(path, target)).statusCode, 404);
  await owner.query(
    "UPDATE media_assets SET purpose='AVATAR',content_type='image/webp',url='http://127.0.0.1/fixture.webp',user_id=$2 WHERE id=$1",
    [selected.asset, target.id],
  );
  assert.equal((await get(path, target)).statusCode, 404);
  const meta = await get(`/chats/${chat}/messages`, target);
  assert.equal(
    meta.json().chat.peer.photo_url,
    null,
    "Invalid selected media must not advertise a usable avatar URL",
  );
});

test("publication racing chat open, send or accept cannot commit under superseded consent", async () => {
  for (const operation of ["open", "send", "accept"] as const) {
    const { viewer, target, chat } = await pair(operation === "send");
    if (operation === "accept")
      assert.equal(
        (await message(chat, viewer, "Pending consent request")).statusCode,
        200,
      );
    const before = (
      await owner.query("SELECT state,next_seq FROM chat_threads WHERE id=$1", [
        chat,
      ])
    ).rows[0];
    const publisher = await owner.connect();
    let pending: ReturnType<typeof post> | undefined;
    try {
      await publisher.query("BEGIN");
      await publisher.query(
        "SELECT pg_advisory_xact_lock(hashtextextended('dilki:legal-publication',0))",
      );
      const document = randomUUID();
      await publisher.query(
        "INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,'terms',$2,(now() AT TIME ZONE 'UTC')::date)",
        [document, `chat-publication-${operation}-${document}`],
      );
      await publisher.query(
        "INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,'en','Test Terms',$2::jsonb)",
        [
          document,
          JSON.stringify([{ type: "paragraph", text: "Updated test terms" }]),
        ],
      );
      await publisher.query(
        "UPDATE legal_documents SET published_at=now() WHERE id=$1",
        [document],
      );
      pending =
        operation === "open"
          ? post("/chats", viewer, { host_id: target.id })
          : operation === "send"
            ? message(chat, viewer, "This must not commit under old terms")
            : post(`/host/chat-requests/${chat}/accept`, target);
      const deadline = Date.now() + 5000;
      while (true) {
        const {
          rows: [waiting],
        } = await owner.query(
          "SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1 AND wait_event='advisory' AND query LIKE '%pg_advisory_xact_lock_shared%'",
          [databaseName],
        );
        if (waiting.count > 0) break;
        assert(
          Date.now() < deadline,
          `${operation} did not wait for legal publication`,
        );
        await delay(10);
      }
      await publisher.query("COMMIT");
      const result = await pending;
      assert.equal(result.statusCode, 403, result.body);
      assert.deepEqual(
        (
          await owner.query(
            "SELECT state,next_seq FROM chat_threads WHERE id=$1",
            [chat],
          )
        ).rows[0],
        before,
      );
    } finally {
      await publisher.query("ROLLBACK");
      publisher.release();
      await pending;
    }
  }
});

test('paid chat commits global quota, charges and host earnings exactly once across devices',async()=>{
 const {viewer,target,chat}=await pair(true),wallet=app.get(WalletService);
 const otherHost=await host(),otherDevice=await loginDevice(viewer);
 const opened=await post('/chats',viewer,{host_id:otherHost.id}),otherChat=opened.json().chat_id;
 assert.equal((await message(otherChat,viewer)).statusCode,200);
 assert.equal((await post(`/host/chat-requests/${otherChat}/accept`,otherHost)).statusCode,200);
 const previous=wallet.env.values.WALLET_ENABLED;
 wallet.env.values.WALLET_ENABLED='true';wallet.accounts.add(viewer.id);wallet.accounts.add(target.id);wallet.accounts.add(otherHost.id);
 try{
  const pricing=await wallet.pricing(),db=app.get(Database);
  await db.$transaction(tx=>wallet.post(tx,viewer.id,'SPENDING','DIAMOND_SUBUNIT',10,`paidchat:${viewer.id}`,'RECHARGE',viewer.id,pricing.id));
  const send=(key=randomUUID(),version:string|null=pricing.id,account=viewer,thread=chat)=>post(`/chats/${thread}/messages`,account,{client_msg_id:key,text:'Paid test hello',...(version?{pricing_version:version}:{})});
  const before=await owner.query('SELECT count(*)::int n FROM chat_messages WHERE chat_id IN($1,$2)',[chat,otherChat]);
  assert.equal((await send(randomUUID(),randomUUID())).statusCode,200,'A client version cannot select or block server pricing');
  for(let i=0;i<8;i++)assert.equal((await send(randomUUID(),i===0?null:pricing.id)).statusCode,200);
  const crossed=await Promise.all([send(),send(randomUUID(),pricing.id,otherDevice,otherChat)]);
  for(const r of crossed)assert.equal(r.statusCode,200,r.body);
  assert.equal((await wallet.balance(viewer.id)).balance_subunits,5);
  const key=randomUUID(),results=await Promise.all([send(key),send(key)]);
  for(const r of results)assert.equal(r.statusCode,200,r.body);
  assert.equal(results[0]!.json().message.id,results[1]!.json().message.id);
  assert.equal((await wallet.balance(viewer.id)).balance_subunits,0);
  const earned=(await wallet.account(db,target.id,'EARNINGS','INR_PAISE')).balance+(await wallet.account(db,otherHost.id,'EARNINGS','INR_PAISE')).balance;
  assert.equal(earned,0n);
  for(const [thread,recipient]of [[chat,target],[otherChat,otherHost]] as const){
    const latest=(await get(`/chats/${thread}/messages`,recipient)).json().items.at(-1);
    if(latest)assert.equal((await post(`/chats/${thread}/delivered`,recipient,{up_to_message_id:latest.id})).statusCode,200);
  }
  const deliveredEarnings=(await wallet.account(db,target.id,'EARNINGS','INR_PAISE')).balance+(await wallet.account(db,otherHost.id,'EARNINGS','INR_PAISE')).balance;
  assert.equal(deliveredEarnings,4n);
  const rejected=await send();assert.equal(rejected.statusCode,409,rejected.body);
  assert.equal(rejected.json().error.code,'WALLET_INSUFFICIENT_BALANCE');
  const after=await owner.query('SELECT count(*)::int n FROM chat_messages WHERE chat_id IN($1,$2)',[chat,otherChat]);
  assert.equal(after.rows[0].n,before.rows[0].n+12);
  const reply=await message(chat,target,'Host replies stay free');assert.equal(reply.statusCode,200,reply.body);
  const meta=(await get(`/chats/${chat}/messages`,viewer)).json().chat;
  assert.equal(meta.quota.free_used,10);assert.equal(meta.quota.price_paise,5);assert.ok(meta.quota.reset_at);
  await wallet.deliverUpdates();await wallet.deliverUpdates();
  const events=await owner.query("SELECT count(*)::int n FROM chat_events WHERE recipient_id=$1 AND type='wallet.updated'",[viewer.id]);
  assert.equal(events.rows[0].n,3);
 }finally{
  if(previous===undefined)delete wallet.env.values.WALLET_ENABLED;else wallet.env.values.WALLET_ENABLED=previous;
  wallet.accounts.delete(viewer.id);wallet.accounts.delete(target.id);wallet.accounts.delete(otherHost.id);
 }
});

test('Razorpay ingress validates raw JSON without mobile auth and rejects replay conflicts',async()=>{
 const env=app.get(Environment).values,keys=['RAZORPAY_KEY_ID','RAZORPAY_KEY_SECRET','RAZORPAY_WEBHOOK_SECRET'];
 const prior=keys.map(key=>env[key]);
 Object.assign(env,{RAZORPAY_KEY_ID:'rzp_test_fixture',RAZORPAY_KEY_SECRET:'fixture-key-secret',RAZORPAY_WEBHOOK_SECRET:'fixture-webhook-secret'});
 try{
  const body='{ "event": "payment.captured", "payload": {} }';
  const signature=createHmac('sha256','fixture-webhook-secret').update(body).digest('hex');
  const inject=(payload:string,sign=signature)=>app.inject({method:'POST',url:'/v1/webhooks/razorpay',headers:{'content-type':'application/json','x-razorpay-signature':sign,'x-razorpay-event-id':'evt_raw_ingress'},payload});
  const first=await inject(body);assert.equal(first.statusCode,200,first.body);
  assert.equal((await inject(body)).statusCode,200);
  assert.equal((await inject('{}')).statusCode,422);
  const changed='{}',changedSign=createHmac('sha256','fixture-webhook-secret').update(changed).digest('hex');
  assert.equal((await inject(changed,changedSign)).statusCode,409);
 }finally{for(const [i,key]of keys.entries()){if(prior[i]===undefined)delete env[key];else env[key]=prior[i];}}
});

test('pending requests page beyond 100 and filter unadmitted peers before the page limit', async () => {
  const target=await host(),config=app.get(ChatConfig);
  const ids:string[]=[];
  const client=await owner.connect();
  try {
    await client.query('BEGIN');
    for(let i=0;i<102;i++){
      const id=randomUUID(),chat=randomUUID();ids.push(id);
      const phone="+91"+nextPhone++;
      await client.query("INSERT INTO users(id,phone_e164,phone_hash,nickname,role,status,onboarding_step,profile_completed_at) VALUES($1,$2,$3,$4,'USER','ACTIVE','DONE',now())",[id,phone,policy.hashPhone(phone),`Paged request ${i}`]);
      await client.query("INSERT INTO chat_threads(id,user_id,host_id,state,next_seq,request_expires_at,updated_at) VALUES($1,$2,$3,'PENDING',1,now()+interval '7 days',now()+($4*interval '1 millisecond'))",[chat,id,target.id,i]);
      await client.query('INSERT INTO chat_participants(chat_id,user_id) VALUES($1,$2),($1,$3)',[chat,id,target.id]);
      await client.query("INSERT INTO chat_messages(chat_id,sender_id,client_msg_id,seq,text,request_hash) VALUES($1,$2,$3,1,'Request intro',$4)",[chat,id,randomUUID(),'a'.repeat(64)]);
      if(i<101)config.accounts.add(id);
    }
    await client.query('COMMIT');
    const first=await get('/host/chat-requests',target);
    assert.equal(first.statusCode,200,first.body);
    assert.equal(first.json().items.length,100);
    assert(first.json().next_cursor);
    assert(first.json().items.every((row:{user:{id:string}})=>row.user.id!==ids[101]));
    const second=await get(`/host/chat-requests?cursor=${encodeURIComponent(first.json().next_cursor)}`,target);
    assert.equal(second.statusCode,200,second.body);
    assert.equal(second.json().items.length,1);assert.equal(second.json().next_cursor,null);
    const seen=new Set(first.json().items.map((row:{id:string})=>row.id));
    assert(!seen.has(second.json().items[0].id));
    assert.equal((await get('/host/chat-requests?cursor=invalid',target)).statusCode,422);
  }catch(error){await client.query('ROLLBACK');throw error;}
  finally{client.release();for(const id of ids)config.accounts.delete(id);}
});


test('public TEST paid chat includes new peers while keeping requests, unread counts and threads owner-scoped', async () => {
  const viewer = await user(false), target = await host(), stranger = await user(false);
  const changes = {
    APP_ENV: 'test', OTP_PROVIDER: 'two_factor', TWOFACTOR_API_KEY: 'test-provider-key',
    TEST_PUBLIC_ACCESS_ENABLED: 'true', TEST_TEAM_ACCESS_ENABLED: 'false', TEST_TEAM_PHONE_HASHES: '',
    RAZORPAY_KEY_ID: 'rzp_test_publicdemo', RAZORPAY_KEY_SECRET: 'test-provider-secret',
    WALLET_ENABLED: 'true', WALLET_PAID_ACCOUNTS: '', LOCAL_CHAT_ENABLED: 'false', LOCAL_CHAT_ACCOUNT_IDS: '',
    PAYOUTS_MODE: 'disabled',
  };
  const previous = Object.fromEntries(Object.keys(changes).map(key => [key, process.env[key]]));
  await app.close();
  Object.assign(process.env, changes);
  try {
    await startApp();
    const opened = await post('/chats', viewer, { host_id: target.id });
    assert.equal(opened.statusCode, 200, opened.body);
    const id = opened.json().chat_id;
    const pricing = await app.get(WalletService).pricing();
    const sent = await post(`/chats/${id}/messages`, viewer, {
      client_msg_id: randomUUID(), text: 'Public TEST conversation', pricing_version: pricing.id,
    });
    assert.equal(sent.statusCode, 200, sent.body);
    const requests = await get('/host/chat-requests', target);
    assert.equal(requests.statusCode, 200, requests.body);
    assert(requests.json().items.some((item: { id: string }) => item.id === id));
    assert.equal((await get(`/chats/${id}/messages`, stranger)).statusCode, 404);
    const strangerList = await get('/chats', stranger);
    assert.equal(strangerList.statusCode, 200, strangerList.body);
    assert.deepEqual(strangerList.json().items, []);
    const accepted = await post(`/host/chat-requests/${id}/accept`, target);
    assert.equal(accepted.statusCode, 200, accepted.body);
    const list = await get('/chats', target);
    assert.equal(list.statusCode, 200, list.body);
    assert(list.json().items.some((item: { id: string; unread_count: number }) => item.id === id && item.unread_count === 1));
    assert.equal(await app.get(ChatService).unread((await app.get(Database).$queryRaw<UserRecord[]>`SELECT * FROM users WHERE id=${target.id}::uuid`)[0]!), 1);
  } finally {
    await app?.close();
    for (const [key, value] of Object.entries(previous)) {
      if (value === undefined) delete process.env[key]; else process.env[key] = value;
    }
    await startApp();
  }
});
