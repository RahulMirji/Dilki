import {createHash} from "node:crypto";
import "reflect-metadata";
import { ChatConfig } from "../src/modules/chat/domain/chat-config.js";
import { ChatService } from "../src/modules/chat/application/chat.service.js";
import { Ajv2020 } from "ajv/dist/2020.js";
import addFormats from "ajv-formats";
import { openapi } from "../src/platform/openapi/openapi.js";
import { Prisma } from "@prisma/client";
import { QuickMatchService } from "../src/modules/calls/application/quick-match.service.js";
import { after, before, beforeEach, test } from "node:test";
import assert from "node:assert/strict";
import { randomBytes, randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { config } from "dotenv";
import { Pool } from "pg";
import { jwtVerify, SignJWT } from "jose";
import sharp from "sharp";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { createApp } from "../src/bootstrap.js";
import {
  backendRoot,
  Environment,
} from "../src/platform/config/environment.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import {
  OtpPolicy,
  SessionRepository,
  TokenSigner,
} from "../src/modules/auth/index.js";
import { HostOnboardingService } from "../src/modules/hosts/application/host-onboarding.service.js";
import { CallsService } from "../src/modules/calls/application/calls.service.js";
import { CallRtc } from "../src/modules/calls/application/ports.js";
import { CallConfig } from "../src/modules/calls/infrastructure/call-config.js";
import { PrismaCallsRepository } from "../src/modules/calls/infrastructure/prisma-calls.repository.js";
import { LivekitProvider } from "../src/modules/calls/infrastructure/livekit.provider.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import { purgeQuickMatchAttempts } from "../scripts/retention.js";
import { seedLegalSamples } from "../scripts/seed-legal-samples.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { SendCallPushJob } from "../src/modules/calls/jobs/send-call-push.job.js";
import { FcmCallSender, PushSendError } from "../src/modules/calls/infrastructure/fcm-call-sender.js";
import { BlockEvents } from "../src/modules/blocks/index.js";
import {WalletService} from '../src/modules/wallet/application/wallet.service.js';
import { CommerceController } from '../src/modules/wallet/api/admin/commerce.controller.js';
import { AdminDatabase } from '../src/modules/admin-access/infrastructure/admin-database.js';
import type { AdminRequest } from '../src/modules/admin-access/index.js';

config({ path: resolve(backendRoot, ".env"), quiet: true });
const databaseName = `dilki_calls_test_${process.pid}`;
const namespace = `calls-test-${randomUUID()}:`;
const allowed = new Set<string>();
const secret = randomBytes(32).toString("hex");
const media = new Map<string, Array<{ identity: string; audio: boolean; video?: boolean }>>();
const prepared: string[] = [];
const videoGrants: string[] = [];
let failVideoGrant = false;
const closed: string[] = [];
let app: NestFastifyApplication, admin: Pool, owner: Pool;
let redis: ValkeyClient,
  calls: CallsService,
  rtc: CallRtc,
  settings: CallConfig;
let directory: string,
  created = false,
  nextPhone = 6400000000;
let failClose = false,
  failParticipants = false,
  failPrepare = false;
type Fixture = {
  id: string;
  session: string;
  device: string;
  headers: Record<string, string>;
};

async function wireApplication() {
  app = await createApp(false);
  redis = app.get(ValkeyClient);
  await redis.connect();
  calls = app.get(CallsService);
  settings = app.get(CallConfig);
  for (const id of allowed) settings.accounts.add(id);
  rtc = app.get(CallRtc);
  fakeRtc();
}

function fakeRtc() {
  // Only the external RTC boundary is faked. HTTP auth, locks, deadlines and storage stay real.
  rtc.enableVideo = async (room) => {
    if (failVideoGrant) throw new Error("Simulated grant outage");
    videoGrants.push(room);
    return true;
  };
  rtc.prepare = async (room) => {
    prepared.push(room);
    if (failPrepare) throw new Error("Simulated RTC outage");
    if (!media.has(room)) media.set(room, []);
  };
  rtc.participants = async (room) => {
    if (failParticipants) throw new Error("Simulated RTC outage");
    return media.get(room) ?? [];
  };
  rtc.close = async (room) => {
    closed.push(room);
    if (failClose) throw new Error("Simulated RTC outage");
    media.delete(room);
  };
  // Keep real token signing so the HTTP responses can be checked for room/identity/source scope.
  const signer = new LivekitProvider(settings);
  rtc.credentials = (room, identity, video) =>
    signer.credentials(room, identity, video);
}

before(async () => {
  const migrate = new URL(process.env.MIGRATE_DATABASE_URL!);
  const runtime = new URL(process.env.DATABASE_URL!);
  admin = new Pool({ connectionString: migrate.toString() });
  await admin.query(`CREATE DATABASE ${databaseName} OWNER dilki_owner`);
  created = true;
  migrate.pathname = runtime.pathname = "/" + databaseName;
  owner = new Pool({ connectionString: migrate.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  directory = await mkdtemp(resolve(tmpdir(), "dilki-calls-"));
  const rtcConfig = resolve(directory, "rtc.json");
  await writeFile(
    rtcConfig,
    JSON.stringify({
      apiUrl: "http://127.0.0.1:7880",
      publicUrl: "ws://127.0.0.1:7880",
      apiKey: "calls-test-key",
      apiSecret: secret,
    }),
    { mode: 0o600 },
  );
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migrate.toString(),
    DATABASE_URL: runtime.toString(),
    APP_ENV: "test",
    MEDIA_LOCAL_ROOT: resolve(directory, "media"),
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
    PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
    PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
    AUTH_REQUESTS_PER_USER_PER_MIN: "10000",
    LOCAL_VOICE_CALLS_ENABLED: "true",
    LOCAL_CHAT_ENABLED: "true",
    LOCAL_CHAT_ACCOUNT_IDS: randomUUID(),
    CALL_PUSH_ENABLED: "true",
    LOCAL_VOICE_ACCOUNT_IDS: randomUUID(),
    LOCAL_VOICE_RTC_CONFIG_PATH: rtcConfig,
  });
  execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
    cwd: backendRoot,
    env: process.env,
    stdio: "pipe",
  });
  await seedLegalSamples(owner, "test");
  await wireApplication();
});

beforeEach(async () => {
  // Each case owns fresh accounts. Remove leftover reservations only after the previous assertions completed.
  await owner.query(
    "UPDATE call_sessions SET state='ENDED',ended_at=COALESCE(ended_at,clock_timestamp()),end_reason=COALESCE(end_reason,'CANCELLED'),cleanup_until=NULL,cleanup_pending=false,lease_id=NULL,lease_until=NULL",
  );
  // Delivery workers in these tests are explicitly awaited; no previous case owns
  // an outstanding outbox intent when the next case begins.
  await owner.query('DELETE FROM call_push_deliveries');
  await owner.query("DELETE FROM call_participants");
  media.clear();
  videoGrants.length = 0;
  failVideoGrant = false;
  prepared.length = 0;
  closed.length = 0;
  failClose = failParticipants = failPrepare = false;
  fakeRtc();
});

after(async () => {
  if (redis) {
    const keys = await redis.redis.keys(namespace + "*");
    if (keys.length) await redis.redis.del(...keys);
  }
  await Promise.all([app?.close(), owner?.end()]);
  if (directory) await rm(directory, { recursive: true, force: true });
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
          "Calls test database connections did not drain",
        );
        await delay(10);
      }
      await admin.query(`DROP DATABASE ${databaseName}`);
    }
  } finally {
    await admin?.end();
  }
});

async function fixture(role: "USER" | "HOST" = "USER"): Promise<Fixture> {
  const id = randomUUID(),
    session = randomUUID(),
    device = randomUUID();
  const phone = "+91" + nextPhone++;
  const policy = app.get(OtpPolicy);
  await owner.query(
    `INSERT INTO users(id,phone_e164,phone_hash,status,role,gender,onboarding_step,nickname,date_of_birth,state,intended_role,languages,profile_completed_at,legal_acceptance_required)
    VALUES($1,$2,$3,'ACTIVE',$4,$5,'DONE',$6,'1998-01-01','KA',$4,ARRAY['en'],now(),false)`,
    [
      id,
      phone,
      policy.hashPhone(phone),
      role,
      role === "HOST" ? "FEMALE" : "MALE",
      `${role} fixture`,
    ],
  );
  await owner.query(
    `INSERT INTO devices(id,user_id,device_id,platform,app_version,camera_granted,microphone_granted,notifications_granted)
    VALUES($1,$2,$3,'ANDROID','1.0.0+1',true,true,true)`,
    [randomUUID(), id, device],
  );
  await owner.query(
    "INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,now()+interval '1 hour')",
    [session, id, device],
  );
  await owner.query(
    `INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash)
    SELECT $1,id,$2,$3 FROM legal_documents WHERE type IN ('terms','host_terms') AND published_at<=now()
    AND effective_date<=(now() AT TIME ZONE 'UTC')::date`,
    [id, device, policy.hashIp("127.0.0.1")],
  );
  if (role === "HOST") {
    const asset = randomUUID(),
      challenge = randomUUID();
    await owner.query(
      `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size)
      VALUES($1,$2,'HOST_VERIFICATION_VIDEO','APPROVED','video/mp4',1,$3,$4,$5,$3,1)`,
      [
        asset,
        id,
        "a".repeat(64),
        `quarantine/${asset}`,
        `verification/${asset}.mp4`,
      ],
    );
    await owner.query(
      "INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at) VALUES($1,$2,'en',ARRAY['one','two','three'],now())",
      [challenge, id],
    );
    await owner.query(
      "INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,status,decided_at,reviewer_id) VALUES($1,$2,$3,$4,'APPROVED',now(),'calls-test-reviewer')",
      [randomUUID(), id, asset, challenge],
    );
    await owner.query(
      `INSERT INTO host_profiles(user_id,languages,languages_confirmed_at,activated_at,online_until,online_device_id)
      VALUES($1,ARRAY['en'],now(),now(),clock_timestamp()+interval '5 minutes',$2)`,
      [id, device],
    );
  }
  allowed.add(id);
  settings.accounts.add(id);
  const principal = await app.get(SessionRepository).active(session, id);
  const token = await app
    .get(TokenSigner)
    .access(principal.user, principal.session);
  return {
    id,
    session,
    device,
    headers: {
      "x-device-id": device,
      "x-app-version": "1.0.0+1",
      authorization: `Bearer ${token}`,
    },
  };
}

const post = (
  actor: Fixture,
  path: string,
  payload: object = {},
  extra: Record<string, string> = {},
) =>
  app.inject({
    method: "POST",
    url: "/v1" + path,
    headers: { ...actor.headers, ...extra },
    payload,
  });
const get = (actor: Fixture, path: string) =>
  app.inject({ url: "/v1" + path, headers: actor.headers });
const create = (caller: Fixture, host: Fixture, key = randomUUID()) =>
  post(
    caller,
    "/calls",
    { host_id: host.id, mode: "voice" },
    { "idempotency-key": key },
  );
async function newCall() {
  const caller = await fixture(),
    host = await fixture("HOST");
  const response = await create(caller, host);
  assert.equal(response.statusCode, 200, response.body);
  return {
    caller,
    host,
    call: response.json().call as { id: string; version: number },
  };
}

function pushWorker(send: FcmCallSender['send']) {
  return new SendCallPushJob(app.get(Database), new Environment({ ...process.env,
    CALL_PUSH_ENABLED: 'true', FIREBASE_PROJECT_ID: 'dilki-development',
  }), settings, { send } as FcmCallSender);
}

test('Safety rejects both block directions for voice/video calls and hides online and busy presence', async () => {
  for (const direction of ['caller', 'host']) {
    const caller = await fixture(), host = await fixture('HOST');
    assert.equal((await get(caller, `/hosts/presence?ids=${host.id}`)).json().presence[host.id], 'ONLINE');
    const blocker = direction === 'caller' ? caller : host;
    const target = direction === 'caller' ? host : caller;
    assert.equal((await post(blocker, '/blocks', { user_id: target.id })).statusCode, 200);
    for (const mode of ['voice', 'video']) {
      const denied = await post(caller, '/calls', { host_id: host.id, mode }, { 'idempotency-key': randomUUID() });
      assert.equal(denied.statusCode, 403, denied.body);
      assert.equal(denied.json().error.code, 'INTERACTION_BLOCKED');
    }
    const other = await fixture();
    const allowed = await create(other, host);
    assert.equal(allowed.statusCode, 200, allowed.body);
    assert.equal((await get(other, `/hosts/presence?ids=${host.id}`)).json().presence[host.id], 'BUSY');
    assert.equal((await get(caller, `/hosts/presence?ids=${host.id}`)).json().presence[host.id], 'OFFLINE');
  }
});

test('Safety block ends active media and reservations; unblock permits only a new call', async () => {
  const { caller, host, call } = await newCall();
  await owner.query("UPDATE users SET avatar_preset_id='v1-female-01' WHERE id=$1", [host.id]);
  assert.equal((await get(caller, `/calls/${call.id}/peer-photo`)).statusCode, 200);
  await accept(caller, host, call.id);
  const blocked = await post(host, '/blocks', { user_id: caller.id });
  assert.equal(blocked.statusCode, 200, blocked.body);
  for (const actor of [caller, host]) {
    const ended = (await get(actor, `/calls/${call.id}`)).json().call;
    assert.equal(ended.status, 'ENDED');
    assert.equal(ended.end_reason, 'BLOCKED');
    assert.equal(ended.rtc, null);
  }
  assert.equal(media.has('call_' + call.id), false);
  assert.equal((await reservations(call.id)).length, 0);
  assert.equal((await get(caller, `/calls/${call.id}/peer-photo`)).statusCode, 404);
  const version = (await get(caller, `/calls/${call.id}`)).json().call.version;
  await post(host, '/blocks', { user_id: caller.id });
  assert.equal((await get(caller, `/calls/${call.id}`)).json().call.version, version);
  const removed = await app.inject({ method: 'DELETE', url: `/v1/blocks/${caller.id}`, headers: host.headers });
  assert.equal(removed.statusCode, 204);
  assert.equal((await get(caller, `/calls/${call.id}`)).json().call.status, 'ENDED');
  const next = await create(caller, host);
  assert.equal(next.statusCode, 200, next.body);
  assert.notEqual(next.json().call.id, call.id);
});

test('Safety persists revocation through lost delivery, quick unblock, API restart and provider failure', async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  const events = app.get(BlockEvents), emit = events.emit;
  events.emit = async () => {};
  try {
    assert.equal((await post(caller, '/blocks', { user_id: host.id })).statusCode, 200);
    assert.equal((await app.inject({ method: 'DELETE', url: `/v1/blocks/${host.id}`, headers: caller.headers })).statusCode, 204);
  } finally { events.emit = emit; }
  await app.close();
  await wireApplication();
  failClose = true;
  await calls.sweep();
  let row = (await owner.query('SELECT * FROM call_sessions WHERE id=$1', [call.id])).rows[0];
  assert.equal(row.end_reason, 'BLOCKED');
  assert.equal(row.cleanup_pending, true);
  assert.equal((await reservations(call.id)).length, 0);
  failClose = false;
  // Millisecond timestamp rounding must not put this immediate retry in the future.
  await owner.query("UPDATE call_sessions SET reconcile_at=clock_timestamp()-interval '1 second' WHERE id=$1", [call.id]);
  await calls.sweep();
  row = (await owner.query('SELECT * FROM call_sessions WHERE id=$1', [call.id])).rows[0];
  assert.equal(row.cleanup_pending, false);
  assert.equal(media.has(row.room_name), false);
  assert.equal((await get(caller, `/calls/${call.id}`)).json().call.rtc, null);
});

test('Safety wins while acceptance credentials are being signed and never returns them', async () => {
  const { caller, host, call } = await newCall();
  let release!: () => void, entered!: () => void;
  const held = new Promise<void>((resolve) => { release = resolve; });
  const signing = new Promise<void>((resolve) => { entered = resolve; });
  const credentials = rtc.credentials.bind(rtc);
  rtc.credentials = async (...args) => { entered(); await held; return credentials(...args); };
  const accepting = post(host, `/calls/${call.id}/accept`);
  try {
    await signing;
    assert.equal((await post(caller, '/blocks', { user_id: host.id })).statusCode, 200);
  } finally { release(); }
  const result = await accepting;
  assert.equal(result.statusCode, 200, result.body);
  assert.equal(result.json().call.end_reason, 'BLOCKED');
  assert.equal(result.json().call.rtc, null);
  assert.equal(media.has('call_' + call.id), false);
});

test('Safety serializes real call creation against a concurrent block', async () => {
  const caller = await fixture(), host = await fixture('HOST');
  const [created, blocked] = await Promise.all([
    create(caller, host), post(host, '/blocks', { user_id: caller.id }),
  ]);
  assert.equal(blocked.statusCode, 200, blocked.body);
  if (created.statusCode === 200) {
    const call = (await get(caller, `/calls/${created.json().call.id}`)).json().call;
    assert.equal(call.status, 'ENDED');
    assert.equal(call.end_reason, 'BLOCKED');
    assert.equal(call.rtc, null);
  } else {
    assert.equal(created.statusCode, 403, created.body);
    assert.equal(created.json().error.code, 'INTERACTION_BLOCKED');
  }
  assert.equal((await owner.query('SELECT * FROM call_participants WHERE user_id IN ($1,$2)', [caller.id, host.id])).rows.length, 0);
});

test('Safety denies video requests and acceptance after a block even when immediate delivery is lost', async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  await owner.query('UPDATE host_profiles SET video_enabled=true WHERE user_id=$1', [host.id]);
  const pending = await post(caller, `/calls/${call.id}/upgrade-video`, {}, { 'idempotency-key': randomUUID() });
  assert.equal(pending.statusCode, 200, pending.body);
  const events = app.get(BlockEvents), emit = events.emit;
  events.emit = async () => {};
  try {
    assert.equal((await post(host, '/blocks', { user_id: caller.id })).statusCode, 200);
  } finally { events.emit = emit; }
  const denied = await post(caller, `/calls/${call.id}/upgrade-video`, {}, { 'idempotency-key': randomUUID() });
  assert.equal(denied.statusCode, 403, denied.body);
  const answer = await post(host, `/calls/${call.id}/upgrade-video/accept`, { upgrade_id: pending.json().upgrade.id });
  assert.equal(answer.statusCode, 200, answer.body);
  assert.equal(answer.json().call.end_reason, 'BLOCKED');
  assert.equal(answer.json().call.rtc, null);
  assert.equal(videoGrants.length, 0);
});

test('Safety authorizes CALL reports for the other participant and atomically blocks and ends the call', async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  for (const [actor, peer] of [[caller, host], [host, caller]]) {
    const target = await get(actor, `/reports/target?context=CALL&id=${call.id}`);
    assert.equal(target.statusCode, 200, target.body);
    assert.equal(target.json().target.id, peer.id);
  }
  const outsider = await fixture();
  assert.equal((await get(outsider, `/reports/target?context=CALL&id=${call.id}`)).statusCode, 404);
  const body = { target_id: caller.id, reason: 'HARASSMENT', comment: 'Abuse during the call', context: { kind: 'CALL', id: call.id } };
  assert.equal((await post(outsider, '/reports', body, { 'idempotency-key': randomUUID() })).statusCode, 404);
  assert.equal((await post(host, '/reports', { ...body, target_id: outsider.id }, { 'idempotency-key': randomUUID() })).statusCode, 422);
  const key = randomUUID();
  const filed = await post(host, '/reports', body, { 'idempotency-key': key });
  assert.equal(filed.statusCode, 200, filed.body);
  const retry = await post(host, '/reports', body, { 'idempotency-key': key });
  assert.equal(retry.json().case_id, filed.json().case_id);
  const reports = (await owner.query('SELECT * FROM user_reports WHERE reporter_id=$1', [host.id])).rows;
  assert.equal(reports.length, 1);
  assert.equal(reports[0].context_kind, 'CALL');
  assert.equal(reports[0].context_id, call.id);
  assert.equal(reports[0].target_id, caller.id);
  assert.equal((await get(caller, `/calls/${call.id}`)).json().call.end_reason, 'BLOCKED');
});

test('a slow push worker leases only its four provider slots so another replica can deliver fresh work', async () => {
  const calls = [];
  for (let index = 0; index < 5; index++) {
    const call = await newCall();
    await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2', [`pool-token-${index}`, call.host.id]);
    calls.push(call);
  }
  let release!: () => void, started!: () => void;
  const gate = new Promise<void>((resolve) => { release = resolve; });
  const fourStarted = new Promise<void>((resolve) => { started = resolve; });
  let count = 0;
  const first = pushWorker(async () => { if (++count === 4) started(); await gate; return true; }).run();
  try {
    await fourStarted;
    const delivered: string[] = [];
    await pushWorker(async (_token, data) => { delivered.push(data.call_id); return true; }).run();
    assert.deepEqual(delivered, [calls[4]!.call.id]);
    assert.equal(count, 4);
  } finally { release(); await first; }
});

test('FCM rejects empty or malformed Android package restrictions before sending', () => {
  for (const name of ['', ' ', 'invalid/package']) {
    assert.throws(() => new FcmCallSender(new Environment({ ...process.env, FCM_LOCAL_GCLOUD: 'false', FCM_ANDROID_PACKAGE: name })), /Invalid FCM_ANDROID_PACKAGE/);
  }
});

test('call push intent commits once with the reservation and concurrent workers claim it once', async () => {
  const caller = await fixture(), host = await fixture('HOST');
  // A saved offline choice and quiet hours must never mute an available host's call alert.
  const minute = (Math.floor(Date.now() / 60_000) + 330) % 1440;
  const hhmm = (value: number) => `${Math.floor(value / 60).toString().padStart(2, '0')}:${(value % 60).toString().padStart(2, '0')}`;
  await owner.query(`INSERT INTO notification_preferences(user_id,categories,quiet_from,quiet_to,quiet_timezone)
    VALUES($1,'{"incoming_calls":false}',$2,$3,'Asia/Kolkata')`,
    [host.id, hhmm((minute + 1439) % 1440), hhmm((minute + 1) % 1440)]);
  const preferences = await get(host, '/notification-preferences');
  assert.equal(preferences.statusCode, 200, preferences.body);
  assert.deepEqual(preferences.json().groups[0].categories.find((item: { key: string }) => item.key === 'incoming_calls'),
    { key: 'incoming_calls', enabled: true, lock: 'ONLINE' });
  await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2', ['test-fcm-token', host.id]);
  const key = randomUUID();
  const first = await create(caller, host, key);
  const id = first.json().call.id as string;
  await create(caller, host, key);
  const intents = await owner.query('SELECT * FROM call_push_deliveries WHERE call_id=$1', [id]);
  assert.equal(intents.rowCount, 1);
  // Recover an interrupted process's expired lease; a live lease would remain exclusive.
  await owner.query("UPDATE call_push_deliveries SET lease_id=$2,lease_until=now()-interval '1 second' WHERE call_id=$1", [id, randomUUID()]);
  const sends: Record<string, string>[] = [];
  const send: FcmCallSender['send'] = async (_token, data) => { sends.push(data); await delay(100); return true; };
  await Promise.all([pushWorker(send).run(), pushWorker(send).run()]);
  assert.equal(sends.filter((data) => data.call_id === id).length, 1);
  assert.equal(sends[0].recipient_session_id, host.session);
  assert.equal(sends[0].event, 'incoming');
  assert.equal(sends[0].schema, '1');
  assert.ok(!JSON.stringify(sends[0]).includes('rtc'));
  const blocked = await create(await fixture(), host);
  assert.equal(blocked.statusCode, 409);
  assert.equal((await owner.query('SELECT count(*)::int n FROM call_push_deliveries WHERE call_id=$1', [id])).rows[0].n, 1);
});

test('call push skips expired/ended invites and sends cancellation without reviving an invitation', async () => {
  const { caller, host, call: { id } } = await newCall();
  await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2', ['cancel-fcm-token', host.id]);
  await post(caller, `/calls/${id}/end`, { reason: 'CANCELLED' });
  const sends: Record<string, string>[] = [];
  await pushWorker(async (_token, data) => { sends.push(data); return true; }).run();
  assert.deepEqual(sends.filter((data) => data.call_id === id).map((data) => data.event), ['cancel']);
  const next = await newCall();
  await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2', ['expired-fcm-token', next.host.id]);
  await owner.query("UPDATE call_push_deliveries SET expires_at=now()-interval '1 second' WHERE call_id=$1", [next.call.id]);
  await pushWorker(async (_token, data) => { sends.push(data); return true; }).run();
  assert.equal(sends.filter((data) => data.call_id === next.call.id).length, 0);
});

test('call push retries transient failures and an old invalid-token response preserves a rotated token', async () => {
  const { host, call: { id } } = await newCall();
  await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2', ['old-fcm-token', host.id]);
  await pushWorker(async () => { throw new PushSendError('RETRY'); }).run();
  let row = (await owner.query('SELECT * FROM call_push_deliveries WHERE call_id=$1', [id])).rows[0];
  assert.equal(row.result, 'RETRY');
  assert.equal(row.completed_at, null);
  await owner.query('UPDATE call_push_deliveries SET next_attempt_at=now() WHERE call_id=$1', [id]);
  await pushWorker(async (token, data) => {
    if (data.call_id === id) {
      assert.equal(token, 'old-fcm-token');
      await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2', ['rotated-fcm-token', host.id]);
    }
    throw new PushSendError('INVALID_TOKEN');
  }).run();
  assert.equal((await owner.query('SELECT push_token FROM devices WHERE user_id=$1', [host.id])).rows[0].push_token, 'rotated-fcm-token');
  row = (await owner.query('SELECT * FROM call_push_deliveries WHERE call_id=$1', [id])).rows[0];
  assert.equal(row.result, 'INVALID_TOKEN');
  assert.ok(row.completed_at);
});

test('device push registration reports session scope, preserves omitted tokens, and supports explicit revocation', async () => {
  const host = await fixture('HOST');
  const body = { device_id: host.device, platform: 'ANDROID', app_version: '1.0.0+1' };
  const registered = await post(host, '/devices', { ...body, push_token: 'registered-fcm-token' });
  assert.equal(registered.statusCode, 200, registered.body);
  assert.equal(registered.json().session_id, host.session);
  assert.equal((await post(host, '/devices', body)).statusCode, 200);
  assert.equal((await owner.query('SELECT push_token FROM devices WHERE user_id=$1', [host.id])).rows[0].push_token, 'registered-fcm-token');
  assert.equal((await post(host, '/devices', { ...body, push_token: null })).statusCode, 200);
  assert.equal((await owner.query('SELECT push_token FROM devices WHERE user_id=$1', [host.id])).rows[0].push_token, null);
  assert.equal((await post(host, '/devices', { ...body, push_token: '' })).statusCode, 422);
  assert.equal((await post(host, '/devices', { ...body, device_id: randomUUID(), push_token: 'other' })).statusCode, 422);
});

test('FCM HTTP v1 uses data-only scoped payloads, short TTL, and classifies token failures conservatively', async () => {
  const sender = new FcmCallSender(new Environment({ ...process.env, FCM_LOCAL_GCLOUD: 'false', FIREBASE_PROJECT_ID: 'dilki-development' }));
  // Only authentication and provider HTTP are faked here; exercise the actual REST serializer.
  sender['accessToken'] = async () => 'unit-test-access';
  const original = globalThis.fetch;
  let response = new Response('{}', { status: 200 });
  let payload: Record<string, any> = {};
  globalThis.fetch = async (url, init) => {
    assert.equal(String(url), 'https://fcm.googleapis.com/v1/projects/dilki-development/messages:send');
    payload = JSON.parse(init!.body as string);
    return response;
  };
  try {
    const data = { event: 'incoming', call_id: randomUUID() };
    assert.equal(await sender.send('test-token', data, new Date(Date.now() + 30_000)), true);
    assert.equal(payload.message.android.restricted_package_name, 'in.dilki.mobile.dev');
    assert.equal(payload.message.android.priority, 'high');
    assert.ok(Number(payload.message.data.sent_at_ms) > 0);
    assert.ok(Number.parseInt(payload.message.android.ttl) <= 30);
    assert.equal(payload.message.notification, undefined);
    response = new Response(JSON.stringify({ error: { details: [{ errorCode: 'UNREGISTERED' }] } }), { status: 404 });
    await assert.rejects(sender.send('test-token', data, new Date(Date.now() + 30_000)), (error: unknown) => error instanceof PushSendError && error.result === 'INVALID_TOKEN');
    response = new Response(JSON.stringify({ error: { details: [{ errorCode: 'INVALID_ARGUMENT' }] } }), { status: 400 });
    await assert.rejects(sender.send('test-token', data, new Date(Date.now() + 30_000)), (error: unknown) => error instanceof PushSendError && error.result === 'PERMANENT');
    assert.equal(await sender.send('test-token', data, new Date(Date.now() - 1000)), false);
  } finally { globalThis.fetch = original; }
});
function expectError(
  response: {
    statusCode: number;
    json(): { error: { code: string } };
    body: string;
  },
  status: number,
  code: string,
) {
  assert.equal(response.statusCode, status, response.body);
  assert.equal(response.json().error.code, code, response.body);
}
async function reservations(id: string) {
  return (
    await owner.query(
      "SELECT user_id FROM call_participants WHERE call_id=$1 ORDER BY user_id",
      [id],
    )
  ).rows;
}
async function accept(caller: Fixture, host: Fixture, id: string) {
  const response = await post(host, `/calls/${id}/accept`);
  assert.equal(response.statusCode, 200, response.body);
  assert.equal(response.json().call.status, "CONNECTING");
  media.set("call_" + id, [
    { identity: caller.id, audio: true },
    { identity: host.id, audio: true },
  ]);
  const active = await get(caller, `/calls/${id}`);
  assert.equal(active.json().call.status, "ACTIVE", active.body);
  return active.json().call;
}

test("call photos load the actual peer preset and require the owning participant session and device", async () => {
  const { caller, host, call } = await newCall();
  const bytes = await app
    .get(StorageProvider)
    .read("presets/v1-female-01.webp", true);
  await owner.query(
    "UPDATE users SET avatar_preset_id='v1-female-01' WHERE id=$1",
    [host.id],
  );
  const snapshot = (await get(caller, `/calls/${call.id}`)).json().call;
  assert.equal(
    snapshot.peer.photo_url,
    `/calls/${call.id}/peer-photo?v=v1-female-01`,
  );
  const photo = await get(caller, snapshot.peer.photo_url);
  assert.equal(photo.statusCode, 200, photo.body);
  assert.equal(photo.headers["content-type"], "image/webp");
  assert.equal(photo.headers["cache-control"], "private, no-store");
  assert.deepEqual(photo.rawPayload, bytes);
  // The endpoint derives the peer from the call; an arbitrary owner cannot be requested.
  expectError(
    await get(host, `/calls/${call.id}/peer-photo`),
    404,
    "CALL_PHOTO_NOT_FOUND",
  );
  const stranger = await fixture();
  expectError(
    await get(stranger, `/calls/${call.id}/peer-photo`),
    404,
    "CALL_NOT_FOUND",
  );
  const otherDevice = randomUUID(),
    otherSession = randomUUID();
  await owner.query(
    "INSERT INTO devices(id,user_id,device_id,platform,app_version) VALUES($1,$2,$3,'ANDROID','1.0.0+1')",
    [randomUUID(), caller.id, otherDevice],
  );
  await owner.query(
    "INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,now()+interval '1 hour')",
    [otherSession, caller.id, otherDevice],
  );
  const principal = await app
    .get(SessionRepository)
    .active(otherSession, caller.id);
  const token = await app
    .get(TokenSigner)
    .access(principal.user, principal.session);
  const other = {
    ...caller,
    device: otherDevice,
    session: otherSession,
    headers: {
      ...caller.headers,
      "x-device-id": otherDevice,
      authorization: `Bearer ${token}`,
    },
  };
  expectError(
    await get(other, `/calls/${call.id}/peer-photo`),
    403,
    "CALL_DEVICE_MISMATCH",
  );
  assert.equal(
    (
      await app.inject({
        url: `/v1/calls/${call.id}/peer-photo`,
        headers: { "x-device-id": caller.device, "x-app-version": "1.0.0+1" },
      })
    ).statusCode,
    401,
  );
});

test("call photos read approved owned avatars and never verification videos or rejected/cross-owner media", async () => {
  const { caller, host, call } = await newCall();
  const asset = randomUUID();
  const bytes = await sharp({
    create: { width: 4, height: 4, channels: 3, background: "#fb7385" },
  })
    .webp()
    .toBuffer();
  await app.get(StorageProvider).publish(`avatars/${asset}.webp`, bytes);
  await owner.query(
    `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size,url)
    VALUES($1,$2,'AVATAR','APPROVED','image/webp',$3,$4,$5,$6,$4,$3,'http://127.0.0.1/fixture.webp')`,
    [
      asset,
      caller.id,
      bytes.length,
      "a".repeat(64),
      `quarantine/${asset}.bin`,
      `avatars/${asset}.webp`,
    ],
  );
  await owner.query("UPDATE users SET avatar_asset_id=$2 WHERE id=$1", [
    caller.id,
    asset,
  ]);
  const path = `/calls/${call.id}/peer-photo`;
  const photo = await get(host, path);
  assert.equal(photo.statusCode, 200, photo.body);
  assert.deepEqual(photo.rawPayload, bytes);
  await owner.query("UPDATE media_assets SET status='REJECTED' WHERE id=$1", [
    asset,
  ]);
  expectError(await get(host, path), 404, "CALL_PHOTO_NOT_FOUND");
  await owner.query(
    "UPDATE media_assets SET status='APPROVED',purpose='HOST_VERIFICATION_VIDEO',content_type='video/mp4',url=NULL WHERE id=$1",
    [asset],
  );
  expectError(await get(host, path), 404, "CALL_PHOTO_NOT_FOUND");
  await owner.query(
    "UPDATE media_assets SET purpose='AVATAR',content_type='image/webp',url='http://127.0.0.1/fixture.webp',user_id=$2 WHERE id=$1",
    [asset, host.id],
  );
  expectError(await get(host, path), 404, "CALL_PHOTO_NOT_FOUND");
});

test("real HTTP voice call rings, accepts with scoped RTC, starts only with both audio tracks, and ends consistently", async () => {
  const { caller, host, call } = await newCall();
  const initial = await get(caller, `/calls/${call.id}`);
  assert.equal(initial.json().call.status, "RINGING");
  assert.equal(initial.json().call.rtc, null);
  assert.equal(initial.json().call.billing_mode, "NON_BILLABLE");
  assert.equal(initial.json().call.rate_per_minute, null);
  assert.equal((await get(host, "/calls/active")).json().call.id, call.id);
  assert.equal((await get(host, `/calls/${call.id}`)).json().call.role, "HOST");
  assert.equal((await get(host, "/host/availability")).json().on_call, true);
  assert.equal((await reservations(call.id)).length, 2);

  const accepted = await post(host, `/calls/${call.id}/accept`);
  assert.equal(accepted.statusCode, 200, accepted.body);
  assert.equal(accepted.json().call.status, "CONNECTING");
  assert.equal(accepted.json().call.started_at, null);
  assert.deepEqual(prepared, ["call_" + call.id]);
  const callerSnapshot = (await get(caller, `/calls/${call.id}`)).json().call;
  for (const [identity, snapshot] of [
    [caller.id, callerSnapshot],
    [host.id, accepted.json().call],
  ] as const) {
    const { payload } = await jwtVerify(
      snapshot.rtc.token,
      new TextEncoder().encode(secret),
    );
    assert.equal(payload.sub, identity);
    assert.equal(payload.iss, "calls-test-key");
    const grant = payload.video as Record<string, unknown>;
    assert.equal(grant.room, "call_" + call.id);
    assert.equal(grant.canSubscribe, true);
    assert.deepEqual(grant.canPublishSources, ["microphone"]);
    assert.equal(grant.canPublishData, false);
    assert.equal(grant.roomAdmin, undefined);
    assert(Number(payload.exp) - Number(payload.nbf) <= 30);
    assert.equal(snapshot.rtc.identity, identity);
  }
  media.set("call_" + call.id, [
    { identity: caller.id, audio: true },
    { identity: host.id, audio: false },
  ]);
  assert.equal(
    (await get(caller, `/calls/${call.id}`)).json().call.status,
    "CONNECTING",
  );
  media.get("call_" + call.id)![1].audio = true;
  const active = (await get(host, `/calls/${call.id}`)).json().call;
  assert.equal(active.status, "ACTIVE");
  assert(active.started_at);
  await owner.query(
    "UPDATE call_sessions SET connected_at=clock_timestamp()-interval '3 seconds' WHERE id=$1",
    [call.id],
  );
  const lease = (
    await owner.query(
      "SELECT online_until,presence_version FROM host_profiles WHERE user_id=$1",
      [host.id],
    )
  ).rows[0];
  const ended = (
    await post(host, `/calls/${call.id}/end`, { reason: "HUNG_UP" })
  ).json().call;
  assert.equal(ended.status, "ENDED");
  assert.equal(ended.end_reason, "HUNG_UP");
  assert(ended.duration_seconds >= 3);
  assert.equal(ended.rtc, null);
  assert.equal(
    (await get(caller, `/calls/${call.id}`)).json().call.version,
    ended.version,
  );
  assert.equal((await get(caller, "/calls/active")).json().call, null);
  assert.equal((await get(host, "/host/availability")).json().on_call, false);
  assert.deepEqual(await reservations(call.id), []);
  assert(closed.includes("call_" + call.id));
  assert.deepEqual(
    (
      await owner.query(
        "SELECT online_until,presence_version FROM host_profiles WHERE user_id=$1",
        [host.id],
      )
    ).rows[0],
    lease,
  );
  assert.equal((await create(caller, host)).statusCode, 200);
});

test("HTTP authorization confines calls to the invited accounts and the original sessions/devices", async () => {
  const { caller, host, call } = await newCall();
  const stranger = await fixture();
  expectError(await get(stranger, `/calls/${call.id}`), 404, "CALL_NOT_FOUND");
  expectError(
    await post(stranger, `/calls/${call.id}/end`),
    404,
    "CALL_NOT_FOUND",
  );
  expectError(
    await post(caller, `/calls/${call.id}/accept`),
    403,
    "CALL_FORBIDDEN",
  );
  expectError(
    await post(caller, `/calls/${call.id}/decline`),
    403,
    "CALL_FORBIDDEN",
  );
  const otherDevice = randomUUID(),
    otherSession = randomUUID();
  await owner.query(
    "INSERT INTO devices(id,user_id,device_id,platform,app_version) VALUES($1,$2,$3,'ANDROID','1.0.0+1')",
    [randomUUID(), host.id, otherDevice],
  );
  await owner.query(
    "INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,now()+interval '1 hour')",
    [otherSession, host.id, otherDevice],
  );
  const principal = await app
    .get(SessionRepository)
    .active(otherSession, host.id);
  const other: Fixture = {
    id: host.id,
    session: otherSession,
    device: otherDevice,
    headers: {
      ...host.headers,
      "x-device-id": otherDevice,
      authorization:
        "Bearer " +
        (await app.get(TokenSigner).access(principal.user, principal.session)),
    },
  };
  assert.equal((await get(other, "/calls/active")).json().call, null);
  expectError(
    await get(other, `/calls/${call.id}`),
    403,
    "CALL_DEVICE_MISMATCH",
  );
  expectError(
    await post(other, `/calls/${call.id}/accept`),
    403,
    "CALL_DEVICE_MISMATCH",
  );
  const mismatch = {
    ...caller,
    headers: { ...caller.headers, "x-device-id": randomUUID() },
  };
  expectError(
    await get(mismatch, `/calls/${call.id}`),
    401,
    "AUTH_DEVICE_MISMATCH",
  );
  assert.equal(
    (
      await app.inject({
        url: "/v1/calls/active",
        headers: { "x-device-id": randomUUID(), "x-app-version": "1.0.0" },
      })
    ).statusCode,
    401,
  );
});

test("explicit account gate and request validation reject unintended callers and invalid modes", async () => {
  const caller = await fixture(),
    host = await fixture("HOST");
  settings.accounts.delete(caller.id);
  assert.deepEqual((await get(caller, "/calls/active")).json(), {
    enabled: false,
    call: null,
  });
  expectError(await create(caller, host), 403, "CALL_FEATURE_UNAVAILABLE");
  settings.accounts.add(caller.id);
  settings.accounts.delete(host.id);
  expectError(await create(caller, host), 409, "CALL_HOST_UNAVAILABLE");
  settings.accounts.add(host.id);
  expectError(
    await post(caller, "/calls", { host_id: host.id, mode: "voice" }),
    422,
    "VALIDATION_FAILED",
  );
  expectError(
    await post(
      caller,
      "/calls",
      { host_id: host.id, mode: "screen" },
      { "idempotency-key": randomUUID() },
    ),
    422,
    "VALIDATION_FAILED",
  );
  expectError(await create(caller, caller), 409, "CALL_HOST_UNAVAILABLE");
  const env = app.get(Environment);
  const environment = (
    appEnv: string,
    values: NodeJS.ProcessEnv,
  ): Environment =>
    Object.assign(Object.create(env) as Environment, { appEnv, values });
  assert.throws(
    () =>
      new CallConfig(
        environment("production", { LOCAL_VOICE_CALLS_ENABLED: "true" }),
      ),
    /local\/test/,
  );
  assert.throws(
    () =>
      new CallConfig(
        environment("test", { LOCAL_VOICE_CALLS_ENABLED: "true" }),
      ),
    /allowlist/,
  );
  assert.equal(
    new CallConfig(environment("test", {})).allows(caller.id),
    false,
  );
});

test("repeated and concurrent creation retries preserve one call; changed payload conflicts even after termination", async () => {
  const caller = await fixture(),
    host = await fixture("HOST"),
    otherHost = await fixture("HOST"),
    key = randomUUID();
  const responses = await Promise.all([
    create(caller, host, key),
    create(caller, host, key),
  ]);
  for (const response of responses)
    assert.equal(response.statusCode, 200, response.body);
  const id = responses[0].json().call.id;
  assert.equal(responses[1].json().call.id, id);
  assert.equal((await reservations(id)).length, 2);
  expectError(
    await create(caller, otherHost, key),
    409,
    "IDEMPOTENCY_CONFLICT",
  );
  const ended = await post(caller, `/calls/${id}/end`, { reason: "CANCELLED" });
  assert.equal(ended.json().call.status, "ENDED");
  const retry = await create(caller, host, key);
  assert.equal(retry.json().call.id, id);
  assert.equal(retry.json().call.status, "ENDED");
  assert.equal(retry.json().call.rtc, null);
  assert.deepEqual(await reservations(id), []);
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int AS count FROM call_sessions WHERE caller_id=$1 AND idempotency_key=$2",
        [caller.id, key],
      )
    ).rows[0].count,
    1,
  );
});

test("concurrent callers reserve one host once and busy participants cannot start another call across roles", async () => {
  const first = await fixture(),
    second = await fixture(),
    host = await fixture("HOST"),
    otherHost = await fixture("HOST");
  const outcomes = await Promise.all([
    create(first, host),
    create(second, host),
  ]);
  assert.deepEqual(outcomes.map((r) => r.statusCode).sort(), [200, 409]);
  const winner = outcomes[0].statusCode === 200 ? first : second;
  const success = outcomes.find((r) => r.statusCode === 200)!;
  expectError(
    outcomes.find((r) => r.statusCode === 409)!,
    409,
    "CALL_HOST_BUSY",
  );
  expectError(await create(winner, otherHost), 409, "CALL_ALREADY_IN_CALL");
  // A role change cannot bypass the shared participant reservation by switching columns.
  await owner.query("UPDATE users SET role='USER' WHERE id=$1", [host.id]);
  expectError(await create(host, otherHost), 409, "CALL_ALREADY_IN_CALL");
  assert.equal((await reservations(success.json().call.id)).length, 2);
});

test("offline, Voice-disabled, unapproved and restricted hosts cannot receive calls; accept rechecks eligibility", async () => {
  const changes = [
    "UPDATE host_profiles SET voice_enabled=false WHERE user_id=$1",
    "UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 second' WHERE user_id=$1",
    "UPDATE host_profiles SET online_device_id=NULL WHERE user_id=$1",
    "UPDATE host_verifications SET status='REJECTED',reason_code='POOR_LIGHTING' WHERE user_id=$1",
    "UPDATE users SET status='SUSPENDED' WHERE id=$1",
  ];
  for (const change of changes) {
    const caller = await fixture(),
      host = await fixture("HOST");
    await owner.query(change, [host.id]);
    expectError(await create(caller, host), 409, "CALL_HOST_UNAVAILABLE");
  }
  const { caller, host, call } = await newCall();
  await owner.query(
    "UPDATE host_profiles SET voice_enabled=false WHERE user_id=$1",
    [host.id],
  );
  const refused = await post(host, `/calls/${call.id}/accept`);
  assert.equal(refused.json().call.status, "ENDED");
  assert.equal(refused.json().call.end_reason, "UNAVAILABLE");
  assert.equal(refused.json().call.rtc, null);
  assert.deepEqual(prepared, []);
  assert.deepEqual(await reservations(call.id), []);
  assert.equal(
    (await get(caller, `/calls/${call.id}`)).json().call.status,
    "ENDED",
  );
});

test("decline and cancel are idempotent terminal actions; late accepts cannot revive either", async () => {
  for (const action of ["decline", "end"] as const) {
    const { caller, host, call } = await newCall();
    const actor = action === "decline" ? host : caller;
    const reason = action === "decline" ? "DECLINED" : "CANCELLED";
    const ended = (
      await post(actor, `/calls/${call.id}/${action}`, { reason })
    ).json().call;
    assert.equal(ended.status, "ENDED");
    assert.equal(ended.end_reason, reason);
    const again = (
      await post(actor, `/calls/${call.id}/${action}`, { reason })
    ).json().call;
    assert.equal(again.version, ended.version);
    const late = (await post(host, `/calls/${call.id}/accept`)).json().call;
    assert.equal(late.status, "ENDED");
    assert.equal(late.end_reason, reason);
    assert.equal(late.rtc, null);
    assert.deepEqual(await reservations(call.id), []);
  }
});

test("server ring and connect deadlines win over late client actions and RTC readiness", async () => {
  const ringing = await newCall();
  expectError(
    await post(ringing.host, `/calls/${ringing.call.id}/decline`, {
      reason: "NO_ANSWER",
    }),
    409,
    "CALL_INVALID_TRANSITION",
  );
  expectError(
    await post(ringing.caller, `/calls/${ringing.call.id}/end`, {
      reason: "NO_ANSWER",
    }),
    409,
    "CALL_INVALID_TRANSITION",
  );
  await owner.query(
    "UPDATE call_sessions SET ring_expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [ringing.call.id],
  );
  const late = (
    await post(ringing.host, `/calls/${ringing.call.id}/accept`)
  ).json().call;
  assert.equal(late.status, "ENDED");
  assert.equal(late.end_reason, "NO_ANSWER");
  assert.deepEqual(prepared, []);
  const connecting = await newCall();
  await post(connecting.host, `/calls/${connecting.call.id}/accept`);
  media.set("call_" + connecting.call.id, [
    { identity: connecting.caller.id, audio: true },
    { identity: connecting.host.id, audio: true },
  ]);
  await owner.query(
    "UPDATE call_sessions SET connect_expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [connecting.call.id],
  );
  const timedOut = (
    await get(connecting.caller, `/calls/${connecting.call.id}`)
  ).json().call;
  assert.equal(timedOut.status, "ENDED");
  assert.equal(timedOut.end_reason, "DROPPED");
  assert.equal(timedOut.started_at, null);
  assert.deepEqual(await reservations(connecting.call.id), []);
});

test("end during slow room preparation wins, and delayed provider readiness never resurrects the call", async () => {
  const { caller, host, call } = await newCall();
  let release!: () => void, entered!: () => void;
  const started = new Promise<void>((resolve) => {
    entered = resolve;
  });
  const pending = new Promise<void>((resolve) => {
    release = resolve;
  });
  rtc.prepare = async () => {
    entered();
    await pending;
  };
  const acceptance = post(host, `/calls/${call.id}/accept`);
  // Fastify injection is thenable; attach a handler to begin the request before awaiting the barrier.
  const result = Promise.resolve(acceptance);
  await Promise.race([
    started,
    delay(5000).then(() => {
      throw new Error("Accept never reached room preparation");
    }),
  ]);
  const cancelled = (
    await post(caller, `/calls/${call.id}/end`, { reason: "CANCELLED" })
  ).json().call;
  release();
  const accepted = (await result).json().call;
  assert.equal(cancelled.status, "ENDED");
  assert.equal(accepted.status, "ENDED");
  assert.equal(accepted.version, cancelled.version);
  assert.equal(accepted.rtc, null);
  assert.deepEqual(await reservations(call.id), []);
  assert.equal(
    (await get(host, `/calls/${call.id}`)).json().call.end_reason,
    "CANCELLED",
  );
});

test("provider failure and bounded reconnection end calls and release busy state without renewing host presence", async () => {
  const failed = await newCall();
  failPrepare = true;
  const refused = (
    await post(failed.host, `/calls/${failed.call.id}/accept`)
  ).json().call;
  assert.equal(refused.status, "ENDED");
  assert.equal(refused.end_reason, "DROPPED");
  assert.deepEqual(await reservations(failed.call.id), []);
  failPrepare = false;
  for (const unavailable of [false, true]) {
    const { caller, host, call } = await newCall();
    await accept(caller, host, call.id);
    media.set("call_" + call.id, []);
    failParticipants = unavailable;
    const reconnecting = (await get(caller, `/calls/${call.id}`)).json().call;
    assert.equal(reconnecting.status, "ACTIVE");
    assert(
      (
        await owner.query(
          "SELECT disconnected_at FROM call_sessions WHERE id=$1",
          [call.id],
        )
      ).rows[0].disconnected_at,
    );
    await owner.query(
      "UPDATE call_sessions SET disconnected_at=clock_timestamp()-interval '11 seconds',reconcile_at=clock_timestamp() WHERE id=$1",
      [call.id],
    );
    await owner.query(
      "UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 second' WHERE user_id=$1",
      [host.id],
    );
    await calls.sweep();
    const ended = (await get(caller, `/calls/${call.id}`)).json().call;
    assert.equal(ended.status, "ENDED");
    assert.equal(ended.end_reason, "DROPPED");
    assert.deepEqual(await reservations(call.id), []);
    assert.equal((await get(host, "/host/availability")).json().online, false);
    failParticipants = false;
  }
});

test("worker recovers persisted ringing deadlines and expired leases after application restart; cleanup retries are safe", async () => {
  const { caller, host, call } = await newCall();
  await app.close();
  await owner.query(
    "UPDATE call_sessions SET ring_expires_at=clock_timestamp()-interval '1 second',lease_id=$2,lease_until=clock_timestamp()-interval '1 second',reconcile_at=clock_timestamp() WHERE id=$1",
    [call.id, randomUUID()],
  );
  await wireApplication();
  failClose = true;
  await calls.sweep();
  const persisted = (
    await owner.query(
      "SELECT state,end_reason,cleanup_until,lease_id FROM call_sessions WHERE id=$1",
      [call.id],
    )
  ).rows[0];
  assert.equal(persisted.state, "ENDED");
  assert.equal(persisted.end_reason, "NO_ANSWER");
  assert(persisted.cleanup_until > new Date());
  assert.equal(persisted.lease_id, null);
  assert.deepEqual(await reservations(call.id), []);
  failClose = false;
  const next = await create(caller, host);
  assert.equal(next.statusCode, 200, next.body);
  const nextId = next.json().call.id;
  await owner.query(
    "UPDATE call_sessions SET reconcile_at=clock_timestamp() WHERE id=$1",
    [call.id],
  );
  await calls.sweep();
  assert(closed.includes("call_" + call.id));
  assert.equal((await reservations(nextId)).length, 2);
  assert.equal((await get(host, "/calls/active")).json().call.id, nextId);
});

test("revoked participant sessions terminate durable calls during reconciliation and cannot obtain credentials", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  await owner.query(
    "UPDATE sessions SET revoked_at=clock_timestamp(),revoked_reason='TEST' WHERE id=$1",
    [caller.session],
  );
  expectError(
    await get(caller, `/calls/${call.id}`),
    401,
    "AUTH_UNAUTHENTICATED",
  );
  await calls.sweep();
  const ended = (await get(host, `/calls/${call.id}`)).json().call;
  assert.equal(ended.status, "ENDED");
  assert.equal(ended.end_reason, "UNAVAILABLE");
  assert.equal(ended.rtc, null);
  assert.deepEqual(await reservations(call.id), []);
  assert(closed.includes("call_" + call.id));
});

test("duplicate accepts share preparation and an expired preparation cannot end a newer active room", async () => {
  const { caller, host, call } = await newCall();
  let entered!: () => void, rejectFirst!: (error: Error) => void;
  const started = new Promise<void>((resolve) => {
    entered = resolve;
  });
  const pending = new Promise<void>((_resolve, reject) => {
    rejectFirst = reject;
  });
  let preparations = 0;
  rtc.enableVideo = async (room) => {
    if (failVideoGrant) throw new Error("Simulated grant outage");
    videoGrants.push(room);
    return true;
  };
  rtc.prepare = async (room) => {
    preparations++;
    if (preparations === 1) {
      entered();
      await pending;
    } else media.set(room, []);
  };
  const first = Promise.resolve(post(host, `/calls/${call.id}/accept`));
  await started;
  const duplicate = await post(host, `/calls/${call.id}/accept`);
  assert.equal(duplicate.json().call.status, "CONNECTING");
  assert.equal(duplicate.json().call.rtc, null);
  assert.equal(preparations, 1);
  await owner.query(
    "UPDATE call_sessions SET prepare_lease_until=clock_timestamp()-interval '1 second' WHERE id=$1",
    [call.id],
  );
  const second = await post(host, `/calls/${call.id}/accept`);
  assert(second.json().call.rtc);
  assert.equal(preparations, 2);
  media.set("call_" + call.id, [
    { identity: caller.id, audio: true },
    { identity: host.id, audio: true },
  ]);
  const active = (await get(caller, `/calls/${call.id}`)).json().call;
  assert.equal(active.status, "ACTIVE");
  rejectFirst(new Error("Late preparation failure"));
  const late = (await first).json().call;
  assert.equal(late.status, "ACTIVE");
  assert.equal(late.version, active.version);
  assert.equal((await reservations(call.id)).length, 2);
});

test("failed cleanup remains durable beyond grace and starts grace at confirmed cleanup", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  failClose = true;
  await post(caller, `/calls/${call.id}/end`);
  await owner.query(
    "UPDATE call_sessions SET cleanup_until=clock_timestamp()-interval '1 hour',reconcile_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [call.id],
  );
  // timestamptz(3) can round a current instant into the future; claim a definitely due row.
  const before = closed.length;
  await calls.sweep();
  assert(closed.length > before);
  let row = (
    await owner.query(
      "SELECT cleanup_pending,cleanup_until FROM call_sessions WHERE id=$1",
      [call.id],
    )
  ).rows[0];
  assert.equal(row.cleanup_pending, true);
  failClose = false;
  await owner.query(
    "UPDATE call_sessions SET reconcile_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [call.id],
  );
  await calls.sweep();
  row = (
    await owner.query(
      "SELECT cleanup_pending,cleanup_until FROM call_sessions WHERE id=$1",
      [call.id],
    )
  ).rows[0];
  assert.equal(row.cleanup_pending, false);
  assert(row.cleanup_until.getTime() > Date.now() + 11 * 60_000);
  const confirmed = row.cleanup_until.getTime();
  await owner.query(
    "UPDATE call_sessions SET reconcile_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [call.id],
  );
  await calls.sweep();
  row = (
    await owner.query("SELECT cleanup_until FROM call_sessions WHERE id=$1", [
      call.id,
    ])
  ).rows[0];
  assert.equal(row.cleanup_until.getTime(), confirmed);
});

test("active media survives presence expiry but not withdrawn host approval", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  await owner.query(
    "UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 second' WHERE user_id=$1",
    [host.id],
  );
  assert.equal(
    (await get(caller, `/calls/${call.id}`)).json().call.status,
    "ACTIVE",
  );
  await owner.query(
    "UPDATE host_profiles SET activated_at=NULL WHERE user_id=$1",
    [host.id],
  );
  const ended = (await get(caller, `/calls/${call.id}`)).json().call;
  assert.equal(ended.status, "ENDED");
  assert.equal(ended.end_reason, "UNAVAILABLE");
});

test("disabled admission retains configured RTC credentials for draining rooms", () => {
  const env = app.get(Environment);
  const disabled = new CallConfig(
    new Environment({ ...env.values, LOCAL_VOICE_CALLS_ENABLED: "false" }),
  );
  assert.equal(disabled.enabled, false);
  assert.equal(disabled.allows([...allowed][0]!), false);
  assert(disabled.rtc?.apiKey);
  assert.equal(disabled.rtc?.apiSecret, secret);
});

test("disabling admission still lets existing participants recover the terminal state", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  settings.accounts.delete(caller.id);
  const snapshot = await get(caller, `/calls/${call.id}`);
  assert.equal(snapshot.statusCode, 200, snapshot.body);
  assert.equal(snapshot.json().call.status, "ENDED");
  assert.equal(snapshot.json().call.end_reason, "UNAVAILABLE");
  assert.equal(snapshot.json().call.rtc, null);
  assert.deepEqual(await reservations(call.id), []);
  assert(closed.includes("call_" + call.id));
  expectError(await create(caller, host), 403, "CALL_FEATURE_UNAVAILABLE");
});

test("discovery cards expose non-billable voice independently of a price and enforce the same account/channel gate as profiles", async () => {
  const caller = await fixture(),
    host = await fixture("HOST");
  const card = async () =>
    (await get(caller, "/hosts"))
      .json()
      .items.find((h: { id: string }) => h.id === host.id);
  const profile = async () => (await get(caller, `/hosts/${host.id}`)).json();
  assert.equal((await card()).presence, "ONLINE");
  assert.equal((await card()).voice_rate, null);
  assert.equal((await card()).non_billable_voice, true);
  assert.equal((await profile()).non_billable_voice, true);
  settings.accounts.delete(caller.id);
  assert.equal((await card()).non_billable_voice, false);
  settings.accounts.add(caller.id);
  settings.accounts.delete(host.id);
  assert.equal((await card()).non_billable_voice, false);
  settings.accounts.add(host.id);
  await owner.query(
    "UPDATE host_profiles SET voice_enabled=false WHERE user_id=$1",
    [host.id],
  );
  assert.equal((await card()).non_billable_voice, false);
  assert.equal((await profile()).non_billable_voice, false);
});

const askVideo = (actor: Fixture, id: string, key = randomUUID()) =>
  post(actor, `/calls/${id}/upgrade-video`, {}, { "idempotency-key": key });
const videoAction = (
  actor: Fixture,
  id: string,
  requestId: string,
  action: string,
) =>
  post(actor, `/calls/${id}/upgrade-video/${action}`, {
    upgrade_id: requestId,
  });
test("direct video is non-billable, mode-idempotent and camera-scoped", async () => {
  const caller = await fixture(),
    host = await fixture("HOST"),
    key = randomUUID();
  const started = await post(
    caller,
    "/calls",
    { host_id: host.id, mode: "video" },
    { "idempotency-key": key },
  );
  assert.equal(started.statusCode, 200, started.body);
  const id = started.json().call.id;
  assert.equal(started.json().call.mode, "video");
  assert.equal(started.json().call.rtc, null);
  expectError(await create(caller, host, key), 409, "IDEMPOTENCY_CONFLICT");
  failVideoGrant = true;
  const accepted = await post(host, `/calls/${id}/accept`);
  assert.equal(accepted.statusCode, 200, accepted.body);
  const { payload } = await jwtVerify(
    accepted.json().call.rtc.token,
    new TextEncoder().encode(secret),
  );
  assert.deepEqual(
    (payload.video as { canPublishSources: string[] }).canPublishSources,
    ["microphone", "camera"],
  );
  assert.deepEqual(videoGrants, []);
  assert.equal((await get(caller, `/calls/${id}`)).statusCode, 200);
  assert.equal((await get(host, "/calls/active")).statusCode, 200);
  assert.deepEqual(videoGrants, []);
  await post(caller, `/calls/${id}/end`);
  await owner.query(
    "UPDATE host_profiles SET video_enabled=false WHERE user_id=$1",
    [host.id],
  );
  expectError(
    await post(
      caller,
      "/calls",
      { host_id: host.id, mode: "video" },
      { "idempotency-key": randomUUID() },
    ),
    409,
    "CALL_HOST_UNAVAILABLE",
  );
  assert.equal((await create(caller, host)).statusCode, 200);
});
test("voice-to-video requires current host consent; stale commands cannot accept a later request", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  const key = randomUUID(),
    asked = await askVideo(caller, call.id, key);
  assert.equal(asked.statusCode, 200, asked.body);
  const request = asked.json().upgrade;
  assert.equal(request.status, "PENDING");
  assert.equal(request.video_rate_per_minute, null);
  assert.equal(
    (await askVideo(caller, call.id, key)).json().upgrade.id,
    request.id,
  );
  assert.equal(
    (await get(host, `/calls/${call.id}`)).json().call.upgrade.id,
    request.id,
  );
  assert.equal(videoGrants.length, 0);
  expectError(
    await videoAction(caller, call.id, request.id, "accept"),
    403,
    "CALL_FORBIDDEN",
  );
  expectError(await askVideo(host, call.id), 403, "CALL_FORBIDDEN");
  const stranger = await fixture();
  expectError(
    await videoAction(stranger, call.id, request.id, "accept"),
    404,
    "CALL_NOT_FOUND",
  );
  assert.equal(
    (await videoAction(caller, call.id, request.id, "cancel")).statusCode,
    200,
  );
  const second = (await askVideo(caller, call.id)).json().upgrade;
  expectError(
    await videoAction(host, call.id, request.id, "accept"),
    409,
    "CALL_UPGRADE_GONE",
  );
  const before = (await get(caller, `/calls/${call.id}`)).json().call;
  const switched = await videoAction(host, call.id, second.id, "accept");
  assert.equal(switched.statusCode, 200, switched.body);
  assert.equal(switched.json().call.mode, "video");
  assert.equal(switched.json().call.status, "ACTIVE");
  assert.equal(switched.json().call.started_at, before.started_at);
  assert.equal(switched.json().call.billing_mode, "NON_BILLABLE");
  assert.equal(
    (await videoAction(host, call.id, second.id, "accept")).statusCode,
    200,
  );
  assert.equal(videoGrants.length, 1);
});
test("decline, persisted expiry, channel changes and end keep voice safe from late video grants", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  const first = (await askVideo(caller, call.id)).json().upgrade;
  assert.equal(
    (await videoAction(host, call.id, first.id, "decline")).json().call.mode,
    "voice",
  );
  expectError(await askVideo(caller, call.id), 409, "CALL_UPGRADE_COOLDOWN");
  await owner.query(
    "UPDATE call_video_requests SET resolved_at=clock_timestamp()-interval '61 seconds' WHERE id=$1",
    [first.id],
  );
  const second = (await askVideo(caller, call.id)).json().upgrade;
  await owner.query(
    "UPDATE call_video_requests SET expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [second.id],
  );
  const after = (await get(caller, `/calls/${call.id}`)).json().call;
  assert.equal(after.upgrade.status, "TIMEOUT");
  assert.equal(after.mode, "voice");
  assert.equal(after.status, "ACTIVE");
  expectError(
    await videoAction(host, call.id, second.id, "accept"),
    409,
    "CALL_UPGRADE_GONE",
  );
  await owner.query(
    "UPDATE call_video_requests SET resolved_at=clock_timestamp()-interval '61 seconds' WHERE id=$1",
    [second.id],
  );
  const third = (await askVideo(caller, call.id)).json().upgrade;
  await owner.query(
    "UPDATE host_profiles SET video_enabled=false WHERE user_id=$1",
    [host.id],
  );
  expectError(
    await videoAction(host, call.id, third.id, "accept"),
    409,
    "CALL_HOST_UNAVAILABLE",
  );
  await post(caller, `/calls/${call.id}/end`);
  expectError(
    await videoAction(host, call.id, third.id, "accept"),
    409,
    "CALL_ALREADY_ENDED",
  );
  assert.equal(videoGrants.length, 0);
});
test("provider grant failure retries without ending existing audio", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  const ask = (await askVideo(caller, call.id)).json().upgrade;
  failVideoGrant = true;
  expectError(
    await videoAction(host, call.id, ask.id, "accept"),
    503,
    "CALL_VIDEO_UNAVAILABLE",
  );
  assert.equal(
    (
      await owner.query("SELECT state FROM call_sessions WHERE id=$1", [
        call.id,
      ])
    ).rows[0].state,
    "ACTIVE",
  );
  const pending = await get(caller, `/calls/${call.id}`);
  assert.equal(pending.statusCode, 200, pending.body);
  assert.equal(pending.json().call.status, "ACTIVE");
  assert.equal(pending.json().call.mode, "video");
  assert(pending.json().call.rtc);
  assert.equal((await get(host, "/calls/active")).statusCode, 200);
  assert.equal((await reservations(call.id)).length, 2);
  failVideoGrant = false;
  const recovered = await get(caller, `/calls/${call.id}`);
  assert.equal(recovered.statusCode, 200, recovered.body);
  assert.equal(recovered.json().call.mode, "video");
  assert.equal(recovered.json().call.upgrade.status, "ACCEPTED");
});

test("worker retries abandoned preparation after its lease expires without another host accept", async () => {
  const { caller, host, call } = await newCall();
  const repository = app.get(PrismaCallsRepository);
  await repository.action(
    { userId: host.id, sessionId: host.session, deviceId: host.device },
    call.id,
    "accept",
    "HUNG_UP",
  );
  const oldLease = await repository.claimPreparation(call.id);
  assert(oldLease);
  const pending = await get(caller, `/calls/${call.id}`);
  assert.equal(pending.json().call.rtc, null);
  assert.equal(prepared.length, 0);
  await owner.query(
    "UPDATE call_sessions SET prepare_lease_until=clock_timestamp()-interval '1 second',reconcile_at=clock_timestamp() WHERE id=$1",
    [call.id],
  );
  // A late failure from the expired owner cannot terminate the next attempt.
  assert.equal(
    (await repository.preparationFailed(call.id, oldLease)).state,
    "CONNECTING",
  );
  await calls.sweep();
  const recovered = await get(caller, `/calls/${call.id}`);
  assert.equal(recovered.statusCode, 200, recovered.body);
  assert.equal(recovered.json().call.status, "CONNECTING");
  assert(recovered.json().call.rtc);
  assert.deepEqual(prepared, ["call_" + call.id]);
  assert.equal((await reservations(call.id)).length, 2);
});

test("database time controls call deadlines despite application clock skew", async (t) => {
  const caller = await fixture(),
    host = await fixture("HOST");
  const repository = app.get(PrismaCallsRepository);
  const actor = (value: Fixture) => ({
    userId: value.id,
    sessionId: value.session,
    deviceId: value.device,
  });
  const actualNow = Date.now();
  let skew = 24 * 60 * 60_000;
  t.mock.method(Date, "now", () => actualNow + skew);
  const call = await repository.create(actor(caller), host.id, randomUUID());
  const ringing = await calls.get(actor(caller), call.id);
  assert.equal(ringing.call.status, "RINGING");
  assert(
    Math.abs(new Date(ringing.call.server_time).getTime() - actualNow) < 10_000,
  );
  await repository.action(actor(host), call.id, "accept", "HUNG_UP");
  const connecting = await calls.get(actor(caller), call.id);
  assert.equal(connecting.call.status, "CONNECTING");
  media.set(call.room_name, [
    { identity: caller.id, audio: true },
    { identity: host.id, audio: true },
  ]);
  assert.equal((await calls.get(actor(caller), call.id)).call.status, "ACTIVE");
  const request = await calls.requestVideo(
    actor(caller),
    call.id,
    randomUUID(),
  );
  assert(
    request.upgrade &&
      request.upgrade.expires_in_s > 0 &&
      request.upgrade.expires_in_s <= 15,
  );
  await repository.answerVideo(
    actor(host),
    call.id,
    request.upgrade.id,
    "decline",
  );
  await assert.rejects(
    repository.requestVideo(actor(caller), call.id, randomUUID()),
    /CALL_UPGRADE_COOLDOWN/,
  );
  // The reverse skew must not keep a real database-expired connection alive.
  skew = -24 * 60 * 60_000;
  await owner.query(
    "UPDATE call_sessions SET state='CONNECTING',connect_expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [call.id],
  );
  const ended = await calls.get(actor(caller), call.id);
  assert.equal(ended.call.status, "ENDED");
  assert.equal(ended.call.end_reason, "DROPPED");
  assert.deepEqual(await reservations(call.id), []);
});

test("call peers use the host's confirmed speaking languages without overwriting the caller profile", async () => {
  const { caller, host, call } = await newCall();
  await owner.query(
    "UPDATE host_profiles SET languages=ARRAY['ta','te'] WHERE user_id=$1",
    [host.id],
  );
  assert.deepEqual(
    (await get(caller, `/calls/${call.id}`)).json().call.peer.languages,
    ["ta", "te"],
  );
  assert.deepEqual(
    (await get(host, `/calls/${call.id}`)).json().call.peer.languages,
    ["en"],
  );
});

test("host device rotation serializes with creation and binds the invitation to the new owner", async () => {
  const caller = await fixture(),
    host = await fixture("HOST");
  const device = randomUUID(),
    session = randomUUID();
  await owner.query(
    "INSERT INTO devices(id,user_id,device_id,platform,app_version,camera_granted,microphone_granted,notifications_granted) VALUES($1,$2,$3,'ANDROID','1.0.0+1',true,true,true)",
    [randomUUID(), host.id, device],
  );
  await owner.query(
    "INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,clock_timestamp()+interval '1 hour')",
    [session, host.id, device],
  );
  const principal = await app.get(SessionRepository).active(session, host.id);
  const token = await app
    .get(TokenSigner)
    .access(principal.user, principal.session);
  const next = {
    ...host,
    session,
    device,
    headers: {
      ...host.headers,
      "x-device-id": device,
      authorization: `Bearer ${token}`,
    },
  };
  const rotating = await owner.connect();
  try {
    await rotating.query("BEGIN");
    // Host availability takes this same account lock before selecting/updating its device.
    await rotating.query("SELECT id FROM users WHERE id=$1 FOR UPDATE", [
      host.id,
    ]);
    await rotating.query(
      "UPDATE host_profiles SET online_device_id=$2,online_until=clock_timestamp()+interval '5 minutes',presence_version=gen_random_uuid() WHERE user_id=$1",
      [host.id, device],
    );
    let finished = false;
    const creating = Promise.resolve(create(caller, host)).then((result) => {
      finished = true;
      return result;
    });
    await delay(30);
    assert.equal(
      finished,
      false,
      "Creation must wait for the availability account lock",
    );
    await rotating.query("COMMIT");
    const result = await creating;
    assert.equal(result.statusCode, 200, result.body);
    const id = result.json().call.id;
    const row = (
      await owner.query(
        "SELECT host_session_id,host_device_id FROM call_sessions WHERE id=$1",
        [id],
      )
    ).rows[0];
    assert.equal(row.host_session_id, session);
    assert.equal(row.host_device_id, device);
    assert.equal((await get(next, `/calls/${id}`)).statusCode, 200);
    expectError(await get(host, `/calls/${id}`), 403, "CALL_DEVICE_MISMATCH");
  } finally {
    await rotating.query("ROLLBACK");
    rotating.release();
  }
});

test("end wins during video permission I/O and cannot return live camera credentials", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  const request = (await askVideo(caller, call.id)).json().upgrade;
  let entered!: () => void, release!: () => void;
  const started = new Promise<void>((resolve) => {
    entered = resolve;
  });
  const gate = new Promise<void>((resolve) => {
    release = resolve;
  });
  rtc.enableVideo = async () => {
    entered();
    await gate;
    return true;
  };
  const upgrading = videoAction(host, call.id, request.id, "accept").then(
    (r) => r,
  );
  await started;
  await post(caller, `/calls/${call.id}/end`);
  release();
  const result = await upgrading;
  assert.equal(result.statusCode, 200, result.body);
  assert.equal(result.json().call.status, "ENDED");
  assert.equal(result.json().call.rtc, null);
  assert.equal((await reservations(call.id)).length, 0);
});
test("three bounded requests persist and idempotent retries do not consume extra attempts", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  for (let n = 0; n < 3; n++) {
    const key = randomUUID();
    const response = await askVideo(caller, call.id, key);
    assert.equal(response.statusCode, 200, response.body);
    const request = response.json().upgrade;
    assert.equal(
      (await askVideo(caller, call.id, key)).json().upgrade.id,
      request.id,
    );
    assert.equal(request.requests_left, 2 - n);
    assert.equal(
      (await videoAction(caller, call.id, request.id, "cancel")).statusCode,
      200,
    );
  }
  expectError(await askVideo(caller, call.id), 409, "CALL_UPGRADE_LIMIT");
  const snapshot = (await get(caller, `/calls/${call.id}`)).json().call;
  assert.equal(snapshot.mode, "voice");
  assert.equal(snapshot.status, "ACTIVE");
  assert.equal(snapshot.upgrade.status, "CANCELLED");
});

test("a missing voice peer keeps camera grants pending until a later reconciliation updates both", async () => {
  const { caller, host, call } = await newCall();
  await accept(caller, host, call.id);
  const request = (await askVideo(caller, call.id)).json().upgrade;
  let attempts = 0;
  rtc.enableVideo = async () => ++attempts > 1;
  const accepted = await videoAction(host, call.id, request.id, "accept");
  assert.equal(accepted.statusCode, 200, accepted.body);
  assert.equal(accepted.json().call.mode, "video");
  assert(accepted.json().call.rtc);
  let row = (
    await owner.query(
      "SELECT video_grants_ready FROM call_sessions WHERE id=$1",
      [call.id],
    )
  ).rows[0];
  assert.equal(row.video_grants_ready, false);
  assert.equal((await get(caller, `/calls/${call.id}`)).statusCode, 200);
  row = (
    await owner.query(
      "SELECT video_grants_ready FROM call_sessions WHERE id=$1",
      [call.id],
    )
  ).rows[0];
  assert.equal(row.video_grants_ready, true);
  assert.equal(attempts, 2);
});

async function backgroundOnline(host: Fixture) {
  await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2 AND device_id=$3',
    [`background-token-${host.device}`, host.id, host.device]);
  const response = await post(host, '/host/availability', { online: true, background: true });
  assert.equal(response.statusCode, 200, response.body);
  return response.json();
}

async function anotherHostDevice(host: Fixture): Promise<Fixture> {
  const device = randomUUID(), session = randomUUID();
  await owner.query(`INSERT INTO devices(id,user_id,device_id,platform,app_version,camera_granted,microphone_granted,notifications_granted,push_token)
    VALUES($1,$2,$3,'ANDROID','1.0.0+1',true,true,true,$4)`,
    [randomUUID(), host.id, device, `other-device-${device}`]);
  await owner.query("INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,clock_timestamp()+interval '1 hour')",
    [session, host.id, device]);
  const principal = await app.get(SessionRepository).active(session, host.id);
  const token = await app.get(TokenSigner).access(principal.user, principal.session);
  return { ...host, device, session, headers: { ...host.headers, 'x-device-id': device, authorization: `Bearer ${token}` } };
}

async function terminalHistoryCall(host: Fixture, caller: Fixture, options: {
  reason: string; ended: Date; connected?: Date; created?: Date; mode?: 'voice' | 'video';
}) {
  const id = randomUUID();
  await owner.query(`INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,host_device_id,
    idempotency_key,room_name,state,mode,initial_mode,created_at,ring_expires_at,connected_at,ended_at,end_reason)
    VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,'ENDED',$10,$10,$11,$12,$13,$12,$14)`,
    [id, caller.id, host.id, caller.session, host.session, caller.device, host.device, randomUUID(), `call_${id}`,
      options.mode ?? 'voice', options.created ?? new Date((options.connected ?? options.ended).getTime() - 5000),
      options.ended, options.connected ?? null, options.reason]);
  return id;
}

test('background availability binds thirty minutes to the owning session while legacy clients retain the foreground lease', async () => {
  const host = await fixture('HOST');
  const online = await backgroundOnline(host);
  const duration = Date.parse(online.background_expires_at) - Date.parse(online.server_time);
  assert(duration > 1_798_000 && duration <= 1_800_000, `unexpected background duration ${duration}`);
  const { rows: [profile] } = await owner.query(`SELECT availability_session_id,
    extract(epoch FROM online_until-clock_timestamp()) AS foreground_seconds,
    extract(epoch FROM background_until-clock_timestamp()) AS background_seconds FROM host_profiles WHERE user_id=$1`, [host.id]);
  assert.equal(profile.availability_session_id, host.session);
  assert(Number(profile.foreground_seconds) > 40 && Number(profile.foreground_seconds) <= 45);
  assert(Number(profile.background_seconds) > 1790 && Number(profile.background_seconds) <= 1800);
  assert.equal(online.expires_at, online.background_expires_at);
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 minute' WHERE user_id=$1", [host.id]);
  assert.equal((await get(host, '/host/availability')).json().online, true);

  const legacy = await fixture('HOST');
  const response = await post(legacy, '/host/availability', { online: true });
  assert.equal(response.statusCode, 200, response.body);
  assert.equal(response.json().background_expires_at, null);
  assert(Date.parse(response.json().expires_at) - Date.parse(response.json().server_time) <= 45_000);
});

test('background discovery and admission reject invalid tokens, revoked sessions, and competing device ownership', async () => {
  const caller = await fixture(), host = await fixture('HOST');
  await backgroundOnline(host);
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 minute' WHERE user_id=$1", [host.id]);
  assert.equal((await get(caller, `/hosts/${host.id}`)).json().status, 'ONLINE');
  const other = await anotherHostDevice(host);
  expectError(await post(other, '/host/availability', { online: true, background: true }), 409, 'HOST_ONLINE_ON_ANOTHER_DEVICE');
  assert.equal((await get(other, '/host/availability')).json().owned_by_this_device, false);
  await owner.query('UPDATE devices SET push_token=NULL WHERE user_id=$1 AND device_id=$2', [host.id, host.device]);
  assert.equal((await get(host, '/host/availability')).json().online, false);
  assert.equal((await get(caller, `/hosts/${host.id}`)).json().status, 'OFFLINE');
  expectError(await create(caller, host), 409, 'CALL_HOST_UNAVAILABLE');
  await owner.query('UPDATE devices SET push_token=$1 WHERE user_id=$2 AND device_id=$3', ['rotated-background-token', host.id, host.device]);
  assert.equal((await get(host, '/host/availability')).json().online, true);
  await owner.query("UPDATE sessions SET revoked_at=clock_timestamp(),revoked_reason='TEST' WHERE id=$1", [host.session]);
  expectError(await create(caller, host), 409, 'CALL_HOST_UNAVAILABLE');
});

test('Offline defeats delayed background renewal and expiry cannot be renewed without an explicit Online action', async () => {
  const host = await fixture('HOST');
  const online = await backgroundOnline(host);
  const results = await Promise.all([
    post(host, '/host/availability', { online: false, lease_id: online.lease_id }),
    post(host, '/host/availability', { online: true, background: true, renew: true, lease_id: online.lease_id }),
  ]);
  assert.equal(results[0]!.statusCode, 200, results[0]!.body);
  assert.equal((await get(host, '/host/availability')).json().online, false);
  const stale = await post(host, '/host/availability', { online: true, background: true, renew: true, lease_id: online.lease_id });
  assert.notEqual(stale.statusCode, 200);
  const restarted = await backgroundOnline(host);
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 minute',background_until=clock_timestamp()-interval '1 second' WHERE user_id=$1", [host.id]);
  expectError(await post(host, '/host/availability', { online: true, background: true, renew: true, lease_id: restarted.lease_id }), 409, 'HOST_LEASE_EXPIRED');
  assert.equal((await get(host, '/host/availability')).json().online, false);
  assert.equal((await post(host, '/host/availability', { online: true, background: true })).statusCode, 200);
});

test('background expiry rejects ringing acceptance and new calls without terminating an already active call', async () => {
  const caller = await fixture(), host = await fixture('HOST');
  await backgroundOnline(host);
  const ringing = await create(caller, host);
  assert.equal(ringing.statusCode, 200, ringing.body);
  const id = ringing.json().call.id;
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 minute',background_until=clock_timestamp()-interval '1 second' WHERE user_id=$1", [host.id]);
  const rejected = await post(host, `/calls/${id}/accept`);
  assert.equal(rejected.json().call.status, 'ENDED');
  assert.equal(rejected.json().call.end_reason, 'UNAVAILABLE');
  expectError(await create(caller, host), 409, 'CALL_HOST_UNAVAILABLE');
  await backgroundOnline(host);
  const next = await create(caller, host);
  assert.equal(next.statusCode, 200, next.body);
  await accept(caller, host, next.json().call.id);
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 minute',background_until=clock_timestamp()-interval '1 second' WHERE user_id=$1", [host.id]);
  assert.equal((await get(caller, `/calls/${next.json().call.id}`)).json().call.status, 'ACTIVE');
});

test('logout revokes background ownership and its token without clearing unrelated accounts', async () => {
  const host = await fixture('HOST'), other = await fixture('HOST');
  await backgroundOnline(host);
  await backgroundOnline(other);
  const principal = await app.get(SessionRepository).active(host.session, host.id);
  await app.get(SessionRepository).logout(principal.session, principal.user, {
    deviceId: host.device, ip: '127.0.0.1', locale: 'en', appVersion: '1.0.0+1',
  });
  const { rows: [profile] } = await owner.query('SELECT online_until,background_until,availability_session_id FROM host_profiles WHERE user_id=$1', [host.id]);
  assert.equal(profile.online_until, null);
  assert.equal(profile.background_until, null);
  assert.equal(profile.availability_session_id, null);
  assert.equal((await get(other, '/host/availability')).json().online, true);
});

test('host history preserves distinct terminal outcomes and never invents earnings or shares another host records', async () => {
  const host = await fixture('HOST'), caller = await fixture(), other = await fixture('HOST');
  const ended = new Date(Date.now() - 1000);
  const cases = [
    ['HUNG_UP', true, 'ANSWERED'], ['NO_ANSWER', false, 'MISSED'], ['DECLINED', false, 'REJECTED'],
    ['CANCELLED', false, 'CANCELLED'], ['DROPPED', false, 'FAILED'], ['DROPPED', true, 'INTERRUPTED'], ['UNAVAILABLE', false, 'UNAVAILABLE'],
  ] as const;
  const expected = new Map<string, string>();
  for (const [reason, connected, status] of cases) {
    expected.set(await terminalHistoryCall(host, caller, { reason, ended,
      connected: connected ? new Date(ended.getTime() - 30_000) : undefined }), status);
  }
  const response = await get(host, '/host/calls');
  assert.equal(response.statusCode, 200, response.body);
  assert.equal(response.json().items.length, cases.length);
  for (const item of response.json().items) {
    assert.equal(item.status, expected.get(item.id));
    assert.equal(item.caller.name, 'USER fixture');
    assert.equal(item.earnings_available, false);
    for (const field of ['earned', 'gross', 'commission_percent', 'commission', 'net']) assert.equal(item[field], null, field);
    assert.equal('rtc' in item, false);
    assert.equal(item.duration_seconds, ['ANSWERED', 'INTERRUPTED'].includes(item.status) ? 30 : 0);
  }
  assert.deepEqual((await get(other, '/host/calls')).json().items, []);
  assert.notEqual((await get(caller, '/host/calls')).statusCode, 200);
  assert.equal((await app.inject({ url: '/v1/host/calls', headers: { 'x-device-id': host.device, 'x-app-version': '1.0.0+1' } })).statusCode, 401);
  const declined = await get(host, '/host/calls?status=REJECTED');
  assert.equal(declined.json().items.length, 1);
  assert.equal(declined.json().items[0].end_reason, 'DECLINED');
  const secondDevice = await anotherHostDevice(host);
  assert.equal((await get(secondDevice, '/host/calls')).json().items.length, cases.length);
});

test('history keyset pagination keeps tied timestamps stable when a newly ended call arrives', async () => {
  const host = await fixture('HOST'), caller = await fixture();
  const ended = new Date(Date.now() - 10_000);
  const ids = [];
  for (let index = 0; index < 25; index++) ids.push(await terminalHistoryCall(host, caller, { reason: 'DECLINED', ended }));
  const first = await get(host, '/host/calls');
  assert.equal(first.statusCode, 200, first.body);
  const initial = first.json();
  assert(initial.next_cursor, 'enough rows must produce a next page');
  const arrived = await terminalHistoryCall(host, caller, { reason: 'NO_ANSWER', ended: new Date(Date.now() - 1) });
  const seen = initial.items.map((item: { id: string }) => item.id);
  let cursor = initial.next_cursor;
  while (cursor) {
    const response = await get(host, `/host/calls?cursor=${encodeURIComponent(cursor)}`);
    assert.equal(response.statusCode, 200, response.body);
    seen.push(...response.json().items.map((item: { id: string }) => item.id));
    cursor = response.json().next_cursor;
  }
  assert.equal(new Set(seen).size, seen.length);
  assert.deepEqual(seen, [...ids].sort().reverse());
  assert.equal(seen.includes(arrived), false);
  assert.equal((await get(host, '/host/calls')).json().items[0].id, arrived);
  assert.notEqual((await get(host, '/host/calls?cursor=not-a-cursor')).statusCode, 200);
});

test('Today counts unanswered and declined as missed, separates unknown money, and splits connected time at IST midnight', async () => {
  const host = await fixture('HOST'), caller = await fixture();
  const { rows: [clock] } = await owner.query("SELECT clock_timestamp() AS now,(date_trunc('day',clock_timestamp() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata') AS day_start");
  const dayStart = new Date(clock.day_start);
  const ended = new Date(Math.min(dayStart.getTime() + 180_000, new Date(clock.now).getTime() - 1));
  const connected = new Date(dayStart.getTime() - 120_000);
  const completedId = await terminalHistoryCall(host, caller, { reason: 'HUNG_UP', ended, connected, mode: 'video' });
  await terminalHistoryCall(host, caller, { reason: 'NO_ANSWER', ended });
  await terminalHistoryCall(host, caller, { reason: 'DECLINED', ended });
  await terminalHistoryCall(host, caller, { reason: 'CANCELLED', ended });
  await terminalHistoryCall(host, caller, { reason: 'DROPPED', ended });
  const response = await get(host, '/host/stats');
  assert.equal(response.statusCode, 200, response.body);
  const stats = response.json();
  assert.equal(stats.available, false);
  assert.equal(stats.activity_available, true);
  assert.equal(stats.earnings_available, false);
  assert.equal(stats.reporting_timezone, 'Asia/Kolkata');
  assert.deepEqual(stats.today, { diamonds: 0, calls_completed: 1, missed_calls: 2,
    talk_seconds: Math.floor((ended.getTime() - dayStart.getTime()) / 1000) });
  const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Kolkata', year: 'numeric', month: '2-digit', day: '2-digit' }).format(ended);
  const prior = new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Kolkata', year: 'numeric', month: '2-digit', day: '2-digit' }).format(connected);
  const filtered = await get(host, `/host/calls?from=${today}&to=${today}&status=ANSWERED`);
  assert.equal(filtered.statusCode, 200, filtered.body);
  assert.deepEqual(filtered.json().items.map((item: { id: string }) => item.id), [completedId]);
  assert.deepEqual((await get(host, `/host/calls?from=${prior}&to=${prior}`)).json().items, []);
  assert.notEqual((await get(host, '/host/calls?from=2026-02-30')).statusCode, 200);
  // A retry of an already terminal command must not create another row or counter increment.
  const retry = await post(caller, `/calls/${completedId}/end`, { reason: 'HUNG_UP' });
  assert.equal(retry.statusCode, 200, retry.body);
  assert.deepEqual((await get(host, '/host/stats')).json().today, stats.today);
});

test('Offline then Online cannot revive an invitation from an older availability generation', async () => {
  const host = await fixture('HOST'), caller = await fixture();
  const original = await backgroundOnline(host);
  const response = await create(caller, host);
  assert.equal(response.statusCode, 200, response.body);
  assert.equal((await post(host, '/host/availability', { online: false, lease_id: original.lease_id })).statusCode, 200);
  await backgroundOnline(host);
  const accepted = await post(host, `/calls/${response.json().call.id}/accept`);
  assert.equal(accepted.json().call.status, 'ENDED');
  assert.equal(accepted.json().call.end_reason, 'UNAVAILABLE');
});

test('failed cancellation delivery cannot revoke a new availability session', async () => {
  const host = await fixture('HOST'), caller = await fixture();
  const original = await backgroundOnline(host);
  const response = await create(caller, host);
  assert.equal(response.statusCode, 200, response.body);
  await post(host, `/calls/${response.json().call.id}/decline`);
  await owner.query("UPDATE call_push_deliveries SET completed_at=clock_timestamp() WHERE event='incoming'");
  await post(host, '/host/availability', { online: false, lease_id: original.lease_id });
  const fresh = await backgroundOnline(host);
  await pushWorker(async () => { throw new PushSendError('PERMANENT'); }).run();
  assert.equal((await get(host, '/host/availability')).json().background_expires_at, fresh.background_expires_at);
});

test('failed incoming delivery suspends only its captured background renewal', async () => {
  const host = await fixture('HOST'), caller = await fixture();
  const original = await backgroundOnline(host);
  const response = await create(caller, host);
  assert.equal(response.statusCode, 200, response.body);
  let fresh: { background_expires_at: string } | undefined;
  await pushWorker(async () => {
    await delay(2);
    const renewed = await post(host, '/host/availability', { online: true, background: true, renew: true, lease_id: original.lease_id });
    assert.equal(renewed.statusCode, 200, renewed.body);
    fresh = renewed.json();
    throw new PushSendError('PERMANENT');
  }).run();
  assert.equal((await get(host, '/host/availability')).json().background_expires_at, fresh!.background_expires_at);
  await owner.query("UPDATE call_push_deliveries SET completed_at=NULL,lease_id=NULL,lease_until=NULL WHERE call_id=$1 AND event='incoming'", [response.json().call.id]);
  await pushWorker(async () => { throw new PushSendError('PERMANENT'); }).run();
  assert.equal((await get(host, '/host/availability')).json().background_expires_at, null);
});

test('disabling push at API startup revokes background leases while preserving foreground and active calls', async () => {
  const host = await fixture('HOST'), caller = await fixture();
  await backgroundOnline(host);
  const response = await create(caller, host);
  assert.equal(response.statusCode, 200, response.body);
  await accept(caller, host, response.json().call.id);
  // Exercise the startup guard without replacing the suite's authenticated sessions or environment.
  const service = app.get(HostOnboardingService);
  const disabled = Object.create(service) as HostOnboardingService;
  Object.defineProperty(disabled, 'calls', { value: { enabled: true, pushEnabled: false } });
  await disabled.onModuleInit();
  const availability = (await get(host, '/host/availability')).json();
  assert.equal(availability.background_expires_at, null);
  assert.equal(availability.online, true);
  assert.equal((await get(caller, `/calls/${response.json().call.id}`)).json().call.status, 'ACTIVE');
});

// Quick Match uses the same real HTTP auth, database reservations and RTC boundary as direct calls.
async function quickFixtures(hosts = 1) {
  settings.accounts.clear();
  const caller = await fixture();
  const available: Fixture[] = [];
  for (let i = 0; i < hosts; i++) available.push(await fixture('HOST'));
  return { caller, hosts: available };
}
const quick = (caller: Fixture, languages: string[] = [], mode = 'voice', key = randomUUID()) =>
  post(caller, '/calls/quick-match', { mode, languages }, { 'idempotency-key': key });
const cancelQuick = (caller: Fixture, id: string) => post(caller, `/calls/quick-match/${id}/cancel`);

function validateCallSnapshot(call: unknown) {
  const ajv = new Ajv2020({ strict: false });
  (addFormats as unknown as (a: Ajv2020) => void)(ajv);
  ajv.addSchema(openapi(app), 'calls');
  const validate = ajv.getSchema('calls#/components/schemas/VoiceCallResponse')!;
  assert(validate(call), JSON.stringify(validate.errors));
}

test('Quick Match connects the sole available host and reuses the voice accept/media lifecycle', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  const response = await quick(caller, ['kn']);
  assert.equal(response.statusCode, 200, response.body);
  const { call, match_result } = response.json();
  assert.equal(call.peer.id, host!.id);
  assert.equal(call.status, 'RINGING');
  assert.equal(match_result, 'FALLBACK');
  const accepted = await post(host!, `/calls/${call.id}/accept`);
  assert.equal(accepted.statusCode, 200, accepted.body);
  assert.equal(accepted.json().call.status, 'CONNECTING');
  assert.ok(accepted.json().call.rtc.token);
});

test('Quick Match prefers any requested language and only falls back when that pool is unavailable', async () => {
  const { caller, hosts: [preferred, fallback] } = await quickFixtures(2);
  await owner.query("UPDATE host_profiles SET languages=ARRAY['kn'] WHERE user_id=$1", [preferred!.id]);
  const result = await quick(caller, ['hi', 'kn']);
  assert.equal(result.statusCode, 200, result.body);
  assert.equal(result.json().call.peer.id, preferred!.id);
  assert.equal(result.json().match_result, 'PREFERRED');
  await cancelQuick(caller, result.json().attempt_id);
  const occupying = await fixture();
  assert.equal((await create(occupying, preferred!)).statusCode, 200);
  const next = await quick(caller, ['kn']);
  assert.equal(next.statusCode, 200, next.body);
  assert.equal(next.json().call.peer.id, fallback!.id);
  assert.equal(next.json().match_result, 'FALLBACK');
});

test('Quick Match does not relax video capability, leases, blocks or admission during fallback', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  await owner.query('UPDATE host_profiles SET video_enabled=false WHERE user_id=$1', [host!.id]);
  const unavailable = await quick(caller, ['kn'], 'video');
  assert.equal(unavailable.statusCode, 409, unavailable.body);
  assert.equal(unavailable.json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
  await owner.query('UPDATE host_profiles SET video_enabled=true WHERE user_id=$1', [host!.id]);
  const video = await quick(caller, [], 'video');
  assert.equal(video.statusCode, 200, video.body);
  assert.equal(video.json().call.mode, 'video');
  assert.equal(video.json().match_result, 'ANY');
  const accepted = await post(host!, `/calls/${video.json().call.id}/accept`);
  assert.equal(accepted.statusCode, 200, accepted.body);
  assert.ok(accepted.json().call.rtc.token);
  await cancelQuick(caller, video.json().attempt_id);
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 second',background_until=NULL WHERE user_id=$1", [host!.id]);
  assert.equal((await quick(caller)).json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()+interval '5 minutes' WHERE user_id=$1", [host!.id]);
  for (const [actor, target] of [[caller, host!], [host!, caller]]) {
    assert.equal((await post(actor, '/blocks', { user_id: target.id })).statusCode, 200);
    assert.equal((await quick(caller)).json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
    await app.inject({ method: 'DELETE', url: `/v1/blocks/${target.id}`, headers: actor.headers });
  }
  settings.accounts.delete(host!.id);
  assert.equal((await quick(caller)).json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
});

test('Quick Match concurrent retries create one reservation and one incoming intent', async () => {
  const { caller } = await quickFixtures(3);
  const key = randomUUID();
  const responses = await Promise.all(Array.from({ length: 8 }, () => quick(caller, ['en'], 'voice', key)));
  for (const response of responses) assert.equal(response.statusCode, 200, response.body);
  assert.equal(new Set(responses.map((r) => r.json().call.id)).size, 1);
  const call = responses[0]!.json().call;
  assert.equal((await owner.query('SELECT * FROM call_participants WHERE call_id=$1', [call.id])).rowCount, 2);
  assert.equal((await owner.query("SELECT * FROM call_push_deliveries WHERE call_id=$1 AND event='incoming'", [call.id])).rowCount, 1);
  assert.equal((await quick(caller, [], 'voice', key)).json().error.code, 'IDEMPOTENCY_CONFLICT');
});

test('Quick Match simultaneous callers cannot claim the same host', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  const other = await fixture();
  const responses = await Promise.all([quick(caller), quick(other)]);
  assert.deepEqual(responses.map((r) => r.statusCode).sort(), [200, 409]);
  assert.equal((await owner.query('SELECT * FROM call_participants WHERE user_id=$1', [host!.id])).rowCount, 1);
  const winner = responses.find((r) => r.statusCode === 200)!;
  const actor = winner === responses[0] ? caller : other;
  assert.equal((await quick(actor)).json().error.code, 'CALL_ALREADY_IN_CALL');
});

test('Quick Match cancellation before start is durable and session-owned', async () => {
  const { caller } = await quickFixtures();
  const id = randomUUID();
  assert.equal((await cancelQuick(caller, id)).statusCode, 200);
  assert.equal((await quick(caller, [], 'voice', id)).json().error.code, 'QUICK_MATCH_CANCELLED');
  assert.equal((await owner.query('SELECT * FROM call_participants WHERE user_id=$1', [caller.id])).rowCount, 0);
  const stranger = await fixture();
  assert.equal((await cancelQuick(stranger, id)).statusCode, 200);
  assert.equal((await owner.query('SELECT * FROM quick_match_attempts WHERE attempt_id=$1', [id])).rowCount, 2);
});

test('Quick Match racing cancellation leaves no abandoned ring or reservation', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  const id = randomUUID();
  const [started, cancelled] = await Promise.all([quick(caller, [], 'voice', id), cancelQuick(caller, id)]);
  assert.equal(cancelled.statusCode, 200, cancelled.body);
  assert.ok([200, 409].includes(started.statusCode), started.body);
  assert.equal((await owner.query('SELECT * FROM call_participants WHERE user_id IN ($1,$2)', [caller.id, host!.id])).rowCount, 0);
  assert.equal((await quick(caller, [], 'voice', id)).json().error.code, 'QUICK_MATCH_CANCELLED');
  assert.equal((await cancelQuick(caller, id)).statusCode, 200);
});

test('Quick Match retries no-host outcomes consistently and validates language codes', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  await owner.query('UPDATE host_profiles SET voice_enabled=false WHERE user_id=$1', [host!.id]);
  const id = randomUUID();
  assert.equal((await quick(caller, [], 'voice', id)).json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
  await owner.query('UPDATE host_profiles SET voice_enabled=true WHERE user_id=$1', [host!.id]);
  assert.equal((await quick(caller, [], 'voice', id)).json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
  assert.equal((await quick(caller, ['Kannada'])).statusCode, 422);
  assert.equal((await quick(caller, ['kn', 'kn'])).statusCode, 422);
  assert.equal((await quick(caller, ['en'])).statusCode, 200);
});

test('Quick Match rechecks changed host languages inside the call transaction', async () => {
  const { caller, hosts: [first, second] } = await quickFixtures(2);
  await owner.query("UPDATE host_profiles SET languages=ARRAY['kn'] WHERE user_id IN ($1,$2)", [first!.id, second!.id]);
  const repository = app.get(PrismaCallsRepository);
  const original = repository.createInTransaction.bind(repository);
  let changed = false;
  repository.createInTransaction = async (tx, actor, hostId, key, mode, languages, retryExisting) => {
    if (!changed) {
      changed = true;
      await owner.query("UPDATE host_profiles SET languages=ARRAY['en'] WHERE user_id=$1", [hostId]);
    }
    return original(tx, actor, hostId, key, mode, languages, retryExisting);
  };
  try {
    const matched = await quick(caller, ['kn']);
    assert.equal(matched.statusCode, 200, matched.body);
    assert.equal(matched.json().match_result, 'PREFERRED');
    const { rows: [profile] } = await owner.query('SELECT languages FROM host_profiles WHERE user_id=$1', [matched.json().call.peer.id]);
    assert.deepEqual(profile.languages, ['kn']);
  } finally { repository.createInTransaction = original; }
});


test('Quick Match retention preserves live calls and removes old terminal attempt keys', async () => {
  const { caller } = await quickFixtures();
  const result = await quick(caller);
  assert.equal(result.statusCode, 200, result.body);
  const id = result.json().attempt_id;
  await owner.query("UPDATE quick_match_attempts SET created_at=clock_timestamp()-interval '8 days' WHERE attempt_id=$1", [id]);
  assert.equal(await purgeQuickMatchAttempts(owner), 0);
  assert.equal((await cancelQuick(caller, id)).statusCode, 200);
  assert.equal(await purgeQuickMatchAttempts(owner), 1);
});


test('Quick Match does not reuse a direct-call key for a different operation', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  const id = randomUUID();
  const direct = await create(caller, host!, id);
  assert.equal(direct.statusCode, 200, direct.body);
  assert.equal((await post(caller, `/calls/${direct.json().call.id}/end`, { reason: 'CANCELLED' })).statusCode, 200);
  const matched = await quick(caller, [], 'voice', id);
  assert.equal(matched.statusCode, 409, matched.body);
  assert.equal(matched.json().error.code, 'IDEMPOTENCY_CONFLICT');
});


test('Quick Match candidate queries stay inside admission and handle dense, single and empty pools', async () => {
  const { caller, hosts } = await quickFixtures(3);
  const matching = app.get(QuickMatchService) as unknown as {
    candidates(actor: {userId:string;sessionId:string;deviceId:string}, mode:'voice', languages:string[], excluded:string[]): Promise<{id:string}[]>;
  };
  const database = app.get(Database) as unknown as { $queryRaw(query: Prisma.Sql): Promise<unknown> };
  const originalQuery = database.$queryRaw;
  const execute = originalQuery.bind(database);
  let captured: Prisma.Sql | undefined;
  database.$queryRaw = async (query) => {
    if (query.sql?.includes('ORDER BY random()')) captured = query;
    return execute(query);
  };
  const samples: object[] = [];
  try {
    for (const count of [3, 1, 0]) {
      for (const [i, host] of hosts.entries()) {
        await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()+($2::int*interval '1 minute'),background_until=NULL WHERE user_id=$1", [host.id, i<count ? 5 : -1]);
      }
      const durations: number[] = [];
      for (let sample = 0; sample < 20; sample++) {
        const before = performance.now();
        const rows = await matching.candidates({userId:caller.id,sessionId:caller.session,deviceId:caller.device}, 'voice', [], []);
        durations.push(performance.now()-before);
        assert.equal(rows.length, count);
        assert.ok(rows.every((row) => hosts.slice(0,count).some((host) => host.id===row.id)));
      }
      assert.ok(captured);
      const plan = await execute(Prisma.sql`EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ${captured}`);
      durations.sort((a,b)=>a-b);
      samples.push({available:count,admitted_hosts:3,samples:durations.length,median_ms:durations[10],p95_ms:durations[18],plan});
    }
  } finally { database.$queryRaw = originalQuery; }
  if (process.env.DILKI_QUICK_MATCH_BENCH_OUT) {
    await writeFile(process.env.DILKI_QUICK_MATCH_BENCH_OUT, JSON.stringify(samples,null,2));
  }
});

test('Quick Match cancellation survives failure after the durable tombstone commits', async () => {
  for (const recoverByAcceptance of [false, true]) {
    const { caller, hosts: [host] } = await quickFixtures();
    const matched = await quick(caller);
    assert.equal(matched.statusCode, 200, matched.body);
    const id = matched.json().attempt_id, callId = matched.json().call.id;
    const original = calls.cancelOutbound.bind(calls);
    calls.cancelOutbound = async () => { throw new Error('Controlled outage after cancellation commit'); };
    try {
      assert.equal((await cancelQuick(caller, id)).statusCode, 500);
    } finally { calls.cancelOutbound = original; }
    if (recoverByAcceptance) {
      const response = await post(host!, `/calls/${callId}/accept`);
      assert.equal(response.statusCode, 200, response.body);
      assert.equal(response.json().call.status, 'ENDED');
      assert.equal(response.json().call.end_reason, 'CANCELLED');
    } else {
      await calls.sweep();
      assert.equal((await get(caller, `/calls/${callId}`)).json().call.status, 'ENDED');
    }
    assert.equal((await owner.query('SELECT * FROM call_participants WHERE call_id=$1', [callId])).rowCount, 0);
  }
});


test('Quick Match still uses the sole host as fallback when its languages change during selection', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  await owner.query("UPDATE host_profiles SET languages=ARRAY['kn'] WHERE user_id=$1", [host!.id]);
  const repository = app.get(PrismaCallsRepository);
  const original = repository.createInTransaction.bind(repository);
  let changed = false;
  repository.createInTransaction = async (tx, actor, hostId, key, mode, languages, retryExisting) => {
    if (!changed) {
      changed = true;
      await owner.query("UPDATE host_profiles SET languages=ARRAY['hi'] WHERE user_id=$1", [hostId]);
    }
    return original(tx, actor, hostId, key, mode, languages, retryExisting);
  };
  try {
    const response = await quick(caller, ['kn']);
    assert.equal(response.statusCode, 200, response.body);
    assert.equal(response.json().call.peer.id, host!.id);
    assert.equal(response.json().match_result, 'FALLBACK');
  } finally { repository.createInTransaction = original; }
});


test('Quick Match caller snapshots retain fallback metadata across active and direct recovery', async () => {
  const { caller, hosts: [host] } = await quickFixtures();
  const response = await quick(caller, ['kn']);
  assert.equal(response.statusCode, 200, response.body);
  const { call, attempt_id } = response.json();
  for (const path of ['/calls/active', `/calls/${call.id}`]) {
    const recovered = await get(caller, path);
    assert.equal(recovered.statusCode, 200, recovered.body);
    assert.equal(recovered.json().call.quick_match_attempt_id, attempt_id);
    assert.equal(recovered.json().call.match_result, 'FALLBACK');
    validateCallSnapshot(recovered.json().call);
  }
  const incoming = await get(host!, '/calls/active');
  assert.equal(incoming.json().call.quick_match_attempt_id, null);
  assert.equal(incoming.json().call.match_result, null);
  validateCallSnapshot(incoming.json().call);
  await post(host!, `/calls/${call.id}/decline`);
  const retry = await quick(caller, ['kn'], 'voice', attempt_id);
  assert.equal(retry.statusCode, 200, retry.body);
  assert.equal(retry.json().call.status, 'ENDED');
  assert.equal(retry.json().call.id, call.id);
});

test('direct calls do not acquire Quick Match metadata', async () => {
  const { caller, call } = await newCall();
  const recovered = await get(caller, `/calls/${call.id}`);
  assert.equal(recovered.statusCode, 200, recovered.body);
  assert.equal(recovered.json().call.quick_match_attempt_id, null);
  assert.equal(recovered.json().call.match_result, null);
  validateCallSnapshot(recovered.json().call);
});

test('paid test call holds funds, charges verified seconds once and never backbills reconnect gaps',async()=>{
 const caller=await fixture(),host=await fixture('HOST'),wallet=app.get(WalletService);
 const previous=wallet.env.values.WALLET_ENABLED;
 wallet.env.values.WALLET_ENABLED='true';wallet.accounts.add(caller.id);wallet.accounts.add(host.id);
 let id:string|undefined;
 try{
  const pricing=await wallet.pricing();
  await app.get(Database).$transaction(tx=>wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',100,`fixture:${caller.id}`,'RECHARGE',caller.id,pricing.id));
  const started=await create(caller,host);
  assert.equal(started.statusCode,200,started.body);id=started.json().call.id;
  assert.equal(started.json().call.billing_mode,'PAID_TEST');assert.equal(started.json().call.rate_per_minute,1);
  assert.equal((await wallet.balance(caller.id)).reserved_subunits,25);
  assert.equal((await post(host,`/calls/${id}/accept`)).statusCode,200);
  const row=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[id])).rows[0];
  media.set(row.room_name,[{identity:caller.id,audio:true},{identity:host.id,audio:true}]);
  await get(caller,`/calls/${id}`);
  assert.equal((await wallet.balance(caller.id)).balance_subunits,100);
  assert.equal((await post(caller,`/calls/${id}/media-state`,{ready:true,video_ready:false})).statusCode,200);
  assert.equal((await post(host,`/calls/${id}/media-state`,{ready:true,video_ready:false})).statusCode,200);
  await owner.query("UPDATE call_billing_states SET last_observed_at=clock_timestamp()-interval '1100 milliseconds' WHERE call_id=$1",[id]);
  const reads=await Promise.all([get(caller,`/calls/${id}`),get(caller,`/calls/${id}`)]);
  for(const r of reads)assert.equal(r.statusCode,200,r.body);
  assert.equal((await wallet.balance(caller.id)).balance_subunits,95);
  assert.equal((await wallet.account(app.get(Database),host.id,'EARNINGS','INR_PAISE')).balance,2n);
  const pendingEarnings=await get(host,'/host/wallet');
  assert.equal(pendingEarnings.statusCode,200,pendingEarnings.body);
  assert.equal(pendingEarnings.json().pending_paise,2);
  assert.equal(pendingEarnings.json().approved_paise,0);
  media.set(row.room_name,[]);await get(caller,`/calls/${id}`);
  await owner.query("UPDATE call_billing_states SET last_observed_at=clock_timestamp()-interval '8 seconds' WHERE call_id=$1",[id]);
  media.set(row.room_name,[{identity:caller.id,audio:true},{identity:host.id,audio:true}]);await get(caller,`/calls/${id}`);
  assert.equal((await wallet.balance(caller.id)).balance_subunits,95);
  const ended=await post(caller,`/calls/${id}/end`,{reason:'HUNG_UP'});
  assert.equal(ended.statusCode,200,ended.body);
  assert.equal((await wallet.balance(caller.id)).reserved_subunits,0);
  const approvedEarnings=await get(host,'/host/wallet');
  assert.equal(approvedEarnings.json().pending_paise,0);
  assert.equal(approvedEarnings.json().approved_paise,2);
  const summary=await get(caller,`/calls/${id}/summary`);assert.equal(summary.statusCode,200,summary.body);
  assert.equal(summary.json().summary.diamonds_spent,5);assert.equal(summary.json().summary.earnings_paise,2);
 }finally{
  if(id)await post(caller,`/calls/${id}/end`,{reason:'HUNG_UP'});
  if(previous===undefined)delete wallet.env.values.WALLET_ENABLED;else wallet.env.values.WALLET_ENABLED=previous;
  wallet.accounts.delete(caller.id);wallet.accounts.delete(host.id);
 }
});

test('server pricing covers all funds, retains prepaid seconds and settles verified hangup time',async()=>{
 const wallet=app.get(WalletService),previous=wallet.env.values.WALLET_ENABLED;
 const original=await wallet.pricing(),next=randomUUID();
 const client=await owner.connect();
 try{
  await client.query('BEGIN');
  await client.query('UPDATE wallet_pricing_versions SET active=false WHERE id=$1',[original.id]);
  await client.query(`INSERT INTO wallet_pricing_versions(id,version,subunits_per_diamond,voice_subunits_per_minute,video_subunits_per_minute,
   voice_host_paise_per_minute,video_host_paise_per_minute,message_subunits,message_host_paise,free_messages,introductions,
   billing_policy,messages_per_block,active)
   VALUES($1,(SELECT max(version)+1 FROM wallet_pricing_versions),300,3000,18000,148,700,300,10,10,10,'WHOLE_DIAMOND_SECONDS',4,true)`,[next]);
  await client.query('COMMIT');
 }catch(error){await client.query('ROLLBACK');throw error;}finally{client.release();}
 wallet.env.values.WALLET_ENABLED='true';
 const admitted:string[]=[],started:{caller:Fixture;id:string}[]=[];
 try{
  for(const mode of ['voice','video'] as const){
   const caller=await fixture(),host=await fixture('HOST');
   wallet.accounts.add(caller.id);wallet.accounts.add(host.id);admitted.push(caller.id,host.id);
   await app.get(Database).$transaction(tx=>wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',300,`whole:${caller.id}`,'RECHARGE',caller.id,next));
   assert.equal((await wallet.pricingForService(caller.id,mode)).id,next);
   const created=await post(caller,'/calls',{host_id:host.id,mode,pricing_version:next},{'idempotency-key':randomUUID()});
   assert.equal(created.statusCode,200,created.body);
   const id=created.json().call.id as string;started.push({caller,id});
   assert.equal(created.json().call.rate_per_minute,mode==='voice'?10:60);
   assert.equal((await wallet.balance(caller.id)).reserved_subunits,300);
   const accepted=await post(host,`/calls/${id}/accept`);assert.equal(accepted.statusCode,200,accepted.body);
   const row=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[id])).rows[0];
   media.set(row.room_name,[{identity:caller.id,audio:true,video:mode==='video'},{identity:host.id,audio:true,video:mode==='video'}]);
   await post(caller,`/calls/${id}/media-state`,{ready:true,video_ready:mode==='video'});
   await post(host,`/calls/${id}/media-state`,{ready:true,video_ready:mode==='video'});
   const seconds=mode==='voice'?6:1;
   for(let second=1;second<=seconds;second++){
    await owner.query("UPDATE call_billing_states SET billable_ms=charged_seconds*1000,last_observed_at=clock_timestamp()-interval '1100 milliseconds' WHERE call_id=$1",[id]);
    const response=await get(caller,`/calls/${id}`);assert.equal(response.statusCode,200,response.body);
    const balance=await wallet.balance(caller.id);assert.equal(balance.balance_subunits,0);
    if(second<seconds){
     assert.equal(response.json().call.status,'ACTIVE');
     assert(response.json().call.billing.funded_until);
    }else{
     assert.equal(response.json().call.status,'ENDED');
     assert.equal(response.json().call.end_reason,'BALANCE_EXHAUSTED');
     assert.equal(balance.reserved_subunits,0);
    }
   }
   const charged=(await owner.query('SELECT charged_subunits,host_earned_paise FROM call_billing_states WHERE call_id=$1',[id])).rows[0];
   assert.equal(charged.charged_subunits,'300');
   assert.equal(charged.host_earned_paise,mode==='voice'?'14':'11');
   const financial=(await owner.query('SELECT COALESCE(sum(charged_subunits),0)::text AS charged,COALESCE(sum(seconds),0)::text AS seconds,bool_and(charged_subunits%300=0) AS whole FROM call_usage_charges WHERE call_id=$1',[id])).rows[0];
   assert.deepEqual(financial,{charged:'300',seconds:String(seconds),whole:true});
   await get(caller,`/calls/${id}`);assert.equal((await wallet.balance(caller.id)).balance_subunits,0);
  }
  for(const mode of ['voice','video'] as const){
   const caller=await fixture(),host=await fixture('HOST');
   wallet.accounts.add(caller.id);wallet.accounts.add(host.id);admitted.push(caller.id,host.id);
   await app.get(Database).$transaction(tx=>wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',36000,`minute:${caller.id}`,'RECHARGE',caller.id,original.id));
   const created=await post(caller,'/calls',{host_id:host.id,mode,pricing_version:original.id},{'idempotency-key':randomUUID()});
   assert.equal(created.statusCode,200,created.body);
   const id=created.json().call.id as string;started.push({caller,id});
   assert.equal(created.json().call.billing.pricing_version,next,'A stale client quote cannot choose a cheaper tariff');
   assert.equal((await post(host,`/calls/${id}/accept`)).statusCode,200);
   const room=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[id])).rows[0].room_name;
   media.set(room,[{identity:caller.id,audio:true,video:mode==='video'},{identity:host.id,audio:true,video:mode==='video'}]);
   await get(caller,`/calls/${id}`);
   for(let second=1;second<60;second++){
    await owner.query("UPDATE call_billing_states SET billable_ms=charged_seconds*1000,last_observed_at=clock_timestamp()-interval '1001 milliseconds' WHERE call_id=$1",[id]);
    assert.equal((await get(caller,`/calls/${id}`)).statusCode,200);
   }
   await owner.query("UPDATE call_billing_states SET billable_ms=charged_seconds*1000,last_observed_at=clock_timestamp()-interval '1001 milliseconds' WHERE call_id=$1",[id]);
   // The app leaves RTC before its end request; a recent verified interval still needs closing.
   media.set(room,[]);
   const ended=await post(caller,`/calls/${id}/end`,{reason:'HUNG_UP'});
   assert.equal(ended.statusCode,200,ended.body);
   assert.equal(ended.json().call.billing.billable_seconds,60,'Hangup must settle the final verified second');
   assert.equal(ended.json().call.billing.charged_subunits,mode==='voice'?3000:18000);
   assert.equal((await wallet.balance(caller.id)).balance_subunits,mode==='voice'?33000:18000);
   assert.equal((await wallet.balance(caller.id)).reserved_subunits,0);
   const repeat=await post(caller,`/calls/${id}/end`,{reason:'HUNG_UP'});
   assert.equal(repeat.json().call.billing.charged_subunits,ended.json().call.billing.charged_subunits);
  }
  const caller=await fixture(),host=await fixture('HOST');
  wallet.accounts.add(caller.id);wallet.accounts.add(host.id);admitted.push(caller.id,host.id);
  await app.get(Database).$transaction(async tx=>{
   await wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',100,`legacy:${caller.id}`,'RECHARGE',caller.id,original.id);
   await wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',600,`new:${caller.id}`,'RECHARGE',caller.id,next);
  });
  assert.equal((await wallet.pricingForService(caller.id,'voice')).id,next);
  await owner.query('UPDATE host_profiles SET voice_enabled=true,video_enabled=true WHERE user_id=$1',[host.id]);
  const listed=await get(caller,'/hosts?category=POPULAR');
  assert.equal(listed.statusCode,200,listed.body);
  const card=listed.json().items.find((item:{id:string})=>item.id===host.id);
  assert(card,'The current host must appear in discovery');
  assert.equal(card.voice_rate,10,'Host cards must show the current published voice price');
  assert.equal(card.video_rate,60,'Host cards must show the current published video price');
  const profile=await get(caller,`/hosts/${host.id}`);
  assert.equal(profile.statusCode,200,profile.body);
  assert.equal(profile.json().voice_rate,10);
  assert.equal(profile.json().video_rate,60);
  const quote=await get(caller,'/wallet/pricing?mode=voice');
  assert.equal(quote.statusCode,200,quote.body);
  assert.equal(quote.json().pricing_version,next);
  assert.equal(quote.json().voice_rate,10,'All wallets must use published pricing');
  const legacy=await post(caller,'/calls',{host_id:host.id,mode:'voice',pricing_version:original.id},{'idempotency-key':randomUUID()});
  assert.equal(legacy.statusCode,200,legacy.body);
  const id=legacy.json().call.id as string;started.push({caller,id});
  assert.equal(legacy.json().call.rate_per_minute,10);
  assert.equal((await post(host,`/calls/${id}/accept`)).statusCode,200);
  const room=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[id])).rows[0];
  media.set(room.room_name,[{identity:caller.id,audio:true},{identity:host.id,audio:true}]);
  await get(caller,`/calls/${id}`);
  await owner.query("UPDATE call_billing_states SET billable_ms=charged_seconds*1000,last_observed_at=clock_timestamp()-interval '1100 milliseconds' WHERE call_id=$1",[id]);
  const observed=await get(caller,`/calls/${id}`);assert.equal(observed.statusCode,200,observed.body);
  const funds=await wallet.balance(caller.id);
  assert.equal(funds.balance_subunits,400);assert.equal(funds.legacy_balance_subunits,0);assert.equal(funds.new_balance_subunits,400);
 }finally{
  for(const {caller,id} of started)await post(caller,`/calls/${id}/end`,{reason:'HUNG_UP'});
  for(const id of admitted)wallet.accounts.delete(id);
  if(previous===undefined)delete wallet.env.values.WALLET_ENABLED;else wallet.env.values.WALLET_ENABLED=previous;
  const restore=await owner.connect();
  try{
   await restore.query('BEGIN');
   await restore.query('UPDATE wallet_pricing_versions SET active=false WHERE id=$1',[next]);
   await restore.query('UPDATE wallet_pricing_versions SET active=true WHERE id=$1',[original.id]);
   await restore.query('COMMIT');
  }catch(error){await restore.query('ROLLBACK');throw error;}finally{restore.release();}
 }
});

test('admin publication audits prices, preserves an active call and prices the next call on the server',async()=>{
 const caller=await fixture(),host=await fixture('HOST'),wallet=app.get(WalletService);
 const original=await wallet.pricing(),flag=wallet.env.values.WALLET_ENABLED,adminId=randomUUID();
 wallet.env.values.WALLET_ENABLED='true';wallet.accounts.add(caller.id);wallet.accounts.add(host.id);
 let active:string|undefined,next:string|undefined;
 try{
  await owner.query("INSERT INTO admins(id,email,name,password_hash) VALUES($1,$2,'Pricing test','unusable-test-hash')",[adminId,adminId+'@example.test']);
  await app.get(Database).$transaction(tx=>wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',36000,`publication:${caller.id}`,'RECHARGE',caller.id,original.id));
  const first=await create(caller,host);assert.equal(first.statusCode,200,first.body);active=first.json().call.id;
  await post(host,`/calls/${active}/accept`);
  const room=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[active])).rows[0].room_name;
  media.set(room,[{identity:caller.id,audio:true},{identity:host.id,audio:true}]);
  await get(caller,`/calls/${active}`);
  const commerce=new CommerceController({pool:owner} as AdminDatabase);
  const request={admin:{id:adminId,finance_read:true,pricing_write:true}} as AdminRequest;
  const bundles=(await owner.query('SELECT code,name,amount_paise,credited_subunits FROM wallet_bundles WHERE pricing_version_id=$1',[original.id])).rows.map(b=>({...b,amount_paise:Number(b.amount_paise),credited_subunits:Number(b.credited_subunits)}));
  const body={previous_version:original.id,reason:'Regression: new call prices, active call snapshot',voice_subunits_per_minute:3000,video_subunits_per_minute:18000,
   voice_host_paise_per_minute:148,video_host_paise_per_minute:700,message_subunits:5,message_host_paise:2,free_messages:10,messages_per_block:1,bundles};
  next=(await commerce.publish(request,body)).pricing_version;
  await assert.rejects(commerce.publish(request,body),/WALLET_PRICING_CHANGED/);
  const unchanged=await get(caller,`/calls/${active}`);
  assert.equal(unchanged.json().call.rate_per_minute,1);assert.equal(unchanged.json().call.video_rate_per_minute,3);
  assert.equal(unchanged.json().call.billing.pricing_version,original.id);
  await post(caller,`/calls/${active}/end`,{reason:'HUNG_UP'});
  const second=await post(caller,'/calls',{host_id:host.id,mode:'video',pricing_version:randomUUID()},{'idempotency-key':randomUUID()});
  assert.equal(second.statusCode,200,second.body);active=second.json().call.id;
  assert.equal(second.json().call.rate_per_minute,60);assert.equal(second.json().call.billing.pricing_version,next);
  const audit=(await owner.query("SELECT actor_id,reason,payload FROM commercial_audit_events WHERE action='PRICING_PUBLISHED' AND target_id=$1",[next])).rows;
  assert.equal(audit.length,1);assert.equal(audit[0].actor_id,adminId);assert.equal(audit[0].reason,body.reason);assert.equal(audit[0].payload.previous_version,original.id);
 }finally{
  if(active)await post(caller,`/calls/${active}/end`,{reason:'HUNG_UP'});
  if(next)await owner.query('UPDATE wallet_pricing_versions SET active=false WHERE id=$1',[next]);
  await owner.query('UPDATE wallet_pricing_versions SET active=true WHERE id=$1',[original.id]);
  if(flag===undefined)delete wallet.env.values.WALLET_ENABLED;else wallet.env.values.WALLET_ENABLED=flag;
  wallet.accounts.delete(caller.id);wallet.accounts.delete(host.id);
 }
});

test('paid voice and video stop at funded seconds and hide caller balances from hosts',async()=>{
 for(const mode of ['voice','video'] as const){
  const caller=await fixture(),host=await fixture('HOST'),wallet=app.get(WalletService);
  const previous=wallet.env.values.WALLET_ENABLED;
  wallet.env.values.WALLET_ENABLED='true';wallet.accounts.add(caller.id);wallet.accounts.add(host.id);
  let id:string|undefined;
  try{
   const pricing=await wallet.pricing(),rate=mode==='voice'?5:15,hostRate=mode==='voice'?2n:6n;
   await app.get(Database).$transaction(tx=>wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',rate,`cutoff:${caller.id}`,'RECHARGE',caller.id,pricing.id));
   const created=await post(caller,'/calls',{host_id:host.id,mode,pricing_version:pricing.id},{'idempotency-key':randomUUID()});
   assert.equal(created.statusCode,200,created.body);id=created.json().call.id;
   await post(host,`/calls/${id}/accept`);
   const row=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[id])).rows[0];
   media.set(row.room_name,[{identity:caller.id,audio:true,video:mode==='video'},{identity:host.id,audio:true,video:mode==='video'}]);
   await post(caller,`/calls/${id}/media-state`,{ready:true,video_ready:mode==='video'});
   const hostState=await post(host,`/calls/${id}/media-state`,{ready:true,video_ready:mode==='video'});
   assert.equal(hostState.statusCode,200,hostState.body);
   for(const key of ['balance_subunits','reserved_subunits','spendable_subunits','legacy_balance_subunits','new_balance_subunits','seconds_left'])assert.equal(hostState.json().call.billing[key],undefined);
   await owner.query("UPDATE call_billing_states SET last_observed_at=clock_timestamp()-interval '1100 milliseconds' WHERE call_id=$1",[id]);
   const ended=await get(caller,`/calls/${id}`);assert.equal(ended.statusCode,200,ended.body);
   assert.equal(ended.json().call.status,'ENDED');assert.equal(ended.json().call.end_reason,'BALANCE_EXHAUSTED');
   assert.equal(ended.json().call.rtc,null);assert(closed.includes(row.room_name));assert.equal(media.has(row.room_name),false);
   assert.equal((await owner.query('SELECT count(*)::int n FROM call_participants WHERE call_id=$1',[id])).rows[0].n,0);
   const balance=await wallet.balance(caller.id);assert.equal(balance.balance_subunits,0);assert.equal(balance.reserved_subunits,0);
   assert.equal((await wallet.account(app.get(Database),host.id,'EARNINGS','INR_PAISE')).balance,hostRate);
   await get(caller,`/calls/${id}`);assert.equal((await wallet.balance(caller.id)).balance_subunits,0);
  }finally{
   if(id)await post(caller,`/calls/${id}/end`,{reason:'HUNG_UP'});
   if(previous===undefined)delete wallet.env.values.WALLET_ENABLED;else wallet.env.values.WALLET_ENABLED=previous;
   wallet.accounts.delete(caller.id);wallet.accounts.delete(host.id);
  }
 }
});

test('paid media bills from provider tracks even without or with false client acknowledgements',async()=>{
 const caller=await fixture(),host=await fixture('HOST'),wallet=app.get(WalletService),previous=wallet.env.values.WALLET_ENABLED;
 wallet.env.values.WALLET_ENABLED='true';wallet.accounts.add(caller.id);wallet.accounts.add(host.id);
 try{
  const pricing=await wallet.pricing();
  await app.get(Database).$transaction(tx=>wallet.post(tx,caller.id,'SPENDING','DIAMOND_SUBUNIT',100,`authoritative:${caller.id}`,'RECHARGE',caller.id,pricing.id));
  const created=await post(caller,'/calls',{host_id:host.id,mode:'voice',pricing_version:pricing.id},{'idempotency-key':randomUUID()});
  assert.equal(created.statusCode,200,created.body);const id=created.json().call.id;
  await post(host,`/calls/${id}/accept`);
  const room=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[id])).rows[0].room_name;
  media.set(room,[{identity:caller.id,audio:true},{identity:host.id,audio:true}]);
  assert.equal((await get(caller,`/calls/${id}`)).json().call.status,'ACTIVE');
  await owner.query("UPDATE call_billing_states SET last_observed_at=clock_timestamp()-interval '1100 milliseconds' WHERE call_id=$1",[id]);
  await get(caller,`/calls/${id}`);
  assert.equal((await wallet.balance(caller.id)).balance_subunits,95);
  await post(caller,`/calls/${id}/media-state`,{ready:false,video_ready:false});
  await post(host,`/calls/${id}/media-state`,{ready:false,video_ready:false});
  await owner.query("UPDATE call_billing_states SET last_observed_at=clock_timestamp()-interval '1100 milliseconds' WHERE call_id=$1",[id]);
  await get(caller,`/calls/${id}`);
  assert.equal((await wallet.balance(caller.id)).balance_subunits,90);
  assert.equal((await wallet.account(app.get(Database),host.id,'EARNINGS','INR_PAISE')).balance,4n);
 }finally{wallet.env.values.WALLET_ENABLED=previous;wallet.accounts.delete(caller.id);wallet.accounts.delete(host.id);}
});

test('free and paid test pools cannot pair in either direction',async()=>{
 const freeUser=await fixture(),freeHost=await fixture('HOST'),paidUser=await fixture(),paidHost=await fixture('HOST'),wallet=app.get(WalletService),previous=wallet.env.values.WALLET_ENABLED;
 wallet.env.values.WALLET_ENABLED='true';wallet.accounts.add(paidUser.id);wallet.accounts.add(paidHost.id);
 try{
  expectError(await create(freeUser,paidHost),409,'CALL_HOST_UNAVAILABLE');
  expectError(await create(paidUser,freeHost),409,'CALL_HOST_UNAVAILABLE');
  settings.accounts.delete(paidUser.id);settings.accounts.delete(paidHost.id);
  assert(settings.samePool(paidUser.id,paidHost.id));
  assert(!settings.samePool(freeUser.id,paidHost.id));
 }finally{wallet.env.values.WALLET_ENABLED=previous;wallet.accounts.delete(paidUser.id);wallet.accounts.delete(paidHost.id);}
});

test('wallet-only chat accounts can open, send, list requests, count unread and receive events',async()=>{
 const user=await fixture(),host=await fixture('HOST'),free=await fixture(),wallet=app.get(WalletService),chat=app.get(ChatConfig),previous=wallet.env.values.WALLET_ENABLED;
 wallet.env.values.WALLET_ENABLED='true';wallet.accounts.add(user.id);wallet.accounts.add(host.id);chat.accounts.add(free.id);
 try{
  assert(!chat.accounts.has(user.id));assert(!chat.accounts.has(host.id));
  const opened=await post(user,'/chats',{host_id:host.id});assert.equal(opened.statusCode,200,opened.body);
  const id=opened.json().meta?.id??opened.json().chat_id??opened.json().id;
  assert(id,opened.body);
  const pricing=await wallet.pricing();
  const sent=await post(user,`/chats/${id}/messages`,{client_msg_id:randomUUID(),text:'Paid admission regression',pricing_version:pricing.id});
  assert.equal(sent.statusCode,200,sent.body);
  const requests=await get(host,'/host/chat-requests');assert.equal(requests.statusCode,200,requests.body);assert.equal(requests.json().items.length,1);
  const inbox=await get(user,'/chats');assert.equal(inbox.statusCode,200,inbox.body);assert.equal(inbox.json().items.length,1);
  const row=(await owner.query('SELECT * FROM users WHERE id=$1',[host.id])).rows[0];
  assert.equal(await app.get(ChatService).unread(row),1);
  assert(await app.get(ChatService).canDeliver(host.id,id,'chat.changed',{}));
  assert.equal((await post(free,'/chats',{host_id:host.id})).statusCode,404);
 }finally{wallet.env.values.WALLET_ENABLED=previous;wallet.accounts.delete(user.id);wallet.accounts.delete(host.id);chat.accounts.delete(free.id);}
});

test('wallet promotion HTTP routes enforce roles, ownership, versions and host earnings access',async t=>{
 const user=await fixture(),other=await fixture(),host=await fixture('HOST'),wallet=app.get(WalletService);
 t.mock.getter(wallet.gateway,'ready',()=>true);
 const previous=wallet.env.values.WALLET_ENABLED,promotions=wallet.env.values.WALLET_PROMOTIONS_ENABLED;
 wallet.env.values.WALLET_ENABLED=wallet.env.values.WALLET_PROMOTIONS_ENABLED='true';
 for(const p of [user,other,host])wallet.accounts.add(p.id);
 try{
  assert.equal((await get(user,'/wallet')).statusCode,200);
  assert.equal((await get(host,'/wallet')).statusCode,403);
  const wheel=await get(user,'/wallet/spin');assert.equal(wheel.statusCode,200,wheel.body);
  assert.equal((await post(user,'/wallet/spin',{version:wheel.json().wheel.version})).statusCode,422);
  const spun=await post(user,'/wallet/spin',{version:wheel.json().wheel.version},{'idempotency-key':randomUUID()});assert.equal(spun.statusCode,200,spun.body);
  const catalog=await get(user,'/wallet/store'),bundle=catalog.json().bundles[0];
  assert.equal((await post(other,'/wallet/recharge-quotes',{bundle_id:bundle.id,reward_id:spun.json().prize.id})).statusCode,409);
  const quote=await post(user,'/wallet/recharge-quotes',{bundle_id:bundle.id,reward_id:spun.json().prize.id});assert.equal(quote.statusCode,200,quote.body);
  assert.equal((await post(other,'/wallet/orders',{quote_id:quote.json().quote.id},{'idempotency-key':randomUUID()})).statusCode,404);
  assert.equal((await get(host,'/host/earnings?range=today')).statusCode,200);
  assert.equal((await get(user,'/host/earnings?range=today')).statusCode,403);
  await owner.query('UPDATE users SET legal_acceptance_required=true WHERE id=ANY($1::uuid[])',[[user.id,host.id]]);
  assert.equal((await get(user,'/wallet/transactions')).statusCode,403);
  assert.equal((await get(host,'/host/wallet')).statusCode,403);
 }finally{wallet.env.values.WALLET_ENABLED=previous;wallet.env.values.WALLET_PROMOTIONS_ENABLED=promotions;for(const p of [user,other,host])wallet.accounts.delete(p.id);}
});

test('raw wallet webhook bodies reject null safely and LiveKit event IDs bind exact evidence',async t=>{
  const wallet=app.get(WalletService);
  t.mock.method(wallet.gateway,'verifyWebhook',()=>true);
  const invalid=await app.inject({method:'POST',url:'/v1/webhooks/razorpay',headers:{'content-type':'application/webhook+json','x-razorpay-signature':'verified','x-razorpay-event-id':'invalid-null'},payload:'null'});
  assert.equal(invalid.statusCode,422,invalid.body);assert.equal(invalid.json().error.code,'PAYMENT_EVIDENCE_INVALID');
  const id=randomUUID();
  const deliver=async(room:string)=>{
    const body=JSON.stringify({id,event:'participant_joined',room:{name:room}});
    const token=await new SignJWT({sha256:createHash('sha256').update(body).digest('base64')}).setProtectedHeader({alg:'HS256'}).setIssuer(settings.rtc!.apiKey).setIssuedAt().setExpirationTime('1m').sign(Buffer.from(secret));
    return app.inject({method:'POST',url:'/v1/webhooks/livekit',headers:{authorization:token,'content-type':'application/webhook+json'},payload:body});
  };
  const first=await deliver('missing-room');assert.equal(first.statusCode,200,first.body);
  assert.equal((await deliver('missing-room')).statusCode,200);
  assert.equal((await deliver('different-room')).statusCode,409);
  assert.equal((await owner.query("SELECT count(*)::int n FROM webhook_events WHERE provider='livekit' AND event_id=$1",[id])).rows[0].n,1);
});

test('outbound cancellation still terminates when acceptance already made the call active', async () => {
  const {caller,host,call}=await newCall();
  await post(host,`/calls/${call.id}/accept`);
  const row=(await owner.query('SELECT room_name FROM call_sessions WHERE id=$1',[call.id])).rows[0];
  media.set(row.room_name,[{identity:caller.id,audio:true},{identity:host.id,audio:true}]);
  assert.equal((await get(caller,`/calls/${call.id}`)).json().call.status,'ACTIVE');
  const ended=await post(caller,`/calls/${call.id}/end`,{reason:'CANCELLED'});
  assert.equal(ended.statusCode,200,ended.body);
  assert.equal(ended.json().call.status,'ENDED');
  assert.equal(ended.json().call.end_reason,'HUNG_UP');
  assert.equal(ended.json().call.rtc,null);
  assert(closed.includes(row.room_name));
});

test('fresh caller-host rings are limited while idempotent recovery remains available', async () => {
  const caller=await fixture(),host=await fixture('HOST');
  let retryKey=randomUUID();
  let lastId='';
  for(let i=0;i<3;i++){
    retryKey=randomUUID();
    const response=await create(caller,host,retryKey);
    assert.equal(response.statusCode,200,response.body);lastId=response.json().call.id;
    assert.equal((await post(caller,`/calls/${lastId}/end`,{reason:'CANCELLED'})).statusCode,200);
  }
  const retry=await create(caller,host,retryKey);
  assert.equal(retry.statusCode,200,retry.body);assert.equal(retry.json().call.id,lastId);
  const denied=await create(caller,host);
  assert.equal(denied.statusCode,429,denied.body);assert.equal(denied.json().error.code,'CALL_RATE_LIMITED');
  assert(Number(denied.headers['retry-after'])>0);
  await owner.query("UPDATE call_sessions SET created_at=clock_timestamp()-interval '61 seconds' WHERE caller_id=$1",[caller.id]);
  assert.equal((await create(caller,host)).statusCode,200);
});


test('public TEST quick match admits fresh paid accounts and still excludes blocked and offline hosts', async () => {
  const changes = {
    APP_ENV: 'test', OTP_PROVIDER: 'two_factor', TWOFACTOR_API_KEY: 'test-provider-key',
    TEST_PUBLIC_ACCESS_ENABLED: 'true', TEST_TEAM_ACCESS_ENABLED: 'false', TEST_TEAM_PHONE_HASHES: '',
    RAZORPAY_KEY_ID: 'rzp_test_publicdemo', RAZORPAY_KEY_SECRET: 'test-provider-secret',
    WALLET_ENABLED: 'true', WALLET_PAID_ACCOUNTS: '', LOCAL_VOICE_CALLS_ENABLED: 'false', LOCAL_VOICE_ACCOUNT_IDS: '',
    LOCAL_CHAT_ENABLED: 'false', LOCAL_CHAT_ACCOUNT_IDS: '', PAYOUTS_MODE: 'disabled',
  };
  const previous = Object.fromEntries(Object.keys(changes).map(key => [key, process.env[key]]));
  await app.close();
  Object.assign(process.env, changes);
  try {
    await wireApplication();
    await owner.query('UPDATE host_profiles SET online_until=NULL,background_until=NULL');
    const caller = await fixture(), target = await fixture('HOST');
    const wallet = app.get(WalletService), pricing = await wallet.pricing();
    assert.equal(wallet.accounts.size, 0);
    assert(wallet.admits(caller.id));
    await app.get(Database).$transaction(tx => wallet.post(tx, caller.id, 'SPENDING', 'DIAMOND_SUBUNIT',
      pricing.subunits_per_diamond * 100n, `public-test:${caller.id}`, 'RECHARGE', caller.id, pricing.id));
    const paidQuick = () => post(caller, '/calls/quick-match', { mode: 'voice', languages: [], pricing_version: pricing.id }, { 'idempotency-key': randomUUID() });
    const response = await paidQuick();
    assert.equal(response.statusCode, 200, response.body);
    assert.equal(response.json().call.peer.id, target.id);
    assert.equal((await post(caller, `/calls/${response.json().call.id}/end`, { reason: 'CANCELLED' })).statusCode, 200);
    await owner.query('INSERT INTO user_blocks(blocker_id,blocked_id) VALUES($1,$2)', [caller.id,target.id]);
    const blocked = await paidQuick();
    assert.equal(blocked.statusCode, 409, blocked.body);
    assert.equal(blocked.json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
    await owner.query('DELETE FROM user_blocks WHERE blocker_id=$1 AND blocked_id=$2', [caller.id,target.id]);
    await owner.query('UPDATE host_profiles SET online_until=NULL,background_until=NULL WHERE user_id=$1', [target.id]);
    const offline = await paidQuick();
    assert.equal(offline.statusCode, 409, offline.body);
    assert.equal(offline.json().error.code, 'QUICK_MATCH_NO_HOSTS_AVAILABLE');
  } finally {
    await app?.close();
    for (const [key, value] of Object.entries(previous)) {
      if (value === undefined) delete process.env[key]; else process.env[key] = value;
    }
    await wireApplication();
  }
});
