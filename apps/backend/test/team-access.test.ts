import 'reflect-metadata';
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { randomUUID } from 'node:crypto';
import type { ArgumentsHost } from '@nestjs/common';
import { Environment } from '../src/platform/config/environment.js';
import { ApiExceptionFilter } from '../src/platform/http/api-exception.filter.js';
import type { Database } from '../src/platform/database/prisma.service.js';
import type { ValkeyClient } from '../src/platform/cache/valkey.client.js';
import { AuthError } from '../src/modules/auth/domain/auth.errors.js';
import { OtpPolicy } from '../src/modules/auth/domain/otp-policy.js';
import { SendOtpUseCase } from '../src/modules/auth/application/send-otp.use-case.js';
import { VerifyOtpUseCase } from '../src/modules/auth/application/verify-otp.use-case.js';
import { PrismaSessionRepository } from '../src/modules/auth/infrastructure/prisma-session.repository.js';
import { RazorpayXGateway } from '../src/modules/payouts/infrastructure/razorpayx-gateway.js';
import type {
  OtpProvider, OtpStore, SessionRepository, TokenIssuer,
} from '../src/modules/auth/application/ports.js';

const keys = { otp: '11'.repeat(32), phone: '22'.repeat(32), ip: '33'.repeat(32) };
const admitted = '+919876543210';
const excluded = '+919876543211';
const unrestricted = new OtpPolicy(keys);
const admittedHash = unrestricted.hashPhone(admitted);
const policy = new OtpPolicy(keys, new Set(), new Set([admittedHash]));
const context = {
  deviceId: '00000000-0000-4000-8000-000000000001',
  ip: '203.0.113.1',
  locale: 'en',
  appVersion: '1.0.0',
};

function environment(changes: NodeJS.ProcessEnv = {}) {
  return new Environment({
    APP_ENV: 'test',
    HOST: '127.0.0.1',
    DATABASE_URL: 'postgresql://test@127.0.0.1/test',
    REDIS_URL: 'redis://127.0.0.1:6379',
    OTP_PROVIDER: 'two_factor',
    TWOFACTOR_API_KEY: 'test-provider-key',
    TWOFACTOR_BASE_URL: 'https://2factor.in/API/V1',
    OTP_HMAC_KEY: keys.otp,
    PHONE_HASH_KEY: keys.phone,
    IP_HASH_KEY: keys.ip,
    OTP_HOURLY_SEND_CAP: '20',
    OTP_DAILY_SEND_CAP: '100',
    ...changes,
  });
}

function denied(error: unknown) {
  return error instanceof AuthError && error.code === 'TEAM_ACCESS_REQUIRED' && error.status === 403;
}

test('team admission validates its configuration and requires real SMS on the test backend', () => {
  const enabled = { TEST_TEAM_ACCESS_ENABLED: 'true', TEST_TEAM_PHONE_HASHES: admittedHash };
  assert.equal(environment().teamPhoneHashes, undefined);
  assert.deepEqual(environment(enabled).teamPhoneHashes, new Set([admittedHash]));
  for (const changes of [
    { ...enabled, APP_ENV: 'local' },
    { ...enabled, APP_ENV: 'production' },
    { ...enabled, APP_ENV: 'staging' },
    { ...enabled, OTP_PROVIDER: 'fake' },
    { ...enabled, TEST_TEAM_PHONE_HASHES: '' },
    { ...enabled, TEST_TEAM_PHONE_HASHES: admitted },
    { ...enabled, TEST_TEAM_PHONE_HASHES: 'malformed' },
    { ...enabled, TEST_TEAM_ACCESS_ENABLED: 'yes' },
    { ...enabled, TEST_TEAM_ACCESS_ENABLED: 'false' },
    { TEST_TEAM_PHONE_HASHES: admittedHash },
  ]) assert.throws(() => environment(changes));
});

test('public TEST admission requires explicit real-provider setup and cannot cross the production or simulation boundary', () => {
  const open = {
    TEST_PUBLIC_ACCESS_ENABLED: 'true',
    RAZORPAY_KEY_ID: 'rzp_test_publicdemo',
    RAZORPAY_KEY_SECRET: 'test-provider-secret',
  };
  assert.equal(environment().publicTestAccess, false);
  assert.equal(environment(open).publicTestAccess, true);
  assert.equal(environment(open).teamPhoneHashes, undefined);
  for (const changes of [
    { ...open, APP_ENV: 'production' },
    { ...open, APP_ENV: 'staging' },
    { ...open, APP_ENV: 'local' },
    { ...open, OTP_PROVIDER: 'fake' },
    { ...open, TEST_TEAM_ACCESS_ENABLED: 'true', TEST_TEAM_PHONE_HASHES: admittedHash },
    { ...open, RAZORPAY_KEY_ID: 'rzp_live_example' },
    { ...open, RAZORPAY_KEY_ID: '' },
    { ...open, RAZORPAY_KEY_SECRET: '' },
    { ...open, PAYOUTS_MODE: 'simulation' },
    { ...open, PAYOUTS_MODE: 'live' },
    { ...open, TEST_PUBLIC_ACCESS_ENABLED: 'yes' },
  ]) assert.throws(() => environment(changes));
});

test('public TEST withdrawal admission still requires a configured RazorpayX TEST provider', () => {
  const settings = {
    TEST_PUBLIC_ACCESS_ENABLED: 'true', RAZORPAY_KEY_ID: 'rzp_test_publicdemo', RAZORPAY_KEY_SECRET: 'test-provider-secret',
    PAYOUTS_ACCOUNT_IDS: '', PAYOUTS_MODE: 'razorpayx_test', RAZORPAYX_KEY_ID: 'rzp_test_payoutdemo',
    RAZORPAYX_KEY_SECRET: 'test-payout-secret', RAZORPAYX_SOURCE_ACCOUNT: '1234567890',
    RAZORPAYX_WEBHOOK_SECRET: 'test-payout-webhook', RAZORPAYX_MERCHANT_ID: 'acc_testonly',
  };
  const db = {} as Database;
  assert.equal(new RazorpayXGateway(environment(settings), db).admits(randomUUID()), true);
  assert.equal(new RazorpayXGateway(environment({ ...settings, PAYOUTS_MODE: 'disabled' }), db).admits(randomUUID()), false);
  assert.equal(new RazorpayXGateway(environment({ ...settings, RAZORPAYX_KEY_SECRET: '' }), db).admits(randomUUID()), false);
  assert.equal(new RazorpayXGateway(environment(settings), db).admits('invalid-account'), false);
});

test('team admission accepts only the configured phone hashes and retains phone validation', () => {
  assert.equal(policy.phone(admitted), admitted);
  assert.match(policy.code(admitted), /^\d{6}$/);
  assert.throws(() => policy.phone(excluded), denied);
  assert.throws(() => policy.assertAccess(unrestricted.hashPhone(excluded)), denied);
  assert.throws(() => policy.phone('invalid'), (error) =>
    error instanceof AuthError && error.code === 'AUTH_PHONE_INVALID' && error.status === 422);
  assert.throws(() => new OtpPolicy(keys, new Set(), new Set()).phone(admitted), denied);
  assert.equal(unrestricted.phone(excluded), excluded);
});

test('excluded numbers cannot reserve OTP budget, send SMS, verify a challenge or create a session', async () => {
  const unexpected = () => { throw new Error('Excluded phone reached a protected operation'); };
  const provider = { send: unexpected } as unknown as OtpProvider;
  const store = { reserve: unexpected, verify: unexpected } as unknown as OtpStore;
  const sessions = { login: unexpected, audit: unexpected } as unknown as SessionRepository;
  const signer = { pair: unexpected } as unknown as TokenIssuer;
  await assert.rejects(
    new SendOtpUseCase(policy, provider, store, sessions, environment()).execute(excluded, context),
    denied,
  );
  await assert.rejects(
    new VerifyOtpUseCase(policy, store, sessions, signer).execute(
      excluded, '123456', { id: context.deviceId, platform: 'ANDROID', app_version: '1.0.0' }, context,
    ),
    denied,
  );
  const repository = new PrismaSessionRepository(
    { $transaction: unexpected } as unknown as Database,
    {} as ValkeyClient,
    environment(),
    policy,
  );
  await assert.rejects(
    repository.login(excluded, { id: context.deviceId, platform: 'ANDROID', app_version: '1.0.0' }, context),
    denied,
  );
});

test('admitted OTP requests still go through the configured provider', async () => {
  let sent = 0;
  const provider = {
    send: async (phone: string, code: string) => {
      assert.equal(phone, admitted);
      assert.match(code, /^\d{6}$/);
      sent++;
      return 'provider-message';
    },
  } as OtpProvider;
  const store = {
    reserve: async () => ({ resendAfter: 60, sentAt: Date.now(), challengeId: 'challenge' }),
  } as unknown as OtpStore;
  const sessions = { delivery: async () => {} } as unknown as SessionRepository;
  const response = await new SendOtpUseCase(policy, provider, store, sessions, environment()).execute(admitted, context);
  assert.equal(sent, 1);
  assert.equal(response.resend_after, 60);
});

test('an existing excluded user cannot authenticate with an active session', async () => {
  const db = {
    $queryRaw: async (query: TemplateStringsArray) => {
      const sql = query.join('?');
      if (sql.includes('expire_account_suspension')) return [];
      if (sql.includes('FROM sessions')) return [{ id: 'session', user_id: 'user' }];
      if (sql.includes('FROM users')) return [{ id: 'user', phone_hash: unrestricted.hashPhone(excluded) }];
      throw new Error('Unexpected query');
    },
  } as unknown as Database;
  await assert.rejects(
    new PrismaSessionRepository(db, {} as ValkeyClient, environment(), policy).active('session', 'user'),
    denied,
  );
});

test('an existing excluded user cannot rotate a refresh token', async () => {
  let writes = 0;
  const tx = {
    $queryRaw: async (query: TemplateStringsArray) => {
      const sql = query.join('?');
      if (sql.includes('FOR UPDATE') && sql.includes('SELECT id FROM users')) return [{ id: 'user' }];
      if (sql.includes('expire_account_suspension')) return [];
      if (sql.includes('FROM sessions')) return [{
        id: 'session', user_id: 'user', device_id: context.deviceId,
        revoked_at: null, expires_at: new Date(Date.now() + 60_000),
      }];
      if (sql.includes('FROM refresh_tokens')) return [{
        id: 'token', session_id: 'session', revoked_at: null, expires_at: new Date(Date.now() + 60_000),
      }];
      if (sql.includes('FROM users')) return [{ id: 'user', phone_hash: unrestricted.hashPhone(excluded) }];
      throw new Error('Unexpected refresh query');
    },
    $executeRaw: async () => { writes++; return 1; },
  };
  const db = {
    $queryRaw: async () => [{ session_id: 'session', user_id: 'user' }],
    $transaction: async (action: (transaction: typeof tx) => unknown) => action(tx),
  } as unknown as Database;
  const cache = {
    connect: async () => {},
    redis: { eval: async () => [1, 60] },
  } as unknown as ValkeyClient;
  await assert.rejects(
    new PrismaSessionRepository(db, cache, environment(), policy).refresh('refresh-token', context),
    denied,
  );
  assert.equal(writes, 0);
});

test('team access failures return HTTP 403 and an actionable API message', () => {
  let status = 0;
  let response: { error: { code: string; message: string } } | undefined;
  const reply = {
    code(value: number) { status = value; return this; },
    send(value: typeof response) { response = value; },
  };
  const host = {
    switchToHttp: () => ({
      getResponse: () => reply,
      getRequest: () => ({ id: 'team-request', headers: {} }),
    }),
  } as unknown as ArgumentsHost;
  new ApiExceptionFilter().catch(new AuthError('TEAM_ACCESS_REQUIRED', 403), host);
  assert.equal(status, 403);
  assert.equal(response?.error.code, 'TEAM_ACCESS_REQUIRED');
  assert.match(response!.error.message, /approved team accounts/);
});
