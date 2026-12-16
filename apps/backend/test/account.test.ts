import "reflect-metadata";
import { after, before, test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { setTimeout as delay } from "node:timers/promises";
import { resolve } from "node:path";
import { mkdtemp, rm, access } from "node:fs/promises";
import { tmpdir } from "node:os";
import { Pool } from "pg";
import { config } from "dotenv";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { backendRoot } from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { createApp } from "../src/bootstrap.js";
import { OtpProvider } from "../src/modules/auth/application/ports.js";
import { FakeOtpProvider } from "../src/modules/auth/infrastructure/fake-otp.provider.js";
import { OtpPolicy } from "../src/modules/auth/domain/otp-policy.js";
import { WalletService } from "../src/modules/wallet/application/wallet.service.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import { AccountErasureJob } from "../src/modules/account/account-erasure.job.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
let app: NestFastifyApplication;
let owner: Pool,
  admin: Pool,
  db: Database,
  redis: ValkeyClient,
  fake: FakeOtpProvider,
  policy: OtpPolicy;
let mediaRoot: string;
let created = false;
const database = `dilki_account_test_${process.pid}`;
const namespace = `account-test-${randomUUID()}:`;
const headers = () => ({
  "x-device-id": randomUUID(),
  "x-app-version": "1.0.0+1",
});
let number = 6100000000;
type Login = {
  phone: string;
  id: string;
  code: string;
  sessionId: string;
  refresh: string;
  h: ReturnType<typeof headers> & { authorization: string };
};
before(async () => {
  const migrate = new URL(process.env.MIGRATE_DATABASE_URL!);
  admin = new Pool({ connectionString: migrate.toString() });
  await admin.query(`CREATE DATABASE ${database} OWNER dilki_owner`);
  created = true;
  migrate.pathname = "/" + database;
  const runtime = new URL(process.env.DATABASE_URL!);
  runtime.pathname = "/" + database;
  owner = new Pool({ connectionString: migrate.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  mediaRoot = await mkdtemp(resolve(tmpdir(), "dilki-account-media-"));
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migrate.toString(),
    DATABASE_URL: runtime.toString(),
    REDIS_KEY_PREFIX: namespace,
    OTP_PROVIDER: "fake",
    APP_ENV: "local",
    APP_CHECK_MODE: "off",
    HOST: "127.0.0.1",
    OTP_TEST_NUMBERS: "",
    MEDIA_STORAGE_DRIVER: "local",
    MEDIA_LOCAL_ROOT: mediaRoot,
    OTP_SEND_PER_IP_PER_H: "10000",
    OTP_SEND_PER_SUBNET_PER_H: "10000",
    OTP_SEND_PER_DEVICE_PER_H: "10000",
    OTP_SEND_PER_PHONE_PER_H: "10000",
    OTP_VERIFY_PER_IP_PER_MIN: "10000",
    PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
    PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
    OTP_HOURLY_SEND_CAP: "10000",
    OTP_DAILY_SEND_CAP: "10000",
  });
  for (let i = 0; i < 2; i++)
    execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
      cwd: backendRoot,
      env: process.env,
      stdio: "pipe",
    });
  app = await createApp(false);
  db = app.get(Database);
  redis = app.get(ValkeyClient);
  fake = app.get(OtpProvider);
  policy = app.get(OtpPolicy);
  await redis.connect();
});
after(async () => {
  if (redis) {
    const keys = await redis.redis.keys(namespace + "*");
    if (keys.length) await redis.redis.del(...keys);
  }
  await Promise.all([app?.close(), owner?.end()]);
  if (created) {
    for (let i = 0; i < 100; i++) {
      const result = await admin.query(
        "SELECT count(*)::int n FROM pg_stat_activity WHERE datname=$1",
        [database],
      );
      if (!result.rows[0].n) break;
      await delay(20);
    }
    await admin.query(`DROP DATABASE ${database}`);
  }
  await admin?.end();
  if (mediaRoot) await rm(mediaRoot, { recursive: true, force: true });
});
const post = (path: string, h: Record<string, string>, payload?: object) =>
  app.inject({ method: "POST", url: "/v1" + path, headers: h, payload });
const get = (path: string, h: Record<string, string>) =>
  app.inject({ url: "/v1" + path, headers: h });
async function clearCooldown(phone: string) {
  await redis.redis.del(namespace + "otp:cooldown:" + policy.hashPhone(phone));
}
async function login(phone = "+91" + number++, h = headers()): Promise<Login> {
  await clearCooldown(phone);
  const sent = await post("/auth/otp/send", h, { phone });
  assert.equal(sent.statusCode, 200, sent.body);
  const code = fake.outbox.findLast((m) => m.phone === phone)!.code;
  const response = await post("/auth/otp/verify", h, {
    phone,
    code,
    device: {
      id: h["x-device-id"],
      platform: "ANDROID",
      app_version: "1.0.0+1",
    },
  });
  assert.equal(response.statusCode, 200, response.body);
  const body = response.json();
  return {
    phone,
    code,
    id: body.session.account_id,
    sessionId: body.session_id,
    refresh: body.refresh_token,
    h: { ...h, authorization: "Bearer " + body.access_token },
  };
}
async function send(u: Login) {
  await clearCooldown(u.phone);
  const response = await post("/auth/step-up/send", u.h, {
    purpose: "ACCOUNT_DELETION",
  });
  assert.equal(response.statusCode, 200, response.body);
  return {
    ...response.json().challenge,
    code: fake.outbox.findLast((m) => m.phone === u.phone)!.code,
  };
}
async function stepUp(u: Login) {
  const challenge = await send(u);
  const response = await post("/auth/step-up/verify", u.h, {
    purpose: "ACCOUNT_DELETION",
    challenge_id: challenge.challenge_id,
    code: challenge.code,
  });
  assert.equal(response.statusCode, 200, response.body);
  return response.json().step_up_token as string;
}
const remove = (u: Login, token: string) =>
  post("/account/delete", { ...u.h, "x-step-up-token": token });
async function credit(u: Login, kind: "SPENDING" | "EARNINGS", delta: bigint) {
  const wallet = app.get(WalletService);
  await db.$transaction(async (tx) => {
    const p = await wallet.pricing(tx);
    await wallet.post(
      tx,
      u.id,
      kind,
      kind === "SPENDING" ? "DIAMOND_SUBUNIT" : "INR_PAISE",
      delta,
      "account-test:" + randomUUID(),
      "ADJUSTMENT",
      u.id,
      p.id,
    );
  });
}
async function due(u: Login) {
  await owner.query(
    "UPDATE account_deletion_requests SET requested_at=now()-interval '15 days',delete_at=now()-interval '1 day' WHERE user_id=$1 AND restored_at IS NULL",
    [u.id],
  );
}
function worker(storage = app.get(StorageProvider)) {
  return new AccountErasureJob(db, storage);
}

test("both roles schedule deletion, revoke all devices and restore offline with wallets intact", async () => {
  for (const role of ["USER", "HOST"]) {
    const first = await login();
    await owner.query(
      "UPDATE users SET role=$2,nickname='Delete test',gender='FEMALE' WHERE id=$1",
      [first.id, role],
    );
    if (role === "HOST")
      await owner.query(
        "INSERT INTO host_profiles(user_id,online_until,online_device_id) VALUES($1,now()+interval '10 minutes',$2)",
        [first.id, first.h["x-device-id"]],
      );
    await credit(first, "SPENDING", 60_000n);
    const second = await login(first.phone);
    const before = await get("/account/deletion", first.h);
    assert.equal(before.statusCode, 200, before.body);
    assert.equal(before.json().diamond_balance, 200);
    assert.equal(before.json().pending_withdrawals, null);
    const token = await stepUp(first);
    const response = await remove(first, token);
    assert.equal(response.statusCode, 200, response.body);
    assert.ok(
      Math.abs(
        Date.parse(response.json().delete_at) - Date.now() - 14 * 86_400_000,
      ) < 3000,
    );
    for (const u of [first, second]) {
      assert.equal((await get("/auth/session", u.h)).statusCode, 401);
      assert.equal(
        (await post("/auth/refresh", u.h, { refresh_token: u.refresh }))
          .statusCode,
        401,
      );
    }
    const restored = await login(first.phone);
    assert.equal(
      (await get("/auth/session", restored.h)).json().session.status,
      "DELETING",
    );
    assert.equal(
      (await get("/account/deletion", restored.h)).json().can_restore,
      true,
    );
    assert.equal(
      (await post("/account/restore", restored.h)).json().session.status,
      "ACTIVE",
    );
    assert.equal((await post("/account/restore", restored.h)).statusCode, 200);
    const rows = await owner.query(
      "SELECT balance,frozen FROM ledger_accounts WHERE owner_id=$1",
      [first.id],
    );
    assert.equal(rows.rows[0].balance, "60000");
    assert.equal(rows.rows[0].frozen, false);
    const requests = await owner.query(
      "SELECT count(*)::int n FROM account_deletion_requests WHERE user_id=$1 AND restored_at IS NOT NULL",
      [first.id],
    );
    assert.equal(requests.rows[0].n, 1);
    if (role === "HOST")
      assert.equal(
        (
          await owner.query(
            "SELECT online_until FROM host_profiles WHERE user_id=$1",
            [first.id],
          )
        ).rows[0].online_until,
        null,
      );
  }
});

test("authentication, purpose, OTP challenge and token are bound to the account, session and action", async () => {
  assert.equal((await get("/account/deletion", headers())).statusCode, 401);
  const u = await login(),
    other = await login();
  assert.equal((await remove(u, "")).json().error.code, "STEP_UP_INVALID");
  assert.equal((await remove(u, u.refresh)).statusCode, 403);
  assert.equal(
    (await post("/auth/step-up/send", u.h, { purpose: "WITHDRAWAL" }))
      .statusCode,
    422,
  );
  const challenge = await send(u);
  const body = {
    purpose: "ACCOUNT_DELETION",
    challenge_id: challenge.challenge_id,
    code: challenge.code,
  };
  assert.equal(
    (await post("/auth/step-up/verify", other.h, body)).json().error.code,
    "AUTH_OTP_EXPIRED",
  );
  const wrong = challenge.code === "000000" ? "000001" : "000000";
  const invalid = await post("/auth/step-up/verify", u.h, {
    ...body,
    code: wrong,
  });
  assert.equal(invalid.json().error.code, "AUTH_OTP_INVALID");
  assert.equal(invalid.json().error.details.attempts_left, 4);
  const verified = await post("/auth/step-up/verify", u.h, body);
  assert.equal(verified.statusCode, 200, verified.body);
  assert.equal(
    (await post("/auth/step-up/verify", u.h, body)).json().error.code,
    "AUTH_OTP_EXPIRED",
  );
  const token = verified.json().step_up_token;
  assert.equal(
    (await remove(other, token)).json().error.code,
    "STEP_UP_INVALID",
  );
  const anotherSession = await login(u.phone);
  assert.equal(
    (await remove(anotherSession, token)).json().error.code,
    "STEP_UP_INVALID",
  );
  assert.equal((await remove(u, token)).statusCode, 200);
  assert.equal((await remove(u, token)).statusCode, 401);
});

test("resend invalidates the old challenge without consuming the new challenge", async () => {
  const u = await login(),
    old = await send(u),
    fresh = await send(u);
  assert.equal(
    (
      await post("/auth/step-up/verify", u.h, {
        purpose: "ACCOUNT_DELETION",
        challenge_id: old.challenge_id,
        code: old.code,
      })
    ).json().error.code,
    "AUTH_OTP_EXPIRED",
  );
  assert.equal(
    (
      await post("/auth/step-up/verify", u.h, {
        purpose: "ACCOUNT_DELETION",
        challenge_id: fresh.challenge_id,
        code: fresh.code,
      })
    ).statusCode,
    200,
  );
});

test("expired OTPs and tokens cannot delete; verification locks after five failed attempts", async () => {
  const expired = await login(),
    challenge = await send(expired);
  await owner.query(
    "UPDATE account_step_ups SET expires_at=now()-interval '1 second' WHERE id=$1",
    [challenge.challenge_id],
  );
  assert.equal(
    (
      await post("/auth/step-up/verify", expired.h, {
        purpose: "ACCOUNT_DELETION",
        challenge_id: challenge.challenge_id,
        code: challenge.code,
      })
    ).statusCode,
    410,
  );
  const token = await stepUp(expired);
  await owner.query(
    "UPDATE account_step_ups SET token_expires_at=now()-interval '1 second' WHERE user_id=$1",
    [expired.id],
  );
  assert.equal(
    (await remove(expired, token)).json().error.code,
    "STEP_UP_INVALID",
  );
  const u = await login(),
    c = await send(u);
  for (let i = 0; i < 5; i++) {
    const result = await post("/auth/step-up/verify", u.h, {
      purpose: "ACCOUNT_DELETION",
      challenge_id: c.challenge_id,
      code: c.code === "000000" ? "000001" : "000000",
    });
    assert.equal(
      result.json().error.code,
      i === 4 ? "AUTH_OTP_LOCKED" : "AUTH_OTP_INVALID",
    );
  }
});

test("unpaid earnings and post-scheduling settlement remain payable without blocking erasure", async () => {
  const host = await login();
  await owner.query("UPDATE users SET role='HOST' WHERE id=$1", [host.id]);
  const token = await stepUp(host);
  await credit(host, "EARNINGS", 148n);
  const details = await get("/account/deletion", host.h);
  assert.equal(details.json().unpaid_host_earnings.display, "₹1.48");
  assert.ok(details.json().financial_reference);
  assert.equal(details.json().deletion_scheduled, false);
  assert.equal((await remove(host, token)).statusCode, 200);
  // This settlement occurs after the delete transaction has committed, not merely after OTP.
  await credit(host, "EARNINGS", 148n);
  await due(host);
  await worker().run();
  assert.equal(
    (await owner.query("SELECT status FROM users WHERE id=$1", [host.id]))
      .rows[0].status,
    "DELETED",
  );
  const claim = (
    await owner.query(
      "SELECT balance,frozen FROM ledger_accounts WHERE owner_id=$1 AND kind='EARNINGS'",
      [host.id],
    )
  ).rows[0];
  assert.equal(claim.balance, "296");
  assert.equal(claim.frozen, true);
  await assert.rejects(credit(host, "EARNINGS", 1n), /WALLET_FROZEN/);
});

test("restore limit is three in rolling twelve months; bans cannot restore and incomplete erasure remains recoverable", async () => {
  const u = await login();
  for (let i = 0; i < 3; i++)
    await owner.query(
      "INSERT INTO account_deletion_requests(user_id,requested_at,delete_at,restored_at) VALUES($1,now()-interval '2 days',now()+interval '12 days',now()-interval '1 day')",
      [u.id],
    );
  assert.equal((await remove(u, await stepUp(u))).statusCode, 200);
  const grace = await login(u.phone);
  assert.equal(
    (await get("/account/deletion", grace.h)).json().can_restore,
    false,
  );
  assert.equal(
    (await post("/account/restore", grace.h)).json().error.code,
    "ACCOUNT_RESTORE_LIMIT",
  );
  await owner.query(
    "UPDATE account_deletion_requests SET restored_at=now()-interval '13 months' WHERE user_id=$1 AND restored_at IS NOT NULL",
    [u.id],
  );
  assert.equal((await post("/account/restore", grace.h)).statusCode, 200);
  await owner.query("UPDATE users SET status='BANNED' WHERE id=$1", [u.id]);
  assert.equal((await post("/account/restore", grace.h)).statusCode, 403);
  const expiring = await login();
  await remove(expiring, await stepUp(expiring));
  const expiredLogin = await login(expiring.phone);
  await due(expiring);
  assert.equal(
    (await get("/account/deletion", expiredLogin.h)).json().can_restore,
    true,
  );
  assert.equal(
    (await post("/account/restore", expiredLogin.h)).statusCode,
    200,
  );
});

test("login during deferred erasure creates a recoverable session and records the blocker", async () => {
  const u = await login();
  await remove(u, await stepUp(u));
  await due(u);
  const asset = randomUUID();
  await owner.query(
    `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,
    quarantine_key,upload_expires_at,lease_until,lease_id) VALUES($1,$2,'AVATAR','SCANNING','image/webp',3,$3,$4,
    now()-interval '1 day',now()+interval '1 hour',$5)`,
    [asset, u.id, "f".repeat(64), `quarantine/${asset}.bin`, randomUUID()],
  );
  const recovery = await login(u.phone);
  assert.equal(recovery.id, u.id);
  assert.equal(
    (await get("/auth/session", recovery.h)).json().session.status,
    "DELETING",
  );
  const details = (await get("/account/deletion", recovery.h)).json();
  assert.equal(details.erasure_pending, true);
  assert.equal(details.deletion_scheduled, true);
  assert.equal(details.can_restore, true);
  const blocked = (
    await owner.query(
      "SELECT blocked_reason,last_attempt_at FROM account_deletion_requests WHERE user_id=$1",
      [u.id],
    )
  ).rows[0];
  assert.equal(blocked.blocked_reason, "MEDIA_LEASE");
  assert.ok(blocked.last_attempt_at);
  await worker().run();
  assert.equal(
    (await post("/account/restore", recovery.h)).json().session.status,
    "ACTIVE",
  );
  await worker().run();
  assert.equal(
    (await get("/auth/session", recovery.h)).json().session.status,
    "ACTIVE",
  );
});

test("permanent erasure removes media and PII, preserves ledger, and permits fresh phone registration", async () => {
  const u = await login();
  await credit(u, "SPENDING", 60_000n);
  const storage = app.get(StorageProvider),
    asset = randomUUID();
  const raw = `quarantine/${asset}.bin`,
    image = `avatars/${asset}.webp`;
  await storage.publish(raw, Buffer.from("raw"));
  await storage.publish(image, Buffer.from("processed"));
  await owner.query(
    "INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,url,sha256,byte_size,upload_expires_at) VALUES($1,$2,'AVATAR','APPROVED','image/webp',3,$3,$4,$5,'https://private.invalid/avatar',$3,9,now()-interval '1 day')",
    [asset, u.id, "a".repeat(64), raw, image],
  );
  await owner.query(
    "UPDATE users SET nickname='Private name',gender='FEMALE',date_of_birth='2000-01-01',avatar_asset_id=$2,avatar_url='https://private.invalid/avatar' WHERE id=$1",
    [u.id, asset],
  );
  const financialBefore = await owner.query(
    "SELECT row_to_json(j) value FROM ledger_journals j WHERE source_id=$1 ORDER BY id",
    [u.id],
  );
  assert.equal((await remove(u, await stepUp(u))).statusCode, 200);
  await worker().run();
  assert.equal(
    (await owner.query("SELECT status FROM users WHERE id=$1", [u.id])).rows[0]
      .status,
    "DELETING",
  );
  await due(u);
  // The same finalizer also runs during login, before a new account is inserted.
  const fresh = await login(u.phone);
  assert.notEqual(fresh.id, u.id);
  const erased = (await owner.query("SELECT * FROM users WHERE id=$1", [u.id]))
    .rows[0];
  assert.equal(erased.status, "DELETED");
  for (const key of [
    "phone_e164",
    "nickname",
    "avatar_url",
    "avatar_asset_id",
    "gender",
    "date_of_birth",
    "deletion",
  ])
    assert.equal(erased[key], null, key);
  assert.notEqual(erased.phone_hash, policy.hashPhone(u.phone));
  const removal = storage.removeAccountMedia.bind(storage);
  storage.removeAccountMedia = async () => {
    throw new Error("Object store unavailable");
  };
  try {
    await worker().run();
    assert.equal(
      (
        await owner.query("SELECT purged_at FROM media_assets WHERE id=$1", [
          asset,
        ])
      ).rows[0].purged_at,
      null,
    );
  } finally {
    storage.removeAccountMedia = removal;
  }
  await worker().run();
  await worker().run();
  await assert.rejects(access(resolve(mediaRoot, raw)));
  await assert.rejects(access(resolve(mediaRoot, image)));
  const purged = (
    await owner.query("SELECT purged_at FROM media_assets WHERE id=$1", [asset])
  ).rows[0];
  assert.ok(purged.purged_at);
  assert.deepEqual(
    (
      await owner.query(
        "SELECT row_to_json(j) value FROM ledger_journals j WHERE source_id=$1 ORDER BY id",
        [u.id],
      )
    ).rows,
    financialBefore.rows,
  );
  const wallet = (
    await owner.query(
      "SELECT balance,frozen FROM ledger_accounts WHERE owner_id=$1",
      [u.id],
    )
  ).rows[0];
  assert.equal(wallet.balance, "60000");
  assert.equal(wallet.frozen, true);
});

test("concurrent deletion creates one request; concurrent restore counts once", async () => {
  const u = await login(),
    token = await stepUp(u);
  const responses = await Promise.all([remove(u, token), remove(u, token)]);
  assert.equal(responses.filter((r) => r.statusCode === 200).length, 1);
  // The session and user reads can straddle the winning deletion transaction.
  // A revoked session returns 401; an already-read session with a DELETING user returns 403.
  for (const response of responses) {
    if (response.statusCode === 200) continue;
    assert.ok([401, 403].includes(response.statusCode), response.body);
    const error = response.json().error;
    assert.equal(
      error.code,
      response.statusCode === 401
        ? "AUTH_UNAUTHENTICATED"
        : "ACCOUNT_RESTRICTED",
      response.body,
    );
    if (response.statusCode === 403)
      assert.equal(error.details.status, "DELETING", response.body);
  }
  assert.equal((await get("/auth/session", u.h)).statusCode, 401);
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM account_deletion_requests WHERE user_id=$1",
        [u.id],
      )
    ).rows[0].n,
    1,
  );
  const grace = await login(u.phone);
  const restored = await Promise.all([
    post("/account/restore", grace.h),
    post("/account/restore", grace.h),
  ]);
  assert.ok(restored.every((r) => r.statusCode === 200));
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM account_deletion_requests WHERE user_id=$1 AND restored_at IS NOT NULL",
        [u.id],
      )
    ).rows[0].n,
    1,
  );
});

test("final deletion of a host releases customers incomplete chat holds without charging or crediting", async () => {
  execFileSync(
    process.execPath,
    [resolve(backendRoot, "dist/scripts/publish-mvp-pricing.js")],
    {
      cwd: backendRoot,
      env: { ...process.env, APP_ENV: "test" },
      stdio: "pipe",
    },
  );
  const customer = await login(),
    host = await login();
  await owner.query("UPDATE users SET role='HOST' WHERE id=$1", [host.id]);
  await credit(customer, "SPENDING", 60_000n);
  const thread = randomUUID(),
    block = randomUUID();
  const p = await app.get(WalletService).pricing();
  await owner.query(
    "INSERT INTO chat_threads(id,user_id,host_id,state) VALUES($1,$2,$3,'ACCEPTED')",
    [thread, customer.id, host.id],
  );
  await owner.query(
    "INSERT INTO chat_paid_blocks(id,chat_id,user_id,host_id,pricing_version_id,reserved_subunits,sent,delivered) VALUES($1,$2,$3,$4,$5,300,1,1)",
    [block, thread, customer.id, host.id, p.id],
  );
  await owner.query(
    "UPDATE ledger_accounts SET reserved=300 WHERE owner_id=$1 AND kind='SPENDING'",
    [customer.id],
  );
  assert.equal((await remove(host, await stepUp(host))).statusCode, 200);
  await due(host);
  await worker().run();
  assert.equal(
    (await owner.query("SELECT status FROM users WHERE id=$1", [host.id]))
      .rows[0].status,
    "DELETED",
  );
  const wallet = (
    await owner.query(
      "SELECT balance,reserved,frozen FROM ledger_accounts WHERE owner_id=$1",
      [customer.id],
    )
  ).rows[0];
  assert.equal(wallet.balance, "60000");
  assert.equal(wallet.reserved, "0");
  assert.equal(wallet.frozen, false);
  assert.ok(
    (
      await owner.query("SELECT settled_at FROM chat_paid_blocks WHERE id=$1", [
        block,
      ])
    ).rows[0].settled_at,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM ledger_accounts WHERE owner_id=$1 AND kind='EARNINGS'",
        [host.id],
      )
    ).rows[0].n,
    0,
  );
});

test("login codes cannot authorize deletion and step-up codes cannot authorize login", async () => {
  const u = await login();
  await clearCooldown(u.phone);
  await post("/auth/otp/send", u.h, { phone: u.phone });
  const loginCode = fake.outbox.findLast((m) => m.phone === u.phone)!.code;
  let challenge = await send(u);
  // Avoid the one-in-a-million chance that independent random six-digit codes coincide.
  if (challenge.code === loginCode) challenge = await send(u);
  assert.notEqual(challenge.code, loginCode);
  assert.equal(
    (
      await post("/auth/step-up/verify", u.h, {
        purpose: "ACCOUNT_DELETION",
        challenge_id: challenge.challenge_id,
        code: loginCode,
      })
    ).json().error.code,
    "AUTH_OTP_INVALID",
  );
  const h = {
    "x-device-id": u.h["x-device-id"],
    "x-app-version": u.h["x-app-version"],
  };
  const wrong = await post("/auth/otp/verify", h, {
    phone: u.phone,
    code: challenge.code,
    device: {
      id: h["x-device-id"],
      platform: "ANDROID",
      app_version: "1.0.0+1",
    },
  });
  assert.equal(wrong.json().error.code, "AUTH_OTP_INVALID");
  assert.equal(
    (
      await post("/auth/step-up/verify", u.h, {
        purpose: "ACCOUNT_DELETION",
        challenge_id: challenge.challenge_id,
        code: challenge.code,
      })
    ).statusCode,
    200,
  );
});

test("active calls block deletion without consuming the verified token", async () => {
  const u = await login(),
    host = await login(),
    call = randomUUID();
  const token = await stepUp(u);
  await owner.query(
    `INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,
    caller_device_id,host_device_id,idempotency_key,room_name,ring_expires_at)
    VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,now()+interval '30 seconds')`,
    [
      call,
      u.id,
      host.id,
      randomUUID(),
      randomUUID(),
      u.h["x-device-id"],
      host.h["x-device-id"],
      randomUUID(),
      "account-test-" + call,
    ],
  );
  assert.equal(
    (await remove(u, token)).json().error.code,
    "ACCOUNT_CALL_ACTIVE",
  );
  await owner.query(
    "UPDATE call_sessions SET state='ENDED',ended_at=now(),end_reason='CANCELLED' WHERE id=$1",
    [call],
  );
  assert.equal((await remove(u, token)).statusCode, 200);
});
