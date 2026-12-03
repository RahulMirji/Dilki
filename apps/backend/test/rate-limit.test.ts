import 'reflect-metadata';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { ExecutionContext } from '@nestjs/common';
import type { Environment } from '../src/platform/config/environment.js';
import type { ValkeyClient } from '../src/platform/cache/valkey.client.js';
import type { OtpPolicy } from '../src/modules/auth/domain/otp-policy.js';
import type { AuthenticatedRequest } from '../src/platform/http/client-context.js';
import { RateLimitGuard, UserRateLimitGuard } from '../src/platform/http/rate-limit.guard.js';

function guards(overrides: Record<string, string> = {}) {
  const values = { REDIS_KEY_PREFIX: 'rate-test:', ...overrides };
  const counts = new Map<string, number>();
  const env = { values, number: (key: string, fallback: number) => Number(values[key as keyof typeof values] ?? fallback) } as unknown as Environment;
  const cache = {
    connect: async () => {},
    redis: { eval: async (_script: string, _size: number, key: string) => {
      const count = (counts.get(key) ?? 0) + 1;
      counts.set(key, count);
      return [count, 60];
    } },
  } as unknown as ValkeyClient;
  const policy = { hashIp: () => 'shared-ip' } as unknown as OtpPolicy;
  const ip = new RateLimitGuard(env, cache, policy);
  const user = new UserRateLimitGuard(env, cache, policy);
  return {
    counts,
    async request(path: string, viewer?: string, method = 'GET', authorization?: string) {
      const request = { method, ip: '127.0.0.1', headers: { authorization }, routeOptions: { url: path } } as AuthenticatedRequest;
      const context = { switchToHttp: () => ({ getRequest: () => request }) } as ExecutionContext;
      await ip.canActivate(context);
      // The real JWT guard supplies principal only after validating the token and session.
      if (viewer) request.principal = { user: { id: viewer } } as AuthenticatedRequest['principal'];
      await user.canActivate(context);
    },
  };
}

test('600 authenticated photo reads do not consume the public or general user quota', async () => {
  const g = guards();
  for (let i = 0; i < 600; i++) await g.request('/v1/hosts/:id/photo', 'viewer');
  await g.request('/v1/hosts/:id', 'viewer');
  await assert.rejects(g.request('/v1/hosts/:id/photo', 'viewer'), { status: 429, code: 'RATE_LIMITED' });
  assert.equal(g.counts.get('rate-test:rl:requests:user:viewer'), 1);
  assert.equal(g.counts.has('rate-test:rl:requests:ip:shared-ip'), false);
});

test('signed-in users sharing an IP retain independent general API quotas', async () => {
  const g = guards();
  for (let i = 0; i < 120; i++) await g.request('/v1/hosts/:id', 'first');
  await assert.rejects(g.request('/v1/home', 'first'), { status: 429, code: 'RATE_LIMITED' });
  await g.request('/v1/hosts/:id', 'second');
});

test('protected requests retain a pre-authentication IP ceiling', async () => {
  const g = guards({ PROTECTED_REQUESTS_PER_IP_PER_MIN: '2' });
  await g.request('/v1/hosts/:id');
  await g.request('/v1/hosts/:id');
  await assert.rejects(g.request('/v1/hosts/:id'), { status: 429, code: 'RATE_LIMITED', retryAfter: 60 });
});

test('public auth and admin traffic keep the strict IP quota even with a bearer header', async () => {
  for (const [method, path] of [['POST', '/v1/auth/otp/send'], ['POST', '/v1/auth/refresh'], ['POST', '/v1/auth/logout'], ['GET', '/admin/v1/verifications']]) {
    const g = guards({ PUBLIC_REQUESTS_PER_IP_PER_MIN: '1' });
    await g.request(path!, undefined, method, 'Bearer untrusted');
    await assert.rejects(g.request(path!, undefined, method, 'Bearer another'), { status: 429, code: 'RATE_LIMITED' });
  }
});

test('public and protected traffic do not spend each other\'s IP quota', async () => {
  const g = guards({ PUBLIC_REQUESTS_PER_IP_PER_MIN: '1' });
  await g.request('/v1/config');
  await assert.rejects(g.request('/v1/config'), { status: 429, code: 'RATE_LIMITED' });
  await g.request('/v1/hosts/:id', 'viewer');
});

test('call polling keeps its separate per-user budget', async () => {
  const g = guards();
  for (let i = 0; i < 90; i++) await g.request('/v1/calls/active', 'viewer');
  await assert.rejects(g.request('/v1/calls/active', 'viewer'), { status: 429, code: 'RATE_LIMITED' });
  await g.request('/v1/hosts/:id', 'viewer');
});
