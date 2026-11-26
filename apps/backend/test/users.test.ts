import 'reflect-metadata';
import { before, after, test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { config } from 'dotenv';
import { Pool } from 'pg';
import type { PoolClient } from 'pg';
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
import { UsersRepository } from '../src/modules/users/application/ports.js';
import { openapi } from '../src/platform/openapi/openapi.js';
import { seedLegalSamples } from '../scripts/seed-legal-samples.js';
import { profileLocales } from '../src/modules/users/domain/profile-options.catalogue.js';

config({ path: resolve(backendRoot, '.env'), quiet: true });
let app: NestFastifyApplication,
  admin: Pool,
  owner: Pool,
  db: Database,
  redis: ValkeyClient,
  fake: FakeOtpProvider,
  policy: OtpPolicy;
const databaseName = `dilki_users_test_${process.pid}`;
const namespace = `users-test-${randomUUID()}:`;
let created = false,
  nextPhone = 6200000000;
const headers = () => ({ 'x-device-id': randomUUID(), 'x-app-version': '1.0.0+1' });
type Headers = ReturnType<typeof headers>;
const post = (path: string, payload: object, h: Record<string, string>) =>
  app.inject({ method: 'POST', url: '/v1' + path, payload, headers: h });
async function login(options: { phone?: string; h?: Headers; consent?: boolean } = {}) {
  const phone = options.phone ?? '+91' + nextPhone++,
    h = options.h ?? headers();
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(phone));
  assert.equal((await post('/auth/otp/send', { phone }, h)).statusCode, 200);
  const code = fake.outbox.findLast((message) => message.phone === phone)!.code;
  const verified = await post(
    '/auth/otp/verify',
    { phone, code, device: { id: h['x-device-id'], platform: 'ANDROID', app_version: '1.0.0+1' } },
    h,
  );
  assert.equal(verified.statusCode, 200, verified.body);
  const body = verified.json(),
    auth = { ...h, authorization: `Bearer ${body.access_token}` };
  const account = await app.inject({ url: '/v1/users/me', headers: auth });
  assert.equal(account.statusCode, 200, account.body);
  if (options.consent !== false) {
    const terms = (await app.inject('/v1/legal/terms')).json();
    assert.equal(
      (await post('/legal/accept', { type: 'terms', version: terms.version }, auth)).statusCode,
      200,
    );
  }
  return { phone, h, body, auth, id: account.json().id as string };
}
const me = (user: Awaited<ReturnType<typeof login>>) =>
  app.inject({ url: '/v1/users/me', headers: user.auth });
async function publishTerms(version: string, connection?: PoolClient) {
  const client = connection ?? (await owner.connect()),
    own = !connection,
    id = randomUUID();
  try {
    if (own) await client.query('BEGIN');
    await client.query(
      "INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,'terms',$2,(now() AT TIME ZONE 'UTC')::date)",
      [id, version],
    );
    await client.query(
      "INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,'en','Test Terms',$2::jsonb)",
      [id, JSON.stringify([{ type: 'paragraph', text: 'Test terms ' + version }])],
    );
    await client.query('UPDATE legal_documents SET published_at=now() WHERE id=$1', [id]);
    if (own) await client.query('COMMIT');
  } catch (error) {
    if (own) await client.query('ROLLBACK');
    throw error;
  } finally {
    if (own) client.release();
  }
}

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
    OTP_PROVIDER: 'fake',
    OTP_TEST_NUMBERS: '',
    APP_CHECK_MODE: 'off',
    HOST: '127.0.0.1',
    REDIS_KEY_PREFIX: namespace,
    PUBLIC_REQUESTS_PER_IP_PER_MIN: '10000',
    OTP_SEND_PER_IP_PER_H: '10000',
    OTP_SEND_PER_SUBNET_PER_H: '10000',
    OTP_SEND_PER_DEVICE_PER_H: '10000',
    OTP_VERIFY_PER_IP_PER_MIN: '10000',
    OTP_HOURLY_SEND_CAP: '10000',
    OTP_DAILY_SEND_CAP: '10000',
  });
  for (let i = 0; i < 2; i++)
    execFileSync('pnpm', ['exec', 'prisma', 'migrate', 'deploy'], {
      cwd: backendRoot,
      env: process.env,
      stdio: 'pipe',
    });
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
  try {
    if (created) {
      const deadline = Date.now() + 5000;
      while (true) {
        const {
          rows: [row],
        } = await admin.query(
          'SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1',
          [databaseName],
        );
        if (!row.count) break;
        assert(Date.now() < deadline, 'Users test database connections did not drain');
        await delay(10);
      }
      await admin.query(`DROP DATABASE ${databaseName}`);
    }
  } finally {
    await admin?.end();
  }
});

test('account read is authenticated, includes explicit unset gender and never exposes the full phone', async () => {
  const user = await login({ consent: false }),
    response = await me(user),
    body = response.json();
  assert.equal(body.gender, null);
  assert.equal(body.onboarding_step, 'GENDER');
  assert.equal(body.phone_masked, '+91******' + user.phone.slice(-4));
  assert(!response.body.includes(user.phone));
  for (const field of ['phone_e164', 'phone_hash', 'refresh_token', 'token_hash'])
    assert(!Object.hasOwn(body, field));
  assert.equal(response.headers['cache-control'], 'no-store');
  assert.equal((await app.inject({ url: '/v1/users/me', headers: headers() })).statusCode, 401);
  assert.equal((await post('/users/gender', { gender: 'MALE' }, headers())).statusCode, 401);
  const other = await login();
  const scoped = await app.inject({ url: '/v1/users/me?user_id=' + other.id, headers: user.auth });
  assert.equal(scoped.json().id, user.id);
});

test('female confirmation advances to role selection; male confirmation advances to profile as USER', async () => {
  for (const [gender, next] of [
    ['FEMALE', 'ROLE'],
    ['MALE', 'PROFILE'],
  ]) {
    const user = await login(),
      response = await post('/users/gender', { gender }, user.auth);
    assert.equal(response.statusCode, 200, response.body);
    assert.equal(response.json().session.onboarding_step, next);
    assert.equal(response.json().session.role, 'USER');
    assert.equal(response.json().session.legal_acceptance_required, false);
    const account = (await me(user)).json();
    assert.equal(account.gender, gender);
    assert.equal(account.onboarding_step, next);
    const session = (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json();
    assert.equal(session.session.onboarding_step, next);
    const returned = await login({ phone: user.phone });
    assert.equal((await me(returned)).json().gender, gender);
    assert.equal(returned.body.session.onboarding_step, next);
  }
});

test('same-gender retries retain current onboarding progress and append one audit event', async () => {
  const user = await login();
  const results = await Promise.all(
    Array.from({ length: 4 }, () => post('/users/gender', { gender: 'FEMALE' }, user.auth)),
  );
  assert(results.every((response) => response.statusCode === 200));
  await owner.query("UPDATE users SET onboarding_step='DONE' WHERE id=$1", [user.id]);
  const retry = await post('/users/gender', { gender: 'FEMALE' }, user.auth);
  assert.equal(retry.statusCode, 200);
  assert.equal(retry.json().session.onboarding_step, 'DONE');
  const { rows } = await owner.query(
    "SELECT * FROM auth_events WHERE type='GENDER_SET' AND user_id=$1",
    [user.id],
  );
  assert.equal(rows.length, 1);
  assert.equal(rows[0].device_id, user.h['x-device-id']);
  assert.equal(rows[0].ip_hash, policy.hashIp('127.0.0.1'));
});

test('conflicting confirmations on two devices choose exactly one value', async () => {
  const first = await login(),
    second = await login({ phone: first.phone });
  const results = await Promise.all([
    post('/users/gender', { gender: 'MALE' }, first.auth),
    post('/users/gender', { gender: 'FEMALE' }, second.auth),
  ]);
  assert.equal(results.filter((response) => response.statusCode === 200).length, 1);
  const rejected = results.find((response) => response.statusCode === 409)!;
  assert(rejected);
  assert.equal(rejected.json().error.code, 'USER_GENDER_LOCKED');
  const value = (await me(first)).json().gender;
  assert.equal((await me(second)).json().gender, value);
  assert.equal(
    (
      await owner.query("SELECT id FROM auth_events WHERE type='GENDER_SET' AND user_id=$1", [
        first.id,
      ])
    ).rowCount,
    1,
  );
});

test('gender validation rejects null, unsupported values and attempts to control identity or role', async () => {
  const user = await login();
  for (const payload of [
    {},
    { gender: null },
    { gender: 1 },
    { gender: 'male' },
    { gender: 'OTHER' },
    { gender: ['MALE'] },
    { gender: 'MALE', role: 'HOST' },
    { gender: 'MALE', user_id: randomUUID() },
    { gender: 'MALE', onboarding_step: 'DONE' },
  ]) {
    assert.equal((await post('/users/gender', payload, user.auth)).statusCode, 422);
  }
  assert.equal((await me(user)).json().gender, null);
});

test('first confirmation cannot bypass legal acceptance or a later terms publication', async () => {
  const user = await login({ consent: false });
  const missing = await post('/users/gender', { gender: 'MALE' }, user.auth);
  assert.equal(missing.statusCode, 403);
  assert.equal(missing.json().error.code, 'LEGAL_ACCEPTANCE_REQUIRED');
  let terms = (await app.inject('/v1/legal/terms')).json();
  await post('/legal/accept', { type: 'terms', version: terms.version }, user.auth);
  await publishTerms('updated-before-gender');
  assert.equal((await post('/users/gender', { gender: 'MALE' }, user.auth)).statusCode, 403);
  assert.equal((await me(user)).json().gender, null);
  terms = (await app.inject('/v1/legal/terms')).json();
  await post('/legal/accept', { type: 'terms', version: terms.version }, user.auth);
  assert.equal((await post('/users/gender', { gender: 'MALE' }, user.auth)).statusCode, 200);
  await publishTerms('updated-after-gender');
  const retry = await post('/users/gender', { gender: 'MALE' }, user.auth);
  assert.equal(retry.statusCode, 200);
  assert.equal(retry.json().session.legal_acceptance_required, true);
});

test('restricted accounts and revoked sessions cannot confirm gender', async () => {
  for (const status of ['BANNED', 'SUSPENDED', 'DELETING', 'UNDERAGE_BLOCKED']) {
    const user = await login();
    await owner.query('UPDATE users SET status=$1 WHERE id=$2', [status, user.id]);
    assert.equal((await post('/users/gender', { gender: 'MALE' }, user.auth)).statusCode, 403);
    assert.equal(
      (await owner.query('SELECT gender FROM users WHERE id=$1', [user.id])).rows[0].gender,
      null,
    );
  }
  const user = await login();
  await post('/auth/logout', { refresh_token: user.body.refresh_token }, user.h);
  assert.equal((await post('/users/gender', { gender: 'MALE' }, user.auth)).statusCode, 401);
});

test('repository rechecks session, device and account state inside the write transaction', async () => {
  const user = await login(),
    repository = app.get(UsersRepository);
  const {
    rows: [session],
  } = await owner.query('SELECT id FROM sessions WHERE user_id=$1', [user.id]);
  const ctx = {
    deviceId: user.h['x-device-id'],
    ip: '127.0.0.1',
    locale: 'en',
    appVersion: '1.0.0+1',
  };
  await assert.rejects(
    repository.setGender(user.id, session.id, 'MALE', { ...ctx, deviceId: randomUUID() }),
    { code: 'AUTH_UNAUTHENTICATED' },
  );
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [user.id]);
  await assert.rejects(repository.setGender(user.id, session.id, 'MALE', ctx), {
    code: 'ACCOUNT_RESTRICTED',
  });
  await owner.query("UPDATE users SET status='ACTIVE' WHERE id=$1", [user.id]);
  await owner.query('UPDATE sessions SET revoked_at=now() WHERE id=$1', [session.id]);
  await assert.rejects(repository.setGender(user.id, session.id, 'MALE', ctx), {
    code: 'AUTH_UNAUTHENTICATED',
  });
});

test('database runtime writes cannot change or clear a confirmed gender', async () => {
  const user = await login();
  await post('/users/gender', { gender: 'MALE' }, user.auth);
  await assert.rejects(db.$executeRaw`UPDATE users SET gender='FEMALE' WHERE id=${user.id}::uuid`);
  await assert.rejects(db.$executeRaw`UPDATE users SET gender=NULL WHERE id=${user.id}::uuid`);
  assert.equal(await db.$executeRaw`UPDATE users SET gender='MALE' WHERE id=${user.id}::uuid`, 1);
  assert.equal((await me(user)).json().gender, 'MALE');
  const unset = await login();
  await assert.rejects(db.$executeRaw`UPDATE users SET gender='OTHER' WHERE id=${unset.id}::uuid`);
});

test('advanced legacy accounts without gender are not guessed or reset', async () => {
  const user = await login();
  await owner.query("UPDATE users SET onboarding_step='PROFILE' WHERE id=$1", [user.id]);
  const response = await post('/users/gender', { gender: 'MALE' }, user.auth);
  assert.equal(response.statusCode, 409);
  assert.equal(response.json().error.code, 'USER_ONBOARDING_STATE_INVALID');
  const account = (await me(user)).json();
  assert.equal(account.gender, null);
  assert.equal(account.onboarding_step, 'PROFILE');
});

test('audit failure rolls back gender and onboarding together', async () => {
  const user = await login();
  await owner.query('REVOKE INSERT ON auth_events FROM dilki_app');
  try {
    assert.equal((await post('/users/gender', { gender: 'FEMALE' }, user.auth)).statusCode, 500);
  } finally {
    await owner.query('GRANT INSERT ON auth_events TO dilki_app');
  }
  const account = (await me(user)).json();
  assert.equal(account.gender, null);
  assert.equal(account.onboarding_step, 'GENDER');
  assert.equal((await post('/users/gender', { gender: 'FEMALE' }, user.auth)).statusCode, 200);
});

test('publication racing first gender confirmation cannot bypass the new legal gate', async () => {
  const user = await login(),
    publisher = await owner.connect();
  let pending: ReturnType<typeof post> | undefined;
  try {
    await publisher.query('BEGIN');
    await publisher.query(
      "SELECT pg_advisory_xact_lock(hashtextextended('dilki:legal-publication',0))",
    );
    await publishTerms('gender-publication-race', publisher);
    pending = post('/users/gender', { gender: 'FEMALE' }, user.auth);
    const deadline = Date.now() + 5000;
    while (true) {
      const {
        rows: [row],
      } = await owner.query(
        "SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1 AND wait_event='advisory'",
        [databaseName],
      );
      if (row.count) break;
      assert(Date.now() < deadline, 'Confirmation did not wait for publication');
      await delay(10);
    }
    await publisher.query('COMMIT');
    const result = await pending;
    assert.equal(result.statusCode, 403, result.body);
    assert.equal(result.json().error.code, 'LEGAL_ACCEPTANCE_REQUIRED');
    assert.equal((await me(user)).json().gender, null);
  } finally {
    await publisher.query('ROLLBACK');
    publisher.release();
    await pending;
  }
});

test('migration adds an unset gender without changing existing account values', async () => {
  const client = await owner.connect();
  try {
    await client.query('BEGIN');
    await client.query('CREATE SCHEMA gender_upgrade_proof');
    await client.query('SET LOCAL search_path=gender_upgrade_proof,public');
    await client.query('CREATE TABLE users(LIKE public.users INCLUDING ALL)');
    await client.query('ALTER TABLE users DROP COLUMN gender');
    await client.query(
      "INSERT INTO users(id,phone_e164,phone_hash,onboarding_step,nickname) VALUES($1,'+916299999999',$2,'PROFILE','Existing account')",
      [randomUUID(), 'f'.repeat(64)],
    );
    const before = (await client.query('SELECT to_jsonb(users) AS account FROM users')).rows[0]
      .account;
    await client.query(
      readFileSync(
        resolve(backendRoot, 'prisma/migrations/202611250006_user_gender/migration.sql'),
        'utf8',
      ),
    );
    const after = (await client.query('SELECT to_jsonb(users) AS account FROM users')).rows[0]
      .account;
    assert.equal(after.gender, null);
    delete after.gender;
    assert.deepEqual(after, before);
  } finally {
    await client.query('ROLLBACK');
    client.release();
  }
});

test('gender and account responses conform to OpenAPI, including nullable gender', async () => {
  const document = openapi(app),
    ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (value: Ajv2020) => void)(ajv);
  ajv.addSchema(document, 'users');
  const user = await login(),
    account = ajv.getSchema('users#/components/schemas/GetMyProfileResponse')!;
  assert(account((await me(user)).json()), JSON.stringify(account.errors));
  const confirmed = await post('/users/gender', { gender: 'FEMALE' }, user.auth);
  const gender = ajv.getSchema('users#/components/schemas/SetGenderResponse')!;
  assert(gender(confirmed.json()), JSON.stringify(gender.errors));
  assert(account((await me(user)).json()), JSON.stringify(account.errors));
});

test('profile options are authenticated, localized and usable at the next onboarding screen', async () => {
  assert.equal(
    (await app.inject({ url: '/v1/profile/options', headers: headers() })).statusCode,
    401,
  );
  const user = await login();
  await post('/users/gender', { gender: 'MALE' }, user.auth);
  const document = openapi(app),
    ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (value: Ajv2020) => void)(ajv);
  ajv.addSchema(document, 'profile');
  const validate = ajv.getSchema('profile#/components/schemas/GetProfileOptionsResponse')!;
  const before = (await me(user)).json();
  for (const locale of profileLocales) {
    const response = await app.inject({
      url: '/v1/profile/options',
      headers: { ...user.auth, 'accept-language': locale + '-IN' },
    });
    assert.equal(response.statusCode, 200, response.body);
    assert.equal(response.headers['content-language'], locale);
    assert.equal(response.headers['cache-control'], 'no-store');
    assert.equal(response.headers.vary, 'Accept-Language, Origin');
    const options = response.json();
    assert(validate(options), JSON.stringify(validate.errors));
    assert.equal(options.languages.options.length, 12);
    assert.equal(options.states.length, 36);
    assert.equal(Object.hasOwn(options, 'avatar'), false);
    assert.equal(Object.hasOwn(options, 'referral'), false);
  }
  const fallback = await app.inject({
    url: '/v1/profile/options',
    headers: { ...user.auth, 'accept-language': 'fr' },
  });
  assert.equal(fallback.headers['content-language'], 'en');
  assert.equal(
    fallback.json().states.find((row: { code: string }) => row.code === 'KA').name,
    'Karnataka',
  );
  assert.deepEqual(
    (await me(user)).json(),
    before,
    'Reading options must not advance or change the account',
  );
});

test('profile options follow live account/session authorization for users and hosts', async () => {
  const user = await login();
  await owner.query("UPDATE users SET role='HOST' WHERE id=$1", [user.id]);
  assert.equal(
    (await app.inject({ url: '/v1/profile/options', headers: user.auth })).statusCode,
    200,
  );
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [user.id]);
  assert.equal(
    (await app.inject({ url: '/v1/profile/options', headers: user.auth })).statusCode,
    403,
  );
  await owner.query("UPDATE users SET status='ACTIVE' WHERE id=$1", [user.id]);
  await post('/auth/logout', { refresh_token: user.body.refresh_token }, user.h);
  assert.equal(
    (await app.inject({ url: '/v1/profile/options', headers: user.auth })).statusCode,
    401,
  );
});
