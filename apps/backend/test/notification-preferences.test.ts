import 'reflect-metadata';
import { before, after, test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { execFileSync } from 'node:child_process';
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
import { ValkeyClient } from '../src/platform/cache/valkey.client.js';
import { OtpProvider } from '../src/modules/auth/application/ports.js';
import { FakeOtpProvider } from '../src/modules/auth/infrastructure/fake-otp.provider.js';
import { OtpPolicy } from '../src/modules/auth/domain/otp-policy.js';
import { seedLegalSamples } from '../scripts/seed-legal-samples.js';
import { openapi } from '../src/platform/openapi/openapi.js';

config({ path: resolve(backendRoot, '.env'), quiet: true });
let app: NestFastifyApplication, admin: Pool, owner: Pool, redis: ValkeyClient, fake: FakeOtpProvider, policy: OtpPolicy;
const databaseName = `dilki_notif_test_${process.pid}`;
const namespace = `notif-test-${randomUUID()}:`;
let created = false,
  nextPhone = 6400000000;
const headers = () => ({ 'x-device-id': randomUUID(), 'x-app-version': '1.0.0+1' });
type Account = { id: string; auth: Record<string, string>; phone: string };

const post = (path: string, payload: object, auth: Record<string, string>) =>
  app.inject({ method: 'POST', url: '/v1' + path, headers: auth, payload });
const read = (auth: Record<string, string>) => app.inject({ url: '/v1/notification-preferences', headers: auth });
const patch = (auth: Record<string, string>, payload: object) =>
  app.inject({ method: 'PATCH', url: '/v1/notification-preferences', headers: auth, payload });

async function signIn(phone: string): Promise<Account> {
  const h = headers();
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(phone));
  assert.equal((await post('/auth/otp/send', { phone }, h)).statusCode, 200);
  const code = fake.outbox.findLast((message) => message.phone === phone)!.code;
  const verified = await post('/auth/otp/verify',
    { phone, code, device: { id: h['x-device-id'], platform: 'ANDROID', app_version: '1.0.0+1' } }, h);
  assert.equal(verified.statusCode, 200, verified.body);
  const auth = { ...h, authorization: `Bearer ${verified.json().access_token}` };
  const me = await app.inject({ url: '/v1/users/me', headers: auth });
  return { id: me.json().id, auth, phone };
}

/** A normal user who finished onboarding. */
async function user(): Promise<Account> {
  const account = await signIn('+91' + nextPhone++);
  const terms = (await app.inject('/v1/legal/terms')).json();
  assert.equal((await post('/legal/accept', { type: 'terms', version: terms.version }, account.auth)).statusCode, 200);
  assert.equal((await post('/users/gender', { gender: 'MALE' }, account.auth)).statusCode, 200);
  // Long digit runs read as phone numbers to the nickname policy, so the name uses letters.
  const suffix = [...String(nextPhone).slice(-4)].map((digit) => 'abcdefghij'[Number(digit)]).join('');
  const saved = await post('/users/profile', { nickname: `Notif_${suffix}`, date_of_birth: '1998-03-12', state: 'KA',
    languages: ['hi', 'en'], avatar_preset_id: 'v1-male-01' }, account.auth);
  assert.equal(saved.statusCode, 200, saved.body);
  assert.equal((await post('/users/permissions', { camera: false, microphone: false, notifications: false }, account.auth)).statusCode, 200);
  return account;
}

/** Turns a finished user into an approved host directly; the host onboarding flow is covered elsewhere. */
async function host(online: boolean): Promise<Account> {
  const account = await user();
  await owner.query("UPDATE users SET role='HOST',intended_role='HOST',gender='FEMALE' WHERE id=$1", [account.id]);
  await owner.query(`INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash)
    SELECT $1,id,$2,$3 FROM legal_documents WHERE type='host_terms' AND published_at<=now()
      AND effective_date<=(now() AT TIME ZONE 'UTC')::date`,
    [account.id, account.auth['x-device-id'], policy.hashIp('127.0.0.1')]);
  const asset = randomUUID(), challenge = randomUUID();
  await owner.query(`INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size)
    VALUES($1,$2,'HOST_VERIFICATION_VIDEO','APPROVED','video/mp4',1,$3,$4,$5,$3,1)`,
    [asset, account.id, 'a'.repeat(64), `quarantine/${asset}`, `verification/${asset}.mp4`]);
  await owner.query(`INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at)
    VALUES($1,$2,'en',ARRAY['one','two','three'],now())`, [challenge, account.id]);
  await owner.query(`INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,status,decided_at,reviewer_id)
    VALUES($1,$2,$3,$4,'APPROVED',now(),'notification-test-reviewer')`, [randomUUID(), account.id, asset, challenge]);
  await owner.query(
    `INSERT INTO host_profiles(user_id,languages,languages_confirmed_at,activated_at,online_until)
     VALUES ($1,ARRAY['en'],now(),now(),$2)`,
    [account.id, online ? new Date(Date.now() + 60_000) : null],
  );
  return account;
}

const category = (body: { groups: { categories: { key: string; enabled: boolean; lock: string | null }[] }[] }, key: string) =>
  body.groups.flatMap((group) => group.categories).find((item) => item.key === key);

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
    OTP_SEND_PER_PHONE_PER_H: '10000',
    OTP_VERIFY_PER_IP_PER_MIN: '10000',
    OTP_HOURLY_SEND_CAP: '10000',
    OTP_DAILY_SEND_CAP: '10000',
  });
  execFileSync('pnpm', ['exec', 'prisma', 'migrate', 'deploy'], { cwd: backendRoot, env: process.env, stdio: 'pipe' });
  await seedLegalSamples(owner, 'test');
  app = await createApp(false);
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
        const { rows: [row] } = await admin.query('SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1', [databaseName]);
        if (!row.count) break;
        assert(Date.now() < deadline, 'Notification test database connections did not drain');
        await delay(10);
      }
      await admin.query(`DROP DATABASE ${databaseName}`);
    }
  } finally {
    await admin?.end();
  }
});

test('a new user reads role defaults without a stored row; presence alerts are not offered', async () => {
  const account = await user();
  const response = await read(account.auth);
  assert.equal(response.statusCode, 200, response.body);
  const body = response.json();
  assert.deepEqual(body.groups.map((group: { kind: string }) => group.kind), ['OTHER']);
  assert.deepEqual(body.groups[0].categories, [
    { key: 'chat_messages', enabled: true, lock: null },
    { key: 'offers', enabled: false, lock: null },
    { key: 'payments', enabled: true, lock: null },
    { key: 'account_safety', enabled: true, lock: 'SECURITY' },
  ]);
  assert.equal(body.presence_frequency, null);
  assert.equal(body.quiet_hours, null);
  assert.equal((await owner.query('SELECT count(*)::int AS n FROM notification_preferences WHERE user_id=$1', [account.id])).rows[0].n, 0);
});

test('a change persists across sessions and devices and another account keeps its own', async () => {
  const account = await user(),
    other = await user();
  const saved = await patch(account.auth, { categories: { offers: true } });
  assert.equal(saved.statusCode, 200, saved.body);
  assert.equal(category(saved.json(), 'offers')!.enabled, true);
  const secondDevice = await signIn(account.phone);
  assert.equal(category((await read(secondDevice.auth)).json(), 'offers')!.enabled, true);
  assert.equal(category((await read(other.auth)).json(), 'offers')!.enabled, false);
  // Sending one category leaves the others as saved.
  await patch(secondDevice.auth, { categories: { chat_messages: false } });
  const after = (await read(account.auth)).json();
  assert.equal(category(after, 'offers')!.enabled, true);
  assert.equal(category(after, 'chat_messages')!.enabled, false);
});

test('concurrent edits of different categories from two devices both survive', async () => {
  const account = await user(),
    second = await signIn(account.phone);
  const results = await Promise.all([
    patch(account.auth, { categories: { offers: true } }),
    patch(second.auth, { categories: { payments: false } }),
    patch(account.auth, { categories: { chat_messages: false } }),
  ]);
  for (const result of results) assert.equal(result.statusCode, 200, result.body);
  const body = (await read(account.auth)).json();
  assert.equal(category(body, 'offers')!.enabled, true);
  assert.equal(category(body, 'payments')!.enabled, false);
  assert.equal(category(body, 'chat_messages')!.enabled, false);
});

test('security locks cannot be changed and unknown or host-only categories are refused', async () => {
  const account = await user();
  const locked = await patch(account.auth, { categories: { account_safety: false } });
  assert.equal(locked.statusCode, 409);
  assert.equal(locked.json().error.code, 'NOTIFICATION_PREFERENCE_LOCKED');
  assert.deepEqual(locked.json().error.details, { key: 'account_safety', lock: 'SECURITY' });
  // A refused write in a mixed request saves nothing.
  assert.equal((await patch(account.auth, { categories: { offers: true, account_safety: false } })).statusCode, 409);
  assert.equal(category((await read(account.auth)).json(), 'offers')!.enabled, false);
  for (const key of ['incoming_calls', 'presence', 'made_up']) {
    const refused = await patch(account.auth, { categories: { [key]: true } });
    assert.equal(refused.json().error.code, 'NOTIFICATION_PREFERENCE_UNKNOWN', key);
  }
  for (const payload of [{}, { categories: { offers: 'yes' } }, { categories: [] }, { categories: null }, { extra: 1 }])
    assert.equal((await patch(account.auth, payload)).statusCode, 422, JSON.stringify(payload));
});

test('hosts see host alerts; incoming calls are locked on while online and editable offline', async () => {
  const online = await host(true);
  const body = (await read(online.auth)).json();
  assert.deepEqual(body.groups.map((group: { kind: string }) => group.kind), ['HOST_ALERTS', 'OTHER']);
  assert.deepEqual(category(body, 'incoming_calls'), { key: 'incoming_calls', enabled: true, lock: 'ONLINE' });
  assert.equal(category(body, 'payouts_kyc')!.lock, 'SECURITY');
  assert.equal(category(body, 'offers'), undefined, 'hosts are not offered promotions');
  const refused = await patch(online.auth, { categories: { incoming_calls: false } });
  assert.equal(refused.statusCode, 409);
  assert.equal(refused.json().error.details.lock, 'ONLINE');

  const offline = await host(false);
  assert.equal(category((await read(offline.auth)).json(), 'incoming_calls')!.lock, null);
  const saved = await patch(offline.auth, { categories: { incoming_calls: false } });
  assert.equal(saved.statusCode, 200, saved.body);
  assert.equal(category(saved.json(), 'incoming_calls')!.enabled, false);
  // Going online shows it locked on again without overwriting the saved choice.
  await owner.query('UPDATE host_profiles SET online_until=now()+interval \'1 minute\' WHERE user_id=$1', [offline.id]);
  assert.deepEqual(category((await read(offline.auth)).json(), 'incoming_calls'), { key: 'incoming_calls', enabled: true, lock: 'ONLINE' });
  await owner.query('UPDATE host_profiles SET online_until=NULL WHERE user_id=$1', [offline.id]);
  assert.equal(category((await read(offline.auth)).json(), 'incoming_calls')!.enabled, false);
});

test('background availability keeps calls locked after foreground expiry and releases them when its route expires', async () => {
  const account = await host(false);
  assert.equal((await patch(account.auth, { categories: { incoming_calls: false } })).statusCode, 200);
  await owner.query(`UPDATE devices SET camera_granted=true,microphone_granted=true,notifications_granted=true,push_token='notification-test-token'
    WHERE user_id=$1`, [account.id]);
  await owner.query(`UPDATE host_profiles p SET online_until=clock_timestamp()-interval '1 minute',
    background_until=clock_timestamp()+interval '30 minutes',online_device_id=s.device_id,availability_session_id=s.id
    FROM sessions s WHERE p.user_id=$1 AND s.user_id=p.user_id AND s.device_id=$2 AND s.revoked_at IS NULL`,
    [account.id, account.auth['x-device-id']]);
  assert.deepEqual(category((await read(account.auth)).json(), 'incoming_calls'),
    { key: 'incoming_calls', enabled: true, lock: 'ONLINE' });
  assert.equal((await patch(account.auth, { categories: { incoming_calls: false } })).statusCode, 409);
  await owner.query("UPDATE host_profiles SET background_until=clock_timestamp()-interval '1 second' WHERE user_id=$1", [account.id]);
  assert.deepEqual(category((await read(account.auth)).json(), 'incoming_calls'),
    { key: 'incoming_calls', enabled: false, lock: null });
  await owner.query("UPDATE host_profiles SET background_until=clock_timestamp()+interval '30 minutes' WHERE user_id=$1", [account.id]);
  await owner.query('UPDATE devices SET notifications_granted=false WHERE user_id=$1', [account.id]);
  assert.equal(category((await read(account.auth)).json(), 'incoming_calls')!.lock, null, 'unusable background route is offline');
});

test('the online-lock decision waits for a concurrent availability write', async () => {
  const account = await host(false);
  const connection = await owner.connect();
  let response: ReturnType<typeof patch> | undefined;
  try {
    await connection.query('BEGIN');
    await connection.query('SELECT id FROM users WHERE id=$1 FOR UPDATE', [account.id]);
    await connection.query("UPDATE host_profiles SET online_until=clock_timestamp()+interval '1 minute' WHERE user_id=$1", [account.id]);
    let completed = false;
    response = patch(account.auth, { categories: { incoming_calls: false } });
    void Promise.resolve(response).then(() => { completed = true; });
    const deadline = Date.now() + 3000;
    while (true) {
      const { rows: [waiting] } = await owner.query(`SELECT EXISTS(SELECT 1 FROM pg_stat_activity
        WHERE datname=$1 AND wait_event_type='Lock' AND query LIKE '%FROM users WHERE id=%FOR UPDATE%') AS blocked`, [databaseName]);
      if (waiting.blocked || completed) break;
      assert(Date.now() < deadline, 'Preference write never reached account lock');
      await delay(10);
    }
    assert.equal(completed, false, 'the preference cannot decide against pre-commit availability');
    await connection.query('COMMIT');
    const result = await response;
    assert.equal(result.statusCode, 409, result.body);
    assert.equal(result.json().error.code, 'NOTIFICATION_PREFERENCE_LOCKED');
    assert.equal((await owner.query('SELECT count(*)::int AS n FROM notification_preferences WHERE user_id=$1', [account.id])).rows[0].n, 0);
  } finally {
    await connection.query('ROLLBACK');
    connection.release();
    if (response) await response;
  }
});

test('partial updates preserve stored categories unknown to this client', async () => {
  const account = await user();
  await owner.query(`INSERT INTO notification_preferences(user_id,categories) VALUES($1,'{"future_category":false,"offers":true}')`, [account.id]);
  const result = await patch(account.auth, { categories: { payments: false }, quiet_hours: { from: '22:00', to: '07:00' } });
  assert.equal(result.statusCode, 200, result.body);
  assert.deepEqual((await owner.query('SELECT categories FROM notification_preferences WHERE user_id=$1', [account.id])).rows[0].categories,
    { future_category: false, offers: true, payments: false });
  assert.equal(category(result.json(), 'future_category'), undefined);
});

test('quiet hours save an overnight window with its timezone, reject invalid and equal times, and can be turned off', async () => {
  const account = await user();
  const saved = await patch(account.auth, { quiet_hours: { from: '22:30', to: '07:00' } });
  assert.equal(saved.statusCode, 200, saved.body);
  assert.deepEqual(saved.json().quiet_hours, { from: '22:30', to: '07:00', timezone: 'Asia/Kolkata' });
  assert.deepEqual((await read(account.auth)).json().quiet_hours, { from: '22:30', to: '07:00', timezone: 'Asia/Kolkata' });
  for (const quiet of [[], '22:00', true, 42, { from: '24:00', to: '07:00' }, { from: '7:00', to: '08:00' }, { from: '22:00' }, { from: '22:00', to: '07:00', timezone: 'UTC' }])
    assert.equal((await patch(account.auth, { quiet_hours: quiet })).statusCode, 422, JSON.stringify(quiet));
  const equal = await patch(account.auth, { quiet_hours: { from: '09:00', to: '09:00' } });
  assert.equal(equal.json().error.code, 'QUIET_HOURS_EMPTY');
  // Invalid attempts did not change the saved window, and a category change keeps it.
  await patch(account.auth, { categories: { offers: true } });
  assert.deepEqual((await read(account.auth)).json().quiet_hours, { from: '22:30', to: '07:00', timezone: 'Asia/Kolkata' });
  const off = await patch(account.auth, { quiet_hours: null });
  assert.equal(off.statusCode, 200);
  assert.equal(off.json().quiet_hours, null);
  assert.equal(category(off.json(), 'offers')!.enabled, true);
});

test('preferences need a signed-in account that finished onboarding', async () => {
  assert.equal((await app.inject({ url: '/v1/notification-preferences', headers: headers() })).statusCode, 401);
  const unfinished = await signIn('+91' + nextPhone++);
  assert.equal((await read(unfinished.auth)).statusCode, 403);
  assert.equal((await patch(unfinished.auth, { categories: { offers: true } })).statusCode, 403);
});

test('responses conform to OpenAPI', async () => {
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (a: Ajv2020) => void)(ajv);
  ajv.addSchema(openapi(app), 'notif');
  const account = await host(true);
  for (const [method, response] of [
    ['get', await read(account.auth)],
    ['patch', await patch(account.auth, { quiet_hours: { from: '23:00', to: '06:00' } })],
  ] as const) {
    assert.equal(response.statusCode, 200, response.body);
    const validate = ajv.getSchema(`notif#/paths/~1v1~1notification-preferences/${method}/responses/200/content/application~1json/schema`)!;
    assert(validate(response.json()), JSON.stringify(validate.errors));
  }
});

test('request payloads conform to OpenAPI, including turning quiet hours off', () => {
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (a: Ajv2020) => void)(ajv);
  ajv.addSchema(openapi(app), 'notif-request');
  const validate = ajv.getSchema('notif-request#/components/schemas/UpdateNotificationPreferencesRequest')!;
  for (const body of [
    { categories: { offers: true } },
    { quiet_hours: null },
    { quiet_hours: { from: '22:00', to: '07:00' } },
    { categories: { chat_messages: false }, quiet_hours: { from: '23:00', to: '06:00', timezone: 'Asia/Kolkata' } },
  ]) assert(validate(body), `${JSON.stringify(body)}: ${JSON.stringify(validate.errors)}`);
  for (const body of [
    { quiet_hours: [] }, { quiet_hours: '22:00' }, { quiet_hours: true }, { quiet_hours: 42 },
    { quiet_hours: { from: '22:00' } },
    { quiet_hours: { from: '24:00', to: '07:00' } },
    { quiet_hours: { from: '22:00', to: '07:00', timezone: 'UTC' } },
  ]) assert.equal(validate(body), false, JSON.stringify(body));
});
