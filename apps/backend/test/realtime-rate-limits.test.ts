import "reflect-metadata";
import assert from "node:assert/strict";
import { test } from "node:test";
import type { ExecutionContext } from "@nestjs/common";
import { UserRateLimitGuard } from "../src/platform/http/rate-limit.guard.js";
import { ApiError } from "../src/platform/http/api-exception.filter.js";
import type { Environment } from "../src/platform/config/environment.js";
import type { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import type { OtpPolicy } from "../src/modules/auth/index.js";

test("default media and receipt quotas preserve normal API capacity and remain bounded", async () => {
  const counts = new Map<string, number>();
  const client = { connect: async () => {}, redis: { eval: async (_script: string, _keys: number, key: string) => {
    const value = (counts.get(key) ?? 0) + 1;
    counts.set(key, value);
    return [value, 60];
  } } };
  const guard = new UserRateLimitGuard(
    { values: {}, number: (_key: string, fallback: number) => fallback } as unknown as Environment,
    client as unknown as ValkeyClient, {} as OtpPolicy);
  const request = (path: string, method = "POST") => ({ switchToHttp: () => ({ getRequest: () => ({
    principal: { user: { id: "test-account" } }, routeOptions: { url: path }, method,
  }) }) }) as unknown as ExecutionContext;
  for (let i = 0; i < 60; i++) await guard.canActivate(request("/v1/calls/:id/media-state"));
  for (let i = 0; i < 30; i++) {
    await guard.canActivate(request("/v1/chats/:id/read"));
    await guard.canActivate(request("/v1/chats/:id/delivered"));
  }
  for (let i = 0; i < 120; i++) await guard.canActivate(request("/v1/chats/:id/messages", "GET"));
  await assert.rejects(guard.canActivate(request("/v1/chats/:id/messages", "GET")), (e: unknown) => e instanceof ApiError && e.status === 429);
  for (let i = 0; i < 30; i++) await guard.canActivate(request("/v1/calls/:id/media-state"));
  await assert.rejects(guard.canActivate(request("/v1/calls/:id/media-state")), (e: unknown) => e instanceof ApiError && e.status === 429);
  for (let i = 0; i < 120; i++) await guard.canActivate(request("/v1/chats/:id/read"));
  await assert.rejects(guard.canActivate(request("/v1/chats/:id/delivered")), (e: unknown) => e instanceof ApiError && e.status === 429);
  assert.equal(counts.size, 3);
});
