import "reflect-metadata";
import assert from "node:assert/strict";
import { test } from "node:test";
import type { ExecutionContext } from "@nestjs/common";
import { UserRateLimitGuard } from "../src/platform/http/rate-limit.guard.js";
import type { Environment } from "../src/platform/config/environment.js";
import type { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import type { OtpPolicy } from "../src/modules/auth/index.js";

test("participant avatar bursts use the bounded photo budget rather than the API request budget", async () => {
  const counts = new Map<string, number>();
  const client = {
    connect: async () => {},
    redis: {
      eval: async (_script: string, _keys: number, key: string) => {
        const next = (counts.get(key) ?? 0) + 1;
        counts.set(key, next);
        return [next, 60];
      },
    },
  };
  const env = {
    values: {},
    number: (_key: string, fallback: number) => fallback,
  };
  const guard = new UserRateLimitGuard(
    env as Environment,
    client as unknown as ValkeyClient,
    {} as OtpPolicy,
  );
  const context = (url: string) =>
    ({
      switchToHttp: () => ({
        getRequest: () => ({
          method: "GET",
          principal: { user: { id: "viewer" } },
          routeOptions: { url },
        }),
      }),
    }) as ExecutionContext;
  for (let i = 0; i < 125; i++)
    await guard.canActivate(context("/v1/chats/:id/peer-photo"));
  assert.equal(counts.get("dilki:rl:host-photos:user:viewer"), 125);
  await guard.canActivate(context("/v1/chats"));
  assert.equal(counts.get("dilki:rl:requests:user:viewer"), 1);
});
