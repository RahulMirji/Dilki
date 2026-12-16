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
import { ProcessVerificationMediaJob } from '../src/modules/verification/jobs/process-verification-media.job.js';
import { VerificationMaintenanceJob } from '../src/modules/verification/jobs/verification-maintenance.job.js';
import { reviewHostVerification, inspectHostVerification, previewVerificationRetention } from '../scripts/review-host-verification.js';
import { unblockUnderageUser } from '../scripts/unblock-underage.js';
import { execFileSync } from 'node:child_process';
import { readFileSync, mkdtempSync, rmSync } from 'node:fs';
import { resolve } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import { config } from 'dotenv';
import { Pool } from 'pg';
import type { PoolClient } from 'pg';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';
import { Ajv2020 } from 'ajv/dist/2020.js';
import addFormats from 'ajv-formats';
import { createApp } from '../src/bootstrap.js';
import { backendRoot, Environment } from '../src/platform/config/environment.js';
import { Database } from '../src/platform/database/prisma.service.js';
import { ValkeyClient } from '../src/platform/cache/valkey.client.js';
import { OtpProvider } from '../src/modules/auth/application/ports.js';
import { SessionRepository } from '../src/modules/auth/application/ports.js';
import { VerificationService } from '../src/modules/verification/application/verification.service.js';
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
async function publishTerms(version: string, connection?: PoolClient, type = 'terms') {
  const client = connection ?? (await owner.connect()),
    own = !connection,
    id = randomUUID();
  try {
    if (own) await client.query('BEGIN');
    await client.query(
      "INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,$3,$2,(now() AT TIME ZONE 'UTC')::date)",
      [id, version, type],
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
    PROTECTED_REQUESTS_PER_IP_PER_MIN: '10000',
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
  const completed = await app.inject({ method: 'POST', url: `/v1/uploads/${ticket.upload_id}/complete`, headers: user.auth });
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
        assert.equal(body.diamond_balance_subunits, 0);
        assert.equal(body.subunits_per_diamond, 1); // No paid-wallet admission: reads do not open a TEST account.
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
      '/v1/hosts/presence?ids=00000000-0000-4000-8000-000000000001',
      (body: Record<string, unknown>) => {
        assert.deepEqual(body.presence, { '00000000-0000-4000-8000-000000000001': 'OFFLINE' });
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
    R2_VERIFICATION_BUCKET: 'private-verification',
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

let verificationClip: Buffer;
function recordedVerificationClip() {
  if (verificationClip) return verificationClip;
  const directory = mkdtempSync(resolve(tmpdir(), 'dilki-host-fixture-'));
  try {
    const file = resolve(directory, 'recording.mp4');
    execFileSync('ffmpeg', ['-v', 'error', '-f', 'lavfi', '-i', 'color=c=blue:s=1280x720:r=30',
      '-f', 'lavfi', '-i', 'sine=frequency=440:sample_rate=44100', '-t', '15', '-c:v', 'libx264',
      '-preset', 'ultrafast', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-movflags', '+faststart', file],
      { timeout: 30_000, stdio: 'pipe' });
    return verificationClip = readFileSync(file);
  } finally { rmSync(directory, { recursive: true, force: true }); }
}
async function hostApplicant() {
  const user = await profileUser('FEMALE');
  assert.equal((await post('/users/role', { role: 'HOST' }, user.auth)).statusCode, 200);
  const profile = await post('/users/profile', validProfile(), user.auth);
  assert.equal(profile.statusCode, 200, profile.body);
  assert.equal(profile.json().session.role, 'USER');
  assert.equal(profile.json().session.host_onboarding.stage, 'METHOD');
  return user;
}
async function hostVideo(user: Awaited<ReturnType<typeof login>>, bytes = recordedVerificationClip()) {
  const signed = await post('/uploads/sign', { purpose: 'HOST_VERIFICATION_VIDEO', content_type: 'video/mp4',
    size_bytes: bytes.length, sha256: createHash('sha256').update(bytes).digest('hex') }, user.auth);
  assert.equal(signed.statusCode, 201, signed.body);
  const ticket = signed.json();
  assert.equal((await uploadBytes(ticket, bytes)).statusCode, 204);
  const completed = await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth);
  assert.equal(completed.statusCode, 202, completed.body);
  return ticket;
}
function verificationProcessor(scanner?: MediaScanner) {
  return new ProcessVerificationMediaJob(db, app.get(StorageProvider), scanner ?? new MediaScanner(app.get(MediaConfig)));
}
async function submittedHost(user: Awaited<ReturnType<typeof login>>) {
  const challenge = await app.inject({ url: '/v1/verification/challenge?language=en', headers: user.auth });
  assert.equal(challenge.statusCode, 200, challenge.body);
  const ticket = await hostVideo(user);
  await verificationProcessor().run();
  const response = await post('/host/verification', { asset_id: ticket.upload_id,
    challenge_id: challenge.json().challenge_id, method: 'VIDEO' }, user.auth);
  assert.equal(response.statusCode, 201, response.body);
  return { application: response.json(), ticket, challenge: challenge.json() };
}

test('female Explore as User reuses normal onboarding and cannot enter host APIs', async () => {
  const user = await profileUser('FEMALE');
  const role = await post('/users/role', { role: 'USER' }, user.auth);
  assert.equal(role.json().session.role, 'USER');
  assert.equal(role.json().session.intended_role, 'USER');
  const profile = await post('/users/profile', validProfile(), user.auth);
  assert.equal(profile.json().session.onboarding_step, 'PERMISSIONS');
  assert.equal(profile.json().session.host_onboarding, undefined);
  const completed = await post('/users/permissions', { camera: false, microphone: false, notifications: false }, user.auth);
  assert.equal(completed.json().session.onboarding_step, 'DONE');
  assert.equal(completed.json().session.role, 'USER');
  const home = await app.inject({ url: '/v1/home', headers: user.auth });
  assert.equal(home.statusCode, 200);
  assert.equal(home.json().host_verification_pending, false);
  for (const route of ['/verification/script-languages', '/verification/challenge?language=en', '/host/verification/status',
    '/host/languages', '/host/tutorial', '/host/availability', '/host/stats'])
    assert.equal((await app.inject({ url: '/v1' + route, headers: user.auth })).statusCode, 409, route);
  assert.equal((await post('/uploads/sign', { purpose: 'HOST_VERIFICATION_VIDEO', content_type: 'video/mp4',
    size_bytes: 12, sha256: '0'.repeat(64) }, user.auth)).statusCode, 409);
  assert.equal((await post('/host/terms/accept', { version: '1.0' }, user.auth)).statusCode, 409);
});

test('real female host journey validates private video, saves languages, reviews, accepts terms and starts offline', async () => {
  const user = await hostApplicant();
  const empty = await app.inject({ url: '/v1/host/verification/status', headers: user.auth });
  assert.equal(empty.json().status, 'NONE');
  const scripts = await app.inject({ url: '/v1/verification/script-languages', headers: { ...user.auth, 'accept-language': 'hi' } });
  assert.equal(scripts.json().default, 'hi');
  const challenge = await app.inject({ url: '/v1/verification/challenge?language=hi', headers: user.auth });
  assert.equal(challenge.statusCode, 200, challenge.body);
  assert.equal(challenge.json().sentences.length, 3);
  const ticket = await hostVideo(user);
  await processor().run();
  assert.equal((await app.inject({ url: `/v1/uploads/${ticket.upload_id}`, headers: user.auth })).json().status, 'UPLOADED');
  const payload = { asset_id: ticket.upload_id, challenge_id: challenge.json().challenge_id, method: 'VIDEO' };
  assert.equal((await post('/host/verification', payload, user.auth)).statusCode, 409);
  await verificationProcessor().run();
  const asset = await app.inject({ url: `/v1/uploads/${ticket.upload_id}`, headers: user.auth });
  assert.equal(asset.json().status, 'APPROVED');
  assert.equal(asset.json().url, null);
  assert.equal((await app.inject({ url: `/v1/uploads/${ticket.upload_id}/image`, headers: user.auth })).statusCode, 404);
  const submissions = await Promise.all(Array.from({ length: 3 }, () => post('/host/verification', payload, user.auth)));
  for (const response of submissions) assert.equal(response.statusCode, 201, response.body);
  assert.equal(new Set(submissions.map((r) => r.json().id)).size, 1);
  const application = submissions[0].json();
  assert.equal(application.session.host_onboarding.stage, 'LANGUAGES');
  assert.equal((await owner.query("SELECT id FROM auth_events WHERE user_id=$1 AND type='HOST_VERIFICATION_SUBMITTED'", [user.id])).rowCount, 1);
  const options = await app.inject({ url: '/v1/host/languages', headers: user.auth });
  assert.equal(options.json().max_selected, 8);
  assert.deepEqual(options.json().selected, ['hi', 'en']);
  const languages = await post('/host/languages', { languages: ['hi', 'en', 'kn'] }, user.auth);
  assert.equal(languages.statusCode, 200, languages.body);
  assert.equal(languages.json().session.host_onboarding.stage, 'PENDING');
  const restored = await app.inject({ url: '/v1/auth/session', headers: user.auth });
  assert.equal(restored.json().session.host_onboarding.stage, 'PENDING');
  const inspected = await inspectHostVerification(owner, app.get(StorageProvider), application.id, 'local-reviewer');
  assert.equal(inspected.language, 'hi');
  assert(inspected.private_video.endsWith(`/verification-videos/${ticket.upload_id}.mp4`));
  const activeSession = (await owner.query('SELECT id FROM sessions WHERE user_id=$1 AND revoked_at IS NULL', [user.id])).rows[0].id;
  const stalePrincipal = (await app.get(SessionRepository).active(activeSession, user.id)).user;
  await reviewHostVerification(owner, application.id, 'local-reviewer', 'APPROVED');
  const coherentStatus = await app.get(VerificationService).status(stalePrincipal);
  assert.equal(coherentStatus.status, 'APPROVED');
  assert.equal(coherentStatus.session.host_onboarding?.stage, 'APPROVED');
  const status = await app.inject({ url: '/v1/host/verification/status', headers: user.auth });
  assert.equal(status.json().status, 'APPROVED');
  assert.equal(status.json().tutorial_done, false);
  assert.equal(status.json().session.host_onboarding.stage, 'APPROVED');
  assert.equal(status.json().session.role, 'USER');
  assert.equal((await app.inject({ url: '/v1/host/availability', headers: user.auth })).statusCode, 409);
  const tutorial = await app.inject({ url: '/v1/host/tutorial', headers: user.auth });
  assert.equal(tutorial.statusCode, 200, tutorial.body);
  assert.equal(tutorial.json().sections.length, 4);
  assert.equal(tutorial.json().terms.type, 'host_terms');
  assert.equal((await post('/legal/accept', { type: 'host_terms', version: tutorial.json().terms.version }, user.auth)).statusCode, 409);
  assert.equal((await post('/host/terms/accept', { version: 'wrong-version' }, user.auth)).statusCode, 409);
  const accepted = await post('/host/terms/accept', { version: tutorial.json().terms.version }, user.auth);
  assert.equal(accepted.statusCode, 200, accepted.body);
  assert.equal(accepted.json().session.role, 'HOST');
  assert.equal(accepted.json().session.onboarding_step, 'DONE');
  assert.equal(accepted.json().session.host_onboarding.stage, 'ACTIVE');
  const retried = await post('/users/profile', validProfile(), user.auth);
  assert.equal(retried.json().session.host_onboarding.stage, 'ACTIVE');
  assert.equal((await post('/host/terms/accept', { version: tutorial.json().terms.version }, user.auth)).statusCode, 200);
  assert.equal((await owner.query("SELECT id FROM auth_events WHERE user_id=$1 AND type='HOST_TERMS_ACCEPTED'", [user.id])).rowCount, 1);
  const offline = await app.inject({ url: '/v1/host/availability', headers: user.auth });
  assert.equal(offline.json().online, false);
  assert.equal((await post('/host/availability', { online: true }, user.auth)).statusCode, 409);
  assert.equal((await post('/users/permissions', { camera: true, microphone: true, notifications: true }, user.auth)).json().session.host_onboarding.stage, 'ACTIVE');
  const online = await post('/host/availability', { online: true }, user.auth);
  assert.equal(online.statusCode, 200, online.body);
  assert.equal(online.json().online, true);
  await owner.query("UPDATE host_profiles SET online_until=now()-interval '1 second' WHERE user_id=$1", [user.id]);
  assert.equal((await app.inject({ url: '/v1/host/availability', headers: user.auth })).json().online, false);
  assert.equal((await post('/host/availability', { online: true }, user.auth)).json().online, true);
  await post('/users/permissions', { camera: true, microphone: false, notifications: true }, user.auth);
  assert.equal((await app.inject({ url: '/v1/host/availability', headers: user.auth })).json().online, false);
  const shell = await app.inject({ url: '/v1/shell/summary', headers: user.auth });
  assert.equal(shell.json().is_approved_host, true);
});

test('host terms publication reopens consent and blocks online until the current string version is accepted', async () => {
  const user = await hostApplicant(), { application } = await submittedHost(user);
  await post('/host/languages', { languages: ['en'] }, user.auth);
  await reviewHostVerification(owner, application.id, 'reviewer', 'APPROVED');
  const current = (await app.inject({ url: '/v1/host/tutorial', headers: user.auth })).json().terms.version;
  await post('/host/terms/accept', { version: current }, user.auth);
  await post('/users/permissions', { camera: true, microphone: true, notifications: true }, user.auth);
  await post('/host/availability', { online: true }, user.auth);
  await publishTerms('host-2', undefined, 'host_terms');
  const session = (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json().session;
  assert.equal(session.host_onboarding.stage, 'TERMS');
  const tutorial = await app.inject({ url: '/v1/host/tutorial', headers: user.auth });
  assert.equal(tutorial.json().terms.updated, true);
  assert.equal((await app.inject({ url: '/v1/host/availability', headers: user.auth })).json().online, false);
  assert.equal((await post('/host/availability', { online: true }, user.auth)).statusCode, 409);
  assert.equal((await post('/host/terms/accept', { version: current }, user.auth)).statusCode, 409);
  assert.equal((await post('/host/terms/accept', { version: 'host-2' }, user.auth)).json().session.host_onboarding.stage, 'ACTIVE');
  assert.equal((await app.inject({ url: '/v1/host/availability', headers: user.auth })).json().online, false);
});

test('host media and challenge ownership, expiry, invalid content and reviewer privileges are enforced', async () => {
  const user = await hostApplicant(), other = await hostApplicant();
  const ticket = await hostVideo(user);
  await verificationProcessor().run();
  const challenge = (await app.inject({ url: '/v1/verification/challenge?language=en', headers: user.auth })).json();
  const theirs = (await app.inject({ url: '/v1/verification/challenge?language=en', headers: other.auth })).json();
  assert.equal((await post('/host/verification', { asset_id: ticket.upload_id, challenge_id: theirs.challenge_id, method: 'VIDEO' }, other.auth)).statusCode, 409);
  assert.equal((await app.inject({ url: `/v1/uploads/${ticket.upload_id}`, headers: other.auth })).statusCode, 404);
  assert.equal((await post('/host/verification', { asset_id: ticket.upload_id, challenge_id: challenge.challenge_id, method: 'VOICE' }, user.auth)).statusCode, 422);
  await owner.query("UPDATE host_verification_challenges SET expires_at=now()-interval '1 second' WHERE id=$1", [challenge.challenge_id]);
  assert.equal((await post('/host/verification', { asset_id: ticket.upload_id, challenge_id: challenge.challenge_id, method: 'VIDEO' }, user.auth)).statusCode, 410);
  const invalid = await hostVideo(other, Buffer.from('this is not an MP4 recording'));
  await verificationProcessor().run();
  assert.equal((await app.inject({ url: `/v1/uploads/${invalid.upload_id}`, headers: other.auth })).json().status, 'REJECTED');
  assert.equal((await post('/host/languages', { languages: ['en', 'en'] }, user.auth)).statusCode, 422);
  assert.equal((await post('/host/languages', { languages: ['unknown'] }, user.auth)).statusCode, 422);
  const submitted = await submittedHost(user);
  await assert.rejects(db.$executeRaw`UPDATE host_verifications SET status='APPROVED' WHERE id=${submitted.application.id}::uuid`);
  await assert.rejects(db.$executeRaw`DELETE FROM host_verification_events`);
  await reviewHostVerification(owner, submitted.application.id, 'reviewer', 'REJECTED', 'SCRIPT_MISMATCH');
  await reviewHostVerification(owner, submitted.application.id, 'reviewer', 'REJECTED', 'SCRIPT_MISMATCH');
  await assert.rejects(reviewHostVerification(owner, submitted.application.id, 'reviewer', 'APPROVED'));
  assert.equal((await owner.query("SELECT id FROM host_verification_events WHERE verification_id=$1 AND type='REJECTED'", [submitted.application.id])).rowCount, 1);
});

test('three rejected applications cool off and permanent rejection prevents another challenge', async () => {
  const user = await hostApplicant();
  for (let i = 0; i < 3; i++) {
    const { application } = await submittedHost(user);
    await reviewHostVerification(owner, application.id, 'reviewer', 'REJECTED', 'POOR_LIGHTING');
  }
  const status = (await app.inject({ url: '/v1/host/verification/status', headers: user.auth })).json();
  assert.equal(status.status, 'REJECTED');
  assert.equal(status.can_reapply, false);
  const limited = await app.inject({ url: '/v1/verification/challenge?language=en', headers: user.auth });
  assert.equal(limited.statusCode, 429, limited.body);
  assert(Number(limited.headers['retry-after']) > 0);
  const permanently = await hostApplicant(), { application } = await submittedHost(permanently);
  await reviewHostVerification(owner, application.id, 'reviewer', 'REJECTED', 'DUPLICATE_ACCOUNT', true);
  assert.equal((await app.inject({ url: '/v1/host/verification/status', headers: permanently.auth })).json().permanent, true);
  assert.equal((await app.inject({ url: '/v1/verification/challenge?language=en', headers: permanently.auth })).statusCode, 403);
});

test('verification maintenance retains pending review and live workers, purges decided media, and emits SLA markers once', async () => {
  const user = await hostApplicant(), { application, ticket } = await submittedHost(user);
  const maintenance = new VerificationMaintenanceJob(db, app.get(StorageProvider));
  await owner.query("UPDATE host_verifications SET submitted_at=now()-interval '3 hours',sla_due_at=now()-interval '1 hour' WHERE id=$1", [application.id]);
  await maintenance.run(); await maintenance.run();
  const marked = (await owner.query('SELECT sla_warning_at,sla_breached_at FROM host_verifications WHERE id=$1', [application.id])).rows[0];
  assert(marked.sla_warning_at && marked.sla_breached_at);
  assert((await app.inject({ url: '/v1/host/verification/status', headers: user.auth })).json().taking_longer);
  await owner.query("UPDATE media_assets SET created_at=now()-interval '100 days' WHERE id=$1", [ticket.upload_id]);
  await maintenance.run();
  assert.equal((await app.inject({ url: `/v1/uploads/${ticket.upload_id}`, headers: user.auth })).json().status, 'APPROVED');
  await reviewHostVerification(owner, application.id, 'reviewer', 'REJECTED', 'POOR_LIGHTING');
  await owner.query("UPDATE host_verifications SET decided_at=now()-interval '8 days' WHERE id=$1", [application.id]);
  await maintenance.run();
  assert.equal((await app.inject({ url: `/v1/uploads/${ticket.upload_id}`, headers: user.auth })).json().status, 'DELETED');
  await assert.rejects(inspectHostVerification(owner, app.get(StorageProvider), application.id, 'reviewer'));
  const workerUser = await hostApplicant(), pending = await hostVideo(workerUser);
  await owner.query("UPDATE media_assets SET created_at=now()-interval '2 days',status='SCANNING',lease_id=$2,lease_until=now()+interval '1 minute' WHERE id=$1", [pending.upload_id, randomUUID()]);
  await maintenance.run();
  assert.equal((await app.inject({ url: `/v1/uploads/${pending.upload_id}`, headers: workerUser.auth })).json().status, 'SCANNING');
});

test('seven-day retention follows every review outcome, removes both files, and preserves verification/account evidence', async () => {
  const storage = app.get(StorageProvider), maintenance = new VerificationMaintenanceJob(db, storage);
  for (const outcome of ['APPROVED', 'REJECTED', 'PERMANENT_REJECTION'] as const) {
    const user = await hostApplicant(), { application, ticket } = await submittedHost(user);
    const rejection = outcome !== 'APPROVED';
    await reviewHostVerification(owner, application.id, 'retention-reviewer', rejection ? 'REJECTED' : 'APPROVED',
      rejection ? 'DUPLICATE_ACCOUNT' : undefined, outcome === 'PERMANENT_REJECTION');
    if (!rejection) {
      await post('/host/languages', { languages: ['en'] }, user.auth);
      const tutorial = (await app.inject({ url: '/v1/host/tutorial', headers: user.auth })).json();
      assert.equal((await post('/host/terms/accept', { version: tutorial.terms.version }, user.auth)).statusCode, 200);
    }
    const original = (await owner.query('SELECT quarantine_key,object_key FROM media_assets WHERE id=$1', [ticket.upload_id])).rows[0];
    // Simulate an original left behind after processing, so both physical copies must be removed.
    await storage.putLocal(original.quarantine_key, recordedVerificationClip());
    await owner.query('UPDATE media_assets SET raw_deleted_at=NULL WHERE id=$1', [ticket.upload_id]);
    await owner.query("UPDATE host_verifications SET decided_at=now()-interval '6 days 23 hours 59 minutes' WHERE id=$1", [application.id]);
    await maintenance.run();
    let asset = (await owner.query('SELECT status,purged_at FROM media_assets WHERE id=$1', [ticket.upload_id])).rows[0];
    assert.equal(asset.status, 'APPROVED');
    assert.equal(asset.purged_at, null);
    await inspectHostVerification(owner, storage, application.id, 'retention-reviewer');
    await owner.query("UPDATE host_verifications SET decided_at=now()-interval '7 days 1 second' WHERE id=$1", [application.id]);
    await assert.rejects(inspectHostVerification(owner, storage, application.id, 'retention-reviewer'),
      { code: 'HOST_VERIFICATION_MEDIA_EXPIRED', status: 410 });
    const preview = await previewVerificationRetention(owner);
    assert.equal(preview.dry_run, true);
    assert.equal(preview.retention_days, 7);
    assert(preview.examples.some((row) => row.asset_id === ticket.upload_id));
    assert.notEqual(await storage.size(original.object_key), null, 'preview must never delete files');
    const evidenceBefore = (await owner.query('SELECT * FROM host_verifications WHERE id=$1', [application.id])).rows[0];
    const reviewsBefore = (await owner.query('SELECT * FROM host_verification_events WHERE verification_id=$1 ORDER BY id', [application.id])).rows;
    await maintenance.run();
    asset = (await owner.query('SELECT status,object_key,raw_deleted_at,purged_at,lease_id FROM media_assets WHERE id=$1', [ticket.upload_id])).rows[0];
    assert.equal(asset.status, 'DELETED');
    assert.equal(asset.object_key, null);
    assert(asset.raw_deleted_at && asset.purged_at);
    assert.equal(asset.lease_id, null);
    assert.equal(await storage.size(original.quarantine_key), null);
    assert.equal(await storage.size(original.object_key), null);
    assert.deepEqual((await owner.query('SELECT * FROM host_verifications WHERE id=$1', [application.id])).rows[0], evidenceBefore);
    assert.deepEqual((await owner.query('SELECT * FROM host_verification_events WHERE verification_id=$1 ORDER BY id', [application.id])).rows, reviewsBefore);
    const session = (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json().session;
    assert.equal(session.status, 'ACTIVE');
    assert.equal(session.host_onboarding.stage, rejection ? 'REJECTED' : 'ACTIVE');
    const completedAt = asset.purged_at;
    await maintenance.run();
    assert.deepEqual((await owner.query('SELECT purged_at FROM media_assets WHERE id=$1', [ticket.upload_id])).rows[0].purged_at, completedAt);
  }
});

test('retention retries partial storage failures, backs off, and records completion once across concurrent workers', async () => {
  for (const failedOperation of ['raw', 'video'] as const) {
    const user = await hostApplicant(), { application, ticket } = await submittedHost(user);
    await reviewHostVerification(owner, application.id, 'reviewer', 'APPROVED');
    await owner.query("UPDATE host_verifications SET decided_at=now()-interval '8 days' WHERE id=$1", [application.id]);
    const asset = (await owner.query('SELECT quarantine_key,object_key FROM media_assets WHERE id=$1', [ticket.upload_id])).rows[0];
    class FailingStorage extends StorageProvider {
      broken = true;
      rawCalls = 0;
      videoCalls = 0;
      override async removeRaw(key: string) {
        if (key === asset.quarantine_key) {
          this.rawCalls++;
          if (this.broken && failedOperation === 'raw') throw new Error('Temporary raw storage outage');
        }
        return super.removeRaw(key);
      }
      override async removeVerification(key: string) {
        if (key === asset.object_key) {
          this.videoCalls++;
          if (this.broken && failedOperation === 'video') throw new Error('Temporary private storage outage');
        }
        return super.removeVerification(key);
      }
    }
    const storage = new FailingStorage(app.get(MediaConfig));
    await storage.putLocal(asset.quarantine_key, recordedVerificationClip());
    const maintenance = new VerificationMaintenanceJob(db, storage);
    await maintenance.run();
    const failed = (await owner.query('SELECT status,object_key,purged_at,lease_id,available_at FROM media_assets WHERE id=$1', [ticket.upload_id])).rows[0];
    assert.equal(failed.status, 'DELETED');
    assert.equal(failed.purged_at, null);
    assert.equal(failed.object_key, asset.object_key);
    assert.equal(failed.lease_id, null);
    assert(failed.available_at.getTime() > Date.now());
    assert.notEqual(await storage.size(asset.object_key), null);
    const calls = { raw: storage.rawCalls, video: storage.videoCalls };
    await maintenance.run();
    assert.deepEqual({ raw: storage.rawCalls, video: storage.videoCalls }, calls, 'retry backoff prevents a tight loop');
    storage.broken = false;
    await owner.query('UPDATE media_assets SET available_at=now() WHERE id=$1', [ticket.upload_id]);
    await Promise.all([maintenance.run(), new VerificationMaintenanceJob(db, storage).run()]);
    const completed = (await owner.query('SELECT purged_at,object_key FROM media_assets WHERE id=$1', [ticket.upload_id])).rows[0];
    assert(completed.purged_at);
    assert.equal(completed.object_key, null);
    assert.equal(storage.rawCalls, calls.raw + 1);
    assert.equal(storage.videoCalls, calls.video + 1);
    assert.equal(await storage.size(asset.quarantine_key), null);
    assert.equal(await storage.size(asset.object_key), null);
  }
});

test('retention migration adds nullable completion tracking without changing existing media', async () => {
  const client = await owner.connect(), schema = `retention_upgrade_${Date.now()}`;
  try {
    await client.query('BEGIN');
    await client.query(`CREATE SCHEMA ${schema}; SET LOCAL search_path TO ${schema}`);
    await client.query(`CREATE TABLE media_assets(id uuid PRIMARY KEY,purpose text,status text,object_key text,
      available_at timestamptz NOT NULL DEFAULT now(),created_at timestamptz NOT NULL DEFAULT now());
      INSERT INTO media_assets(id,purpose,status,object_key) VALUES('${randomUUID()}','HOST_VERIFICATION_VIDEO','APPROVED','verification/existing.mp4')`);
    const before = (await client.query('SELECT * FROM media_assets')).rows[0];
    await client.query(readFileSync(resolve(backendRoot, 'prisma/migrations/202611260014_verification_media_retention/migration.sql'), 'utf8'));
    const { purged_at, ...after } = (await client.query('SELECT * FROM media_assets')).rows[0];
    assert.equal(purged_at, null);
    assert.deepEqual(after, before);
  } finally { await client.query('ROLLBACK'); client.release(); }
});


test('discovery serves real activated hosts, scoped shared photos, filters, stable pages and expiring presence', async () => {
  const viewer = await profileUser();
  await post('/users/profile', validProfile(), viewer.auth);
  await post('/users/permissions', { camera: false, microphone: false, notifications: false }, viewer.auth);
  const host = await profileUser('FEMALE');
  await post('/users/role', { role: 'HOST' }, host.auth);
  const bytes = await sharp({ create: { width: 300, height: 300, channels: 3, background: '#5577cc' } }).jpeg().toBuffer();
  const avatar = await signedAvatar(host, bytes);
  await uploadBytes(avatar, bytes);
  await post(`/uploads/${avatar.upload_id}/complete`, {}, host.auth);
  await processor().run();
  const savedProfile = await post('/users/profile', { ...validProfile(), nickname: 'DiscoveryHost', avatar_upload_id: avatar.upload_id }, host.auth);
  assert.equal(savedProfile.statusCode, 200, savedProfile.body);
  const { application, ticket } = await submittedHost(host);
  await post('/host/languages', { languages: ['kn', 'en'] }, host.auth);
  await reviewHostVerification(owner, application.id, 'discovery-reviewer', 'APPROVED');
  const get = (path: string, auth = viewer.auth) => app.inject({ url: '/v1' + path, headers: auth });
  assert.equal((await get(`/hosts/${host.id}`)).statusCode, 404);
  const terms = (await get('/host/tutorial', host.auth)).json().terms.version;
  assert.equal((await post('/host/terms/accept', { version: terms }, host.auth)).statusCode, 200);
  const profile = await get(`/hosts/${host.id}`);
  assert.equal(profile.statusCode, 200, profile.body);
  assert.equal(profile.json().name, 'DiscoveryHost');
  assert.deepEqual(profile.json().languages, ['Kannada', 'English']);
  assert.equal(profile.json().status, 'OFFLINE');
  assert.equal(profile.json().rating, null);
  assert.equal(profile.json().talk_hours, null);
  const photoPath = new URL(profile.json().photos[0]).pathname.replace('/v1', '');
  const photo = await get(photoPath);
  assert.equal(photo.statusCode, 200, photo.body);
  assert.equal(photo.headers['content-type'], 'image/webp');
  assert.equal(photo.headers['cache-control'], 'private, no-store');
  assert.equal((await sharp(photo.rawPayload).metadata()).format, 'webp');
  assert.equal((await get(photoPath, host.auth)).statusCode, 200);
  const newlyRegistered = await login({ consent: false });
  assert.equal((await get(photoPath, newlyRegistered.auth)).statusCode, 200);
  for (const path of ['/home', '/hosts', '/hosts/filters', `/hosts/${host.id}`, `/hosts/presence?ids=${host.id}`]) {
    assert.equal((await get(path, newlyRegistered.auth)).statusCode, 403, path);
  }
  const incomplete = await profileUser();
  for (const path of ['/home', '/hosts', '/hosts/filters', `/hosts/${host.id}`, `/hosts/presence?ids=${host.id}`]) {
    assert.equal((await get(path, incomplete.auth)).statusCode, 409, path);
  }
  // Photo traffic has its own bounded budget and cannot spend the general API budget.
  const env = app.get(Environment);
  const previousLimits = [env.values.AUTH_REQUESTS_PER_USER_PER_MIN, env.values.HOST_PHOTO_REQUESTS_PER_USER_PER_MIN, env.values.PUBLIC_REQUESTS_PER_IP_PER_MIN];
  const apiKey = `${namespace}rl:requests:user:${viewer.id}`;
  const photoKey = `${namespace}rl:host-photos:user:${viewer.id}`;
  const otherApiKey = `${namespace}rl:requests:user:${host.id}`;
  const publicIpKey = `${namespace}rl:requests:ip:${policy.hashIp('127.0.0.1')}`;
  await redis.redis.del(apiKey, photoKey, otherApiKey, publicIpKey);
  env.values.AUTH_REQUESTS_PER_USER_PER_MIN = '2';
  env.values.HOST_PHOTO_REQUESTS_PER_USER_PER_MIN = '2';
  env.values.PUBLIC_REQUESTS_PER_IP_PER_MIN = '1';
  try {
    assert.equal((await app.inject('/v1/config')).statusCode, 200);
    assert.equal((await app.inject('/v1/config')).statusCode, 429);
    assert.equal((await get(photoPath)).statusCode, 200);
    assert.equal((await get(photoPath)).statusCode, 200);
    assert.equal((await get(photoPath)).statusCode, 429);
    assert.equal((await get('/home')).statusCode, 200);
    assert.equal((await get('/hosts/filters')).statusCode, 200);
    assert.equal((await get(`/hosts/${host.id}`, host.auth)).statusCode, 200);
    assert.equal((await get('/home')).statusCode, 429);
  } finally {
    for (const [index, key] of ['AUTH_REQUESTS_PER_USER_PER_MIN', 'HOST_PHOTO_REQUESTS_PER_USER_PER_MIN', 'PUBLIC_REQUESTS_PER_IP_PER_MIN'].entries()) {
      const previous = previousLimits[index];
      if (previous === undefined) delete env.values[key];
      else env.values[key] = previous;
    }
    await redis.redis.del(apiKey, photoKey, otherApiKey, publicIpKey);
  }
  assert.equal((await app.inject({ url: '/v1' + photoPath, headers: headers() })).statusCode, 401);
  assert.equal((await get(`/uploads/${avatar.upload_id}/image`)).statusCode, 404);
  assert.equal((await get(`/uploads/${ticket.upload_id}/image`)).statusCode, 404);
  assert.equal((await get(`/hosts/${viewer.id}/photo`)).statusCode, 404);
  const readIds = await db.mediaViewer(viewer.id, (tx) => tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets`);
  assert(readIds.some((row) => row.id === avatar.upload_id));
  assert(!readIds.some((row) => row.id === ticket.upload_id));
  assert.equal(await db.mediaViewer(viewer.id, (tx) => tx.$executeRaw`UPDATE media_assets SET reason_code='NO' WHERE id=${avatar.upload_id}::uuid`), 0);
  assert.equal(await db.mediaViewer(viewer.id, (tx) => tx.$executeRaw`DELETE FROM media_assets WHERE id=${avatar.upload_id}::uuid`), 0);
  const unbound = await db.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets WHERE id=${avatar.upload_id}::uuid`;
  assert.equal(unbound.length, 0);
  assert.equal((await db.mediaViewer('invalid', (tx) => tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets`)).length, 0);

  const filters = await get('/hosts/filters');
  assert.equal(filters.statusCode, 200);
  assert(filters.json().languages.some((language: { code: string }) => language.code === 'kn'));
  const list = await get('/hosts?languages=kn');
  assert.equal(list.statusCode, 200, list.body);
  const card = list.json().items.find((item: { id: string }) => item.id === host.id);
  assert(card);
  assert.equal(card.name, 'DiscoveryHost');
  assert.equal(card.photo_url, profile.json().photos[0]);
  assert.equal(card.presence, 'OFFLINE');
  assert.equal(card.voice_rate, null);
  assert.equal(card.chat_enabled, false);
  assert(!(await get('/hosts?languages=ta')).json().items.some((item: { id: string }) => item.id === host.id));
  assert((await get('/hosts?languages=ta,kn')).json().items.some((item: { id: string }) => item.id === host.id));
  assert.equal((await get('/hosts?languages=invalid')).statusCode, 422);
  assert.equal((await get('/hosts?cursor=bad')).statusCode, 422);
  assert.equal((await get('/hosts/presence?ids=bad')).statusCode, 422);
  assert.deepEqual((await get('/hosts/presence?ids=')).json(), { presence: {}, went_online_at: {} });
  assert.equal((await get('/hosts/presence?ids=,,')).statusCode, 422);
  assert.equal((await get('/hosts/bad')).statusCode, 422);
  assert.equal((await get('/hosts/bad/photo')).statusCode, 422);
  assert.equal((await get('/hosts?category=NEARBY')).statusCode, 422);
  for (const path of ['/hosts?languages=kn', '/hosts/filters', `/hosts/${host.id}`]) {
    const translated = await app.inject({ url: '/v1' + path, headers: { ...viewer.auth, 'accept-language': 'hi' } });
    assert.equal(translated.headers['content-language'], 'hi');
    assert.match(String(translated.headers.vary), /Accept-Language/);
    const body = translated.json();
    if (path === '/hosts/filters') assert.equal(body.languages.find((item: { code: string }) => item.code === 'kn').label, 'कन्नड़');
    else assert.deepEqual((path === '/hosts?languages=kn' ? body.items.find((item: { id: string }) => item.id === host.id) : body).languages, ['कन्नड़', 'अंग्रेज़ी']);
  }
  const localized = await app.inject({ url: `/v1/hosts/${host.id}`, headers: { ...viewer.auth, 'accept-language': 'hi' } });
  assert.deepEqual(localized.json().languages, ['कन्नड़', 'अंग्रेज़ी']);
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (value: Ajv2020) => void)(ajv);
  ajv.addSchema(openapi(app), 'discovery');
  for (const [schema, response] of [['HostProfileResponse', profile], ['HostFiltersResponse', filters], ['ListHostsResponse', list]] as const) {
    const validate = ajv.getSchema(`discovery#/components/schemas/${schema}`)!;
    assert(validate(response.json()), JSON.stringify(validate.errors));
  }

  await post('/users/permissions', { camera: true, microphone: true, notifications: true }, host.auth);
  const onlineLease=(await post('/host/availability', { online: true }, host.auth)).json();
  assert.equal(onlineLease.online, true);
  const onlineTime=(await get(`/hosts/presence?ids=${host.id}`)).json().went_online_at[host.id];
  assert.equal(typeof onlineTime,'string');
  await delay(5);
  assert.equal((await post('/host/availability',{online:true,renew:true,lease_id:onlineLease.lease_id},host.auth)).statusCode,200);
  assert.equal((await post('/host/availability',{online:true},host.auth)).statusCode,200);
  assert.equal((await post('/host/availability',{channels:{chat:false}},host.auth)).statusCode,200);
  assert.equal((await get(`/hosts/presence?ids=${host.id}`)).json().went_online_at[host.id],onlineTime);
  assert.equal((await get(`/hosts/presence?ids=${host.id}`)).json().presence[host.id], 'ONLINE');
  const mixedIds = [host.id, host.id.toUpperCase(), ` ${host.id.toUpperCase()} `].join(',');
  assert.deepEqual((await get('/hosts/presence?ids=' + encodeURIComponent(mixedIds))).json().presence, { [host.id]: 'ONLINE' });
  assert.equal((await get('/hosts/presence?ids=' + Array(51).fill(host.id.toUpperCase()).join(','))).statusCode, 200);

  assert.equal((await get(`/hosts/${host.id}`)).json().status, 'ONLINE');
  await post('/host/availability', { online: false }, host.auth);
  assert.equal((await get(`/hosts/presence?ids=${host.id}`)).json().presence[host.id], 'OFFLINE');
  await post('/host/availability', { online: true }, host.auth);
  assert((await get(`/hosts/presence?ids=${host.id}`)).json().went_online_at[host.id]>onlineTime);
  await owner.query("UPDATE host_profiles SET online_until=now()-interval '1 second' WHERE user_id=$1", [host.id]);
  assert.equal((await get(`/hosts/presence?ids=${host.id}`)).json().presence[host.id], 'OFFLINE');
  assert.equal((await get(photoPath)).statusCode, 200);

  for (const [change, restore] of [
    ["UPDATE host_verifications SET status='REJECTED',reason_code='POOR_LIGHTING' WHERE user_id=$1", "UPDATE host_verifications SET status='APPROVED',reason_code=NULL WHERE user_id=$1"],
    ["UPDATE users SET status='SUSPENDED' WHERE id=$1", "UPDATE users SET status='ACTIVE' WHERE id=$1"],
    ["UPDATE users SET onboarding_step='HOST_VERIFICATION' WHERE id=$1", "UPDATE users SET onboarding_step='DONE' WHERE id=$1"],
    ["UPDATE host_profiles SET activated_at=NULL WHERE user_id=$1", "UPDATE host_profiles SET activated_at=now() WHERE user_id=$1"],
    ["UPDATE host_profiles SET languages_confirmed_at=NULL WHERE user_id=$1", "UPDATE host_profiles SET languages_confirmed_at=now() WHERE user_id=$1"],
  ]) {
    await owner.query(change, [host.id]);
    assert.equal((await get(`/hosts/${host.id}`)).statusCode, 404, change);
    assert.equal((await get(photoPath)).statusCode, 404, change);
    assert(!(await get('/hosts?languages=kn')).json().items.some((item: { id: string }) => item.id === host.id), change);
    assert.equal((await get(`/hosts/presence?ids=${host.id}`)).json().presence[host.id], 'OFFLINE');
    await owner.query(restore, [host.id]);
  }
  const extra = await signedAvatar(host, bytes);
  await uploadBytes(extra, bytes);
  await post(`/uploads/${extra.upload_id}/complete`, {}, host.auth);
  await processor().run();
  const beforeSwitch = await db.mediaViewer(viewer.id, (tx) => tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets WHERE user_id=${host.id}::uuid`);
  assert.deepEqual(beforeSwitch.map((row) => row.id), [avatar.upload_id]);
  await owner.query('UPDATE users SET avatar_asset_id=$2 WHERE id=$1', [host.id, extra.upload_id]);
  const afterSwitch = await db.mediaViewer(viewer.id, (tx) => tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets WHERE user_id=${host.id}::uuid`);
  assert.deepEqual(afterSwitch.map((row) => row.id), [extra.upload_id]);
  await owner.query("UPDATE media_assets SET status='REJECTED' WHERE id=$1", [extra.upload_id]);
  assert.equal((await get(photoPath)).statusCode, 404);
  assert.deepEqual((await get(`/hosts/${host.id}`)).json().photos, []);
  await owner.query("UPDATE users SET avatar_asset_id=NULL,avatar_preset_id='v1-female-01' WHERE id=$1", [host.id]);
  assert.equal((await get(photoPath)).statusCode, 200);

  // Seed approved hosts with tied activation times to exercise database cursor ordering.
  const ids: string[] = [];
  for (let i = 0; i < 24; i++) {
    const id = randomUUID(), asset = randomUUID(), challenge = randomUUID();
    ids.push(id);
    await owner.query(`INSERT INTO users(id,phone_e164,phone_hash,status,role,gender,onboarding_step,nickname,date_of_birth,state,intended_role,profile_completed_at,legal_acceptance_required)
      VALUES($1,$2,$3,'ACTIVE','HOST','FEMALE','DONE','PageHost','1998-01-01','KA','HOST',now(),false)`, [id, '+91' + nextPhone++, policy.hashPhone('+91' + (nextPhone - 1))]);
    await owner.query(`INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash)
      SELECT $1,document_id,device_id,ip_hash FROM legal_acceptances WHERE user_id=$2`, [id, host.id]);
    await owner.query(`INSERT INTO host_profiles(user_id,languages,languages_confirmed_at,activated_at,video_enabled)
      VALUES($1,ARRAY['ur'],now(),'2026-01-01',false)`, [id]);
    await owner.query(`INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size)
      SELECT $1,$2,purpose,status,content_type,expected_bytes,source_sha256,$3,$4,sha256,byte_size FROM media_assets WHERE id=$5`,
      [asset, id, `quarantine/${asset}.bin`, `verification-videos/${asset}.mp4`, ticket.upload_id]);
    await owner.query(`INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at)
      VALUES($1,$2,'en',ARRAY['one','two','three'],now())`, [challenge, id]);
    await owner.query(`INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,status,decided_at,reviewer_id)
      VALUES($1,$2,$3,$4,'APPROVED',now(),'fixture-reviewer')`, [randomUUID(), id, asset, challenge]);
  }
  const first = (await get('/hosts?languages=ur')).json();
  assert.equal(first.items.length, 20);
  assert(first.next_cursor);
  assert.equal((await get('/hosts?languages=kn&cursor=' + first.next_cursor)).statusCode, 422);
  // A new host sorting before the cursor must not duplicate or skip the remaining hosts.
  await owner.query("UPDATE host_profiles SET languages=ARRAY['ur'],video_enabled=false,activated_at=now() WHERE user_id=$1", [host.id]);
  const second = (await get('/hosts?languages=ur&cursor=' + first.next_cursor)).json();
  assert.equal(second.items.length, 4);
  assert.equal(second.next_cursor, null);
  assert(!Object.hasOwn(second, 'featured'));
  const cursorParts=JSON.parse(Buffer.from(first.next_cursor,'base64url').toString('utf8'));
  assert.equal(cursorParts[0],0);
  const oldCursor=Buffer.from(JSON.stringify(cursorParts.slice(1))).toString('base64url');
  const legacyPage=(await get('/hosts?languages=ur&cursor='+oldCursor)).json();
  assert.deepEqual(legacyPage.items.map((item:{id:string})=>item.id),second.items.map((item:{id:string})=>item.id));
  assert.deepEqual([...first.items, ...second.items].map((item: { id: string }) => item.id), ids.sort().reverse());
  assert.equal((await get('/hosts?languages=ur&mode=VIDEO')).json().items.length, 0);
  assert.equal((await get('/hosts?languages=ur&category=VIDEO')).json().items.length, 0);
  assert.equal((await get('/hosts?languages=ur&mode=VOICE')).json().items.length, 20);
  assert.equal((await get('/hosts?languages=ur&category=AUDIO')).json().items.length, 20);
  // Combine API language codes with the host's real channel settings in PostgreSQL.
  await owner.query('UPDATE host_profiles SET video_enabled=true,voice_enabled=false WHERE user_id=$1', [ids[0]]);
  await owner.query("UPDATE host_profiles SET video_enabled=true,languages=ARRAY['ur','kn'] WHERE user_id=$1", [ids[1]]);
  const videoIds=(await get('/hosts?languages=ur&mode=VIDEO')).json().items.map((item:{id:string})=>item.id);
  assert.deepEqual(new Set(videoIds),new Set([ids[0],ids[1]]));
  for (const languages of ['kn','kn,ta']) {
    const combined=(await get('/hosts?languages='+languages+'&mode=VIDEO')).json();
    assert.deepEqual(combined.items.map((item:{id:string})=>item.id),[ids[1]]);
    assert.equal(combined.next_cursor,null);
  }
  assert.deepEqual((await get('/hosts?languages=ta&mode=VIDEO')).json().items,[]);
  const voiceFirst=(await get('/hosts?languages=ur&mode=VOICE')).json();
  const voiceNext=(await get('/hosts?languages=ur&mode=VOICE&cursor='+voiceFirst.next_cursor)).json();
  const voiceIds=[...voiceFirst.items,...voiceNext.items].map((item:{id:string})=>item.id);
  assert.equal(voiceIds.length,24);
  assert(!voiceIds.includes(ids[0]));
  assert(voiceIds.includes(ids[1]));
  assert.equal((await get('/hosts?languages=ur&mode=VOICE&cursor='+first.next_cursor)).statusCode,422);
  assert.equal((await get('/hosts?mode=INVALID')).statusCode,422);
  await owner.query("UPDATE host_profiles SET video_enabled=false,voice_enabled=true,languages=ARRAY['ur'] WHERE user_id=ANY($1::uuid[])", [[ids[0],ids[1]]]);
  assert.equal((await get('/hosts/presence?ids=' + Array.from({ length: 51 }, () => randomUUID()).join(','))).statusCode, 422);

  // Presence ordering spans pages; tied starts use the UUID, not activation date or heartbeat time.
  await owner.query(`UPDATE host_profiles SET online_until=clock_timestamp()+interval '5 minutes',
    went_online_at=CASE WHEN user_id=$2::uuid THEN '2026-01-02'::timestamptz
      WHEN user_id=$3::uuid THEN '2026-01-04'::timestamptz ELSE '2026-01-03'::timestamptz END
    WHERE user_id=ANY($1::uuid[])`,[ids,ids[0],ids[1]]);
  const rankedFirst=(await get('/hosts?languages=ur')).json();
  assert.equal(rankedFirst.items[0].id,ids[1]);
  assert.equal(JSON.parse(Buffer.from(rankedFirst.next_cursor,'base64url').toString())[0],2);
  const rankedSecond=(await get('/hosts?languages=ur&cursor='+rankedFirst.next_cursor)).json();
  const expectedOnline=[ids[1],...ids.filter((id)=>id!==ids[0]&&id!==ids[1]).sort().reverse(),ids[0]];
  assert.deepEqual([...rankedFirst.items,...rankedSecond.items].map((item:{id:string})=>item.id),[...expectedOnline,host.id]);
  assert.equal(rankedSecond.next_cursor,null);

  assert.equal(typeof rankedFirst.observed_at, 'string');
  assert.equal((await get('/hosts?recent_since=not-a-date')).statusCode, 422);
  assert.equal((await get('/hosts?recent_since=2025-01-01T00:00:00.000Z&cursor='+rankedFirst.next_cursor)).statusCode, 422);
  const recentPath='/hosts?languages=ur&recent_since=';
  const recent=(await get(recentPath+'2025-01-01T00:00:00.000Z')).json();
  assert.equal(recent.items.length,5);
  assert.deepEqual(recent.items.map((item:{id:string})=>item.id),expectedOnline.slice(0,5));
  assert.equal(recent.next_cursor,null);
  assert(recent.items.every((item:{presence:string})=>item.presence==='ONLINE'));
  assert.deepEqual((await get(recentPath+'2026-01-03T00:00:00.000Z')).json().items.map((item:{id:string})=>item.id),[ids[1]]);
  assert.equal((await get('/hosts?mode=VIDEO&languages=ur&recent_since=2025-01-01T00:00:00.000Z')).json().items.length,0);
  await owner.query("UPDATE users SET avatar_preset_id='v1-female-01' WHERE id=$1",[ids[1]]);
  assert.equal((await get(recentPath+'2026-01-03T00:00:00.000Z')).json().items[0].avatar_preset_id,'v1-female-01');

  const busyCall=randomUUID();
  await owner.query(`INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,
    caller_device_id,host_device_id,idempotency_key,room_name,ring_expires_at)
    VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,clock_timestamp()+interval '30 seconds')`,
    [busyCall,host.id,ids[1],randomUUID(),randomUUID(),randomUUID(),randomUUID(),randomUUID(),'discovery-'+busyCall]);
  await owner.query('INSERT INTO call_participants(user_id,call_id) VALUES($1,$2)',[ids[1],busyCall]);
  assert.equal((await get(recentPath+'2026-01-03T00:00:00.000Z')).json().items.length,0);
  const busyFirst=(await get('/hosts?languages=ur')).json();
  const busySecond=(await get('/hosts?languages=ur&cursor='+busyFirst.next_cursor)).json();
  assert.deepEqual([...busyFirst.items,...busySecond.items].map((item:{id:string})=>item.id),
    [...expectedOnline.filter((id)=>id!==ids[1]),ids[1],host.id]);
  assert.equal(busySecond.items.at(-2).presence,'BUSY');
  await owner.query('DELETE FROM call_participants WHERE call_id=$1',[busyCall]);
  await owner.query('DELETE FROM call_sessions WHERE id=$1',[busyCall]);
  await publishTerms('discovery-new-host-terms', undefined, 'host_terms');
  assert.equal((await get(`/hosts/${host.id}`)).statusCode, 404);
  assert.equal((await get(photoPath)).statusCode, 404);
  assert.equal((await get('/hosts?languages=ur')).json().items.length, 0);
  assert.equal((await get(recentPath+'2025-01-01T00:00:00.000Z')).json().items.length,0);
});

test('dashboard closes the host discovery loop with owned leases, durable channels and honest stats', async () => {
  const host = await hostApplicant(), { application } = await submittedHost(host);
  await post('/host/languages', { languages: ['en', 'hi'] }, host.auth);
  await reviewHostVerification(owner, application.id, 'dashboard-reviewer', 'APPROVED');
  const get = (path: string, auth = host.auth) => app.inject({ url: '/v1' + path, headers: auth });
  const terms = (await get('/host/tutorial')).json().terms.version;
  await post('/host/terms/accept', { version: terms }, host.auth);
  const viewer = await profileUser();
  await post('/users/profile', validProfile(), viewer.auth);
  await post('/users/permissions', { camera: false, microphone: false, notifications: false }, viewer.auth);
  const initial = (await get('/host/availability')).json();
  assert.equal(initial.online, false);
  assert.deepEqual(initial.requirements.missing, ['PERMISSIONS']);
  const blocked = await post('/host/availability', { online: true, lease_id: initial.lease_id }, host.auth);
  assert.equal(blocked.statusCode, 409);
  assert.deepEqual(blocked.json().error.details.missing, ['PERMISSIONS']);
  await post('/users/permissions', { camera: true, microphone: true, notifications: true }, host.auth);
  const saved = await post('/host/availability', { channels: { video: false, chat: false }, lease_id: initial.lease_id }, host.auth);
  assert.equal(saved.statusCode, 200, saved.body);
  assert.equal(saved.json().expires_at, null);
  assert.deepEqual((await get('/host/availability')).json().channels, { voice: true, video: false, chat: false });
  const started = await post('/host/availability', { online: true, lease_id: initial.lease_id }, host.auth);
  assert.equal(started.statusCode, 200, started.body);
  let live = started.json();
  assert.notEqual(live.lease_id, initial.lease_id);
  assert.equal(live.owned_by_this_device, true);
  const duration = Date.parse(live.expires_at) - Date.parse(live.server_time);
  assert(duration > 44_000 && duration <= 45_000, `Unexpected remaining lease: ${duration} ms`);
  assert.equal((await get(`/hosts/${host.id}`, viewer.auth)).json().status, 'ONLINE');
  const card = (await get('/hosts', viewer.auth)).json().items.find((item: { id: string }) => item.id === host.id);
  assert.equal(card.presence, 'ONLINE');
  assert.deepEqual(card.languages, ['English', 'Hindi']);

  const second = await login({ phone: host.phone, consent: false });
  await post('/users/permissions', { camera: true, microphone: true, notifications: true }, second.auth);
  const elsewhere = (await get('/host/availability', second.auth)).json();
  assert.equal(elsewhere.online, true);
  assert.equal(elsewhere.owned_by_this_device, false);
  assert.equal('online_device_id' in elsewhere, false);
  for (const body of [{ online: false }, { online: true, renew: true }, { channels: { chat: true } }]) {
    const conflict = await post('/host/availability', { ...body, lease_id: live.lease_id }, second.auth);
    assert.equal(conflict.statusCode, 409, conflict.body);
    assert.equal(conflict.json().error.code, 'HOST_ONLINE_ON_ANOTHER_DEVICE');
  }
  assert.equal((await post('/host/availability', { online: true, renew: true }, host.auth)).statusCode, 422);
  assert.equal((await post('/host/availability', { online: true, renew: true, lease_id: live.lease_id }, host.auth)).statusCode, 200);
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()+interval '5 seconds' WHERE user_id=$1", [host.id]);
  const channels = await post('/host/availability', { channels: { chat: true }, lease_id: live.lease_id }, host.auth);
  assert.equal(channels.statusCode, 200, channels.body);
  assert(Date.parse(channels.json().expires_at) - Date.parse(channels.json().server_time) <= 5_000);
  const noChannels = await post('/host/availability', { channels: { voice: false }, lease_id: live.lease_id }, host.auth);
  assert.equal(noChannels.statusCode, 409);
  assert.deepEqual(noChannels.json().error.details.missing, ['CHANNELS']);

  const stopped = await post('/host/availability', { online: false, lease_id: live.lease_id }, host.auth);
  assert.equal(stopped.statusCode, 200, stopped.body);
  assert.equal(stopped.json().online, false);
  assert.notEqual(stopped.json().lease_id, live.lease_id);
  for (const body of [{ online: true, renew: true }, { online: true }, { channels: { video: true } }]) {
    const stale = await post('/host/availability', { ...body, lease_id: live.lease_id }, host.auth);
    assert.equal(stale.statusCode, 409, stale.body);
    assert.equal(stale.json().error.code, 'HOST_AVAILABILITY_CHANGED');
  }
  assert.equal((await get(`/hosts/presence?ids=${host.id}`, viewer.auth)).json().presence[host.id], 'OFFLINE');
  assert.equal((await get(`/hosts/${host.id}`, viewer.auth)).json().status, 'OFFLINE');
  live = (await post('/host/availability', { online: true, lease_id: stopped.json().lease_id }, host.auth)).json();
  const race = await Promise.all([
    post('/host/availability', { online: true, renew: true, lease_id: live.lease_id }, host.auth),
    post('/host/availability', { online: false, lease_id: live.lease_id }, host.auth),
  ]);
  assert.equal(race[1].statusCode, 200, race[1].body);
  assert.equal((await get('/host/availability')).json().online, false);
  live = (await post('/host/availability', { online: true, lease_id: race[1].json().lease_id }, host.auth)).json();
  await owner.query("UPDATE host_profiles SET online_until=clock_timestamp()-interval '1 second' WHERE user_id=$1", [host.id]);
  assert.equal((await get('/host/availability')).json().online, false);
  assert.equal((await get(`/hosts/presence?ids=${host.id}`, viewer.auth)).json().presence[host.id], 'OFFLINE');
  const expired = await post('/host/availability', { online: true, renew: true, lease_id: live.lease_id }, host.auth);
  assert.equal(expired.statusCode, 409);
  assert.equal(expired.json().error.code, 'HOST_LEASE_EXPIRED');
  const recovered = await post('/host/availability', { online: true, lease_id: live.lease_id }, second.auth);
  assert.equal(recovered.statusCode, 200, recovered.body);
  assert.notEqual(recovered.json().lease_id, live.lease_id);
  assert.equal((await get('/host/availability')).json().owned_by_this_device, false);
  await post('/users/permissions', { camera: true, microphone: false, notifications: true }, second.auth);
  assert.equal((await get(`/hosts/${host.id}`, viewer.auth)).json().status, 'OFFLINE');
  await post('/users/permissions', { camera: true, microphone: true, notifications: true }, second.auth);
  assert.equal((await get('/host/availability', second.auth)).json().online, false);
  const summary = (await get('/shell/summary')).json(), stats = (await get('/host/stats')).json();
  assert.equal(summary.host_id, host.id);
  assert.equal(summary.available_earnings, null);
  assert.equal(stats.available, false);
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (value: Ajv2020) => void)(ajv);
  ajv.addSchema(openapi(app), 'dashboard');
  for (const [name, body] of [['HostAvailabilityResponse', recovered.json()], ['HostStatsResponse', stats], ['GetShellSummaryResponse', summary]] as const) {
    const validate = ajv.getSchema(`dashboard#/components/schemas/${name}`)!;
    assert(validate(body), JSON.stringify(validate.errors));
  }
});

for (const byRefresh of [false, true]) {
  test(`host logout releases only the owning device lease (${byRefresh ? 'refresh' : 'access'})`, async () => {
    const host = await hostApplicant(), { application } = await submittedHost(host);
    await post('/host/languages', { languages: ['en'] }, host.auth);
    await reviewHostVerification(owner, application.id, 'logout-reviewer', 'APPROVED');
    const terms = (await app.inject({ url: '/v1/host/tutorial', headers: host.auth })).json().terms.version;
    await post('/host/terms/accept', { version: terms }, host.auth);
    const permissions = { camera: true, microphone: true, notifications: true };
    await post('/users/permissions', permissions, host.auth);
    const live = (await post('/host/availability', { online: true }, host.auth)).json();
    const second = await login({ phone: host.phone, consent: false });
    await post('/users/permissions', permissions, second.auth);
    const logout = (account: typeof second) => post('/auth/logout', byRefresh ? { refresh_token: account.body.refresh_token } : {}, byRefresh ? account.h : account.auth);
    assert.equal((await logout(second)).statusCode, 204);
    const stillLive = (await app.inject({ url: '/v1/host/availability', headers: host.auth })).json();
    assert.equal(stillLive.online, true);
    assert.equal(stillLive.lease_id, live.lease_id);
    const replacement = await login({ phone: host.phone, consent: false });
    await post('/users/permissions', permissions, replacement.auth);
    const [signedOut] = await Promise.all([
      logout(host),
      post('/host/availability', { online: true, renew: true, lease_id: live.lease_id }, host.auth),
    ]);
    assert.equal(signedOut.statusCode, 204);
    const offline = (await app.inject({ url: '/v1/host/availability', headers: replacement.auth })).json();
    assert.equal(offline.online, false);
    assert.notEqual(offline.lease_id, live.lease_id);
    const [row] = (await owner.query('SELECT online_until,online_device_id FROM host_profiles WHERE user_id=$1', [host.id])).rows;
    assert.equal(row.online_until, null);
    assert.equal(row.online_device_id, null);
    const acquired = await post('/host/availability', { online: true, lease_id: offline.lease_id }, replacement.auth);
    assert.equal(acquired.statusCode, 200, acquired.body);
  });
}

test('revoked permissions and updated host terms invalidate presence without a phantom device conflict', async () => {
  const host = await hostApplicant(), { application } = await submittedHost(host);
  await post('/host/languages', { languages: ['en'] }, host.auth);
  await reviewHostVerification(owner, application.id, 'terms-presence-reviewer', 'APPROVED');
  const terms = (await app.inject({ url: '/v1/host/tutorial', headers: host.auth })).json().terms.version;
  await post('/host/terms/accept', { version: terms }, host.auth);
  const permissions = { camera: true, microphone: true, notifications: true };
  await post('/users/permissions', permissions, host.auth);
  const live = (await post('/host/availability', { online: true }, host.auth)).json();
  await post('/users/permissions', { ...permissions, microphone: false }, host.auth);
  const revoked = (await app.inject({ url: '/v1/host/availability', headers: host.auth })).json();
  assert.equal(revoked.online, false);
  assert.notEqual(revoked.lease_id, live.lease_id);
  await post('/users/permissions', permissions, host.auth);
  const restarted = (await post('/host/availability', { online: true, lease_id: revoked.lease_id }, host.auth)).json();
  const second = await login({ phone: host.phone, consent: false });
  await post('/users/permissions', permissions, second.auth);
  await publishTerms('presence-updated-host-terms', undefined, 'host_terms');
  const blocked = await post('/host/availability', { online: true, lease_id: restarted.lease_id }, second.auth);
  assert.equal(blocked.statusCode, 409, blocked.body);
  assert.equal(blocked.json().error.code, 'HOST_NOT_READY');
  assert.deepEqual(blocked.json().error.details.missing, ['TERMS']);
  const latest = (await app.inject({ url: '/v1/host/tutorial', headers: second.auth })).json().terms.version;
  await post('/host/terms/accept', { version: latest }, second.auth);
  const ready = (await app.inject({ url: '/v1/host/availability', headers: second.auth })).json();
  assert.notEqual(ready.lease_id, restarted.lease_id);
  assert.equal((await post('/host/availability', { online: true, lease_id: ready.lease_id }, second.auth)).statusCode, 200);
});

test('runtime startup refuses an unapplied presence schema', async () => {
  const candidate = new Database(new Environment(process.env));
  await owner.query('ALTER TABLE host_profiles RENAME COLUMN presence_version TO presence_version_missing');
  try {
    await assert.rejects(candidate.onModuleInit(), /presence_version/);
  } finally {
    await candidate.$disconnect();
    await owner.query('ALTER TABLE host_profiles RENAME COLUMN presence_version_missing TO presence_version');
  }
});

// Profile editing uses the real authenticated HTTP, database and media pipelines.
async function editableProfileAccount() {
  const user = await profileUser();
  const saved = await post('/users/profile', { ...validProfile(), avatar_preset_id: 'v1-male-01' }, user.auth);
  assert.equal(saved.statusCode, 200, saved.body);
  const completed = await post('/users/permissions', { camera: false, microphone: false, notifications: false }, user.auth);
  assert.equal(completed.statusCode, 200, completed.body);
  return user;
}
const patchProfile = (user: Awaited<ReturnType<typeof login>>, payload: object) =>
  app.inject({ method: 'PATCH', url: '/v1/users/me', headers: user.auth, payload });

test('profile editing persists sparse changes and retains immutable fields across another device', async () => {
  const user = await editableProfileAccount();
  const before = (await me(user)).json();
  const update = await patchProfile(user, { nickname: '  Kavya_New  ', state: 'MH', languages: ['en', 'kn'] });
  assert.equal(update.statusCode, 200, update.body);
  assert.equal(update.json().nickname, 'Kavya_New');
  assert.equal(update.json().state, 'MH');
  assert.deepEqual(update.json().languages, ['en', 'kn']);
  for (const key of ['id', 'date_of_birth', 'gender', 'role', 'status', 'onboarding_step', 'avatar_url', 'avatar_preset_id'])
    assert.deepEqual(update.json()[key], before[key], key);
  const read = (await me(user)).json();
  assert.deepEqual(read, update.json());
  const summary = await app.inject({ url: '/v1/shell/summary', headers: user.auth });
  assert.equal(summary.json().nickname, 'Kavya_New');
  const anotherDevice = await login({ phone: user.phone });
  assert.equal((await me(anotherDevice)).json().nickname, 'Kavya_New');
  const noChange = await patchProfile(user, {});
  assert.equal(noChange.statusCode, 200, noChange.body);
  assert.deepEqual(noChange.json(), read);
  const { rows: [audit] } = await owner.query("SELECT count(*)::int AS count FROM auth_events WHERE user_id=$1 AND type='PROFILE_UPDATED'", [user.id]);
  assert.equal(audit.count, 1);
  const schema = openapi(app);
  assert.equal(schema.paths['/v1/users/me']?.patch?.operationId, 'usersUpdateMe');
});

test('profile editing rejects immutable identity, invalid choices, foreign or unfinished photos without partial writes', async () => {
  const user = await editableProfileAccount();
  const before = (await me(user)).json();
  for (const payload of [
    { date_of_birth: '1999-01-01' }, { gender: 'FEMALE' }, { role: 'HOST' },
    { id: randomUUID() }, { phone_e164: '+916299999999' }, { avatar_url: 'https://example.test/photo.jpg' },
    { nickname: null }, { state: null }, { languages: null }, { state: 'XX' },
    { avatar_preset_id: null }, { avatar_preset_id: 'unknown' }, { avatar_preset_id: 'v1-female-01' },
    { avatar_preset_id: 'v1-male-02', avatar_upload_id: null },
    { languages: [] }, { languages: ['en', 'en'] }, { languages: ['unknown'] },
    { languages: ['en', 'hi', 'kn', 'ta', 'te', 'mr'] }, { nickname: 'Invalid!' }, { nickname: 'Name 98765' },
  ]) {
    const result = await patchProfile(user, payload);
    assert.equal(result.statusCode, 422, JSON.stringify(payload) + ': ' + result.body);
    assert.deepEqual((await me(user)).json(), before);
  }
  const bytes = await sharp({ create: { width: 64, height: 64, channels: 3, background: '#5577aa' } }).jpeg().toBuffer();
  const pending = await signedAvatar(user, bytes);
  const other = await editableProfileAccount();
  const foreign = await signedAvatar(other, bytes);
  for (const upload of [pending.upload_id, foreign.upload_id, randomUUID()]) {
    const result = await patchProfile(user, { nickname: 'NotSaved', avatar_upload_id: upload });
    assert.equal(result.statusCode, 422, result.body);
    assert.equal(result.json().error.code, 'PROFILE_AVATAR_INVALID');
    assert.deepEqual((await me(user)).json(), before);
  }
});

test('profile editing attaches only an approved owned avatar, replaces it and explicitly removes it', async () => {
  const user = await editableProfileAccount();
  for (const color of ['#5577bb', '#bb7755']) {
    const bytes = await sharp({ create: { width: 256, height: 256, channels: 3, background: color } }).jpeg().toBuffer();
    const ticket = await signedAvatar(user, bytes);
    assert.equal((await uploadBytes(ticket, bytes)).statusCode, 204);
    const completed = await post(`/uploads/${ticket.upload_id}/complete`, {}, user.auth);
    assert.equal(completed.statusCode, 202, completed.body);
    await processor().run();
    const saved = await patchProfile(user, { avatar_upload_id: ticket.upload_id });
    assert.equal(saved.statusCode, 200, saved.body);
    assert.equal(saved.json().avatar_upload_id, ticket.upload_id);
    assert.equal(saved.json().avatar_preset_id, null);
    assert(saved.json().avatar_url.endsWith(`/uploads/${ticket.upload_id}/image`));
    assert.equal((await me(user)).json().avatar_url, saved.json().avatar_url);
    assert.equal((await app.inject({ url: '/v1/shell/summary', headers: user.auth })).json().avatar_url, saved.json().avatar_url);
    const image = await app.inject({ url: `/v1/uploads/${ticket.upload_id}/image`, headers: user.auth });
    assert.equal(image.statusCode, 200, image.body);
    assert.equal(image.headers['content-type'], 'image/webp');
  }
  const preset = await patchProfile(user, { avatar_preset_id: 'v1-male-03' });
  assert.equal(preset.statusCode, 200, preset.body);
  assert.equal(preset.json().avatar_preset_id, 'v1-male-03');
  assert.equal(preset.json().avatar_upload_id, null);
  assert(preset.json().avatar_url.endsWith('/presets/v1-male-03.webp'));
  assert.equal((await me(user)).json().avatar_preset_id, 'v1-male-03');
  assert.equal((await app.inject({ url: '/v1/shell/summary', headers: user.auth })).json().avatar_url, preset.json().avatar_url);
  const removed = await patchProfile(user, { avatar_upload_id: null });
  assert.equal(removed.statusCode, 200, removed.body);
  assert.equal(removed.json().avatar_url, null);
  assert.equal(removed.json().avatar_upload_id, null);
  assert.equal(removed.json().avatar_preset_id, null);
  assert.equal((await me(user)).json().avatar_url, null);
});

test('profile editing serializes sparse writes and rolls back a failed audit without changing the saved account', async () => {
  const user = await editableProfileAccount();
  const results = await Promise.all([patchProfile(user, { nickname: 'ConcurrentEdit' }), patchProfile(user, { state: 'MH' })]);
  for (const response of results) assert.equal(response.statusCode, 200, response.body);
  const saved = (await me(user)).json();
  assert.equal(saved.nickname, 'ConcurrentEdit');
  assert.equal(saved.state, 'MH');
  await owner.query('REVOKE INSERT ON auth_events FROM dilki_app');
  try {
    assert.equal((await patchProfile(user, { nickname: 'MustRollback' })).statusCode, 500);
  } finally {
    await owner.query('GRANT INSERT ON auth_events TO dilki_app');
  }
  assert.deepEqual((await me(user)).json(), saved);
  const newAccount = await login();
  assert.equal((await patchProfile(newAccount, { nickname: 'NoBypass' })).statusCode, 409);
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [user.id]);
  assert.equal((await patchProfile(user, { nickname: 'Restricted' })).statusCode, 403);
});

test('profile editing keeps host languages and public discovery synchronized while preserving the host language limit', async () => {
  const host = await hostApplicant(), { application } = await submittedHost(host);
  await post('/host/languages', { languages: ['en', 'hi'] }, host.auth);
  await reviewHostVerification(owner, application.id, 'profile-reviewer', 'APPROVED');
  const terms = (await app.inject({ url: '/v1/host/tutorial', headers: host.auth })).json().terms.version;
  assert.equal((await post('/host/terms/accept', { version: terms }, host.auth)).statusCode, 200);
  assert.equal((await post('/users/permissions', { camera: true, microphone: true, notifications: true }, host.auth)).statusCode, 200);
  const viewer = await editableProfileAccount();
  const languageCodes = ['en', 'hi', 'kn', 'ta', 'te', 'mr', 'bn', 'gu'];
  const options = (await app.inject({ url: '/v1/profile/options', headers: host.auth })).json();
  assert.equal(options.languages.max, 8);
  for (const code of languageCodes) assert(options.languages.options.some((row: { code: string }) => row.code === code));
  // Older host onboarding stored confirmed languages separately from the account.
  await owner.query('UPDATE host_profiles SET languages=$2::text[] WHERE user_id=$1', [host.id, languageCodes]);
  assert.deepEqual((await me(host)).json().languages, languageCodes);
  assert.equal((await patchProfile(host, { nickname: 'RetainedLanguages' })).statusCode, 200);
  assert.deepEqual((await me(host)).json().languages, languageCodes);
  const updated = await patchProfile(host, { nickname: 'UpdatedHost', state: 'MH', languages: languageCodes, avatar_preset_id: 'v1-female-02' });
  assert.equal(updated.statusCode, 200, updated.body);
  assert.equal(updated.json().avatar_preset_id, 'v1-female-02');
  assert.deepEqual(updated.json().languages, languageCodes);
  const { rows: [saved] } = await owner.query('SELECT u.languages AS account,p.languages AS host FROM users u JOIN host_profiles p ON p.user_id=u.id WHERE u.id=$1', [host.id]);
  assert.deepEqual(saved.account, languageCodes);
  assert.deepEqual(saved.host, languageCodes);
  // Editing only the name must retain all eight confirmed host languages.
  assert.equal((await patchProfile(host, { nickname: 'UpdatedHostAgain' })).statusCode, 200);
  assert.deepEqual((await me(host)).json().languages, languageCodes);
  const publicProfile = await app.inject({ url: `/v1/hosts/${host.id}`, headers: viewer.auth });
  assert.equal(publicProfile.statusCode, 200, publicProfile.body);
  assert.equal(publicProfile.json().name, 'UpdatedHostAgain');
  assert.equal(publicProfile.json().state, 'Maharashtra');
  assert.equal(publicProfile.json().languages.length, 8);
  assert(publicProfile.json().languages.includes('Kannada'));
});

test('a failed avatar publication commit retains the durable key for account erasure', async () => {
  const user=await profileUser();
  const source=await sharp({create:{width:64,height:64,channels:3,background:'#337799'}}).jpeg().toBuffer();
  const ticket=await signedAvatar(user,source);
  assert.equal((await uploadBytes(ticket,source)).statusCode,204);
  assert.equal((await post(`/uploads/${ticket.upload_id}/complete`,{},user.auth)).statusCode,202);
  const storage=app.get(StorageProvider),publish=storage.publish.bind(storage);
  storage.publish=async(key,bytes)=>{
    await publish(key,bytes);
    throw new Error('Simulated crash after remote publication before database commit');
  };
  try { await processor().run(); } finally { storage.publish=publish; }
  const asset=(await owner.query('SELECT object_key,quarantine_key,status FROM media_assets WHERE id=$1',[ticket.upload_id])).rows[0];
  assert.equal(asset.status,'UPLOADED');
  assert.match(asset.object_key,/^avatars\//);
  assert.notEqual(await storage.size(asset.object_key),null);
  // Only disposable test rows simulate the post-finalization state.
  await owner.query("UPDATE users SET status='DELETED',phone_e164=NULL WHERE id=$1",[user.id]);
  await owner.query("UPDATE media_assets SET status='DELETED',lease_id=NULL,lease_until=NULL WHERE id=$1",[ticket.upload_id]);
  const {AccountErasureJob}=await import('../src/modules/account/account-erasure.job.js');
  await new AccountErasureJob(db,storage).run();
  assert.equal(await storage.size(asset.object_key),null);
  assert.equal(await storage.size(asset.quarantine_key),null);
  assert((await owner.query('SELECT purged_at FROM media_assets WHERE id=$1',[ticket.upload_id])).rows[0].purged_at);
});
