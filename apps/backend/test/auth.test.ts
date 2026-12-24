import 'reflect-metadata';
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { once } from 'node:events';
import { setTimeout as delay } from 'node:timers/promises';
import { Pool } from 'pg';
import { SignJWT } from 'jose';
import { readFileSync } from 'node:fs';
import { createPrivateKey } from 'node:crypto';
import { purgeRetainedHistory } from '../scripts/retention.js';
import { GetReadinessUseCase } from '../src/platform/health/application/get-readiness.use-case.js';
import { config } from 'dotenv';
import { resolve } from 'node:path';
import { backendRoot, Environment } from '../src/platform/config/environment.js';
import { createApp } from '../src/bootstrap.js';
import { OtpProvider, OtpStore, ProviderFailure } from '../src/modules/auth/application/ports.js';
import { FakeOtpProvider } from '../src/modules/auth/infrastructure/fake-otp.provider.js';
import { TwoFactorOtpProvider } from '../src/modules/auth/infrastructure/two-factor-otp.provider.js';
import { SessionRepository } from '../src/modules/auth/application/ports.js';
import { OtpPolicy } from '../src/modules/auth/domain/otp-policy.js';
import { Database } from '../src/platform/database/prisma.service.js';
import { openapi } from '../src/platform/openapi/openapi.js';
import { writeContract } from '../scripts/openapi.js';
import { seedLegalSamples } from '../scripts/seed-legal-samples.js';
import { Ajv2020 } from 'ajv/dist/2020.js';
import addFormats from 'ajv-formats';
import { ValkeyClient } from '../src/platform/cache/valkey.client.js';
import { PurgeExpiredSessionsJob } from '../src/modules/auth/jobs/purge-expired-sessions.job.js';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';

config({ path: resolve(backendRoot, '.env'), quiet: true });
let app: NestFastifyApplication;
let owner: Pool;
let admin: Pool;
let db: Database;
let fake: FakeOtpProvider;
let redis: ValkeyClient;
let policy: OtpPolicy;
const namespace = `auth-test-${randomUUID()}:`;
const databaseName = `dilki_auth_test_${process.pid}`;
let databaseCreated = false;
let phoneNumber = 6000000000;
const phone = () => '+91' + phoneNumber++;
const headers = (id = randomUUID()) => ({
  'x-device-id': id,
  'x-app-version': '1.0.0+1',
});
type Headers = ReturnType<typeof headers>;
const device = (h: Headers) => ({
  id: h['x-device-id'],
  platform: 'ANDROID',
  app_version: '1.0.0+1',
});
const request = (path: string, payload?: object, h = headers()) =>
  app.inject({ method: 'POST', url: '/v1' + path, headers: h, payload });

before(async () => {
  const migrateUrl = new URL(process.env.MIGRATE_DATABASE_URL!);
  admin = new Pool({ connectionString: migrateUrl.toString() });
  await admin.query(`CREATE DATABASE ${databaseName} OWNER dilki_owner`);
  databaseCreated = true;
  migrateUrl.pathname = '/' + databaseName;
  const appUrl = new URL(process.env.DATABASE_URL!);
  appUrl.pathname = '/' + databaseName;
  owner = new Pool({ connectionString: migrateUrl.toString() });
  await owner.query(
    'REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app',
  );
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migrateUrl.toString(),
    DATABASE_URL: appUrl.toString(),
    OTP_PROVIDER: 'fake',
    APP_ENV: 'local',
    APP_CHECK_MODE: 'off',
    HOST: '127.0.0.1',
    REDIS_KEY_PREFIX: namespace,
    OTP_SEND_PER_IP_PER_H: '10000',
    OTP_SEND_PER_SUBNET_PER_H: '10000',
    OTP_SEND_PER_DEVICE_PER_H: '10000',
    OTP_VERIFY_PER_IP_PER_MIN: '10000',
    PUBLIC_REQUESTS_PER_IP_PER_MIN: '10000',
    PROTECTED_REQUESTS_PER_IP_PER_MIN: '10000',
    OTP_HOURLY_SEND_CAP: '10000',
    OTP_DAILY_SEND_CAP: '10000',
    OTP_TEST_NUMBERS: '',
    REFRESH_PER_SESSION_PER_MIN: '10000',
  });
  execFileSync('pnpm', ['exec', 'prisma', 'migrate', 'deploy'], {
    cwd: backendRoot,
    env: process.env,
    stdio: 'pipe',
  });
  execFileSync('pnpm', ['exec', 'prisma', 'migrate', 'deploy'], {
    cwd: backendRoot,
    env: process.env,
    stdio: 'pipe',
  });
  app = await createApp(false);
  db = app.get(Database);
  fake = app.get(OtpProvider);
  redis = app.get(ValkeyClient);
  policy = app.get(OtpPolicy);
  await redis.connect();
});

after(async () => {
  const failures: unknown[] = [];
  try {
    if (redis) {
      const keys = await redis.redis.keys(namespace + '*');
      if (keys.length) await redis.redis.del(...keys);
    }
  } catch (error) {
    failures.push(error);
  }
  const closed = await Promise.allSettled([app?.close(), owner?.end()]);
  for (const result of closed) if (result.status === 'rejected') failures.push(result.reason);
  if (admin) {
    try {
      if (databaseCreated) {
        // Pool shutdown can resolve before PostgreSQL observes the closed sockets.
        // Wait for this disposable database to drain instead of terminating clients.
        const deadline = Date.now() + 5000;
        let active = 0;
        do {
          const { rows } = await admin.query<{ count: number }>(
            'SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1',
            [databaseName],
          );
          active = rows[0].count;
          if (active === 0) break;
          await delay(10);
        } while (Date.now() < deadline);
        assert.equal(active, 0, 'Auth test database still has active connections');
        await admin.query(`DROP DATABASE ${databaseName}`);
      }
    } catch (error) {
      failures.push(error);
    } finally {
      await admin.end();
    }
  }
  if (failures.length) throw new AggregateError(failures, 'Auth test teardown failed');
});

async function login(p = phone(), h = headers()) {
  const sent = await request('/auth/otp/send', { phone: p }, h);
  assert.equal(sent.statusCode, 200, sent.body);
  const code = fake.outbox.findLast((m) => m.phone === p)!.code;
  const result = await request('/auth/otp/verify', { phone: p, code, device: device(h) }, h);
  assert.equal(result.statusCode, 200, result.body);
  return { p, h, code, ...result.json() };
}

test('health, validation, public allow-list and request IDs', async () => {
  assert.equal((await app.inject('/v1/health/live')).statusCode, 200);
  assert.equal((await app.inject('/v1/health/ready')).statusCode, 200);
  assert.equal((await app.inject('/v1/config')).json().otp.length, 6);
  assert.equal((await app.inject({ url: '/v1/auth/session', headers: headers() })).statusCode, 401);
  const invalid = await request('/auth/otp/send', {
    phone: 'bad',
    role: 'HOST',
  });
  assert.equal(invalid.statusCode, 422);
  assert.equal(invalid.json().error.request_id, invalid.headers['x-request-id']);
  assert.equal(
    (await request('/auth/otp/send', { phone: 'bad' })).json().error.code,
    'AUTH_PHONE_INVALID',
  );
  assert.equal((await request('/auth/phone/exchange', {})).statusCode, 404);
});

test('new-user session is persisted, registered and revoked on logout', async () => {
  const user = await login();
  assert.equal(user.is_new_user, true);
  assert.equal(user.session.onboarding_step, 'GENDER');
  const auth = { ...user.h, authorization: `Bearer ${user.access_token}` };
  const session = await app.inject({ url: '/v1/auth/session', headers: auth });
  assert.equal(session.statusCode, 200);
  assert.equal(session.json().session.status, 'ACTIVE');
  assert.equal(
    (
      await request(
        '/devices',
        {
          device_id: user.h['x-device-id'],
          platform: 'ANDROID',
          app_version: '1.0.0+1',
          push_token: 'test-push',
        },
        auth,
      )
    ).statusCode,
    200,
  );
  assert.equal(
    (
      await request(
        '/auth/otp/verify',
        { phone: user.p, code: user.code, device: device(user.h) },
        user.h,
      )
    ).statusCode,
    410,
  );
  assert.equal((await request('/auth/logout', {}, auth)).statusCode, 204);
  assert.equal((await app.inject({ url: '/v1/auth/session', headers: auth })).statusCode, 401);
  assert.equal(
    (await request('/auth/refresh', { refresh_token: user.refresh_token }, user.h)).statusCode,
    401,
  );
  const { rows } = await owner.query('SELECT push_token FROM devices WHERE device_id=$1', [
    user.h['x-device-id'],
  ]);
  assert.equal(rows[0].push_token, null);
});

test('parallel correct codes create one session and a resend cannot reset guesses', async () => {
  const p = phone(),
    h = headers();
  await request('/auth/otp/send', { phone: p }, h);
  const code = fake.outbox.findLast((m) => m.phone === p)!.code;
  const parallel = await Promise.all(
    Array.from({ length: 4 }, () =>
      request('/auth/otp/verify', { phone: p, code, device: device(h) }, h),
    ),
  );
  assert.equal(parallel.filter((r) => r.statusCode === 200).length, 1);
  assert.equal(parallel.filter((r) => r.statusCode === 410).length, 3);
  const q = phone(),
    h2 = headers();
  await request('/auth/otp/send', { phone: q }, h2);
  const good = fake.outbox.findLast((m) => m.phone === q)!.code;
  const wrong = good === '111111' ? '222222' : '111111';
  for (let i = 4; i > 0; i--) {
    const result = await request(
      '/auth/otp/verify',
      { phone: q, code: wrong, device: device(h2) },
      h2,
    );
    assert.equal(result.json().error.details.attempts_left, i);
  }
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(q));
  await request('/auth/otp/send', { phone: q }, h2);
  const locked = await request(
    '/auth/otp/verify',
    { phone: q, code: wrong, device: device(h2) },
    h2,
  );
  assert.equal(locked.json().error.code, 'AUTH_OTP_LOCKED');
  assert.equal(
    (await request('/auth/otp/send', { phone: q }, h2)).json().error.code,
    'AUTH_OTP_LOCKED',
  );
});

test('parallel sends deliver once and returning login revokes the earlier session', async () => {
  const p = phone(),
    h = headers();
  const results = await Promise.all(
    Array.from({ length: 6 }, () => request('/auth/otp/send', { phone: p }, h)),
  );
  assert.equal(results.filter((r) => r.statusCode === 200).length, 1);
  assert.equal(fake.outbox.filter((m) => m.phone === p).length, 1);
  const first = await login();
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(first.p));
  const second = await login(first.p, first.h);
  assert.equal(second.is_new_user, false);
  assert.equal(
    (
      await app.inject({
        url: '/v1/auth/session',
        headers: { ...first.h, authorization: `Bearer ${first.access_token}` },
      })
    ).statusCode,
    401,
  );
});

test('refresh grace is single-use and ancestor reuse commits family revocation', async () => {
  const first = await login();
  const rotated = await request('/auth/refresh', { refresh_token: first.refresh_token }, first.h);
  assert.equal(rotated.statusCode, 200, rotated.body);
  const grace = await request('/auth/refresh', { refresh_token: first.refresh_token }, first.h);
  assert.equal(grace.statusCode, 200, grace.body);
  assert.equal(
    (await request('/auth/refresh', { refresh_token: rotated.json().refresh_token }, first.h))
      .statusCode,
    401,
  );
  assert.equal(
    (await request('/auth/refresh', { refresh_token: grace.json().refresh_token }, first.h))
      .statusCode,
    401,
  );
  const original = await login();
  const a = (
    await request('/auth/refresh', { refresh_token: original.refresh_token }, original.h)
  ).json();
  const b = (await request('/auth/refresh', { refresh_token: a.refresh_token }, original.h)).json();
  assert.equal(
    (await request('/auth/refresh', { refresh_token: original.refresh_token }, original.h))
      .statusCode,
    401,
  );
  assert.equal(
    (await request('/auth/refresh', { refresh_token: b.refresh_token }, original.h)).statusCode,
    401,
  );
});

test('device mismatch and restricted-account permissions use live database state', async () => {
  const u = await login();
  assert.equal(
    (
      await app.inject({
        url: '/v1/auth/session',
        headers: { ...headers(), authorization: `Bearer ${u.access_token}` },
      })
    ).json().error.code,
    'AUTH_DEVICE_MISMATCH',
  );
  const auth = { ...u.h, authorization: `Bearer ${u.access_token}` };
  const id = (await app.inject({ url: '/v1/auth/session', headers: auth })).json().user.id;
  await owner.query("UPDATE users SET status='BANNED' WHERE id=$1", [id]);
  assert.equal(
    (await app.inject({ url: '/v1/auth/session', headers: auth })).json().session.status,
    'BANNED',
  );
  assert.equal(
    (
      await request(
        '/devices',
        {
          device_id: u.h['x-device-id'],
          platform: 'ANDROID',
          app_version: '1.0.0',
        },
        auth,
      )
    ).statusCode,
    403,
  );
});

test('database constraints and runtime privileges reject invalid writes', async () => {
  await assert.rejects(db.$executeRawUnsafe('CREATE TABLE forbidden_table(id integer)'));
  await assert.rejects(db.$executeRawUnsafe('DELETE FROM auth_events'));
  await assert.rejects(db.$executeRawUnsafe("UPDATE auth_events SET result='changed'"));
  await assert.rejects(db.$executeRawUnsafe('TRUNCATE auth_events'));
  const u = await login();
  const { rows } = await owner.query(
    'SELECT * FROM sessions WHERE device_id=$1 AND revoked_at IS NULL',
    [u.h['x-device-id']],
  );
  await assert.rejects(
    owner.query(
      "INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES ($1,$2,$3,now()+interval '1 day')",
      [randomUUID(), rows[0].user_id, rows[0].device_id],
    ),
  );
  await assert.rejects(
    owner.query(
      "INSERT INTO refresh_tokens(id,session_id,token_hash,expires_at) VALUES ($1,$2,$3,now()+interval '1 day')",
      [randomUUID(), rows[0].id, 'f'.repeat(64)],
    ),
  );
});

test('provider requests encode sensitive values and sanitize uncertain failures', async () => {
  const env = new Environment({
    ...process.env,
    OTP_PROVIDER: 'two_factor',
    TWOFACTOR_API_KEY: 'test-key',
    TWOFACTOR_BASE_URL: 'https://2factor.in/API/V1',
  });
  let seen = '';
  const provider = new TwoFactorOtpProvider(env, async (url, init) => {
    seen = String(url);
    assert.equal(init?.method, 'GET');
    assert.equal(init?.redirect, 'error');
    return new Response(JSON.stringify({ Status: 'Success', Details: 'opaque-provider-id' }));
  });
  assert.equal(await provider.send('+919876543210', '000123'), 'opaque-provider-id');
  assert(seen.includes('%2B919876543210/000123'));
  const bad = new TwoFactorOtpProvider(env, async () => {
    throw new Error('sensitive ' + seen);
  });
  await assert.rejects(bad.send('+919876543210', '000123'), (error) => {
    assert.equal(String(error), 'Error: UNKNOWN');
    return true;
  });
  for (const [body, status, category] of [
    ['not json', 200, 'UNKNOWN'],
    ['{}', 200, 'UNKNOWN'],
    ['{"Status":"Error","Details":"private provider reason"}', 200, 'REJECTED'],
    ['upstream failed', 503, 'UNKNOWN'],
    ['unauthorized', 401, 'REJECTED'],
  ] as const) {
    const rejected = new TwoFactorOtpProvider(env, async () => new Response(body, { status }));
    await assert.rejects(rejected.send('+919876543210', '000123'), {
      category,
    });
  }
});

test('IPv6 limits aggregate by /64 and IPv4-mapped addresses normalize', () => {
  assert.equal(policy.hashIp('2001:db8::1'), policy.hashIp('2001:0db8:0000:0000::2'));
  assert.equal(policy.hashIp('::ffff:127.0.0.1'), policy.hashIp('127.0.0.1'));
  assert.notEqual(policy.hashIp('2001:db8:0:1::1'), policy.hashIp('2001:db8:0:2::1'));
});

test('generated schemas validate every implemented operation and error responses', async () => {
  const document = openapi(app);
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (a: Ajv2020) => void)(ajv);
  ajv.addSchema(document, 'dilki');
  function validate(name: string, body: unknown) {
    const schema = ajv.getSchema(`dilki#/components/schemas/${name}`)!;
    assert(schema(body), JSON.stringify(schema.errors));
  }
  const p = phone(),
    h = headers();
  const sent = await request('/auth/otp/send', { phone: p }, h);
  validate('SendOtpResponse', sent.json());
  const code = fake.outbox.findLast((x) => x.phone === p)!.code;
  const verified = await request('/auth/otp/verify', { phone: p, code, device: device(h) }, h);
  validate('VerifyOtpResponse', verified.json());
  const session = await app.inject({
    url: '/v1/auth/session',
    headers: { ...h, authorization: `Bearer ${verified.json().access_token}` },
  });
  validate('SessionResponse', session.json());
  validate(
    'TokenResponse',
    (await request('/auth/refresh', { refresh_token: verified.json().refresh_token }, h)).json(),
  );
  validate(
    'ErrorResponse',
    (await request('/auth/otp/verify', { phone: p, code, device: device(h) }, h)).json(),
  );
  const auth = {
    ...h,
    authorization: `Bearer ${verified.json().access_token}`,
  };
  for (const [path, method, response] of [
    ['/v1/health/live', 'get', await app.inject('/v1/health/live')],
    ['/v1/health/ready', 'get', await app.inject('/v1/health/ready')],
    ['/v1/config', 'get', await app.inject('/v1/config')],
    [
      '/v1/devices',
      'post',
      await request(
        '/devices',
        {
          device_id: h['x-device-id'],
          platform: 'ANDROID',
          app_version: '1.0.0',
        },
        auth,
      ),
    ],
  ] as const) {
    assert.equal(response.statusCode, 200, response.body);
    const schema = ajv.getSchema(
      `dilki#/paths/${path.replaceAll('/', '~1')}/${method}/responses/200/content/application~1json/schema`,
    )!;
    assert(schema(response.json()), JSON.stringify(schema.errors));
  }
  const logout = await request('/auth/logout', {}, auth);
  assert.equal(logout.statusCode, 204);
  assert.equal(logout.body, '');
  writeContract(document);
  assert.equal(
    Object.entries(document.paths)
      .filter(([path]) => !path.startsWith('/admin/v1/'))
      .map(([, route]) => route)
      .reduce(
        (n, route) =>
          n + ['get', 'post', 'put', 'patch', 'delete', 'options', 'head', 'trace']
            .filter((method) => method in route!).length,
        0,
      ),
    134,
  );
});

test('a provider timeout retains a verifiable code and a definite rejection discards only its own challenge', async () => {
  const original = fake.send;
  const p = phone(),
    h = headers();
  fake.send = async function (to: string, code: string) {
    this.outbox.push({ phone: to, code });
    throw new ProviderFailure('UNKNOWN');
  };
  try {
    assert.equal((await request('/auth/otp/send', { phone: p }, h)).statusCode, 503);
    const code = fake.outbox.findLast((x) => x.phone === p)!.code;
    assert.equal(
      (await request('/auth/otp/verify', { phone: p, code, device: device(h) }, h)).statusCode,
      200,
    );
    fake.send = async () => {
      throw new ProviderFailure('REJECTED');
    };
    const q = phone();
    assert.equal((await request('/auth/otp/send', { phone: q })).statusCode, 503);
    assert.equal(
      (await redis.redis.keys(namespace + 'otp:v2:' + policy.hashPhone(q) + ':*')).length,
      0,
    );
  } finally {
    fake.send = original;
  }
  const store = app.get(OtpStore);
  const hash = policy.hashPhone(phone());
  const ctx = {
    deviceId: randomUUID(),
    ip: '198.51.100.1',
    locale: 'en',
    appVersion: '1.0.0',
  };
  const first = await store.reserve(hash, 'same-code-hmac', ctx, policy.hashIp(ctx.ip));
  await redis.redis.del(namespace + 'otp:cooldown:' + hash);
  const second = await store.reserve(hash, 'same-code-hmac', ctx, policy.hashIp(ctx.ip));
  await store.reject(hash, first.challengeId, ctx);
  assert.equal(
    await redis.redis.hget(namespace + 'otp:v2:' + hash + ':' + ctx.deviceId, 'challenge_id'),
    second.challengeId,
  );
});

test('independent device, IP and spend budgets hold across different phone numbers', async () => {
  const store = app.get(OtpStore),
    env = app.get(Environment);
  const keys = [
    'OTP_SEND_PER_DEVICE_PER_H',
    'OTP_SEND_PER_IP_PER_H',
    'OTP_HOURLY_SEND_CAP',
    'OTP_DAILY_SEND_CAP',
  ];
  const saved = keys.map((k) => env.values[k]);
  const ctx = {
    deviceId: randomUUID(),
    ip: '198.51.100.2',
    locale: 'en',
    appVersion: '1.0.0',
  };
  const send = (c = ctx) =>
    store.reserve(policy.hashPhone(phone()), 'test-hmac', c, policy.hashIp(c.ip));
  try {
    env.values.OTP_SEND_PER_DEVICE_PER_H = '1';
    await send();
    await assert.rejects(send(), { code: 'AUTH_OTP_RATE_LIMITED' });
    env.values.OTP_SEND_PER_DEVICE_PER_H = '10000';
    env.values.OTP_SEND_PER_IP_PER_H = '1';
    const ip = { ...ctx, ip: '198.51.100.3', deviceId: randomUUID() };
    await send(ip);
    await assert.rejects(send({ ...ip, deviceId: randomUUID() }), {
      code: 'AUTH_OTP_RATE_LIMITED',
    });
    env.values.OTP_SEND_PER_IP_PER_H = '10000';
    env.values.OTP_HOURLY_SEND_CAP = '1';
    await assert.rejects(send({ ...ctx, deviceId: randomUUID() }), {
      code: 'AUTH_OTP_SEND_FAILED',
    });
    env.values.OTP_HOURLY_SEND_CAP = '10000';
    env.values.OTP_DAILY_SEND_CAP = '1';
    await assert.rejects(send({ ...ctx, deviceId: randomUUID() }), {
      code: 'AUTH_OTP_SEND_FAILED',
    });
  } finally {
    keys.forEach((k, i) => {
      env.values[k] = saved[i];
    });
  }
});

test('Valkey outage fails closed without sending SMS and readiness reports the failure', async () => {
  const count = fake.outbox.length;
  const ended = once(redis.redis, 'end');
  redis.redis.disconnect();
  await ended;
  try {
    const sent = await request('/auth/otp/send', { phone: phone() });
    assert.equal(sent.statusCode, 503);
    assert.equal(sent.json().error.code, 'SERVICE_UNAVAILABLE');
    assert.equal(fake.outbox.length, count);
    const ready = await app.inject('/v1/health/ready');
    assert.equal(ready.statusCode, 503);
    assert.equal(ready.json().error.code, 'SERVICE_UNAVAILABLE');
    assert.equal((await app.inject('/v1/health/live')).statusCode, 200);
  } finally {
    await redis.redis.connect();
  }
});

test('database failure rolls back login and never restores a consumed OTP', async () => {
  const p = phone(),
    h = headers();
  assert.equal((await request('/auth/otp/send', { phone: p }, h)).statusCode, 200);
  const code = fake.outbox.findLast((message) => message.phone === p)!.code;
  await owner.query('REVOKE INSERT ON sessions FROM dilki_app');
  try {
    const response = await request('/auth/otp/verify', { phone: p, code, device: device(h) }, h);
    assert.equal(response.statusCode, 500);
    assert.equal(response.json().error.code, 'SERVER_ERROR');
    assert(!response.body.includes(p));
    assert(!response.body.includes('Prisma'));
  } finally {
    await owner.query('GRANT INSERT ON sessions TO dilki_app');
  }
  assert.equal(
    (await request('/auth/otp/verify', { phone: p, code, device: device(h) }, h)).statusCode,
    410,
  );
  assert.equal(
    (await owner.query('SELECT id FROM users WHERE phone_hash=$1', [policy.hashPhone(p)])).rowCount,
    0,
  );
});

test('session purge removes expired families together and retains live replay history', async () => {
  const expired = await login(),
    live = await login();
  await request('/auth/refresh', { refresh_token: expired.refresh_token }, expired.h);
  await request('/auth/refresh', { refresh_token: live.refresh_token }, live.h);
  await owner.query(
    "UPDATE sessions SET created_at=now()-interval '4 days',expires_at=now()-interval '2 days' WHERE device_id=$1",
    [expired.h['x-device-id']],
  );
  await new PurgeExpiredSessionsJob(db).run();
  assert.equal(
    (await owner.query('SELECT id FROM sessions WHERE device_id=$1', [expired.h['x-device-id']]))
      .rowCount,
    0,
  );
  assert.equal(
    (
      await owner.query(
        'SELECT t.id FROM refresh_tokens t JOIN sessions s ON s.id=t.session_id WHERE s.device_id=$1',
        [live.h['x-device-id']],
      )
    ).rowCount,
    2,
  );
});

test('refresh of a child racing its parent cannot create two live tokens', async () => {
  const u = await login();
  const first = (await request('/auth/refresh', { refresh_token: u.refresh_token }, u.h)).json();
  const attempts = await Promise.all([
    request('/auth/refresh', { refresh_token: first.refresh_token }, u.h),
    request('/auth/refresh', { refresh_token: u.refresh_token }, u.h),
  ]);
  const result = await owner.query(
    `SELECT count(*)::int AS count FROM refresh_tokens t JOIN sessions s ON s.id=t.session_id
    WHERE s.device_id=$1 AND t.revoked_at IS NULL AND t.rotated_at IS NULL`,
    [u.h['x-device-id']],
  );
  assert(result.rows[0].count <= 1);
  assert(attempts.every((r) => [200, 401].includes(r.statusCode)));
});

test('expired challenges and grace boundary are rejected, and a cache clear cannot revive a revoked session', async () => {
  const p = phone(),
    h = headers();
  await request('/auth/otp/send', { phone: p }, h);
  await redis.redis.del(namespace + 'otp:v2:' + policy.hashPhone(p) + ':' + h['x-device-id']);
  assert.equal(
    (await request('/auth/otp/verify', { phone: p, code: '000001', device: device(h) }, h))
      .statusCode,
    410,
  );
  const u = await login();
  await request('/auth/refresh', { refresh_token: u.refresh_token }, u.h);
  await owner.query(
    "UPDATE refresh_tokens SET rotated_at=now()-interval '31 seconds' WHERE token_hash=$1",
    [
      await import('../src/modules/auth/infrastructure/token-signer.js').then((x) =>
        x.tokenHash(u.refresh_token),
      ),
    ],
  );
  assert.equal(
    (await request('/auth/refresh', { refresh_token: u.refresh_token }, u.h)).statusCode,
    401,
  );
  const auth = { ...u.h, authorization: `Bearer ${u.access_token}` };
  const keys = await redis.redis.keys(namespace + '*');
  if (keys.length) await redis.redis.del(...keys);
  assert.equal((await app.inject({ url: '/v1/auth/session', headers: auth })).statusCode, 401);
});

test('unsafe production configuration fails before serving requests', () => {
  assert.throws(
    () =>
      new Environment({
        ...process.env,
        APP_ENV: 'production',
        APP_CHECK_MODE: 'off',
      }),
  );
  assert.throws(
    () =>
      new Environment({
        ...process.env,
        HOST: '0.0.0.0',
        APP_CHECK_MODE: 'off',
      }),
  );
  assert.throws(
    () =>
      new Environment({
        ...process.env,
        OTP_PROVIDER: 'two_factor',
        TWOFACTOR_API_KEY: '',
      }),
  );
  assert.throws(
    () =>
      new Environment({
        ...process.env,
        OTP_PROVIDER: 'two_factor',
        TWOFACTOR_API_KEY: 'test-key',
        TWOFACTOR_BASE_URL: 'http://2factor.in',
      }),
  );
});

test('canonical, encoded and absolute auth routes share their public IP limit', async () => {
  const env = app.get(Environment);
  const previous = env.values.PUBLIC_REQUESTS_PER_IP_PER_MIN;
  const key = namespace + 'rl:requests:ip:' + policy.hashIp('127.0.0.1');
  await redis.redis.del(key);
  env.values.PUBLIC_REQUESTS_PER_IP_PER_MIN = '1';
  try {
    assert.equal(
      (
        await request('/auth/refresh', {
          refresh_token: 'unknown-token-with-enough-length',
        })
      ).statusCode,
      401,
    );
    for (const url of ['/v1/%61uth/refresh', 'http://example.test/v1/auth/refresh']) {
      const response = await app.inject({
        method: 'POST',
        url,
        headers: headers(),
        payload: { refresh_token: 'unknown-token-with-enough-length' },
      });
      assert.equal(response.statusCode, 429, response.body);
      assert.equal(response.json().error.code, 'RATE_LIMITED');
    }
    assert.equal((await app.inject('/v1/config')).statusCode, 429);
    assert.equal((await app.inject('/v1/health/live')).statusCode, 200);
  } finally {
    env.values.PUBLIC_REQUESTS_PER_IP_PER_MIN = previous;
    await redis.redis.del(key);
  }
});

test('refresh-token logout revokes an expired-access session and its rotated child', async () => {
  const u = await login();
  const auth = { ...u.h, authorization: `Bearer ${u.access_token}` };
  const session = (await app.inject({ url: '/v1/auth/session', headers: auth })).json();
  await request(
    '/devices',
    {
      device_id: u.h['x-device-id'],
      platform: 'ANDROID',
      app_version: '1.0.0',
      push_token: 'logout-push',
    },
    auth,
  );
  const rotated = (await request('/auth/refresh', { refresh_token: u.refresh_token }, u.h)).json();
  const env = app.get(Environment);
  const expired = await new SignJWT({
    sid: 'unused',
    device_id: u.h['x-device-id'],
  })
    .setProtectedHeader({ alg: 'ES256', kid: env.required('JWT_KEY_ID') })
    .setSubject(session.user.id)
    .setIssuer(env.required('JWT_ISSUER'))
    .setAudience(env.required('JWT_AUDIENCE'))
    .setIssuedAt(Math.floor(Date.now() / 1000) - 901)
    .setExpirationTime(Math.floor(Date.now() / 1000) - 1)
    .sign(createPrivateKey(readFileSync(env.path('JWT_PRIVATE_KEY_PATH'))));
  assert.equal(
    (await request('/auth/logout', {}, { ...u.h, authorization: `Bearer ${expired}` })).statusCode,
    401,
  );
  assert.equal(
    (
      await request(
        '/auth/logout',
        { refresh_token: u.refresh_token },
        { ...u.h, authorization: `Bearer ${expired}` },
      )
    ).statusCode,
    204,
  );
  assert.equal(
    (await request('/auth/refresh', { refresh_token: rotated.refresh_token }, u.h)).statusCode,
    401,
  );
  assert.equal((await app.inject({ url: '/v1/auth/session', headers: auth })).statusCode, 401);
  assert.equal(
    (await owner.query('SELECT push_token FROM devices WHERE device_id=$1', [u.h['x-device-id']]))
      .rows[0].push_token,
    null,
  );
  assert.equal(
    (await request('/auth/logout', { refresh_token: u.refresh_token }, u.h)).statusCode,
    204,
  );
});

test('one device cannot consume, overwrite or lock another device challenge for the same phone', async () => {
  const p = phone(),
    victim = headers(),
    attacker = headers();
  await request('/auth/otp/send', { phone: p }, victim);
  const victimCode = fake.outbox.findLast((message) => message.phone === p)!.code;
  const wrong = victimCode === '111111' ? '222222' : '111111';
  assert.equal(
    (
      await request(
        '/auth/otp/verify',
        { phone: p, code: wrong, device: device(attacker) },
        attacker,
      )
    ).statusCode,
    410,
  );
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(p));
  await request('/auth/otp/send', { phone: p }, attacker);
  const attackerCode = fake.outbox.findLast((message) => message.phone === p)!.code;
  const bad = attackerCode === '111111' ? '222222' : '111111';
  for (let i = 0; i < 5; i++)
    await request('/auth/otp/verify', { phone: p, code: bad, device: device(attacker) }, attacker);
  assert.equal(
    (
      await request(
        '/auth/otp/verify',
        { phone: p, code: victimCode, device: device(victim) },
        victim,
      )
    ).statusCode,
    200,
  );
  assert.equal(
    (await request('/auth/otp/send', { phone: p }, attacker)).json().error.code,
    'AUTH_OTP_LOCKED',
  );
});

test('a per-session refresh budget bounds database history growth', async () => {
  const u = await login(),
    env = app.get(Environment),
    previous = env.values.REFRESH_PER_SESSION_PER_MIN;
  env.values.REFRESH_PER_SESSION_PER_MIN = '1';
  try {
    const first = await request('/auth/refresh', { refresh_token: u.refresh_token }, u.h);
    assert.equal(first.statusCode, 200);
    const rejected = await request(
      '/auth/refresh',
      { refresh_token: first.json().refresh_token },
      u.h,
    );
    assert.equal(rejected.statusCode, 429);
    assert.equal(rejected.json().error.code, 'RATE_LIMITED');
  } finally {
    env.values.REFRESH_PER_SESSION_PER_MIN = previous;
  }
});

test('push token ownership moves safely between accounts and installs', async () => {
  const h = headers(),
    first = await login(phone(), h);
  const auth = { ...h, authorization: `Bearer ${first.access_token}` };
  await request(
    '/devices',
    {
      device_id: h['x-device-id'],
      platform: 'ANDROID',
      app_version: '1.0.0',
      push_token: 'unique-owner-push',
    },
    auth,
  );
  const second = await login(phone(), h);
  const devices = await owner.query('SELECT push_token FROM devices WHERE device_id=$1', [
    h['x-device-id'],
  ]);
  assert(devices.rows.every((row) => row.push_token === null));
  const other = await login();
  const otherAuth = {
    ...other.h,
    authorization: `Bearer ${other.access_token}`,
  };
  const secondAuth = { ...h, authorization: `Bearer ${second.access_token}` };
  const results = await Promise.all([
    request(
      '/devices',
      {
        device_id: h['x-device-id'],
        platform: 'ANDROID',
        app_version: '1.0.0',
        push_token: 'shared-registration',
      },
      secondAuth,
    ),
    request(
      '/devices',
      {
        device_id: other.h['x-device-id'],
        platform: 'ANDROID',
        app_version: '1.0.0',
        push_token: 'shared-registration',
      },
      otherAuth,
    ),
  ]);
  assert(results.every((result) => result.statusCode === 200));
  assert.equal(
    (await owner.query("SELECT id FROM devices WHERE push_token='shared-registration'")).rowCount,
    1,
  );
});

test('retention deletes old audit/delivery records through the owner role only', async () => {
  const old = randomUUID(),
    fresh = randomUUID();
  await owner.query(
    "INSERT INTO auth_events(id,type,result,created_at) VALUES ($1,'RETENTION','TEST',now()-interval '181 days'),($2,'RETENTION','TEST',now())",
    [old, fresh],
  );
  await owner.query(
    "INSERT INTO sms_deliveries(id,provider,phone_hash,status,sent_at) VALUES ($1,'fake',$3,'SENT',now()-interval '31 days'),($2,'fake',$3,'SENT',now())",
    [old, fresh, 'a'.repeat(64)],
  );
  assert.deepEqual(await purgeRetainedHistory(owner), {
    auth_events: 1,
    sms_deliveries: 1,
  });
  assert.equal((await owner.query('SELECT id FROM auth_events WHERE id=$1', [fresh])).rowCount, 1);
  const runtime = new Pool({ connectionString: process.env.DATABASE_URL });
  try {
    await assert.rejects(purgeRetainedHistory(runtime), /migration role/);
  } finally {
    await runtime.end();
  }
});

test('readiness coalesces concurrent requests and caches the probe briefly', async () => {
  let sql = 0,
    pings = 0;
  const ready = new GetReadinessUseCase(
    {
      $queryRaw: async () => {
        sql++;
        return [1];
      },
    } as unknown as Database,
    {
      connect: async () => {},
      redis: {
        ping: async () => {
          pings++;
          return 'PONG';
        },
      },
    } as unknown as ValkeyClient,
  );
  const responses = await Promise.all(Array.from({ length: 10 }, () => ready.execute()));
  assert(responses.every((result) => result.status === 'ok'));
  await ready.execute();
  assert.equal(sql, 1);
  assert.equal(pings, 1);
});

test('team admission restricts HTTP login, active sessions and token refresh without rotating rejected tokens', async () => {
  const admitted = phone();
  const excluded = phone();
  const allowedHash = policy.hashPhone(admitted);
  const keys = ['APP_ENV', 'TEST_TEAM_ACCESS_ENABLED', 'TEST_TEAM_PHONE_HASHES', 'OTP_PROVIDER', 'TWOFACTOR_API_KEY'];
  const previous = Object.fromEntries(keys.map((key) => [key, process.env[key]]));
  Object.assign(process.env, {
    APP_ENV: 'test',
    TEST_TEAM_ACCESS_ENABLED: 'true',
    TEST_TEAM_PHONE_HASHES: allowedHash,
    OTP_PROVIDER: 'two_factor',
    TWOFACTOR_API_KEY: 'test-provider-key',
  });
  let team: NestFastifyApplication | undefined;
  try {
    team = await createApp(false);
    const delivered = new Map<string, string>();
    team.get(OtpProvider).send = async (number: string, code: string) => {
      delivered.set(number, code);
      return 'team-test-message';
    };
    const h = headers();
    const post = (path: string, payload: object) =>
      team!.inject({ method: 'POST', url: '/v1' + path, headers: h, payload });
    const blocked = await post('/auth/otp/send', { phone: excluded });
    assert.equal(blocked.statusCode, 403);
    assert.equal(blocked.json().error.code, 'TEAM_ACCESS_REQUIRED');
    assert.equal(delivered.size, 0);
    const wrongVerify = await post('/auth/otp/verify', { phone: excluded, code: '123456', device: device(h) });
    assert.equal(wrongVerify.statusCode, 403);
    const sent = await post('/auth/otp/send', { phone: admitted });
    assert.equal(sent.statusCode, 200);
    const verified = await post('/auth/otp/verify', {
      phone: admitted, code: delivered.get(admitted), device: device(h),
    });
    assert.equal(verified.statusCode, 200);
    const tokens = verified.json();
    const authenticated = () => team!.inject({
      method: 'GET', url: '/v1/auth/session',
      headers: { ...h, authorization: 'Bearer ' + tokens.access_token },
    });
    assert.equal((await authenticated()).statusCode, 200);
    const allowed = team.get(Environment).teamPhoneHashes as Set<string>;
    allowed.clear();
    assert.equal((await authenticated()).statusCode, 403);
    const blockedRefresh = await post('/auth/refresh', { refresh_token: tokens.refresh_token });
    assert.equal(blockedRefresh.statusCode, 403);
    assert.equal(blockedRefresh.json().error.code, 'TEAM_ACCESS_REQUIRED');
    allowed.add(allowedHash);
    assert.equal((await authenticated()).statusCode, 200);
    assert.equal((await post('/auth/refresh', { refresh_token: tokens.refresh_token })).statusCode, 200);
  } finally {
    await team?.close();
    for (const key of keys) {
      if (previous[key] === undefined) delete process.env[key];
      else process.env[key] = previous[key];
    }
  }
});

test('public TEST signup admits a new phone and its session without manual feature lists', async () => {
  const changes = {
    APP_ENV: 'test', OTP_PROVIDER: 'two_factor', TWOFACTOR_API_KEY: 'test-provider-key',
    TEST_TEAM_ACCESS_ENABLED: 'false', TEST_TEAM_PHONE_HASHES: '', TEST_PUBLIC_ACCESS_ENABLED: 'true',
    RAZORPAY_KEY_ID: 'rzp_test_publicdemo', RAZORPAY_KEY_SECRET: 'test-provider-secret',
    WALLET_ENABLED: 'true', WALLET_PAID_ACCOUNTS: '',
    LOCAL_CHAT_ENABLED: 'false', LOCAL_CHAT_ACCOUNT_IDS: '', PAYOUTS_MODE: 'disabled',
  };
  const previous = Object.fromEntries(Object.keys(changes).map(key => [key, process.env[key]]));
  Object.assign(process.env, changes);
  let publicApp: NestFastifyApplication | undefined;
  try {
    await seedLegalSamples(owner, 'test');
    publicApp = await createApp(false);
    const delivered = new Map<string, string>();
    publicApp.get(OtpProvider).send = async (number: string, code: string) => {
      delivered.set(number, code);
      return 'public-test-provider-message';
    };
    const h = headers(), p = phone();
    const sent = await publicApp.inject({ method: 'POST', url: '/v1/auth/otp/send', headers: h, payload: { phone: p } });
    assert.equal(sent.statusCode, 200, sent.body);
    assert.equal(delivered.size, 1);
    const verified = await publicApp.inject({
      method: 'POST', url: '/v1/auth/otp/verify', headers: h,
      payload: { phone: p, code: delivered.get(p), device: device(h) },
    });
    assert.equal(verified.statusCode, 200, verified.body);
    const tokens = verified.json();
    const auth = { ...h, authorization: 'Bearer ' + tokens.access_token };
    const me = await publicApp.inject({ url: '/v1/users/me', headers: auth });
    assert.equal(me.statusCode, 200, me.body);
    const id = me.json().id;
    const incomplete = await publicApp.inject({ url: '/v1/wallet/store', headers: auth });
    assert.equal(incomplete.statusCode, 403, incomplete.body);
    const terms = await publicApp.inject('/v1/legal/terms');
    assert.equal(terms.statusCode, 200, terms.body);
    const accepted = await publicApp.inject({ method: 'POST', url: '/v1/legal/accept', headers: auth,
      payload: { type: 'terms', version: terms.json().version } });
    assert.equal(accepted.statusCode, 200, accepted.body);
    // A completed-profile fixture isolates feature admission; onboarding has its own HTTP suites.
    await owner.query(`UPDATE users SET gender='MALE',onboarding_step='DONE',profile_completed_at=now(),
      nickname='Public Test',date_of_birth='1998-03-12',state='KA',languages=ARRAY['en'],
      avatar_preset_id='v1-male-01' WHERE id=$1`, [id]);
    const store = await publicApp.inject({ url: '/v1/wallet/store', headers: auth });
    assert.equal(store.statusCode, 200, store.body);
    assert(store.json().bundles.length > 0);
    const chats = await publicApp.inject({ url: '/v1/chats', headers: auth });
    assert.equal(chats.statusCode, 200, chats.body);
    assert.deepEqual(chats.json().items, []);
    const refreshed = await publicApp.inject({ method: 'POST', url: '/v1/auth/refresh', headers: h, payload: { refresh_token: tokens.refresh_token } });
    assert.equal(refreshed.statusCode, 200, refreshed.body);
    assert.equal((await owner.query('SELECT id FROM ledger_accounts WHERE owner_id=$1', [id])).rowCount, 0);
  } finally {
    await publicApp?.close();
    for (const [key, value] of Object.entries(previous)) {
      if (value === undefined) delete process.env[key];
      else process.env[key] = value;
    }
  }
});

test('deployment configuration requires an explicit environment and safe proxy CIDRs', () => {
  for (const changes of [
    { APP_ENV: undefined },
    {
      APP_ENV: 'staging',
      OTP_PROVIDER: 'fake',
      APP_CHECK_MODE: 'monitor',
      FIREBASE_PROJECT_ID: 'test',
      TRUSTED_PROXY_CIDRS: '127.0.0.1/32',
    },
    { TRUSTED_PROXY_CIDRS: '0.0.0.0/0' },
    { TRUSTED_PROXY_CIDRS: '::/0' },
    { TRUSTED_PROXY_CIDRS: 'bad-proxy' },
  ])
    assert.throws(() => new Environment({ ...process.env, ...changes }));
});

test('subnet send limits aggregate rotating addresses and budget warnings fire at half capacity', async () => {
  const store = app.get(OtpStore);
  const env = app.get(Environment);
  const previous = env.values.OTP_SEND_PER_SUBNET_PER_H;
  env.values.OTP_SEND_PER_SUBNET_PER_H = '1';
  const context = (ip: string) => ({
    deviceId: randomUUID(),
    ip,
    locale: 'en',
    appVersion: '1.0.0',
  });
  const subnet = policy.hashSubnet('198.51.100.1');
  assert.equal(subnet, policy.hashSubnet('198.51.100.254'));
  assert.equal(subnet, policy.hashSubnet('::ffff:198.51.100.1'));
  assert.notEqual(subnet, policy.hashSubnet('198.51.101.1'));
  assert.equal(
    policy.hashSubnet('2001:db8:1234:1111::1'),
    policy.hashSubnet('2001:db8:1234:ffff::1'),
  );
  assert.notEqual(policy.hashSubnet('2001:db8:1234::1'), policy.hashSubnet('2001:db8:1235::1'));
  try {
    await store.reserve(
      policy.hashPhone(phone()),
      'test-hmac',
      context('198.51.100.1'),
      policy.hashIp('198.51.100.1'),
      subnet,
    );
    await assert.rejects(
      store.reserve(
        policy.hashPhone(phone()),
        'test-hmac',
        context('198.51.100.2'),
        policy.hashIp('198.51.100.2'),
        subnet,
      ),
      { code: 'AUTH_OTP_RATE_LIMITED' },
    );
  } finally {
    env.values.OTP_SEND_PER_SUBNET_PER_H = previous;
  }
  const { Logger } = await import('@nestjs/common');
  const originalWarn = Logger.prototype.warn;
  const warnings: unknown[] = [];
  const hour = Math.floor(Date.now() / 3600000);
  const key = namespace + 'spend:h:' + hour;
  const originalCount = await redis.redis.get(key);
  const originalTtl = await redis.redis.ttl(key);
  Logger.prototype.warn = function (message: unknown) {
    warnings.push(message);
  };
  try {
    const threshold = Math.ceil(env.number('OTP_HOURLY_SEND_CAP') / 2);
    await redis.redis.set(key, threshold - 1, 'EX', 3600);
    for (let i = 0; i < 2; i++)
      await store.reserve(
        policy.hashPhone(phone()),
        'test-hmac',
        context('203.0.113.' + (10 + i)),
        randomUUID(),
        randomUUID(),
      );
    assert.equal(
      warnings.filter(
        (entry) =>
          typeof entry === 'object' &&
          entry !== null &&
          'code' in entry &&
          entry.code === 'OTP_BUDGET_HALF_USED',
      ).length,
      1,
    );
  } finally {
    Logger.prototype.warn = originalWarn;
    if (originalCount === null) await redis.redis.del(key);
    else await redis.redis.set(key, originalCount, 'EX', Math.max(1, originalTtl));
  }
});

test('phone-hash rotation preserves an existing account and session history', async () => {
  const first = await login();
  await owner.query('UPDATE users SET phone_hash=$1 WHERE phone_e164=$2', [
    'b'.repeat(64),
    first.p,
  ]);
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(first.p));
  const second = await login(first.p, headers());
  assert.equal(second.is_new_user, false);
  const { rows } = await owner.query('SELECT id,phone_hash FROM users WHERE phone_e164=$1', [
    first.p,
  ]);
  assert.equal(rows.length, 1);
  assert.equal(rows[0].phone_hash, policy.hashPhone(first.p));
  const auth = { ...first.h, authorization: `Bearer ${first.access_token}` };
  assert.equal((await app.inject({ url: '/v1/auth/session', headers: auth })).statusCode, 200);
});

test('purge drains more than 100 expired sessions, a large family, and an idle dead session', async () => {
  const expired = await login(),
    idle = await login();
  const {
    rows: [seed],
  } = await owner.query('SELECT * FROM sessions WHERE device_id=$1', [expired.h['x-device-id']]);
  const {
    rows: [token],
  } = await owner.query('SELECT * FROM refresh_tokens WHERE session_id=$1', [seed.id]);
  await owner.query('UPDATE refresh_tokens SET rotated_at=now() WHERE id=$1', [token.id]);
  let parent = token.id;
  for (let i = 0; i < 250; i++) {
    const id = randomUUID();
    await owner.query(
      `INSERT INTO refresh_tokens(id,session_id,parent_id,token_hash,expires_at,rotated_at)
      VALUES ($1,$2,$3,$4,$5,now())`,
      [id, seed.id, parent, randomUUID().replaceAll('-', '').padEnd(64, '0'), token.expires_at],
    );
    parent = id;
  }
  await owner.query(
    `INSERT INTO sessions(id,user_id,device_id,created_at,last_used_at,expires_at,revoked_at)
    SELECT gen_random_uuid(),$1,$2,now()-interval '5 days',now()-interval '5 days',now()-interval '2 days',now()-interval '2 days'
    FROM generate_series(1,105)`,
    [seed.user_id, seed.device_id],
  );
  await owner.query(
    `UPDATE sessions SET created_at=now()-interval '4 days',expires_at=now()-interval '2 days' WHERE id=$1`,
    [seed.id],
  );
  await owner.query(`UPDATE sessions SET last_used_at=now()-interval '2 days' WHERE device_id=$1`, [
    idle.h['x-device-id'],
  ]);
  await owner.query(
    `UPDATE refresh_tokens SET created_at=now()-interval '3 days',expires_at=now()-interval '2 days'
    WHERE session_id IN(SELECT id FROM sessions WHERE device_id=$1)`,
    [idle.h['x-device-id']],
  );
  await new PurgeExpiredSessionsJob(db).run();
  assert.equal(
    (
      await owner.query('SELECT id FROM sessions WHERE device_id=ANY($1::uuid[])', [
        [expired.h['x-device-id'], idle.h['x-device-id']],
      ])
    ).rowCount,
    0,
  );
  assert.equal(
    (await owner.query('SELECT id FROM refresh_tokens WHERE session_id=$1', [seed.id])).rowCount,
    0,
  );
});

test('runtime startup rejects a migration-owner connection', async () => {
  const unsafe = new Database(
    new Environment({
      ...process.env,
      DATABASE_URL: process.env.MIGRATE_DATABASE_URL,
    }),
  );
  try {
    await assert.rejects(unsafe.onModuleInit(), /mutate authentication history/);
  } finally {
    await unsafe.$disconnect();
  }
});

test('refresh logout rejects null/malformed credentials and cannot revoke another device', async () => {
  const u = await login();
  for (const value of [null, '', 1, {}]) {
    const response = await request('/auth/logout', { refresh_token: value }, u.h);
    assert.equal(response.statusCode, 422, response.body);
  }
  assert.equal(
    (await request('/auth/logout', { refresh_token: u.refresh_token }, headers())).statusCode,
    204,
  );
  assert.equal(
    (await request('/auth/refresh', { refresh_token: u.refresh_token }, u.h)).statusCode,
    200,
  );
});

test('legacy bodyless bearer logout remains compatible and rejection audit results stay accurate', async () => {
  const u = await login();
  const response = await request('/auth/logout', undefined, {
    ...u.h,
    authorization: `Bearer ${u.access_token}`,
  });
  assert.equal(response.statusCode, 204, response.body);
  const p = phone(),
    h = headers();
  await request('/auth/otp/send', { phone: p }, h);
  const code = fake.outbox.findLast((message) => message.phone === p)!.code;
  const mismatch = await request(
    '/auth/otp/verify',
    { phone: p, code, device: device(headers()) },
    h,
  );
  assert.equal(mismatch.statusCode, 422);
  const wrong = code === '111111' ? '222222' : '111111';
  assert.equal(
    (await request('/auth/otp/verify', { phone: p, code: wrong, device: device(h) }, h)).statusCode,
    422,
  );
  const { rows } = await owner.query(
    'SELECT result FROM auth_events WHERE device_id=$1 AND type=$2',
    [h['x-device-id'], 'OTP_VERIFY_REJECTED'],
  );
  assert.deepEqual(rows.map((row) => row.result).sort(), ['AUTH_OTP_INVALID', 'DEVICE_MISMATCH']);
  const reused = await owner.query("SELECT result FROM auth_events WHERE type='REFRESH_REUSE'");
  assert(reused.rows.length > 0);
  assert(reused.rows.every((row) => row.result === 'REJECTED'));
});

test('two installs can exchange push destinations without a lock cycle', async () => {
  const first = await login(),
    second = await login();
  const register = (u: Awaited<ReturnType<typeof login>>, token: string) =>
    request(
      '/devices',
      {
        device_id: u.h['x-device-id'],
        platform: 'ANDROID',
        app_version: '1.0.0',
        push_token: token,
      },
      { ...u.h, authorization: `Bearer ${u.access_token}` },
    );
  assert.equal((await register(first, 'swap-first')).statusCode, 200);
  assert.equal((await register(second, 'swap-second')).statusCode, 200);
  const results = await Promise.all([
    register(first, 'swap-second'),
    register(second, 'swap-first'),
  ]);
  assert(
    results.every((response) => response.statusCode === 200),
    results.map((response) => response.body).join(' '),
  );
  const { rows } = await owner.query(
    'SELECT device_id,push_token FROM devices WHERE device_id=ANY($1::uuid[])',
    [[first.h['x-device-id'], second.h['x-device-id']]],
  );
  assert.equal(
    rows.find((row) => row.device_id === first.h['x-device-id']).push_token,
    'swap-second',
  );
  assert.equal(
    rows.find((row) => row.device_id === second.h['x-device-id']).push_token,
    'swap-first',
  );
});
