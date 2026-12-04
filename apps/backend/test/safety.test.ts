import 'reflect-metadata';
import { before, after, test } from 'node:test';
import assert from 'node:assert/strict';
import { createHash, randomUUID } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { resolve } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { config } from 'dotenv';
import { Pool } from 'pg';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { Ajv2020 } from 'ajv/dist/2020.js';
import addFormats from 'ajv-formats';
import { createApp } from '../src/bootstrap.js';
import { backendRoot } from '../src/platform/config/environment.js';
import { Database } from '../src/platform/database/prisma.service.js';
import { ValkeyClient } from '../src/platform/cache/valkey.client.js';
import { OtpProvider } from '../src/modules/auth/application/ports.js';
import { FakeOtpProvider } from '../src/modules/auth/infrastructure/fake-otp.provider.js';
import { OtpPolicy } from '../src/modules/auth/domain/otp-policy.js';
import { StorageProvider } from '../src/modules/uploads/infrastructure/storage.provider.js';
import { MediaConfig } from '../src/modules/uploads/infrastructure/media-config.js';
import { MediaScanner } from '../src/modules/uploads/infrastructure/media-scanner.js';
import { ProcessVerificationMediaJob } from '../src/modules/verification/jobs/process-verification-media.job.js';
import { reviewHostVerification } from '../scripts/review-host-verification.js';
import { seedLegalSamples } from '../scripts/seed-legal-samples.js';
import { openapi } from '../src/platform/openapi/openapi.js';
import { BlockEvents, InteractionGuard, type BlockCommitted } from '../src/modules/blocks/index.js';

config({ path: resolve(backendRoot, '.env'), quiet: true });
let app: NestFastifyApplication, admin: Pool, owner: Pool, db: Database, redis: ValkeyClient;
let fake: FakeOtpProvider, policy: OtpPolicy;
const databaseName = `dilki_safety_test_${process.pid}`;
const namespace = `safety-test-${randomUUID()}:`;
let created = false,
  nextPhone = 6300000000;
const headers = () => ({ 'x-device-id': randomUUID(), 'x-app-version': '1.0.0+1' });
type Account = { id: string; auth: Record<string, string>; refresh: string; h: Record<string, string> };

const send = (method: 'GET' | 'POST' | 'DELETE', path: string, auth: Record<string, string>, payload?: object) =>
  app.inject({ method, url: '/v1' + path, headers: auth, ...(payload ? { payload } : {}) });
const post = (path: string, payload: object, auth: Record<string, string>) => send('POST', path, auth, payload);
const get = (path: string, auth: Record<string, string>) => send('GET', path, auth);

async function login(): Promise<Account> {
  const phone = '+91' + nextPhone++,
    h = headers();
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(phone));
  assert.equal((await post('/auth/otp/send', { phone }, h)).statusCode, 200);
  const code = fake.outbox.findLast((message) => message.phone === phone)!.code;
  const verified = await post(
    '/auth/otp/verify',
    { phone, code, device: { id: h['x-device-id'], platform: 'ANDROID', app_version: '1.0.0+1' } },
    h,
  );
  assert.equal(verified.statusCode, 200, verified.body);
  const auth = { ...h, authorization: `Bearer ${verified.json().access_token}` };
  const terms = (await app.inject('/v1/legal/terms')).json();
  assert.equal((await post('/legal/accept', { type: 'terms', version: terms.version }, auth)).statusCode, 200);
  const me = await get('/users/me', auth);
  return { id: me.json().id, auth, refresh: verified.json().refresh_token, h };
}

const profile = (nickname: string) => ({
  nickname,
  date_of_birth: '1998-03-12',
  state: 'KA',
  languages: ['hi', 'en'],
});

let nameCounter = 0;
/** A normal user who has finished onboarding. */
async function viewer(): Promise<Account> {
  const user = await login();
  assert.equal((await post('/users/gender', { gender: 'MALE' }, user.auth)).statusCode, 200);
  const saved = await post('/users/profile', { ...profile(`Viewer_${++nameCounter}`), avatar_preset_id: 'v1-male-01' }, user.auth);
  assert.equal(saved.statusCode, 200, saved.body);
  const done = await post('/users/permissions', { camera: false, microphone: false, notifications: false }, user.auth);
  assert.equal(done.statusCode, 200, done.body);
  return user;
}

let clip: Buffer | undefined;
function verificationClip() {
  if (clip) return clip;
  const directory = mkdtempSync(resolve(tmpdir(), 'dilki-safety-fixture-'));
  try {
    const file = resolve(directory, 'recording.mp4');
    execFileSync('ffmpeg', ['-v', 'error', '-f', 'lavfi', '-i', 'color=c=blue:s=1280x720:r=30',
      '-f', 'lavfi', '-i', 'sine=frequency=440:sample_rate=44100', '-t', '15', '-c:v', 'libx264',
      '-preset', 'ultrafast', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-movflags', '+faststart', file],
      { timeout: 30_000, stdio: 'pipe' });
    return (clip = readFileSync(file));
  } finally {
    rmSync(directory, { recursive: true, force: true });
  }
}

/** An approved, activated host that appears in discovery, created through the real onboarding APIs. */
async function host(nickname: string): Promise<Account> {
  const user = await login();
  assert.equal((await post('/users/gender', { gender: 'FEMALE' }, user.auth)).statusCode, 200);
  assert.equal((await post('/users/role', { role: 'HOST' }, user.auth)).statusCode, 200);
  const saved = await post('/users/profile', { ...profile(nickname), avatar_preset_id: 'v1-female-01' }, user.auth);
  assert.equal(saved.statusCode, 200, saved.body);
  const challenge = await get('/verification/challenge?language=en', user.auth);
  assert.equal(challenge.statusCode, 200, challenge.body);
  const bytes = verificationClip();
  const signed = await post('/uploads/sign', { purpose: 'HOST_VERIFICATION_VIDEO', content_type: 'video/mp4',
    size_bytes: bytes.length, sha256: createHash('sha256').update(bytes).digest('hex') }, user.auth);
  assert.equal(signed.statusCode, 201, signed.body);
  const ticket = signed.json(),
    url = new URL(ticket.url);
  assert.equal((await app.inject({ method: 'PUT', url: url.pathname + url.search, headers: ticket.headers, payload: bytes })).statusCode, 204);
  assert.equal((await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth)).statusCode, 202);
  await new ProcessVerificationMediaJob(db, app.get(StorageProvider), new MediaScanner(app.get(MediaConfig))).run();
  const application = await post('/host/verification', { asset_id: ticket.upload_id,
    challenge_id: challenge.json().challenge_id, method: 'VIDEO' }, user.auth);
  assert.equal(application.statusCode, 201, application.body);
  assert.equal((await post('/host/languages', { languages: ['kn', 'en'] }, user.auth)).statusCode, 200);
  await reviewHostVerification(owner, application.json().id, 'safety-reviewer', 'APPROVED');
  const terms = (await get('/host/tutorial', user.auth)).json().terms.version;
  assert.equal((await post('/host/terms/accept', { version: terms }, user.auth)).statusCode, 200);
  return user;
}

const report = (target: string, extra: object = {}) => ({
  target_id: target,
  reason: 'HARASSMENT',
  comment: 'Rude on profile',
  context: { kind: 'PROFILE', id: target },
  evidence_asset_ids: [],
  ...extra,
});
const fileReport = (user: Account, payload: object, key = randomUUID()) =>
  app.inject({ method: 'POST', url: '/v1/reports', headers: { ...user.auth, 'idempotency-key': key }, payload });
const feedIds = async (user: Account) => {
  const feed = await get('/hosts', user.auth);
  assert.equal(feed.statusCode, 200, feed.body);
  return feed.json().items.map((item: { id: string }) => item.id) as string[];
};

before(async () => {
  const migrate = new URL(process.env.MIGRATE_DATABASE_URL!),
    runtime = new URL(process.env.DATABASE_URL!);
  admin = new Pool({ connectionString: migrate.toString() });
  await admin.query(`CREATE DATABASE ${databaseName} OWNER dilki_owner`);
  created = true;
  migrate.pathname = runtime.pathname = '/' + databaseName;
  owner = new Pool({ connectionString: migrate.toString() });
  await owner.query(
    'REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app',
  );
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migrate.toString(),
    DATABASE_URL: runtime.toString(),
    APP_ENV: 'test',
    MEDIA_LOCAL_ROOT: resolve(tmpdir(), databaseName),
    MEDIA_API_BASE_URL: 'http://127.0.0.1:8080/v1',
    MEDIA_PUBLIC_BASE_URL: 'http://127.0.0.1:8080/v1/media',
    MEDIA_STORAGE_DRIVER: 'local',
    MEDIA_SCANNER: 'stub',
    MEDIA_MODERATION: 'stub',
    OTP_PROVIDER: 'fake',
    OTP_TEST_NUMBERS: '',
    APP_CHECK_MODE: 'off',
    HOST: '127.0.0.1',
    REDIS_KEY_PREFIX: namespace,
    PUBLIC_REQUESTS_PER_IP_PER_MIN: '10000',
    PROTECTED_REQUESTS_PER_IP_PER_MIN: '10000',
    AUTH_REQUESTS_PER_USER_PER_MIN: '10000',
    OTP_SEND_PER_IP_PER_H: '10000',
    OTP_SEND_PER_SUBNET_PER_H: '10000',
    OTP_SEND_PER_DEVICE_PER_H: '10000',
    OTP_VERIFY_PER_IP_PER_MIN: '10000',
    OTP_HOURLY_SEND_CAP: '10000',
    OTP_DAILY_SEND_CAP: '10000',
  });
  execFileSync('pnpm', ['exec', 'prisma', 'migrate', 'deploy'], { cwd: backendRoot, env: process.env, stdio: 'pipe' });
  await seedLegalSamples(owner, 'test');
  app = await createApp(false);
  db = app.get(Database);
  redis = app.get(ValkeyClient);
  fake = app.get(OtpProvider);
  policy = app.get(OtpPolicy);
  await redis.connect();
});
after(async () => {
  if (redis) {
    const keys = await redis.redis.keys(namespace + '*');
    if (keys.length) await redis.redis.del(...keys);
  }
  await Promise.all([app?.close(), owner?.end()]);
  await rm(resolve(tmpdir(), databaseName), { recursive: true, force: true });
  try {
    if (created) {
      const deadline = Date.now() + 5000;
      while (true) {
        const { rows: [row] } = await admin.query(
          'SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1',
          [databaseName],
        );
        if (!row.count) break;
        assert(Date.now() < deadline, 'Safety test database connections did not drain');
        await delay(10);
      }
      await admin.query(`DROP DATABASE ${databaseName}`);
    }
  } finally {
    await admin?.end();
  }
});

test('standalone block hides the host from discovery both ways, persists across sessions and unblock restores it', async () => {
  const user = await viewer(),
    target = await host('BlockMe');
  assert((await feedIds(user)).includes(target.id));
  const blocked = await post('/blocks', { user_id: target.id }, user.auth);
  assert.equal(blocked.statusCode, 200, blocked.body);
  assert.equal(blocked.json().user_id, target.id);
  const firstAt = blocked.json().blocked_at;

  assert(!(await feedIds(user)).includes(target.id));
  assert.equal((await get(`/hosts/${target.id}`, user.auth)).statusCode, 404);
  assert.equal((await get(`/hosts/${target.id}/photo`, user.auth)).statusCode, 404);
  assert.deepEqual((await get(`/hosts/presence?ids=${target.id}`, user.auth)).json().presence, { [target.id]: 'OFFLINE' });

  // Repeating is a success and keeps the original time; no reason or report was needed.
  const again = await post('/blocks', { user_id: target.id.toUpperCase() }, user.auth);
  assert.equal(again.statusCode, 200);
  assert.equal(again.json().blocked_at, firstAt);
  assert.equal((await owner.query('SELECT count(*)::int AS n FROM user_reports')).rows[0].n, 0);

  // A new session sees the same list.
  const list = await get('/blocks', user.auth);
  assert.equal(list.statusCode, 200, list.body);
  assert.deepEqual(list.json().items.map((item: { user_id: string }) => item.user_id), [target.id]);
  assert.equal(list.json().items[0].display_name, 'BlockMe');
  assert.match(list.json().items[0].avatar_url, /\/presets\/v1-female-01\.webp$/);
  assert.equal(list.json().next_cursor, null);

  assert.equal((await send('DELETE', `/blocks/${target.id}`, user.auth)).statusCode, 204);
  assert.equal((await send('DELETE', `/blocks/${target.id}`, user.auth)).statusCode, 204);
  assert.deepEqual((await get('/blocks', user.auth)).json().items, []);
  assert((await feedIds(user)).includes(target.id));
  assert.equal((await get(`/hosts/${target.id}`, user.auth)).statusCode, 200);
});

test('a host blocking a viewer hides the host from that viewer only', async () => {
  const blockedViewer = await viewer(),
    other = await viewer(),
    target = await host('HostBlocks');
  assert.equal((await post('/blocks', { user_id: blockedViewer.id }, target.auth)).statusCode, 200);
  assert(!(await feedIds(blockedViewer)).includes(target.id));
  assert.equal((await get(`/hosts/${target.id}`, blockedViewer.auth)).statusCode, 404);
  assert((await feedIds(other)).includes(target.id));
  // The blocked viewer cannot see or lift the host's block.
  assert.deepEqual((await get('/blocks', blockedViewer.auth)).json().items, []);
  assert.equal((await send('DELETE', `/blocks/${target.id}`, blockedViewer.auth)).statusCode, 204);
  assert.equal((await get(`/hosts/${target.id}`, blockedViewer.auth)).statusCode, 404);
  assert.equal((await get('/blocks', target.auth)).json().items.length, 1);
});

test('block validation rejects self, unknown and malformed targets and requires a finished account', async () => {
  const user = await viewer();
  assert.equal((await post('/blocks', { user_id: user.id }, user.auth)).json().error.code, 'BLOCK_SELF');
  const unknown = await post('/blocks', { user_id: randomUUID() }, user.auth);
  assert.equal(unknown.statusCode, 404);
  assert.equal(unknown.json().error.code, 'BLOCK_TARGET_NOT_FOUND');
  assert.equal((await post('/blocks', { user_id: 'nope' }, user.auth)).statusCode, 422);
  assert.equal((await post('/blocks', { user_id: randomUUID(), extra: 1 }, user.auth)).statusCode, 422);
  assert.equal((await send('DELETE', '/blocks/not-a-uuid', user.auth)).statusCode, 422);
  assert.equal((await get('/blocks?cursor=***', user.auth)).json().error.code, 'BLOCK_CURSOR_INVALID');
  const forged = Buffer.from(JSON.stringify(['2026-01-01', randomUUID()])).toString('base64url');
  assert.equal((await get(`/blocks?cursor=${forged}`, user.auth)).statusCode, 422);
  const unfinished = await login();
  assert.equal((await post('/blocks', { user_id: user.id }, unfinished.auth)).statusCode, 409);
  assert.equal((await get('/blocks', unfinished.auth)).statusCode, 409);
  assert.equal((await app.inject({ url: '/v1/blocks', headers: headers() })).statusCode, 401);
});

test('blocked list pages newest first without duplicates or gaps', async () => {
  const user = await viewer();
  const targets: string[] = [];
  for (let i = 0; i < 33; i++) targets.push((await viewer()).id);
  // Equal timestamps exercise the id tie-break of the cursor.
  await owner.query(
    `INSERT INTO user_blocks(blocker_id,blocked_id,created_at)
     SELECT $1::uuid, t, CASE WHEN n<=10 THEN '2026-11-01T00:00:00Z'::timestamptz ELSE '2026-11-01T00:00:00Z'::timestamptz + n*interval '1 second' END
     FROM unnest($2::uuid[]) WITH ORDINALITY AS x(t,n)`,
    [user.id, targets],
  );
  const first = await get('/blocks', user.auth);
  assert.equal(first.json().items.length, 30);
  assert(first.json().next_cursor);
  const second = await get(`/blocks?cursor=${first.json().next_cursor}`, user.auth);
  assert.equal(second.json().items.length, 3);
  assert.equal(second.json().next_cursor, null);
  const all = [...first.json().items, ...second.json().items];
  assert.equal(new Set(all.map((item) => item.user_id)).size, 33);
  for (let i = 1; i < all.length; i++) assert(all[i - 1].blocked_at >= all[i].blocked_at);
  // A block added between pages appears at the top of a fresh read, never inside the next page.
  const late = await viewer();
  assert.equal((await post('/blocks', { user_id: late.id }, user.auth)).statusCode, 200);
  const resumed = await get(`/blocks?cursor=${first.json().next_cursor}`, user.auth);
  assert.deepEqual(resumed.json().items.map((item: { user_id: string }) => item.user_id), second.json().items.map((item: { user_id: string }) => item.user_id));
  assert.equal((await get('/blocks', user.auth)).json().items[0].user_id, late.id);
});

test('a text report is persisted with a stable case, blocks the target and retries return the same case', async () => {
  const user = await viewer(),
    target = await host('ReportMe');
  const who = await get(`/reports/target?context=PROFILE&id=${target.id}`, user.auth);
  assert.equal(who.statusCode, 200, who.body);
  assert.deepEqual(who.json(), { target: { id: target.id, name: 'ReportMe' } });

  const key = randomUUID();
  const filed = await fileReport(user, report(target.id, { comment: '  Rude on profile  ' }), key);
  assert.equal(filed.statusCode, 200, filed.body);
  assert.match(filed.json().case_id, /^R-[0-9A-HJKMNP-TV-Z]{10}$/);
  const retry = await fileReport(user, report(target.id), key);
  assert.equal(retry.statusCode, 200);
  assert.equal(retry.json().case_id, filed.json().case_id);
  const { rows } = await owner.query('SELECT * FROM user_reports WHERE reporter_id=$1', [user.id]);
  assert.equal(rows.length, 1);
  assert.equal(rows[0].target_id, target.id);
  assert.equal(rows[0].reason, 'HARASSMENT');
  assert.equal(rows[0].comment, 'Rude on profile');
  assert.equal(rows[0].context_kind, 'PROFILE');
  assert.equal(rows[0].status, 'OPEN');
  assert.deepEqual((await get('/blocks', user.auth)).json().items.map((item: { user_id: string }) => item.user_id), [target.id]);
  assert(!(await feedIds(user)).includes(target.id));

  // The same key with a different report is refused rather than silently answered.
  const reused = await fileReport(user, report(target.id, { reason: 'FRAUD' }), key);
  assert.equal(reused.statusCode, 409);
  assert.equal(reused.json().error.code, 'IDEMPOTENCY_KEY_REUSED');
  // A new report about an already blocked person is still accepted and keeps one block.
  const second = await fileReport(user, report(target.id, { reason: 'FRAUD', comment: null }));
  assert.equal(second.statusCode, 200, second.body);
  assert.notEqual(second.json().case_id, filed.json().case_id);
  assert.equal((await owner.query('SELECT count(*)::int AS n FROM user_blocks WHERE blocker_id=$1', [user.id])).rows[0].n, 1);
  assert.equal((await owner.query('SELECT comment FROM user_reports WHERE reporter_id=$1 AND reason=$2', [user.id, 'FRAUD'])).rows[0].comment, null);
});

test('concurrent submissions with one key create one case and one block', async () => {
  const user = await viewer(),
    target = await host('RaceMe');
  const key = randomUUID();
  const results = await Promise.all(Array.from({ length: 6 }, () => fileReport(user, report(target.id), key)));
  for (const result of results) assert.equal(result.statusCode, 200, result.body);
  assert.equal(new Set(results.map((result) => result.json().case_id)).size, 1);
  assert.equal((await owner.query('SELECT count(*)::int AS n FROM user_reports WHERE reporter_id=$1', [user.id])).rows[0].n, 1);
  assert.equal((await owner.query('SELECT count(*)::int AS n FROM user_blocks WHERE blocker_id=$1', [user.id])).rows[0].n, 1);
});

test('report validation refuses unsupported contexts, evidence, self, unknown targets, long comments and missing keys', async () => {
  const user = await viewer(),
    target = await host('ValidateMe');
  for (const kind of ['CHAT']) {
    const lookup = await get(`/reports/target?context=${kind}&id=${randomUUID()}`, user.auth);
    assert.equal(lookup.statusCode,404);
    assert.equal(lookup.json().error.code, 'REPORT_TARGET_NOT_FOUND', kind);
    const filed = await fileReport(user, report(target.id, { context: { kind, id: randomUUID() } }));
    assert.equal(filed.statusCode,404);
    assert.equal(filed.json().error.code, 'REPORT_TARGET_NOT_FOUND', kind);
  }
  for (const context of [undefined, null, {}, { kind: 'PROFILE' }, { id: target.id }]) {
    const malformed = await fileReport(user, report(target.id, { context }));
    assert.equal(malformed.statusCode, 422, malformed.body);
  }
  const missingCall = await get(`/reports/target?context=CALL&id=${randomUUID()}`, user.auth);
  assert.equal(missingCall.statusCode, 404);
  assert.equal((await get(`/reports/target?context=PROFILE&id=${user.id}`, user.auth)).json().error.code, 'REPORT_SELF');
  assert.equal((await get(`/reports/target?context=PROFILE&id=${randomUUID()}`, user.auth)).statusCode, 404);
  // A normal user is not a reportable profile until calls and chat give an authorization source.
  const otherUser = await viewer();
  assert.equal((await get(`/reports/target?context=PROFILE&id=${otherUser.id}`, user.auth)).statusCode, 404);
  assert.equal((await fileReport(user, report(otherUser.id))).statusCode, 404);
  const evidence = await fileReport(user, report(target.id, { evidence_asset_ids: [randomUUID()] }));
  assert.equal(evidence.json().error.code, 'REPORT_EVIDENCE_UNSUPPORTED');
  const mismatch = await fileReport(user, report(target.id, { context: { kind: 'PROFILE', id: randomUUID() } }));
  assert.equal(mismatch.statusCode, 422);
  assert.equal((await fileReport(user, report(target.id, { reason: 'SPAM' }))).statusCode, 422);
  // 500 user-perceived characters is the limit; emoji count as one each.
  assert.equal((await fileReport(user, report(target.id, { comment: '👍🏽'.repeat(500) }))).statusCode, 200);
  assert.equal((await fileReport(user, report(target.id, { comment: 'a'.repeat(501) }))).statusCode, 422);
  const noKey = await post('/reports', report(target.id), user.auth);
  assert.equal(noKey.statusCode, 422);
  const badKey = await app.inject({ method: 'POST', url: '/v1/reports', headers: { ...user.auth, 'idempotency-key': 'x' }, payload: report(target.id) });
  assert.equal(badKey.statusCode, 422);
  // Nothing invalid left a report behind besides the one valid emoji report.
  assert.equal((await owner.query('SELECT count(*)::int AS n FROM user_reports WHERE reporter_id=$1', [user.id])).rows[0].n, 1);
});

test('the runtime role cannot edit or remove report evidence', async () => {
  const runtime = new Pool({ connectionString: process.env.DATABASE_URL });
  try {
    await assert.rejects(runtime.query("UPDATE user_reports SET status='OPEN'"), /permission denied/);
    await assert.rejects(runtime.query('DELETE FROM user_reports'), /permission denied/);
  } finally {
    await runtime.end();
  }
});

test('interaction guard denies either direction and serializes with a racing block', async () => {
  const guard = app.get(InteractionGuard),
    events = app.get(BlockEvents);
  const user = await viewer(),
    target = await host('GuardMe');
  await db.$transaction((tx) => guard.assertCanInteract(tx, user.id, target.id));
  const seen: BlockCommitted[] = [];
  const stop = events.onBlockCommitted((event) => {
    seen.push(event);
  });
  const failing = events.onBlockCommitted(() => {
    throw new Error('subscriber failure must not undo the block');
  });
  try {
    // A call-side transaction holds the pair lock; the block waits for it, then commits and notifies.
    let release!: () => void;
    const held = new Promise<void>((resolveHeld) => (release = resolveHeld));
    let checked!: () => void;
    const guardTaken = new Promise<void>((resolveTaken) => (checked = resolveTaken));
    const call = db.$transaction(async (tx) => {
      await guard.assertCanInteract(tx, target.id, user.id);
      checked();
      await held;
    });
    await guardTaken;
    const blocking = post('/blocks', { user_id: target.id }, user.auth);
    await delay(150);
    assert.equal(seen.length, 0, 'block must wait for the in-flight interaction');
    release();
    await call;
    const blocked = await blocking;
    assert.equal(blocked.statusCode, 200, blocked.body);
    assert.equal(seen.length, 1);
    assert.equal(seen[0]!.blockerId, user.id);
    assert.equal(seen[0]!.blockedId, target.id);
    // A repeat does not notify again.
    await post('/blocks', { user_id: target.id }, user.auth);
    assert.equal(seen.length, 1);
    for (const [a, b] of [[user.id, target.id], [target.id, user.id]] as const)
      await assert.rejects(db.$transaction((tx) => guard.assertCanInteract(tx, a, b)), { code: 'INTERACTION_BLOCKED', status: 403 });
    // A report that creates the block notifies once too.
    const other = await host('GuardReport');
    await fileReport(user, report(other.id));
    assert.equal(seen.length, 2);
    assert.equal(seen[1]!.blockedId, other.id);
  } finally {
    stop();
    failing();
  }
});

test('blocks and reports responses conform to OpenAPI', async () => {
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (a: Ajv2020) => void)(ajv);
  ajv.addSchema(openapi(app), 'safety');
  const schema = (path: string, method: string) =>
    ajv.getSchema(`safety#/paths/${path.replaceAll('/', '~1')}/${method}/responses/200/content/application~1json/schema`)!;
  const user = await viewer(),
    target = await host('SchemaMe');
  for (const [path, method, response] of [
    ['/v1/reports/target', 'get', await get(`/reports/target?context=PROFILE&id=${target.id}`, user.auth)],
    ['/v1/reports', 'post', await fileReport(user, report(target.id))],
    ['/v1/blocks', 'post', await post('/blocks', { user_id: target.id }, user.auth)],
    ['/v1/blocks', 'get', await get('/blocks', user.auth)],
  ] as const) {
    assert.equal(response.statusCode, 200, response.body);
    const validate = schema(path, method);
    assert(validate(response.json()), `${method} ${path}: ${JSON.stringify(validate.errors)}`);
  }
});
