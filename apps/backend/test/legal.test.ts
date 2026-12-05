import 'reflect-metadata';
import { before, after, test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { setTimeout as delay } from 'node:timers/promises';
import { resolve } from 'node:path';
import { readFileSync, readdirSync } from 'node:fs';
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
import { FakeOtpProvider } from '../src/modules/auth/infrastructure/fake-otp.provider.js';
import { OtpPolicy } from '../src/modules/auth/domain/otp-policy.js';
import { validLegalBlocks } from '../src/modules/legal/infrastructure/prisma-legal.repository.js';
import { openapi } from '../src/platform/openapi/openapi.js';
import { seedLegalSamples } from '../scripts/seed-legal-samples.js';

config({ path: resolve(backendRoot, '.env'), quiet: true });
let app: NestFastifyApplication,
  admin: Pool,
  owner: Pool,
  db: Database,
  redis: ValkeyClient,
  fake: FakeOtpProvider,
  policy: OtpPolicy;
const databaseName = `dilki_legal_test_${process.pid}`;
const namespace = `legal-test-${randomUUID()}:`;
let created = false,
  nextPhone = 6100000000,
  nextPublication = 0;
const publicationStart = Date.now() - 3600000;
const headers = () => ({ 'x-device-id': randomUUID(), 'x-app-version': '1.0.0+1' });
type Headers = ReturnType<typeof headers>;
const post = (path: string, payload: object, h: Record<string, string>) =>
  app.inject({ method: 'POST', url: '/v1' + path, payload, headers: h });
async function login(phone = '+91' + nextPhone++, h = headers()) {
  await redis.redis.del(namespace + 'otp:cooldown:' + policy.hashPhone(phone));
  assert.equal((await post('/auth/otp/send', { phone }, h)).statusCode, 200);
  const code = fake.outbox.findLast((message) => message.phone === phone)!.code;
  const response = await post(
    '/auth/otp/verify',
    { phone, code, device: { id: h['x-device-id'], platform: 'ANDROID', app_version: '1.0.0+1' } },
    h,
  );
  assert.equal(response.statusCode, 200, response.body);
  const body = response.json();
  return { phone, h, body, auth: { ...h, authorization: `Bearer ${body.access_token}` } };
}
async function publish(
  type: string,
  version: string,
  options: { language?: string; effective?: string; published?: Date; blocks?: unknown } = {},
  connection?: PoolClient,
) {
  const client = connection ?? (await owner.connect());
  const own = !connection;
  const id = randomUUID();
  try {
    if (own) await client.query('BEGIN');
    await client.query(
      'INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,$2,$3,$4)',
      [id, type, version, options.effective ?? '2026-01-01'],
    );
    for (const locale of ['en', ...(options.language ? [options.language] : [])]) {
      await client.query(
        'INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,$2,$3,$4::jsonb)',
        [
          id,
          locale,
          `${type} ${version} ${locale}`,
          JSON.stringify(
            options.blocks ?? [
              { type: 'heading', text: 'Test document' },
              { type: 'paragraph', text: `Fixture ${version} ${locale}` },
              { type: 'list', items: ['Test item'] },
            ],
          ),
        ],
      );
    }
    await client.query('UPDATE legal_documents SET published_at=$1 WHERE id=$2', [
      options.published ?? new Date(publicationStart + nextPublication++ * 1000),
      id,
    ]);
    if (own) await client.query('COMMIT');
    return id;
  } catch (error) {
    if (own) await client.query('ROLLBACK');
    throw error;
  } finally {
    if (own) client.release();
  }
}
async function current() {
  return (await app.inject('/v1/legal/terms')).json();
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
    PROTECTED_REQUESTS_PER_IP_PER_MIN: '10000',
    OTP_SEND_PER_IP_PER_H: '10000',
    OTP_SEND_PER_SUBNET_PER_H: '10000',
    OTP_SEND_PER_DEVICE_PER_H: '10000',
    OTP_VERIFY_PER_IP_PER_MIN: '10000',
    OTP_HOURLY_SEND_CAP: '10000',
    OTP_DAILY_SEND_CAP: '10000',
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
  redis = app.get(ValkeyClient);
  fake = app.get(OtpProvider);
  policy = app.get(OtpPolicy);
  await redis.connect();
  assert.equal(
    (await app.inject('/v1/legal/terms')).statusCode,
    404,
    'Fresh migrations must not publish placeholder legal text',
  );
  const unpublishedUser = await login();
  assert.equal(unpublishedUser.body.session.legal_acceptance_required, true);
  assert.equal(
    (await post('/legal/accept', { type: 'terms', version: '1.0' }, unpublishedUser.auth))
      .statusCode,
    404,
  );
  await publish('terms', '1.0', { language: 'hi' });
  await publish('privacy', '1.0');
  await publish('community_guidelines', '1.0');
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
        assert(Date.now() < deadline, 'Legal test database connections did not drain');
        await delay(10);
      }
      await admin.query(`DROP DATABASE ${databaseName}`);
    }
  } finally {
    await admin?.end();
  }
});

test('legal documents are public, localized, validated and safe for signed-out links', async () => {
  for (const type of ['terms', 'privacy', 'community_guidelines']) {
    const response = await app.inject('/v1/legal/' + type);
    assert.equal(response.statusCode, 200, response.body);
    assert.equal(response.json().type, type);
  }
  const hindi = await app.inject({
    url: '/v1/legal/terms?lang=hi',
    headers: { 'accept-language': 'en' },
  });
  assert.equal(hindi.json().locale, 'hi');
  assert.equal(
    (
      await app.inject({
        url: '/v1/legal/terms',
        headers: { 'accept-language': 'hi-IN, en;q=0.8' },
      })
    ).json().locale,
    'hi',
  );
  assert.equal(
    (
      await app.inject({
        url: '/v1/legal/terms',
        headers: { 'accept-language': 'mr-IN, hi-IN;q=0.9, en;q=0.8' },
      })
    ).json().locale,
    'hi',
  );
  const fallback = await app.inject('/v1/legal/terms?lang=kn');
  assert.equal(fallback.json().locale, 'en');
  assert.equal(fallback.json().version, hindi.json().version);
  for (const query of ['lang=xx', 'lang=en&lang=hi', 'lang=en&extra=1'])
    assert.equal((await app.inject('/v1/legal/terms?' + query)).statusCode, 422);
  const missing = await app.inject('/v1/legal/unknown');
  assert.equal(missing.statusCode, 404);
  assert.equal(missing.json().error.code, 'LEGAL_NOT_FOUND');
  assert.equal(missing.headers['cache-control'], 'no-store');
});

test('document ETags honor strong, weak, wildcard and multi-value conditional reads', async () => {
  const response = await app.inject('/v1/legal/terms?lang=en');
  const etag = String(response.headers.etag);
  assert.equal(response.headers['cache-control'], 'public, no-cache');
  assert.equal(response.headers.vary, 'Accept-Language, Origin');
  for (const candidate of [etag, 'W/' + etag, '*', '"other", ' + etag]) {
    const cached = await app.inject({
      url: '/v1/legal/terms?lang=en',
      headers: { 'if-none-match': candidate },
    });
    assert.equal(cached.statusCode, 304, cached.body);
    assert.equal(cached.body, '');
  }
  const hindi = await app.inject({
    url: '/v1/legal/terms?lang=hi',
    headers: { 'if-none-match': etag },
  });
  assert.equal(hindi.statusCode, 200);
  assert.notEqual(hindi.headers.etag, etag);
});

test('accept requires a live authenticated session and strictly validates the shown version', async () => {
  const document = await current(),
    user = await login();
  assert.equal(
    (await post('/legal/accept', { type: 'terms', version: document.version }, headers()))
      .statusCode,
    401,
  );
  for (const payload of [
    {},
    { type: 'unknown', version: '1.0' },
    { type: 'terms', version: null },
    { type: 'terms', version: 1 },
    { type: 'terms', version: '' },
    { type: 'terms', version: 'a'.repeat(65) },
    { type: 'terms', version: document.version, user_id: randomUUID() },
  ]) {
    assert.equal((await post('/legal/accept', payload, user.auth)).statusCode, 422);
  }
  const stale = await post('/legal/accept', { type: 'terms', version: 'not-current' }, user.auth);
  assert.equal(stale.statusCode, 409);
  assert.equal(stale.json().error.code, 'LEGAL_VERSION_MISMATCH');
  assert.equal(
    (
      await owner.query('SELECT * FROM legal_acceptances WHERE device_id=$1', [
        user.h['x-device-id'],
      ])
    ).rowCount,
    0,
  );
});

test('accepting current terms persists consent, records evidence once and resumes gender onboarding', async () => {
  const user = await login(),
    document = await current();
  assert.equal(user.body.session.legal_acceptance_required, true);
  const results = await Promise.all(
    Array.from({ length: 4 }, () =>
      post('/legal/accept', { type: 'terms', version: document.version }, user.auth),
    ),
  );
  assert(
    results.every((response) => response.statusCode === 200),
    results.map((response) => response.body).join(' '),
  );
  assert(results.every((response) => !response.json().session.legal_acceptance_required));
  assert(results.every((response) => response.json().session.onboarding_step === 'GENDER'));
  const {
    rows: [evidence],
  } = await owner.query('SELECT * FROM legal_acceptances WHERE device_id=$1', [
    user.h['x-device-id'],
  ]);
  assert.equal(evidence.ip_hash, policy.hashIp('127.0.0.1'));
  assert(evidence.accepted_at instanceof Date);
  assert.equal(
    (
      await owner.query("SELECT id FROM auth_events WHERE device_id=$1 AND type='LEGAL_ACCEPTED'", [
        user.h['x-device-id'],
      ])
    ).rowCount,
    1,
  );
  const repeated = await post(
    '/legal/accept',
    { type: 'terms', version: document.version },
    user.auth,
  );
  assert.equal(repeated.statusCode, 200);
  assert.equal(
    (
      await owner.query('SELECT accepted_at FROM legal_acceptances WHERE device_id=$1', [
        user.h['x-device-id'],
      ])
    ).rows[0].accepted_at.getTime(),
    evidence.accepted_at.getTime(),
  );
  assert.equal(
    (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json().session
      .legal_acceptance_required,
    false,
  );
  assert.equal((await login(user.phone)).body.session.legal_acceptance_required, false);
});

test('accepting privacy cannot clear mandatory terms consent or bypass another account gate', async () => {
  const user = await login();
  const result = await post('/legal/accept', { type: 'privacy', version: '1.0' }, user.auth);
  assert.equal(result.statusCode, 200, result.body);
  assert.equal(result.json().session.legal_acceptance_required, true);
  const session = (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json();
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [session.user.id]);
  assert.equal(
    (await post('/legal/accept', { type: 'terms', version: (await current()).version }, user.auth))
      .statusCode,
    403,
  );
  assert.equal((await app.inject('/v1/legal/terms')).statusCode, 200);
});

test('a newly published version reopens consent on session, refresh and login without discarding history', async () => {
  const user = await login(),
    old = await current();
  await post('/legal/accept', { type: 'terms', version: old.version }, user.auth);
  await publish('terms', '2.0');
  assert.equal(
    (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json().session
      .legal_acceptance_required,
    true,
  );
  const refresh = await post('/auth/refresh', { refresh_token: user.body.refresh_token }, user.h);
  assert.equal(refresh.statusCode, 200);
  assert.equal((await login(user.phone)).body.session.legal_acceptance_required, true);
  assert.equal(
    (await post('/legal/accept', { type: 'terms', version: old.version }, user.auth)).statusCode,
    409,
  );
  const accepted = await post('/legal/accept', { type: 'terms', version: '2.0' }, user.auth);
  assert.equal(accepted.statusCode, 200);
  assert.equal(accepted.json().session.legal_acceptance_required, false);
  assert.equal(
    (
      await owner.query('SELECT document_id FROM legal_acceptances WHERE device_id=$1', [
        user.h['x-device-id'],
      ])
    ).rowCount,
    2,
  );
});

test('drafts and future versions stay hidden; missing translations never serve an older version', async () => {
  await publish('terms', '3.0');
  await publish('terms', 'future-publication', { published: new Date('2500-01-01T00:00:00Z') });
  await publish('terms', 'future-effective', { effective: '2500-01-01' });
  await owner.query(
    "INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,'terms','draft','2026-01-01')",
    [randomUUID()],
  );
  const hindi = await app.inject('/v1/legal/terms?lang=hi');
  assert.equal(hindi.json().version, '3.0');
  assert.equal(hindi.json().locale, 'en');
  assert(hindi.json().blocks.some((block: { text?: string }) => block.text?.includes('3.0 en')));
});

test('published text and consent evidence cannot be rewritten by the running application', async () => {
  await assert.rejects(db.$executeRaw`DELETE FROM legal_acceptances`);
  await assert.rejects(db.$executeRaw`UPDATE legal_acceptances SET accepted_at=now()`);
  await assert.rejects(db.$executeRaw`TRUNCATE legal_acceptances`);
  await assert.rejects(
    db.$executeRaw`INSERT INTO legal_documents(id,type,version,effective_date) VALUES(${randomUUID()}::uuid,'terms','forged','2026-01-01')`,
  );
  await assert.rejects(db.$executeRaw`UPDATE legal_document_translations SET title='forged'`);
  await assert.rejects(
    owner.query(
      "UPDATE legal_documents SET version='changed' WHERE type='terms' AND version='1.0'",
    ),
    /immutable/,
  );
  await assert.rejects(
    owner.query(
      "DELETE FROM legal_document_translations WHERE document_id IN(SELECT id FROM legal_documents WHERE type='terms' AND version='1.0')",
    ),
    /immutable/,
  );
});

test('publication racing acceptance cannot record consent to a version that has become stale', async () => {
  const user = await login(),
    old = await current(),
    publisher = await owner.connect();
  let pending: ReturnType<typeof post> | undefined;
  try {
    await publisher.query('BEGIN');
    await publisher.query(
      "SELECT pg_advisory_xact_lock(hashtextextended('dilki:legal-publication',0))",
    );
    await publish('terms', '4.0', {}, publisher);
    pending = post('/legal/accept', { type: 'terms', version: old.version }, user.auth);
    const deadline = Date.now() + 5000;
    while (true) {
      const {
        rows: [row],
      } = await owner.query(
        "SELECT count(*)::int AS count FROM pg_stat_activity WHERE datname=$1 AND wait_event='advisory'",
        [databaseName],
      );
      if (row.count) break;
      assert(Date.now() < deadline, 'Acceptance did not wait for publication');
      await delay(10);
    }
    await publisher.query('COMMIT');
    const result = await pending;
    assert.equal(result.statusCode, 409, result.body);
    assert.equal(
      (
        await owner.query('SELECT user_id FROM legal_acceptances WHERE device_id=$1', [
          user.h['x-device-id'],
        ])
      ).rowCount,
      0,
    );
  } finally {
    await publisher.query('ROLLBACK');
    publisher.release();
    await pending;
  }
});

test('legal responses match OpenAPI and the generated contract includes path and language parameters', async () => {
  const document = openapi(app),
    ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (a: Ajv2020) => void)(ajv);
  ajv.addSchema(document, 'legal');
  const request = ajv.getSchema('legal#/components/schemas/AcceptLegalDocumentsRequest')!;
  assert(request({ type: 'terms', version: '3.2' }));
  for (const version of ['', '-1', 'bad/version', 'x'.repeat(65)])
    assert.equal(request({ type: 'terms', version }), false, version);
  const user = await login(),
    currentDocument = await current();
  for (const [name, body] of [
    ['GetLegalDocumentResponse', currentDocument],
    [
      'AcceptLegalDocumentsResponse',
      (
        await post('/legal/accept', { type: 'terms', version: currentDocument.version }, user.auth)
      ).json(),
    ],
  ]) {
    const validate = ajv.getSchema(`legal#/components/schemas/${name}`)!;
    assert(validate(body), JSON.stringify(validate.errors));
  }
  const operation = document.paths['/v1/legal/{type}']?.get;
  assert(
    operation?.parameters?.some(
      (param) => !('$ref' in param) && param.in === 'path' && param.name === 'type',
    ),
  );
  assert(
    operation?.parameters?.some(
      (param) => !('$ref' in param) && param.in === 'query' && param.name === 'lang',
    ),
  );
});

test('owner-only sample seeding refuses production and existing published non-sample content', async () => {
  await assert.rejects(seedLegalSamples(owner, 'production'), /local or test/);
  await assert.rejects(seedLegalSamples(owner, 'local'), /existing published/);
});

test('runtime startup rejects credentials that can rewrite consent evidence', async () => {
  await owner.query('GRANT UPDATE ON legal_acceptances TO dilki_app');
  const unsafe = new Database(new Environment({ ...process.env }));
  try {
    await assert.rejects(unsafe.onModuleInit(), /mutate legal evidence/);
  } finally {
    await owner.query('REVOKE UPDATE ON legal_acceptances FROM dilki_app');
    await unsafe.$disconnect();
  }
});

test('malformed stored blocks cannot silently omit legal content', () => {
  assert(
    validLegalBlocks([
      { type: 'heading', text: 'Title' },
      { type: 'paragraph', text: 'Text' },
      { type: 'list', items: ['Item'] },
    ]),
  );
  for (const invalid of [
    null,
    [],
    [{ type: 'unknown', text: 'Hidden' }],
    [{ type: 'paragraph', text: '  ' }],
    [{ type: 'list', items: [] }],
    [{ type: 'list', items: [null] }],
    [{ type: 'paragraph', text: 'Text', hidden: 'Other content' }],
  ])
    assert.equal(validLegalBlocks(invalid), false);
});

test('non-terms acceptance preserves a forced terms gate even when the current version was accepted', async () => {
  const user = await login(),
    document = await current();
  await post('/legal/accept', { type: 'terms', version: document.version }, user.auth);
  const session = (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json();
  await owner.query('UPDATE users SET legal_acceptance_required=true WHERE id=$1', [
    session.user.id,
  ]);
  for (const type of ['privacy', 'community_guidelines']) {
    const response = await post('/legal/accept', { type, version: '1.0' }, user.auth);
    assert.equal(response.statusCode, 200, response.body);
    assert.equal(response.json().session.legal_acceptance_required, true);
    assert.equal(
      (
        await owner.query('SELECT legal_acceptance_required FROM users WHERE id=$1', [
          session.user.id,
        ])
      ).rows[0].legal_acceptance_required,
      true,
    );
  }
  assert.equal(
    (await post('/legal/accept', { type: 'terms', version: document.version }, user.auth)).json()
      .session.legal_acceptance_required,
    false,
  );
});

async function draftDocument(client = owner) {
  const id = randomUUID();
  await client.query(
    "INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,'privacy',$2,'2026-01-01')",
    [id, id],
  );
  await client.query(
    'INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,\'en\',\'Fixture\',\'[{"type":"paragraph","text":"Fixture"}]\')',
    [id],
  );
  return id;
}

test('published translations reject inserts, moves, updates and deletes, while drafts remain editable', async () => {
  const published = await draftDocument(),
    draft = await draftDocument();
  await owner.query('UPDATE legal_documents SET published_at=now() WHERE id=$1', [published]);
  await assert.rejects(
    owner.query(
      'INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,\'hi\',\'Late text\',\'[{"type":"paragraph","text":"Late"}]\')',
      [published],
    ),
    /immutable/,
  );
  await owner.query(
    'INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,\'ta\',\'Draft\',\'[{"type":"paragraph","text":"Draft"}]\')',
    [draft],
  );
  await assert.rejects(
    owner.query(
      "UPDATE legal_document_translations SET document_id=$1 WHERE document_id=$2 AND locale='ta'",
      [published, draft],
    ),
    /immutable/,
  );
  await assert.rejects(
    owner.query("UPDATE legal_document_translations SET title='Changed' WHERE document_id=$1", [
      published,
    ]),
    /immutable/,
  );
  await assert.rejects(
    owner.query('DELETE FROM legal_document_translations WHERE document_id=$1', [published]),
    /immutable/,
  );
  await owner.query(
    "UPDATE legal_document_translations SET title='Edited draft' WHERE document_id=$1",
    [draft],
  );
  await owner.query(
    "DELETE FROM legal_document_translations WHERE document_id=$1 AND locale='ta'",
    [draft],
  );
});

test('publication validates every translated block and leaves invalid drafts unpublished', async () => {
  const invalid = [
    [{ type: 'unknown', text: 'Hidden' }],
    [{ type: 'paragraph', text: ' \n\t' }],
    [{ type: 'paragraph', text: '\u00a0\ufeff' }],
    [{ type: 'paragraph', text: 3 }],
    [{ type: 'list', items: [] }],
    [{ type: 'list', items: [null] }],
    [{ type: 'list', items: ['\n'] }],
    [{ type: 'paragraph', text: 'Text', hidden: 'Cannot omit this' }],
    [null],
  ];
  const values: unknown[] = [
    null,
    [],
    {},
    ...invalid,
    [{ type: 'paragraph', text: 'Valid' }],
    [
      { type: 'heading', text: 'Title' },
      { type: 'list', items: ['Item'] },
    ],
  ];
  for (const body of values) {
    const result = await owner.query('SELECT legal_blocks_valid($1::jsonb) AS valid', [
      JSON.stringify(body),
    ]);
    assert.equal(result.rows[0].valid, validLegalBlocks(body), JSON.stringify(body));
  }
  for (const body of invalid) {
    const id = await draftDocument();
    await owner.query(
      "INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,'hi','Invalid draft',$2)",
      [id, JSON.stringify(body)],
    );
    await assert.rejects(
      owner.query('UPDATE legal_documents SET published_at=now() WHERE id=$1', [id]),
      /valid legal content blocks/,
    );
    assert.equal(
      (await owner.query('SELECT published_at FROM legal_documents WHERE id=$1', [id])).rows[0]
        .published_at,
      null,
    );
  }
});

async function waitForPublicationLock(client: PoolClient) {
  const pid = (await client.query('SELECT pg_backend_pid() AS pid')).rows[0].pid;
  return async () => {
    const deadline = Date.now() + 5000;
    while (true) {
      const result = await owner.query('SELECT wait_event FROM pg_stat_activity WHERE pid=$1', [
        pid,
      ]);
      if (result.rows[0]?.wait_event === 'advisory') return;
      assert(Date.now() < deadline, 'Legal operation did not wait for publication lock');
      await delay(10);
    }
  };
}

for (const mutation of ['delete', 'invalid update'] as const) {
  test(`publication commits before a concurrent translation ${mutation}`, async () => {
    const id = await draftDocument(),
      publisher = await owner.connect(),
      editor = await owner.connect();
    let pending: Promise<{ error: Error | null }> | undefined;
    try {
      const waiting = await waitForPublicationLock(editor);
      await publisher.query('BEGIN');
      await publisher.query('UPDATE legal_documents SET published_at=now() WHERE id=$1', [id]);
      pending = editor
        .query(
          mutation === 'delete'
            ? 'DELETE FROM legal_document_translations WHERE document_id=$1'
            : 'UPDATE legal_document_translations SET body=\'[{"type":"unknown"}]\' WHERE document_id=$1',
          [id],
        )
        .then(
          () => ({ error: null }),
          (error: Error) => ({ error }),
        );
      await waiting();
      await publisher.query('COMMIT');
      assert.match((await pending).error?.message ?? '', /immutable/);
      assert.equal(
        (
          await owner.query(
            "SELECT count(*)::int AS count FROM legal_document_translations WHERE document_id=$1 AND locale='en'",
            [id],
          )
        ).rows[0].count,
        1,
      );
    } finally {
      await publisher.query('ROLLBACK');
      await pending;
      publisher.release();
      editor.release();
    }
  });
  test(`translation ${mutation} commits before concurrent publication`, async () => {
    const id = await draftDocument(),
      publisher = await owner.connect(),
      editor = await owner.connect();
    let pending: Promise<{ error: Error | null }> | undefined;
    try {
      const waiting = await waitForPublicationLock(publisher);
      await editor.query('BEGIN');
      await editor.query(
        mutation === 'delete'
          ? 'DELETE FROM legal_document_translations WHERE document_id=$1'
          : 'UPDATE legal_document_translations SET body=\'[{"type":"unknown"}]\' WHERE document_id=$1',
        [id],
      );
      pending = publisher
        .query('UPDATE legal_documents SET published_at=now() WHERE id=$1', [id])
        .then(
          () => ({ error: null }),
          (error: Error) => ({ error }),
        );
      await waiting();
      await editor.query('COMMIT');
      assert.match(
        (await pending).error?.message ?? '',
        mutation === 'delete' ? /English translation/ : /valid legal content blocks/,
      );
      assert.equal(
        (await owner.query('SELECT published_at FROM legal_documents WHERE id=$1', [id])).rows[0]
          .published_at,
        null,
      );
    } finally {
      await editor.query('ROLLBACK');
      await pending;
      publisher.release();
      editor.release();
    }
  });
}

test('newest eligible publication stays authoritative over an earlier scheduled effective version', async () => {
  const today = new Date().toISOString().slice(0, 10);
  await publish('terms', 'scheduled-eligible', { effective: today });
  await publish('terms', 'emergency-hotfix', { effective: '2026-01-01' });
  const user = await login();
  assert.equal((await current()).version, 'emergency-hotfix');
  assert.equal(
    (await post('/legal/accept', { type: 'terms', version: 'scheduled-eligible' }, user.auth))
      .statusCode,
    409,
  );
  assert.equal(
    (await post('/legal/accept', { type: 'terms', version: 'emergency-hotfix' }, user.auth)).json()
      .session.legal_acceptance_required,
    false,
  );
  assert.equal(
    (await app.inject({ url: '/v1/auth/session', headers: user.auth })).json().session
      .legal_acceptance_required,
    false,
  );
});

test('migration 007 upgrades existing publications and acceptance evidence without changing data', async () => {
  const name = `dilki_legal_upgrade_${process.pid}`;
  await admin.query(`CREATE DATABASE ${name} OWNER dilki_owner`);
  const url = new URL(process.env.MIGRATE_DATABASE_URL!);
  url.pathname = '/' + name;
  const upgraded = new Pool({ connectionString: url.toString() });
  try {
    await upgraded.query(
      'ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app',
    );
    const directory = resolve(backendRoot, 'prisma/migrations');
    for (const folder of readdirSync(directory)
      .filter((name) => /^\d+_/.test(name) && name < '202611260007_legal_integrity')
      .sort())
      await upgraded.query(readFileSync(resolve(directory, folder, 'migration.sql'), 'utf8'));
    const id = randomUUID(),
      document = randomUUID(),
      device = randomUUID();
    await upgraded.query(
      "INSERT INTO users(id,phone_e164,phone_hash) VALUES($1,'+916199999990',$2)",
      [id, 'a'.repeat(64)],
    );
    await upgraded.query(
      "INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,'terms','existing','2026-01-01')",
      [document],
    );
    await upgraded.query(
      'INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,\'en\',\'Existing text\',\'[{"type":"paragraph","text":"Preserved text"}]\')',
      [document],
    );
    await upgraded.query('UPDATE legal_documents SET published_at=now() WHERE id=$1', [document]);
    await upgraded.query(
      'INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash) VALUES($1,$2,$3,$4)',
      [id, document, device, 'b'.repeat(64)],
    );
    const snapshot = async () =>
      Promise.all(
        ['users', 'legal_documents', 'legal_document_translations', 'legal_acceptances'].map(
          async (table) =>
            (await upgraded.query(`SELECT row_to_json(t) AS value FROM ${table} t`)).rows,
        ),
      );
    const before = await snapshot();
    await upgraded.query(
      readFileSync(resolve(directory, '202611260007_legal_integrity/migration.sql'), 'utf8'),
    );
    assert.deepEqual(await snapshot(), before);
    await assert.rejects(
      upgraded.query(
        'INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,\'hi\',\'Late\',\'[{"type":"paragraph","text":"Late"}]\')',
        [document],
      ),
      /immutable/,
    );
  } finally {
    await upgraded.end();
    await admin.query(`DROP DATABASE ${name}`);
  }
});
