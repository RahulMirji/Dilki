import 'reflect-metadata';
import { before, after, test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID, createHash } from 'node:crypto';
import sharp from 'sharp';
import { tmpdir } from 'node:os';
import { rm } from 'node:fs/promises';
import { StorageProvider } from '../src/modules/uploads/infrastructure/storage.provider.js';
import { MediaConfig } from '../src/modules/uploads/infrastructure/media-config.js';
import { MediaScanner } from '../src/modules/uploads/infrastructure/media-scanner.js';
import { ProcessMediaJob } from '../src/modules/uploads/jobs/process-media.job.js';
import { CleanOrphanedMediaJob } from '../src/modules/uploads/jobs/clean-orphaned-media.job.js';
import { ProfileSetupService } from '../src/modules/users/application/profile-setup.service.js';
import { unblockUnderageUser } from '../scripts/unblock-underage.js';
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
async function login(options: { phone?: string; h?: Headers; consent?: boolean; skipMeCheck?: boolean } = {}) {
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
  if (!options.skipMeCheck) assert.equal(account.statusCode, 200, account.body);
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
  await rm(resolve(tmpdir(), databaseName), { recursive: true, force: true });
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

test('seeded legal terms use clean titles, version 3.2 and matching 5 points in English and Hindi', async () => {
  for (const [locale, expectedTitle, expectedPrefix] of [
    ['en', 'Terms of Service', '1. Who can use Dilki'],
    ['hi', 'सेवा की शर्तें', '1. Dilki कौन इस्तेमाल कर सकता है'],
  ] as const) {
    const response = await app.inject({ url: `/v1/legal/terms?lang=${locale}` });
    assert.equal(response.statusCode, 200, response.body);
    const body = response.json();
    assert.equal(body.version, '3.2');
    assert.equal(body.title, expectedTitle);
    assert(!body.title.includes('[Local sample]'));
    assert.equal(body.blocks.length, 10);
    assert.equal(body.blocks[0].text, expectedPrefix);
    assert(!JSON.stringify(body.blocks).includes('LOCAL TEST SAMPLE'));
    assert(!JSON.stringify(body.blocks).includes('फ्रेंडू'));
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
  const scoped = await app.inject({
    url: '/v1/users/me?user_id=' + other.id,
    headers: user.auth,
  });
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
    repository.setGender(user.id, session.id, 'MALE', {
      ...ctx,
      deviceId: randomUUID(),
    }),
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
    assert.equal(options.avatar.presets.length, 10);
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

const validProfile = () => ({
  nickname: 'Aarav_22',
  date_of_birth: '1998-03-12',
  state: 'KA',
  languages: ['hi', 'en'],
});
async function profileUser(gender = 'MALE') {
  const user = await login();
  const response = await post('/users/gender', { gender }, user.auth);
  assert.equal(response.statusCode, 200, response.body);
  return user;
}
async function signedAvatar(
  user: Awaited<ReturnType<typeof login>>,
  bytes: Buffer,
  type = 'image/jpeg',
) {
  const response = await post(
    '/uploads/sign',
    {
      purpose: 'AVATAR',
      content_type: type,
      size_bytes: bytes.length,
      sha256: createHash('sha256').update(bytes).digest('hex'),
    },
    user.auth,
  );
  assert.equal(response.statusCode, 201, response.body);
  return response.json();
}
async function uploadBytes(ticket: Record<string, any>, bytes: Buffer) {
  const url = new URL(ticket.url);
  return app.inject({
    method: 'PUT',
    url: url.pathname + url.search,
    headers: ticket.headers,
    payload: bytes,
  });
}
function processor(scanner?: MediaScanner) {
  return new ProcessMediaJob(
    db,
    app.get(StorageProvider),
    scanner ?? new MediaScanner(app.get(MediaConfig)),
  );
}

test('nickname checks authenticate, give structured field reasons and never save', async () => {
  const user = await login(),
    before = (await me(user)).json();
  assert.equal(
    (await post('/users/nickname/check', { nickname: 'Aarav_22' }, user.h)).statusCode,
    401,
  );
  for (const nickname of ['Aarav_22', 'अनन्या', 'Kavya_2']) {
    const result = await post('/users/nickname/check', { nickname }, user.auth);
    assert.equal(result.statusCode, 204, result.body);
    assert.equal(result.body, '');
  }
  for (const [nickname, code] of [
    ['Aarav!', 'PROFILE_NICKNAME_INVALID'],
    ['Aarav 98765', 'PROFILE_NICKNAME_REJECTED'],
  ]) {
    const result = await post('/users/nickname/check', { nickname }, user.auth);
    assert.equal(result.statusCode, 422);
    assert.equal(result.json().error.code, code);
    assert.equal(result.json().error.details.fields[0].path, 'nickname');
  }
  assert.deepEqual((await me(user)).json(), before);
  assert.equal(
    (await post('/users/nickname/check', { nickname: 'Aarav', user_id: user.id }, user.auth))
      .statusCode,
    422,
  );
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [user.id]);
  assert.equal(
    (await post('/users/nickname/check', { nickname: 'Aarav' }, user.auth)).statusCode,
    403,
  );
});

test('profile creation persists fields and a non-expiring preset URL; retries preserve progress', async () => {
  const user = await profileUser();
  const response = await post(
    '/users/profile',
    { ...validProfile(), avatar_preset_id: 'v1-male-01' },
    user.auth,
  );
  assert.equal(response.statusCode, 200, response.body);
  assert.equal(response.json().session.onboarding_step, 'PERMISSIONS');
  const {
    rows: [saved],
  } = await owner.query('SELECT * FROM users WHERE id=$1', [user.id]);
  assert.equal(saved.nickname, 'Aarav_22');
  assert.deepEqual(saved.languages, ['hi', 'en']);
  assert.equal(saved.state, 'KA');
  assert(saved.avatar_url.endsWith('/presets/v1-male-01.webp'));
  assert.equal(new URL(saved.avatar_url).search, '');
  assert.equal(saved.avatar_asset_id, null);
  assert(saved.profile_completed_at);
  await owner.query("UPDATE users SET onboarding_step='DONE' WHERE id=$1", [user.id]);
  const retry = await post('/users/profile', validProfile(), user.auth);
  assert.equal(retry.statusCode, 200);
  assert.equal(retry.json().session.onboarding_step, 'DONE');
  const {
    rows: [events],
  } = await owner.query(
    "SELECT count(*)::int AS count FROM auth_events WHERE user_id=$1 AND type='PROFILE_COMPLETED'",
    [user.id],
  );
  assert.equal(events.count, 1);
});

test('profile setup defers languages and preserves existing selections when omitted', async () => {
  for (const languages of [[], ['hi']]) {
    const user = await profileUser();
    await owner.query('UPDATE users SET languages=$1 WHERE id=$2', [languages, user.id]);
    const { languages: _deferred, ...profile } = validProfile();
    const response = await post('/users/profile', profile, user.auth);
    assert.equal(response.statusCode, 200, response.body);
    const {
      rows: [saved],
    } = await owner.query('SELECT languages FROM users WHERE id=$1', [user.id]);
    assert.deepEqual(saved.languages, languages);
  }
});

test('female role intent advances to profile without granting host privileges', async () => {
  const user = await profileUser('FEMALE');
  const role = await post('/users/role', { role: 'HOST' }, user.auth);
  assert.equal(role.statusCode, 200, role.body);
  assert.equal(role.json().session.role, 'USER');
  assert.equal(role.json().session.intended_role, 'HOST');
  assert.equal(role.json().session.onboarding_step, 'PROFILE');
  const profile = await post('/users/profile', validProfile(), user.auth);
  assert.equal(profile.statusCode, 200, profile.body);
  assert.equal(profile.json().session.onboarding_step, 'HOST_VERIFICATION');
  assert.equal(profile.json().session.role, 'USER');
  const male = await profileUser();
  assert.equal((await post('/users/role', { role: 'HOST' }, male.auth)).statusCode, 409);
});

test('profile revalidates fields, legal/account/session state and rolls back audit failures', async () => {
  const user = await profileUser();
  for (const body of [
    { ...validProfile(), nickname: 'Aarav!' },
    { ...validProfile(), state: 'ZZ' },
    { ...validProfile(), languages: ['hi', 'hi'] },
    { ...validProfile(), languages: [] },
    { ...validProfile(), languages: null },
    { ...validProfile(), date_of_birth: '2024-02-30' },
    { ...validProfile(), avatar_preset_id: 'unknown' },
    { ...validProfile(), gender: 'FEMALE' },
  ])
    assert.equal((await post('/users/profile', body, user.auth)).statusCode, 422);
  await owner.query('REVOKE INSERT ON auth_events FROM dilki_app');
  try {
    assert.equal((await post('/users/profile', validProfile(), user.auth)).statusCode, 500);
  } finally {
    await owner.query('GRANT INSERT ON auth_events TO dilki_app');
  }
  const {
    rows: [row],
  } = await owner.query('SELECT nickname,profile_completed_at FROM users WHERE id=$1', [user.id]);
  assert.equal(row.nickname, null);
  assert.equal(row.profile_completed_at, null);
  const sid =
    user.body.session_id ??
    (await owner.query('SELECT id FROM sessions WHERE user_id=$1', [user.id])).rows[0].id;
  await assert.rejects(
    app.get(ProfileSetupService).save(user.id, sid, validProfile(), {
      deviceId: randomUUID(),
      ip: '127.0.0.1',
      locale: 'en',
      appVersion: '1',
    }),
    { code: 'AUTH_UNAUTHENTICATED' },
  );
  const unsigned = await login({ consent: false });
  assert.equal((await post('/users/profile', validProfile(), unsigned.auth)).statusCode, 403);
});

test('underage decisions commit restriction without storing a profile or raw DOB', async () => {
  const user = await profileUser();
  const result = await post(
    '/users/profile',
    { ...validProfile(), date_of_birth: '2012-03-12' },
    user.auth,
  );
  assert.equal(result.statusCode, 200, result.body);
  assert.equal(result.json().session.status, 'UNDERAGE_BLOCKED');
  const {
    rows: [row],
  } = await owner.query(
    'SELECT status,nickname,date_of_birth,profile_completed_at FROM users WHERE id=$1',
    [user.id],
  );
  assert.equal(row.status, 'UNDERAGE_BLOCKED');
  assert.equal(row.nickname, null);
  assert.equal(row.date_of_birth, null);
  assert.equal(row.profile_completed_at, null);
  const {
    rows: [blocks],
  } = await owner.query('SELECT count(*)::int AS count FROM underage_blocks');
  assert(blocks.count >= 1);
  assert.equal((await post('/users/profile', validProfile(), user.auth)).statusCode, 403);
});

test('real upload pipeline strips metadata and serves a stable owner-only private URL', async () => {
  const user = await profileUser(),
    other = await profileUser();
  const source = await sharp({
    create: { width: 800, height: 600, channels: 3, background: '#995577' },
  })
    .jpeg()
    .withExif({ IFD0: { Artist: 'Private' } })
    .toBuffer();
  const ticket = await signedAvatar(user, source);
  assert.equal(
    (
      await app.inject({
        url: `/v1/uploads/${ticket.upload_id}`,
        headers: other.auth,
      })
    ).statusCode,
    404,
  );
  assert.equal(
    (await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth)).statusCode,
    409,
  );
  assert.equal((await uploadBytes(ticket, source)).statusCode, 204);
  assert.equal(
    (await uploadBytes(ticket, source)).statusCode,
    409,
    'signed PUT cannot overwrite uploaded bytes',
  );
  assert.equal(
    (await post(`/uploads/${ticket.upload_id}/complete`, {}, other.auth)).statusCode,
    404,
  );
  const completed = await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth);
  assert.equal(completed.statusCode, 202, completed.body);
  assert.equal(completed.json().url, null);
  assert.equal(
    (
      await post(
        '/users/profile',
        { ...validProfile(), avatar_upload_id: ticket.upload_id },
        user.auth,
      )
    ).statusCode,
    422,
  );
  await processor().run();
  const status = await app.inject({
    url: `/v1/uploads/${ticket.upload_id}`,
    headers: user.auth,
  });
  assert.equal(status.json().status, 'APPROVED', status.body);
  assert.equal(new URL(status.json().url).search, '');
  const privateUrl = new URL(status.json().url);
  assert.equal((await app.inject({ url: privateUrl.pathname, headers: headers() })).statusCode, 401);
  assert.equal((await app.inject({ url: privateUrl.pathname, headers: other.auth })).statusCode, 404);
  const image = await app.inject({ url: privateUrl.pathname, headers: user.auth });
  assert.equal(image.headers['cache-control'], 'private, no-store');
  assert.equal(image.statusCode, 200, image.body);
  const metadata = await sharp(image.rawPayload).metadata();
  assert.equal(metadata.exif, undefined);
  assert.equal(metadata.width, 512);
  assert(image.rawPayload.length <= 100_000);
  assert.equal(
    (
      await app.inject({
        url: privateUrl.pathname,
        headers: { ...user.auth, 'if-none-match': 'old-public-cache' },
      })
    ).statusCode,
    200,
  );
  assert.equal(
    (
      await post(
        '/users/profile',
        { ...validProfile(), avatar_upload_id: ticket.upload_id },
        other.auth,
      )
    ).statusCode,
    422,
  );
  const saved = await post(
    '/users/profile',
    { ...validProfile(), avatar_upload_id: ticket.upload_id },
    user.auth,
  );
  assert.equal(saved.statusCode, 200, saved.body);
  assert.equal((await me(user)).json().avatar_url, status.json().url);
  const {
    rows: [asset],
  } = await owner.query('SELECT * FROM media_assets WHERE id=$1', [ticket.upload_id]);
  assert.equal(await app.get(StorageProvider).size(asset.quarantine_key), null);
  await processor().run();
  assert.equal(
    (await app.inject({ url: privateUrl.pathname, headers: user.auth })).statusCode,
    200,
    'private URL does not depend on upload expiry or worker jobs',
  );
});

test('media RLS hides unscoped rows and isolates account reads and writes across pooled transactions', async () => {
  const first = await profileUser(), second = await profileUser();
  const source = await sharp({ create: { width: 16, height: 16, channels: 3, background: 'green' } }).jpeg().toBuffer();
  const ticket = await signedAvatar(first, source);
  const mine = await db.mediaOwner(first.id, tx => tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets`);
  assert.deepEqual(mine.map(row => row.id), [ticket.upload_id]);
  const other = await db.mediaOwner(second.id, tx => tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets`);
  assert.deepEqual(other, []);
  const changed = await db.mediaOwner(second.id, tx => tx.$executeRaw`UPDATE media_assets SET reason_code='WRONG_OWNER' WHERE id=${ticket.upload_id}::uuid`);
  assert.equal(changed, 0);
  await assert.rejects(db.mediaOwner(first.id, tx => tx.$executeRaw`UPDATE media_assets SET user_id=${second.id}::uuid WHERE id=${ticket.upload_id}::uuid`));
  assert.deepEqual(await db.$queryRaw`SELECT id FROM media_assets`, [], 'owner and worker settings never escape their transaction');
  const worker = await db.mediaWorker(tx => tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets WHERE id=${ticket.upload_id}::uuid`);
  assert.equal(worker.length, 1);
  assert.deepEqual(await db.$queryRaw`SELECT id FROM media_assets`, []);
});

test('upload validation rejects oversize, checksum mismatch, disguised files, malware and expired tickets', async () => {
  const user = await profileUser();
  const base = {
    purpose: 'AVATAR',
    content_type: 'image/jpeg',
    size_bytes: 5_000_001,
    sha256: 'a'.repeat(64),
  };
  assert.equal((await post('/uploads/sign', base, user.auth)).statusCode, 422);
  assert.equal(
    (
      await post(
        '/uploads/sign',
        { ...base, content_type: 'image/svg+xml', size_bytes: 10 },
        user.auth,
      )
    ).statusCode,
    422,
  );
  const corrupt = Buffer.from('not a picture'),
    ticket = await signedAvatar(user, corrupt);
  const wrong = Buffer.alloc(corrupt.length);
  assert.equal((await uploadBytes(ticket, wrong)).statusCode, 422);
  const expired = new URL(ticket.url);
  expired.searchParams.set('expires', String(Date.now() - 1000));
  assert.equal(
    (
      await app.inject({
        method: 'PUT',
        url: expired.pathname + expired.search,
        headers: ticket.headers,
        payload: corrupt,
      })
    ).statusCode,
    403,
  );
  assert.equal((await uploadBytes(ticket, corrupt)).statusCode, 204);
  await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth);
  await processor().run();
  const status = await app.inject({
    url: `/v1/uploads/${ticket.upload_id}`,
    headers: user.auth,
  });
  assert.equal(status.json().status, 'REJECTED');
  assert.equal(status.json().url, null);
  const malware = Buffer.from('EICAR-STANDARD-ANTIVIRUS-TEST-FILE'),
    bad = await signedAvatar(user, malware);
  await uploadBytes(bad, malware);
  await post(`/uploads/${bad.upload_id}/complete`, {}, user.auth);
  await processor().run();
  assert.equal(
    (
      await app.inject({
        url: `/v1/uploads/${bad.upload_id}`,
        headers: user.auth,
      })
    ).json().reason_code,
    'MALWARE_DETECTED',
  );
});

test('scanner outages stay private and duplicate completion/jobs cannot publish twice', async () => {
  const user = await profileUser();
  const source = await sharp({
    create: { width: 32, height: 32, channels: 3, background: 'blue' },
  })
    .jpeg()
    .toBuffer();
  const ticket = await signedAvatar(user, source);
  await uploadBytes(ticket, source);
  await Promise.all([
    post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth),
    post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth),
  ]);
  const scanner = new MediaScanner(app.get(MediaConfig));
  scanner.malware = async () => {
    throw new Error('scanner offline');
  };
  await processor(scanner).run();
  const status = await app.inject({
    url: `/v1/uploads/${ticket.upload_id}`,
    headers: user.auth,
  });
  assert.equal(status.json().status, 'UPLOADED');
  assert.equal(status.json().url, null);
  await owner.query('UPDATE media_assets SET available_at=now() WHERE id=$1', [ticket.upload_id]);
  await Promise.all([processor().run(), processor().run()]);
  assert.equal(
    (
      await app.inject({
        url: `/v1/uploads/${ticket.upload_id}`,
        headers: user.auth,
      })
    ).json().status,
    'APPROVED',
  );
});

test('cleanup removes expired originals once, preserves every published image and drains later rows', async () => {
  const { CleanOrphanedMediaJob } = await import(
    '../src/modules/uploads/jobs/clean-orphaned-media.job.js'
  );
  const user = await profileUser(),
    source = await sharp({
      create: { width: 16, height: 16, channels: 3, background: 'green' },
    })
      .jpeg()
      .toBuffer();
  const first = await signedAvatar(user, source);
  await uploadBytes(first, source);
  await post(`/uploads/${first.upload_id}/complete`, {}, user.auth);
  await processor().run();
  await owner.query(
    "UPDATE media_assets SET upload_expires_at=now()-interval '2 hours' WHERE id=$1",
    [first.upload_id],
  );
  const job = new CleanOrphanedMediaJob(db, app.get(StorageProvider));
  await job.run();
  const {
    rows: [cleaned],
  } = await owner.query('SELECT status,raw_deleted_at,url FROM media_assets WHERE id=$1', [
    first.upload_id,
  ]);
  assert.equal(cleaned.status, 'APPROVED');
  assert(cleaned.raw_deleted_at);
  assert.equal((await app.inject({ url: new URL(cleaned.url).pathname, headers: user.auth })).statusCode, 200);
  const next = await signedAvatar(user, source);
  await uploadBytes(next, source);
  await owner.query(
    "UPDATE media_assets SET upload_expires_at=now()-interval '2 hours' WHERE id=$1",
    [next.upload_id],
  );
  await job.run();
  const {
    rows: [expired],
  } = await owner.query('SELECT status,raw_deleted_at FROM media_assets WHERE id=$1', [
    next.upload_id,
  ]);
  assert.equal(expired.status, 'DELETED');
  assert(expired.raw_deleted_at);
  assert.equal((await app.inject({ url: new URL(cleaned.url).pathname, headers: user.auth })).statusCode, 200);
});

test('gender-specific catalogue URLs serve immutable WebP and opposite-gender choices are rejected', async () => {
  for (const gender of ['MALE', 'FEMALE']) {
    const user = await profileUser(gender);
    if (gender === 'FEMALE')
      assert.equal((await post('/users/role', { role: 'USER' }, user.auth)).statusCode, 200);
    const options = await app.inject({
      url: '/v1/profile/options',
      headers: user.auth,
    });
    assert.equal(options.statusCode, 200);
    assert.equal(options.json().avatar.gender, gender);
    assert.equal(options.json().avatar.presets.length, 10);
    for (const preset of options.json().avatar.presets) {
      assert.equal(preset.gender, gender);
      const url = new URL(preset.url);
      assert.equal(url.search, '');
      const image = await app.inject({ url: url.pathname });
      assert.equal(image.statusCode, 200, preset.id);
      assert.equal(image.headers['content-type'], 'image/webp');
      assert(String(image.headers['cache-control']).includes('immutable'));
    }
    const opposite = gender === 'MALE' ? 'female' : 'male';
    const rejected = await post(
      '/users/profile',
      { ...validProfile(), avatar_preset_id: `v1-${opposite}-01` },
      user.auth,
    );
    assert.equal(rejected.statusCode, 422, rejected.body);
    assert.equal(rejected.json().error.code, 'PROFILE_AVATAR_INVALID');
    const accepted = await post(
      '/users/profile',
      { ...validProfile(), avatar_preset_id: `v1-${gender.toLowerCase()}-01` },
      user.auth,
    );
    assert.equal(accepted.statusCode, 200, accepted.body);
  }
  const unconfirmed = await login();
  const options = await app.inject({
    url: '/v1/profile/options',
    headers: unconfirmed.auth,
  });
  assert.equal(options.json().avatar.gender, null);
  assert.equal(options.json().avatar.presets.length, 0);
});

test('a reclaimed worker lease cannot publish or delete the new worker source', async () => {
  const user = await profileUser(),
    source = await sharp({
      create: { width: 32, height: 32, channels: 3, background: 'purple' },
    })
      .jpeg()
      .toBuffer();
  const ticket = await signedAvatar(user, source);
  await uploadBytes(ticket, source);
  await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth);
  const scanner = new MediaScanner(app.get(MediaConfig));
  scanner.moderate = async () => {
    await owner.query(
      "UPDATE media_assets SET lease_id=$1,lease_until=now()+interval '2 minutes' WHERE id=$2",
      [randomUUID(), ticket.upload_id],
    );
    return 'APPROVED';
  };
  await processor(scanner).run();
  const {
    rows: [row],
  } = await owner.query('SELECT * FROM media_assets WHERE id=$1', [ticket.upload_id]);
  assert.equal(row.status, 'SCANNING');
  assert.equal(row.url, null);
  assert.equal(await app.get(StorageProvider).size(row.quarantine_key), source.length);
  await owner.query("UPDATE media_assets SET lease_until=now()-interval '1 second' WHERE id=$1", [
    ticket.upload_id,
  ]);
  await processor().run();
  assert.equal(
    (
      await app.inject({
        url: `/v1/uploads/${ticket.upload_id}`,
        headers: user.auth,
      })
    ).json().status,
    'APPROVED',
  );
});

test('permissions completion advances user to DONE and serves shell, home and hosts contracts', async () => {
  const user = await profileUser();
  assert.equal(
    (await post('/users/permissions', { camera: true, microphone: false, notifications: true }, user.auth))
      .statusCode,
    409,
  );
  assert.equal(
    (await app.inject({ url: '/v1/home', headers: user.auth })).statusCode,
    409,
  );
  const completed = await post('/users/profile', { ...validProfile(), avatar_preset_id: 'v1-male-01' }, user.auth);
  assert.equal(completed.statusCode, 200, completed.body);
  assert.equal(completed.json().session.onboarding_step, 'PERMISSIONS');

  assert.equal(
    (await post('/users/permissions', { camera: 'yes', microphone: false, notifications: true }, user.auth))
      .statusCode,
    422,
  );
  assert.equal(
    (
      await post(
        '/users/permissions',
        { camera: true, microphone: false, notifications: true, extra: 1 },
        user.auth,
      )
    ).statusCode,
    422,
  );

  await publishTerms('terms-perm-gate-' + randomUUID());
  assert.equal(
    (await post('/users/permissions', { camera: true, microphone: false, notifications: true }, user.auth))
      .statusCode,
    403,
  );
  const latestTerms = (await app.inject('/v1/legal/terms')).json();
  assert.equal((await post('/legal/accept', { type: 'terms', version: latestTerms.version }, user.auth)).statusCode, 200);

  const perm = await post(
    '/users/permissions',
    { camera: true, microphone: false, notifications: true },
    user.auth,
  );
  assert.equal(perm.statusCode, 200, perm.body);
  assert.equal(perm.json().session.onboarding_step, 'DONE');
  const retry = await post(
    '/users/permissions',
    { camera: true, microphone: true, notifications: false },
    user.auth,
  );
  assert.equal(retry.statusCode, 200, retry.body);
  assert.equal(retry.json().session.onboarding_step, 'DONE');

  const {
    rows: [deviceRow],
  } = await owner.query(
    'SELECT camera_granted,microphone_granted,notifications_granted,permissions_updated_at FROM devices WHERE user_id=$1 AND device_id=$2',
    [user.id, user.h['x-device-id']],
  );
  assert.equal(deviceRow.camera_granted, true);
  assert.equal(deviceRow.microphone_granted, true);
  assert.equal(deviceRow.notifications_granted, false);
  assert(deviceRow.permissions_updated_at);
  const {
    rows: [permEvents],
  } = await owner.query(
    "SELECT count(*)::int AS count FROM auth_events WHERE user_id=$1 AND type='PERMISSIONS_COMPLETED'",
    [user.id],
  );
  assert.equal(permEvents.count, 1);

  const document = openapi(app);
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (value: Ajv2020) => void)(ajv);
  ajv.addSchema(document, 'postOnboarding');
  for (const [path, assertBody] of [
    [
      '/v1/shell/summary',
      (body: Record<string, unknown>) => {
        assert.equal(body.nickname, 'Aarav_22');
        assert.match(String(body.public_id), /^\d+$/);
        assert.equal(body.diamond_balance, 0);
        assert.equal(body.available_earnings, null);
        assert.equal(body.is_approved_host, false);
        assert.equal(body.unread_chats, 0);
      },
    ],
    [
      '/v1/home',
      (body: Record<string, unknown>) => {
        assert.equal(body.balance, 0);
        assert.deepEqual(body.banners, []);
        assert.deepEqual(body.categories, ['POPULAR', 'NEW', 'VIDEO', 'AUDIO']);
        assert.equal(body.host_verification_pending, false);
        assert.equal((body.me as Record<string, unknown>).nickname, 'Aarav_22');
      },
    ],
    [
      '/v1/hosts?category=POPULAR',
      (body: Record<string, unknown>) => {
        assert.deepEqual(body.featured, []);
        assert.deepEqual(body.items, []);
        assert.equal(body.next_cursor, null);
      },
    ],
    [
      '/v1/hosts/presence?ids=HST-1',
      (body: Record<string, unknown>) => {
        assert.deepEqual(body.presence, {});
      },
    ],
    [
      '/v1/wallet/offer',
      (body: Record<string, unknown>) => {
        assert.equal(body.offer, null);
      },
    ],
  ] as const) {
    const res = await app.inject({ url: path, headers: user.auth });
    assert.equal(res.statusCode, 200, `${path}: ${res.body}`);
    const pathname = path.split('?')[0];
    const schema = ajv.getSchema(
      `postOnboarding#/paths/${pathname.replaceAll('/', '~1')}/get/responses/200/content/application~1json/schema`,
    )!;
    assert(schema(res.json()), `${path}: ${JSON.stringify(schema.errors)}`);
    assertBody(res.json());
  }

  assert.equal((await app.inject({ url: '/v1/hosts?category=BOGUS', headers: user.auth })).statusCode, 422);

  const pendingHost = await profileUser('FEMALE');
  assert.equal((await post('/users/role', { role: 'HOST' }, pendingHost.auth)).statusCode, 200);
  assert.equal((await post('/users/profile', validProfile(), pendingHost.auth)).statusCode, 200);
  assert.equal(
    (await post('/users/permissions', { camera: true, microphone: true, notifications: true }, pendingHost.auth))
      .statusCode,
    409,
  );
  const hostHome = await app.inject({ url: '/v1/home', headers: pendingHost.auth });
  assert.equal(hostHome.statusCode, 200, hostHome.body);
  assert.equal(hostHome.json().host_verification_pending, true);
});

test('migration 011 moves LIVE_PHOTO users to PERMISSIONS, adds public_id and drops LIVE_PHOTO constraint', async () => {
  const client = await owner.connect();
  try {
    await client.query('BEGIN');
    await client.query('CREATE SCHEMA remove_live_photo_proof');
    await client.query('SET LOCAL search_path=remove_live_photo_proof,public');
    await client.query(`
      CREATE TABLE users (
        id uuid PRIMARY KEY,
        phone_e164 varchar(13) NOT NULL UNIQUE,
        phone_hash char(64) NOT NULL UNIQUE,
        status text NOT NULL DEFAULT 'ACTIVE',
        role text NOT NULL DEFAULT 'USER',
        onboarding_step text NOT NULL DEFAULT 'GENDER' CHECK (onboarding_step IN ('GENDER','ROLE','PROFILE','LIVE_PHOTO','PERMISSIONS','HOST_VERIFICATION','DONE')),
        nickname text
      );
      CREATE TABLE devices (
        id uuid PRIMARY KEY,
        user_id uuid NOT NULL REFERENCES users(id),
        device_id uuid NOT NULL
      );
    `);
    const uid = randomUUID();
    await client.query(
      "INSERT INTO users(id,phone_e164,phone_hash,onboarding_step,nickname) VALUES($1,'+916288888888',$2,'LIVE_PHOTO','Legacy Live Photo')",
      [uid, 'a'.repeat(64)],
    );
    await client.query(
      readFileSync(
        resolve(
          backendRoot,
          'prisma/migrations/202611260011_remove_live_photo_and_onboarding_permissions/migration.sql',
        ),
        'utf8',
      ),
    );
    const {
      rows: [migrated],
    } = await client.query('SELECT onboarding_step, public_id FROM users WHERE id=$1', [uid]);
    assert.equal(migrated.onboarding_step, 'PERMISSIONS');
    assert.match(migrated.public_id, /^\d+$/);
    await assert.rejects(
      client.query(
        "INSERT INTO users(id,phone_e164,phone_hash,onboarding_step) VALUES($1,'+916288888889',$2,'LIVE_PHOTO')",
        [randomUUID(), 'b'.repeat(64)],
      ),
    );
  } finally {
    await client.query('ROLLBACK');
    client.release();
  }
});

test('image bodies are rejected with 415 before auth on non-upload routes and R2 hides local PUT', async () => {
  const bigImage = Buffer.alloc(150_000, 1);
  for (const url of ['/v1/auth/otp/send', '/v1/users/profile', '/v1/users/permissions']) {
    const res = await app.inject({
      method: 'POST',
      url,
      headers: { 'content-type': 'image/png; charset=binary' },
      payload: bigImage,
    });
    assert.equal(res.statusCode, 415, `${url}: ${res.body}`);
  }
  assert.equal((await app.inject('/v1/media/presets/v1-male-99.webp')).statusCode, 404);
  assert.equal((await app.inject('/v1/media/presets/..%2Fsecret.webp')).statusCode, 404);

  const savedEnv = { ...process.env };
  Object.assign(process.env, {
    APP_ENV: 'test',
    MEDIA_STORAGE_DRIVER: 'r2',
    MEDIA_SCANNER: 'clamav',
    MEDIA_MODERATION: 'vision',
    MEDIA_API_BASE_URL: 'https://api.test/v1',
    MEDIA_PUBLIC_BASE_URL: 'https://cdn.test',
    R2_ENDPOINT: 'https://example.r2.cloudflarestorage.com',
    R2_ACCESS_KEY_ID: 'test-access',
    R2_SECRET_ACCESS_KEY: 'test-secret',
    R2_QUARANTINE_BUCKET: 'private',
    R2_PUBLIC_BUCKET: 'public',
    R2_AVATAR_BUCKET: 'private-avatars',
  });
  let r2App: NestFastifyApplication | undefined;
  try {
    r2App = await createApp(false);
    const localPut = await r2App.inject({
      method: 'PUT',
      url: `/v1/uploads/${randomUUID()}/content`,
      headers: { 'content-type': 'image/jpeg' },
      payload: Buffer.from([0xff, 0xd8, 0xff]),
    });
    assert.equal(localPut.statusCode, 415, localPut.body);
    const localPutJson = await r2App.inject({
      method: 'PUT',
      url: `/v1/uploads/${randomUUID()}/content`,
      headers: { 'content-type': 'application/json' },
      payload: {},
    });
    assert.equal(localPutJson.statusCode, 404, localPutJson.body);
  } finally {
    await r2App?.close();
    process.env = savedEnv;
  }
});

test('phone-keyed underage block covers re-registration and unblock lifts access with audit', async () => {
  const user = await profileUser();
  const blockRes = await post(
    '/users/profile',
    { ...validProfile(), date_of_birth: '2012-03-12' },
    user.auth,
  );
  assert.equal(blockRes.statusCode, 200);
  assert.equal(blockRes.json().session.status, 'UNDERAGE_BLOCKED');

  // Even on another account with the same phone number (for example after deletion), active underage_blocks holds.
  await owner.query("UPDATE users SET status='ACTIVE' WHERE id=$1", [user.id]);
  const reLogin = await login({ phone: user.phone, consent: false, skipMeCheck: true });
  // The OTP verify response itself carries the blocked session (login returns 200, guard fires later).
  assert.equal(reLogin.body.session.status, 'UNDERAGE_BLOCKED');

  await unblockUnderageUser(owner, user.id, process.env.PHONE_HASH_KEY!);
  const afterOwnerUnblock = await app.inject({ url: '/v1/auth/session', headers: reLogin.auth });
  assert.equal(afterOwnerUnblock.json().session.status, 'ACTIVE');
  assert.equal(afterOwnerUnblock.json().session.onboarding_step, 'PROFILE');

  // Service method also clears the hold, audits PROFILE_UNDERAGE_UNBLOCKED, and allows adult completion.
  const secondBlock = await post(
    '/users/profile',
    { ...validProfile(), date_of_birth: '2012-03-12' },
    reLogin.auth,
  );
  assert.equal(secondBlock.json().session.status, 'UNDERAGE_BLOCKED');
  const unblocked = await app.get(ProfileSetupService).unblockUnderage(user.id);
  assert.equal(unblocked.session.status, 'ACTIVE');
  assert.equal(unblocked.session.onboarding_step, 'PROFILE');
  const adult = await post('/users/profile', validProfile(), reLogin.auth);
  assert.equal(adult.statusCode, 200, adult.body);
  assert.equal(adult.json().session.onboarding_step, 'PERMISSIONS');
  const {
    rows: [ev],
  } = await owner.query(
    "SELECT count(*)::int AS count FROM auth_events WHERE user_id=$1 AND type='PROFILE_UNDERAGE_UNBLOCKED'",
    [user.id],
  );
  assert.equal(ev.count, 2);
});

test('expired worker leases at max attempts transition to NEEDS_REVIEW without re-scanning and cleanup isolates row errors', async () => {
  const user = await profileUser();
  const source = await sharp({
    create: { width: 32, height: 32, channels: 3, background: 'blue' },
  })
    .jpeg()
    .toBuffer();
  const capped = await signedAvatar(user, source);
  await uploadBytes(capped, source);
  await post(`/uploads/${capped.upload_id}/complete`, {}, user.auth);
  await owner.query(
    "UPDATE media_assets SET status='SCANNING', attempts=5, lease_until=now()-interval '5 minutes', lease_id=$1 WHERE id=$2",
    [randomUUID(), capped.upload_id],
  );
  let calls = 0;
  const scanner = new MediaScanner(app.get(MediaConfig));
  scanner.malware = async () => {
    calls++;
  };
  scanner.moderate = async () => {
    calls++;
    return 'APPROVED';
  };
  await processor(scanner).run();
  assert.equal(calls, 0);
  const {
    rows: [reviewed],
  } = await owner.query('SELECT status, reason_code FROM media_assets WHERE id=$1', [capped.upload_id]);
  assert.equal(reviewed.status, 'NEEDS_REVIEW');
  assert.equal(reviewed.reason_code, 'PROCESSING_UNAVAILABLE');

  const first = await signedAvatar(user, source);
  const second = await signedAvatar(user, source);
  const expiredBlockHash = createHash('sha256').update('expired-block-' + randomUUID()).digest('hex');
  await owner.query(
    "INSERT INTO underage_blocks(block_hash, expires_at) VALUES($1, now()-interval '1 minute')",
    [expiredBlockHash],
  );
  await owner.query(
    "UPDATE media_assets SET upload_expires_at=now()-interval '2 hours', updated_at=now()-interval '2 hours' WHERE id=$1",
    [first.upload_id],
  );
  await owner.query(
    "UPDATE media_assets SET upload_expires_at=now()-interval '2 hours', updated_at=now()-interval '1 hour' WHERE id=$1",
    [second.upload_id],
  );
  const baseStorage = app.get(StorageProvider);
  const flakyStorage = Object.create(baseStorage) as StorageProvider;
  flakyStorage.removeRaw = async (key: string) => {
    if (key.includes(first.upload_id)) throw new Error('Transient R2 error');
    return baseStorage.removeRaw(key);
  };
  await new CleanOrphanedMediaJob(db, flakyStorage).run();
  const {
    rows: [firstRow],
  } = await owner.query('SELECT raw_deleted_at, status FROM media_assets WHERE id=$1', [first.upload_id]);
  const {
    rows: [secondRow],
  } = await owner.query('SELECT raw_deleted_at, status FROM media_assets WHERE id=$1', [second.upload_id]);
  const {
    rows: [blockCheck],
  } = await owner.query('SELECT count(*)::int AS count FROM underage_blocks WHERE block_hash=$1', [
    expiredBlockHash,
  ]);
  assert.equal(firstRow.raw_deleted_at, null);
  assert.equal(secondRow.status, 'DELETED');
  assert(secondRow.raw_deleted_at);
  assert.equal(blockCheck.count, 0);
});

test('authorization and profile_completed_at gates cover new onboarding, upload, and bootstrap routes', async () => {
  const user = await profileUser();
  const other = await profileUser();
  const source = await sharp({
    create: { width: 24, height: 24, channels: 3, background: 'orange' },
  })
    .jpeg()
    .toBuffer();
  const ticket = await signedAvatar(user, source);
  await uploadBytes(ticket, source);
  await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth);
  await processor().run();

  // Cross-user access fails closed with 404.
  assert.equal((await app.inject({ url: `/v1/uploads/${ticket.upload_id}`, headers: other.auth })).statusCode, 404);
  assert.equal(
    (await app.inject({ url: `/v1/uploads/${ticket.upload_id}/image`, headers: other.auth })).statusCode,
    404,
  );
  assert.equal((await post(`/uploads/${ticket.upload_id}/complete`, {}, other.auth)).statusCode, 404);

  // Unauthenticated access returns 401 on every new route.
  for (const [method, url, payload] of [
    ['POST', '/v1/users/role', { role: 'USER' }],
    ['POST', '/v1/users/permissions', { camera: true, microphone: true, notifications: true }],
    ['POST', '/v1/uploads/sign', { purpose: 'AVATAR', content_type: 'image/jpeg', size_bytes: 10, sha256: 'a'.repeat(64) }],
    ['POST', `/v1/uploads/${ticket.upload_id}/complete`, {}],
    ['GET', `/v1/uploads/${ticket.upload_id}`, undefined],
    ['GET', `/v1/uploads/${ticket.upload_id}/image`, undefined],
    ['GET', '/v1/shell/summary', undefined],
    ['GET', '/v1/home', undefined],
    ['GET', '/v1/hosts', undefined],
    ['GET', '/v1/hosts/presence', undefined],
    ['GET', '/v1/wallet/offer', undefined],
  ] as const) {
    assert.equal(
      (await app.inject({ method, url, payload, headers: user.h })).statusCode,
      401,
      `${method} ${url}`,
    );
  }

  // Incomplete profile cannot skip to PERMISSIONS or post-onboarding bootstrap routes.
  await owner.query("UPDATE users SET onboarding_step='PERMISSIONS', profile_completed_at=NULL WHERE id=$1", [
    user.id,
  ]);
  assert.equal(
    (await post('/users/permissions', { camera: true, microphone: true, notifications: true }, user.auth))
      .statusCode,
    409,
  );
  await owner.query("UPDATE users SET onboarding_step='DONE', profile_completed_at=NULL WHERE id=$1", [user.id]);
  for (const url of ['/v1/shell/summary', '/v1/home', '/v1/hosts', '/v1/hosts/presence', '/v1/wallet/offer']) {
    assert.equal((await app.inject({ url, headers: user.auth })).statusCode, 409, url);
  }

  // Suspended accounts are rejected across upload routes as well.
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [user.id]);
  assert.equal(
    (
      await post(
        '/uploads/sign',
        { purpose: 'AVATAR', content_type: 'image/jpeg', size_bytes: 10, sha256: 'a'.repeat(64) },
        user.auth,
      )
    ).statusCode,
    403,
  );
});

test('migration 012 moves incomplete PERMISSIONS users to PROFILE and generates non-sequential public_id', async () => {
  const client = await owner.connect();
  try {
    await client.query('BEGIN');
    await client.query('CREATE SCHEMA migration_012_proof');
    await client.query('SET LOCAL search_path=migration_012_proof,public');
    await client.query(`
      CREATE SEQUENCE users_public_id_seq START WITH 1 INCREMENT BY 1;
      CREATE TABLE users (
        id uuid PRIMARY KEY,
        public_id text NOT NULL DEFAULT nextval('users_public_id_seq')::text,
        phone_e164 varchar(13) NOT NULL UNIQUE,
        phone_hash char(64) NOT NULL UNIQUE,
        onboarding_step text NOT NULL,
        profile_completed_at timestamptz(3)
      );
    `);
    const incompleteId = randomUUID(),
      completeId = randomUUID(),
      nextId = randomUUID();
    await client.query(
      "INSERT INTO users(id,public_id,phone_e164,phone_hash,onboarding_step,profile_completed_at) VALUES($1,'1000001','+916288888891',$2,'PERMISSIONS',NULL),($3,'4821930','+916288888892',$4,'PERMISSIONS',now())",
      [incompleteId, 'a'.repeat(64), completeId, 'b'.repeat(64)],
    );
    await client.query(
      readFileSync(
        resolve(
          backendRoot,
          'prisma/migrations/202611260012_onboarding_integrity_and_public_id/migration.sql',
        ),
        'utf8',
      ),
    );
    await client.query(
      "INSERT INTO users(id,phone_e164,phone_hash,onboarding_step) VALUES($1,'+916288888893',$2,'PROFILE')",
      [nextId, 'c'.repeat(64)],
    );
    const { rows } = await client.query('SELECT id, onboarding_step, public_id FROM users');
    const byId = Object.fromEntries(rows.map((r) => [r.id, r]));
    assert.equal(byId[incompleteId].onboarding_step, 'PROFILE');
    assert.equal(byId[completeId].onboarding_step, 'PERMISSIONS');
    assert.match(byId[incompleteId].public_id, /^\d{8}$/);
    assert.match(byId[nextId].public_id, /^\d{8}$/);
    assert.notEqual(byId[incompleteId].public_id, byId[nextId].public_id);
    assert.notEqual(Number(byId[nextId].public_id), Number(byId[incompleteId].public_id) + 1);
  } finally {
    await client.query('ROLLBACK');
    client.release();
  }
});
