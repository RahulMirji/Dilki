import "reflect-metadata";
import { after, before, beforeEach, describe, test } from "node:test";
import assert from "node:assert/strict";
import { createHash, randomBytes, randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { mkdir, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { config } from "dotenv";
import { Pool } from "pg";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { backendRoot } from "../src/platform/config/environment.js";
import { createApp } from "../src/bootstrap.js";
import { AdminDatabase } from "../src/modules/admin-access/infrastructure/admin-database.js";
import {
  AdminEmail,
  AdminEmailRejected,
} from "../src/modules/admin-access/infrastructure/admin-email.js";
import { AdminOtpStore } from "../src/modules/admin-access/infrastructure/admin-otp.store.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { grantAdminDatabase, saveAdmin } from "../scripts/manage-admin.js";
import { videoRange } from "../src/modules/verification/application/admin/video-range.js";
import { openapi } from "../src/platform/openapi/openapi.js";
import { dartClient } from "../scripts/openapi.js";
import { ApiError } from "../src/platform/http/api-exception.filter.js";
import { Environment } from "../src/platform/config/environment.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
test("email failures distinguish explicit rejection from ambiguous delivery without exposing provider errors", async (t) => {
  const sender = new AdminEmail(
    new Environment({
      ...process.env,
      RESEND_API_KEY: "test-only",
      ADMIN_EMAIL_FROM: "Dilki <reviewer@example.test>",
    }),
  );
  const fetch = t.mock.method(globalThis, "fetch");
  for (const status of [400, 401, 403, 404, 422]) {
    fetch.mock.mockImplementation(
      async () => new Response("private provider details", { status }),
    );
    await assert.rejects(
      sender.send("reviewer@example.test", "123456", randomUUID()),
      AdminEmailRejected,
    );
  }
  for (const status of [408, 409, 429, 500, 503]) {
    fetch.mock.mockImplementation(async () => new Response(null, { status }));
    await assert.rejects(
      sender.send("reviewer@example.test", "123456", randomUUID()),
      (error: unknown) =>
        error instanceof ApiError &&
        !(error instanceof AdminEmailRejected) &&
        error.retryAfter === 60,
    );
  }
  fetch.mock.mockImplementation(async () => {
    throw new Error("private provider details");
  });
  await assert.rejects(
    sender.send("reviewer@example.test", "123456", randomUUID()),
    { message: "ADMIN_EMAIL_UNAVAILABLE" },
  );
});
test("video ranges support seeking and reject malformed or unsatisfiable ranges", () => {
  assert.deepEqual(videoRange(undefined, 100), {
    start: 0,
    end: 99,
    partial: false,
  });
  assert.deepEqual(videoRange("bytes=5-9", 100), {
    start: 5,
    end: 9,
    partial: true,
  });
  assert.deepEqual(videoRange("bytes=95-", 100), {
    start: 95,
    end: 99,
    partial: true,
  });
  assert.deepEqual(videoRange("bytes=-10", 100), {
    start: 90,
    end: 99,
    partial: true,
  });
  assert.deepEqual(videoRange("bytes=0-999", 100), {
    start: 0,
    end: 99,
    partial: true,
  });
  for (const header of [
    "bytes=100-",
    "bytes=8-3",
    "bytes=-0",
    "bytes=-",
    "bytes=0-1,4-5",
    "garbage",
  ])
    assert.throws(() => videoRange(header, 100), { status: 416 });
});

describe(
  "admin dashboard integration",
  { skip: !process.env.ADMIN_TEST_DATABASE_URL && process.env.CI !== "true" },
  () => {
    let app: NestFastifyApplication,
      owner: Pool,
      operator: Pool,
      runtime: Pool,
      redis: ValkeyClient,
      otp: AdminOtpStore;
    let adminId: string,
      created = false,
      createdRole = false;
    const namespace = `admin-test-${randomUUID()}:`;
    const databaseName = `dilki_admin_test_${process.pid}`;
    const mediaRoot = resolve(tmpdir(), databaseName);
    const email = "reviewer@example.test";
    const password = "A long test-only password 42!";
    const outbox: { email: string; code: string }[] = [];
    let deliveryFails = false;
    let deliveryRejected = false;
    let adminUrl: URL;
    const post = (path: string, payload: object, token?: string) =>
      app.inject({
        method: "POST",
        url: "/admin/v1" + path,
        payload,
        headers: token ? { authorization: `Bearer ${token}` } : {},
      });
    const get = (path: string, token?: string) =>
      app.inject({
        url: "/admin/v1" + path,
        headers: token ? { authorization: `Bearer ${token}` } : {},
      });
    async function login() {
      const response = await post("/auth/login", { email, password });
      assert.equal(response.statusCode, 200, response.body);
      return {
        challenge_token: response.json().challenge_token as string,
        code: outbox.at(-1)!.code,
      };
    }
    async function session() {
      const challenge = await login();
      const response = await post("/auth/otp/verify", challenge);
      assert.equal(response.statusCode, 200, response.body);
      return response.json().session_token as string;
    }
    async function seedVerification(offsetMinutes = 0) {
      const userId = randomUUID(),
        assetId = randomUUID(),
        challengeId = randomUUID(),
        id = randomUUID();
      const phone =
        "+91" + String(6300000000 + Math.floor(Math.random() * 9999999));
      await owner.query(
        `INSERT INTO users(id,phone_e164,phone_hash,nickname,gender,intended_role,onboarding_step)
      VALUES($1,$2,$3,'Test host','FEMALE','HOST','HOST_VERIFICATION')`,
        [userId, phone, createHash("sha256").update(phone).digest("hex")],
      );
      await owner.query(
        `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,byte_size,sha256)
      VALUES($1,$2,'HOST_VERIFICATION_VIDEO','APPROVED','video/mp4',100,$3,$4,$5,100,$3)`,
        [
          assetId,
          userId,
          "0".repeat(64),
          `quarantine/${assetId}.bin`,
          `verification-videos/${assetId}.mp4`,
        ],
      );
      await owner.query(
        `INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at)
      VALUES($1,$2,'en',ARRAY['First line','Second line','My code is 1234'],now()+interval '30 minutes')`,
        [challengeId, userId],
      );
      await owner.query(
        `INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,submitted_at,sla_due_at)
      VALUES($1,$2,$3,$4,now()+$5*interval '1 minute',now()+($5+120)*interval '1 minute')`,
        [id, userId, assetId, challengeId, offsetMinutes],
      );
      await mkdir(resolve(mediaRoot, "verification-videos"), {
        recursive: true,
      });
      await writeFile(
        resolve(mediaRoot, `verification-videos/${assetId}.mp4`),
        Buffer.alloc(100, 42),
      );
      return { id, userId, assetId };
    }
    before(async () => {
      const migrate = new URL(process.env.MIGRATE_DATABASE_URL!);
      const mobile = new URL(process.env.DATABASE_URL!);
      operator = new Pool({ connectionString: migrate.toString() });
      adminUrl = process.env.ADMIN_TEST_DATABASE_URL
        ? new URL(process.env.ADMIN_TEST_DATABASE_URL)
        : new URL(migrate);
      if (!process.env.ADMIN_TEST_DATABASE_URL) {
        const name = `dilki_admin_test_${process.pid}`;
        const secret = randomBytes(32).toString("hex");
        await operator.query(
          `CREATE ROLE "${name}" LOGIN PASSWORD '${secret}'`,
        );
        createdRole = true;
        adminUrl.username = name;
        adminUrl.password = secret;
      }
      await operator.query(`CREATE DATABASE ${databaseName} OWNER dilki_owner`);
      created = true;
      migrate.pathname =
        mobile.pathname =
        adminUrl.pathname =
          "/" + databaseName;
      owner = new Pool({ connectionString: migrate.toString() });
      await owner.query(`REVOKE CREATE ON SCHEMA public FROM PUBLIC;
      GRANT USAGE ON SCHEMA public TO dilki_app;
      ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app`);
      Object.assign(process.env, {
        MIGRATE_DATABASE_URL: migrate.toString(),
        DATABASE_URL: mobile.toString(),
        ADMIN_DATABASE_URL: adminUrl.toString(),
        APP_ENV: "test",
        HOST: "127.0.0.1",
        OTP_PROVIDER: "fake",
        OTP_TEST_NUMBERS: "",
        APP_CHECK_MODE: "off",
        REDIS_KEY_PREFIX: namespace,
        MEDIA_STORAGE_DRIVER: "local",
        MEDIA_LOCAL_ROOT: mediaRoot,
        MEDIA_SCANNER: "stub",
        MEDIA_MODERATION: "stub",
        PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
        PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
        RESEND_API_KEY: "test-only",
        ADMIN_EMAIL_FROM: "Dilki <reviewer@example.test>",
      });
      for (let i = 0; i < 2; i++)
        execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
          cwd: backendRoot,
          env: process.env,
          stdio: "pipe",
        });
      // Deployment migrations must grant existing finance logins before the optional maintenance command.
      const deployed = (
        await owner.query(
          "SELECT has_table_privilege($1,'wallet_purchase_orders','SELECT') AS orders,has_column_privilege($1,'wallet_pricing_versions','active','UPDATE') AS publish",
          [decodeURIComponent(adminUrl.username)],
        )
      ).rows[0];
      assert.equal(deployed.orders, true);
      assert.equal(deployed.publish, true);
      await grantAdminDatabase(owner, decodeURIComponent(adminUrl.username));
      runtime = new Pool({ connectionString: mobile.toString() });
      adminId = await saveAdmin(owner, email, "Test Reviewer", password);
      app = await createApp(false);
      redis = app.get(ValkeyClient);
      otp = app.get(AdminOtpStore);
      await redis.connect();
      app.get(AdminEmail).send = async (to, code) => {
        if (deliveryRejected) throw new AdminEmailRejected();
        if (deliveryFails) throw new ApiError("ADMIN_EMAIL_UNAVAILABLE", 503);
        outbox.push({ email: to, code });
      };
    });
    beforeEach(async () => {
      const keys = await redis.redis.keys(namespace + "*");
      if (keys.length) await redis.redis.del(...keys);
      outbox.length = 0;
      deliveryFails = false;
      deliveryRejected = false;
      await owner.query("UPDATE admins SET active=true WHERE id=$1", [adminId]);
    });
    after(async () => {
      if (redis) {
        const keys = await redis.redis.keys(namespace + "*");
        if (keys.length) await redis.redis.del(...keys);
      }
      await Promise.all([app?.close(), owner?.end(), runtime?.end()]);
      await rm(mediaRoot, { recursive: true, force: true });
      if (created)
        await operator.query(`DROP DATABASE ${databaseName} WITH (FORCE)`);
      if (createdRole)
        await operator.query(
          `DROP ROLE "${decodeURIComponent(adminUrl.username)}"`,
        );
      await operator?.end();
    });
    test("mobile runtime cannot read admin credentials or write review decisions", async () => {
      for (const table of ["admins", "admin_sessions", "admin_auth_events"])
        await assert.rejects(runtime.query(`SELECT * FROM ${table}`), {
          code: "42501",
        });
      await assert.rejects(
        runtime.query(
          "UPDATE host_verifications SET status='APPROVED' WHERE false",
        ),
        { code: "42501" },
      );
      await assert.rejects(
        runtime.query("SELECT * FROM lock_host_for_review($1)", [randomUUID()]),
        { code: "42501" },
      );
      const reviewer = app.get(AdminDatabase).pool;
      await assert.rejects(
        reviewer.query("UPDATE users SET status='BANNED' WHERE false"),
        { code: "42501" },
      );
      await assert.rejects(
        reviewer.query("DELETE FROM host_verification_events WHERE false"),
        { code: "42501" },
      );
    });
    test("password and OTP are both required; profile exposes no credentials", async () => {
      for (const input of [
        { email, password: "wrong" },
        { email: "unknown@example.test", password },
      ]) {
        const response = await post("/auth/login", input);
        assert.equal(response.statusCode, 401, response.body);
        assert.equal(response.json().error.code, "ADMIN_CREDENTIALS_INVALID");
      }
      assert.equal(outbox.length, 0);
      const challenge = await login();
      assert.match(challenge.code, /^\d{6}$/);
      assert.equal(
        (await get("/dashboard", challenge.challenge_token)).statusCode,
        401,
      );
      assert.equal(
        (await get("/dashboard", "a.fake.mobile.jwt")).statusCode,
        401,
      );
      const verified = await post("/auth/otp/verify", challenge);
      assert.equal(verified.statusCode, 200, verified.body);
      const token = verified.json().session_token;
      assert.match(token, /^[A-Za-z0-9_-]{43}$/);
      const profile = await get("/me", token);
      assert.equal(profile.statusCode, 200, profile.body);
      assert.deepEqual(Object.keys(profile.json()).sort(), [
        "avatar_url",
        "capabilities",
        "email",
        "id",
        "name",
      ]);
      assert.deepEqual(profile.json().capabilities, {
        finance_read: false,
        pricing_write: false,
        kyc_review: false,
        payout_review: false,
        users_read: false,
        users_manage: false,
        users_delete: false,
      });
      await owner.query(
        "UPDATE admins SET users_read=true,kyc_review=true WHERE id=$1",
        [adminId],
      );
      const permitted = await get("/me", token);
      assert.equal(permitted.json().capabilities.users_read, true);
      assert.equal(permitted.json().capabilities.kyc_review, true);
      await owner.query(
        "UPDATE admins SET users_read=false,kyc_review=false WHERE id=$1",
        [adminId],
      );
      assert.equal(
        (await get("/me", token)).json().capabilities.users_read,
        false,
      );
      const stored = (
        await owner.query("SELECT * FROM admin_sessions WHERE token_hash=$1", [
          otp.tokenHash(token),
        ])
      ).rows[0];
      assert.notEqual(stored.token_hash, token);
      assert(
        Math.abs(
          new Date(stored.expires_at).getTime() - Date.now() - 8 * 3600_000,
        ) < 5000,
      );
      assert.equal((await post("/auth/otp/verify", challenge)).statusCode, 410);
      const mobile = await app.inject({
        url: "/v1/auth/session",
        headers: {
          authorization: `Bearer ${token}`,
          "x-device-id": randomUUID(),
          "x-app-version": "1.0.0",
        },
      });
      assert.equal(mobile.statusCode, 401, mobile.body);
    });
    test("cooldown and OTP attempts survive resend, and the fifth wrong code locks the account", async () => {
      const challenge = await login();
      assert.equal(
        (
          await post("/auth/otp/resend", {
            challenge_token: challenge.challenge_token,
          })
        ).statusCode,
        429,
      );
      const wrong = challenge.code === "000000" ? "000001" : "000000";
      for (let i = 0; i < 4; i++)
        assert.equal(
          (
            await post("/auth/otp/verify", {
              challenge_token: challenge.challenge_token,
              code: wrong,
            })
          ).statusCode,
          401,
        );
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      assert.equal(
        (
          await post("/auth/otp/resend", {
            challenge_token: challenge.challenge_token,
          })
        ).statusCode,
        200,
      );
      assert.notEqual(outbox.at(-1)!.code, challenge.code);
      const fifth = await post("/auth/otp/verify", challenge);
      assert.equal(fifth.statusCode, 429, fifth.body);
      assert(
        (await redis.redis.ttl(namespace + "admin:lock:" + otp.hash(email))) >
          890,
      );
      assert.equal(
        (await post("/auth/login", { email, password })).statusCode,
        429,
      );
    });
    test("a valid password clears password strikes without clearing OTP strikes", async () => {
      for (let i = 0; i < 4; i++)
        assert.equal(
          (await post("/auth/login", { email, password: "wrong" })).statusCode,
          401,
        );
      const first = await login();
      const wrong = first.code === "000000" ? "000001" : "000000";
      await post("/auth/otp/verify", { ...first, code: wrong });
      const prefix = namespace + "admin:";
      assert.equal(
        await redis.redis.get(prefix + "password-fails:" + otp.hash(email)),
        null,
      );
      assert.equal(
        await redis.redis.get(prefix + "otp-fails:" + otp.hash(email)),
        "1",
      );
      await redis.redis.del(
        prefix + "challenge:" + otp.tokenHash(first.challenge_token),
      );
      await redis.redis.del(prefix + "cooldown:" + otp.hash(email));
      assert.equal(
        (await post("/auth/login", { email, password: "wrong" })).statusCode,
        401,
      );
      assert.equal(
        (await post("/auth/login", { email, password })).statusCode,
        200,
      );
    });
    test("missing email configuration consumes no delivery cooldown or send quota", async () => {
      const values = app.get(Environment).values;
      const configured = values.RESEND_API_KEY;
      values.RESEND_API_KEY = "";
      try {
        assert.equal(
          (await post("/auth/login", { email, password })).statusCode,
          503,
        );
        const prefix = namespace + "admin:";
        for (const key of ["cooldown:", "sends:", "current:"])
          assert.equal(
            await redis.redis.get(prefix + key + otp.hash(email)),
            null,
          );
        assert.equal((await redis.redis.keys(prefix + "sends-ip:*")).length, 0);
        assert.equal(outbox.length, 0);
      } finally {
        values.RESEND_API_KEY = configured;
      }
      await login();
    });
    test("an explicit email rejection releases only its reservation and permits an immediate retry", async () => {
      deliveryRejected = true;
      assert.equal(
        (await post("/auth/login", { email, password })).statusCode,
        503,
      );
      const prefix = namespace + "admin:";
      for (const key of ["cooldown:", "sends:", "current:"])
        assert.equal(
          await redis.redis.get(prefix + key + otp.hash(email)),
          null,
        );
      assert.equal((await redis.redis.keys(prefix + "challenge:*")).length, 0);
      assert.equal((await redis.redis.keys(prefix + "sends-ip:*")).length, 0);
      deliveryRejected = false;
      await login();
    });
    test("an older failed send cannot release a newer challenge or its limits", async () => {
      const token = randomBytes(32).toString("hex");
      const first = {
        admin_id: adminId,
        auth_version: 1,
        account: otp.hash(email),
        code_hash: otp.hash(`${token}:123456`),
        resend_at: Date.now() + 60_000,
        expires_at: Date.now() + 300_000,
      };
      await otp.reserve(token, first, "127.0.0.1");
      await redis.redis.del(namespace + "admin:cooldown:" + first.account);
      const next = { ...first, code_hash: otp.hash(`${token}:654321`) };
      await otp.reserve(token, next, "127.0.0.1", true);
      await otp.releaseRejectedSend(token, first, "127.0.0.1");
      assert.equal((await otp.read(token)).code_hash, next.code_hash);
      assert.equal(
        await redis.redis.get(namespace + "admin:sends:" + first.account),
        "2",
      );
      assert(
        (await redis.redis.ttl(namespace + "admin:cooldown:" + first.account)) >
          0,
      );
    });
    test("a new password login supersedes older challenges, including resend", async () => {
      const first = await login();
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      const second = await login();
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      assert.equal(
        (
          await post("/auth/otp/resend", {
            challenge_token: first.challenge_token,
          })
        ).statusCode,
        410,
      );
      assert.equal((await post("/auth/otp/verify", first)).statusCode, 410);
      assert.equal((await post("/auth/otp/verify", second)).statusCode, 200);
    });
    test("a code can create only one session under concurrent verification", async () => {
      const challenge = await login();
      const responses = await Promise.all([
        post("/auth/otp/verify", challenge),
        post("/auth/otp/verify", challenge),
      ]);
      assert.deepEqual(responses.map((r) => r.statusCode).sort(), [200, 410]);
    });
    test("expired challenges, disabled admins and password resets invalidate pending access", async () => {
      const challenge = await login();
      await redis.redis.del(
        namespace +
          "admin:challenge:" +
          otp.tokenHash(challenge.challenge_token),
      );
      assert.equal((await post("/auth/otp/verify", challenge)).statusCode, 410);
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      const next = await login();
      await owner.query("UPDATE admins SET active=false WHERE id=$1", [
        adminId,
      ]);
      assert.equal((await post("/auth/otp/verify", next)).statusCode, 410);
      await owner.query("UPDATE admins SET active=true WHERE id=$1", [adminId]);
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      const reset = await login();
      await saveAdmin(owner, email, "Test Reviewer", password);
      assert.equal((await post("/auth/otp/verify", reset)).statusCode, 410);
    });
    test("failed email delivery leaves no usable challenge and session audit failure rolls back issuance", async () => {
      deliveryFails = true;
      const failed = await post("/auth/login", { email, password });
      assert.equal(failed.statusCode, 503);
      assert.equal(
        (await redis.redis.keys(namespace + "admin:challenge:*")).length,
        0,
      );
      assert(
        (await redis.redis.ttl(
          namespace + "admin:cooldown:" + otp.hash(email),
        )) > 0,
      );
      assert.equal(
        await redis.redis.get(namespace + "admin:sends:" + otp.hash(email)),
        "1",
      );
      deliveryFails = false;
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      const challenge = await login();
      const count = (
        await owner.query("SELECT count(*)::int AS n FROM admin_sessions")
      ).rows[0].n;
      await owner.query(`CREATE FUNCTION fail_admin_login_audit() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
      IF NEW.type='LOGIN_SUCCEEDED' THEN RAISE EXCEPTION 'Test audit failure'; END IF; RETURN NEW; END $$;
      CREATE TRIGGER fail_admin_login_audit BEFORE INSERT ON admin_auth_events FOR EACH ROW EXECUTE FUNCTION fail_admin_login_audit()`);
      try {
        assert.equal(
          (await post("/auth/otp/verify", challenge)).statusCode,
          500,
        );
        assert.equal(
          (await owner.query("SELECT count(*)::int AS n FROM admin_sessions"))
            .rows[0].n,
          count,
        );
      } finally {
        await owner.query(
          "DROP TRIGGER fail_admin_login_audit ON admin_auth_events; DROP FUNCTION fail_admin_login_audit()",
        );
      }
    });
    test("logout, expiry and disabled accounts immediately reject existing sessions", async () => {
      const token = await session();
      assert.equal((await post("/auth/logout", {}, token)).statusCode, 200);
      assert.equal((await get("/me", token)).statusCode, 401);
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      const expired = await session();
      await owner.query(
        "UPDATE admin_sessions SET expires_at=now()-interval '1 second' WHERE token_hash=$1",
        [otp.tokenHash(expired)],
      );
      assert.equal((await get("/me", expired)).statusCode, 401);
      await redis.redis.del(namespace + "admin:cooldown:" + otp.hash(email));
      const disabled = await session();
      await owner.query("UPDATE admins SET active=false WHERE id=$1", [
        adminId,
      ]);
      assert.equal((await get("/me", disabled)).statusCode, 401);
    });
    test("queue, review and range playback use real database data without leaking local paths", async () => {
      const token = await session();
      const first = await seedVerification(-180),
        second = await seedVerification(-30);
      const queue = await get("/verifications?limit=1", token);
      assert.equal(queue.statusCode, 200, queue.body);
      assert.equal(queue.json().items[0].id, first.id);
      assert.equal(queue.json().next_cursor, first.id);
      const next = await get(
        `/verifications?limit=1&cursor=${first.id}`,
        token,
      );
      assert.equal(next.json().items[0].id, second.id);
      const detail = await get(`/verifications/${first.id}`, token);
      assert.equal(detail.statusCode, 200, detail.body);
      assert.equal(detail.json().video.kind, "local");
      assert.equal(detail.json().video.url, null);
      const databaseTime = (await owner.query("SELECT now() AS time")).rows[0]
        .time;
      assert(
        Math.abs(
          Date.parse(detail.json().server_time) - databaseTime.getTime(),
        ) < 5000,
      );
      assert(!detail.body.includes(mediaRoot));
      assert(!detail.body.includes("object_key"));
      const stream = await app.inject({
        url: `/admin/v1/verifications/${first.id}/video`,
        headers: { authorization: `Bearer ${token}`, range: "bytes=10-19" },
      });
      assert.equal(stream.statusCode, 206, stream.body);
      assert.equal(stream.headers["content-range"], "bytes 10-19/100");
      assert.equal(stream.rawPayload.length, 10);
      const invalid = await app.inject({
        url: `/admin/v1/verifications/${first.id}/video`,
        headers: { authorization: `Bearer ${token}`, range: "bytes=100-" },
      });
      assert.equal(invalid.statusCode, 416);
      assert.equal(invalid.headers["content-range"], "bytes */100");
      const counts = await get("/dashboard", token);
      assert.equal(counts.statusCode, 200, counts.body);
      assert(counts.json().pending >= 2);
      assert(counts.json().overdue >= 1);
      const activity = counts.json().review_activity;
      assert.equal(activity.length, 14);
      const today = new Intl.DateTimeFormat("en-CA", {
        timeZone: "Asia/Kolkata",
      }).format(databaseTime);
      assert.equal(activity.at(-1).day, today);
      assert.equal(
        activity.at(-1).reviewed,
        counts.json().approved_today + counts.json().rejected_today,
      );
      assert(
        activity.every(
          (day: { submitted: number; reviewed: number }) =>
            Number.isInteger(day.submitted) &&
            day.submitted >= 0 &&
            Number.isInteger(day.reviewed) &&
            day.reviewed >= 0,
        ),
      );
      assert(counts.json().recent_decisions.length <= 5);
      assert(
        Math.abs(
          Date.parse(counts.json().server_time) - databaseTime.getTime(),
        ) < 5000,
      );
      const viewed = await owner.query(
        "SELECT id FROM host_verification_events WHERE verification_id=$1 AND reviewer_id=$2 AND type='VIEWED'",
        [first.id, adminId],
      );
      assert.equal(
        viewed.rowCount,
        1,
        "range requests must not record extra review views",
      );
      await get(`/verifications/${first.id}`, token);
      assert.equal(
        (
          await owner.query(
            "SELECT id FROM host_verification_events WHERE verification_id=$1 AND type='VIEWED'",
            [first.id],
          )
        ).rowCount,
        2,
        "opening or reloading a review still records access",
      );
    });
    test("queue ordering and daily counts can use the migrated indexes", async () => {
      const indexes = await owner.query(
        "SELECT indexname FROM pg_indexes WHERE tablename='host_verifications'",
      );
      assert(
        indexes.rows.some(
          (row) => row.indexname === "host_verifications_queue",
        ),
      );
      assert(
        indexes.rows.some(
          (row) => row.indexname === "host_verifications_decisions",
        ),
      );
      const client = await owner.connect();
      try {
        await client.query(`BEGIN;
          CREATE TEMP TABLE verification_query_probe (LIKE host_verifications INCLUDING ALL) ON COMMIT DROP;
          INSERT INTO verification_query_probe(id,user_id,asset_id,challenge_id,status,submitted_at,sla_due_at,decided_at,reviewer_id)
          SELECT gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),
          CASE WHEN n%1000=0 THEN 'PENDING' ELSE 'APPROVED' END,
          now()-n*interval '1 minute',now()+interval '2 hours',
          CASE WHEN n%1000=0 THEN NULL WHEN n<=100 THEN now() ELSE now()-interval '30 days' END,
          CASE WHEN n%1000=0 THEN NULL ELSE 'test-reviewer' END
          FROM generate_series(1,20000) n;
          ANALYZE verification_query_probe`);
        for (const query of [
          "SELECT id FROM verification_query_probe WHERE status='PENDING' ORDER BY submitted_at,id LIMIT 25",
          "SELECT id FROM verification_query_probe WHERE status='APPROVED' ORDER BY submitted_at DESC,id DESC LIMIT 25",
          "SELECT count(*) FROM verification_query_probe WHERE status='APPROVED' AND decided_at>=(date_trunc('day',now() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata')",
        ]) {
          const plan = (await client.query(`EXPLAIN (FORMAT JSON) ${query}`))
            .rows[0]["QUERY PLAN"];
          const text = JSON.stringify(plan);
          assert.match(text, /Index (Only )?Scan/);
          assert(
            !text.includes('"Node Type":"Sort"'),
            "queue index must avoid a full sort",
          );
        }
      } finally {
        await client.query("ROLLBACK");
        client.release();
      }
    });
    test("decisions are audited once, reject conflicts, and preserve host onboarding", async () => {
      const token = await session();
      const application = await seedVerification();
      const response = await post(
        `/verifications/${application.id}/decision`,
        { decision: "APPROVED" },
        token,
      );
      assert.equal(response.statusCode, 200, response.body);
      assert.equal(
        (
          await post(
            `/verifications/${application.id}/decision`,
            { decision: "APPROVED" },
            token,
          )
        ).statusCode,
        200,
      );
      assert.equal(
        (
          await post(
            `/verifications/${application.id}/decision`,
            { decision: "REJECTED", reason_code: "SCRIPT_MISMATCH" },
            token,
          )
        ).statusCode,
        409,
      );
      const user = (
        await owner.query(
          "SELECT role,onboarding_step FROM users WHERE id=$1",
          [application.userId],
        )
      ).rows[0];
      assert.equal(user.role, "USER");
      assert.equal(user.onboarding_step, "HOST_VERIFICATION");
      const events = await owner.query(
        "SELECT * FROM host_verification_events WHERE verification_id=$1 AND type='APPROVED'",
        [application.id],
      );
      assert.equal(events.rowCount, 1);
      assert.equal(events.rows[0].reviewer_id, adminId);
      const rejected = await seedVerification();
      assert.equal(
        (
          await post(
            `/verifications/${rejected.id}/decision`,
            { decision: "REJECTED" },
            token,
          )
        ).statusCode,
        422,
      );
      assert.equal(
        (
          await post(
            `/verifications/${rejected.id}/decision`,
            {
              decision: "REJECTED",
              reason_code: "POOR_LIGHTING",
              permanent: true,
            },
            token,
          )
        ).statusCode,
        422,
      );
      assert.equal(
        (
          await post(
            `/verifications/${rejected.id}/decision`,
            { decision: "REJECTED", reason_code: "POOR_LIGHTING" },
            token,
          )
        ).statusCode,
        200,
      );
      const restricted = await seedVerification();
      await owner.query("UPDATE users SET status='BANNED' WHERE id=$1", [
        restricted.userId,
      ]);
      assert.equal(
        (
          await post(
            `/verifications/${restricted.id}/decision`,
            { decision: "APPROVED" },
            token,
          )
        ).statusCode,
        409,
      );
    });
    test("concurrent conflicting reviewers produce one durable decision and audit failure rolls back decisions", async () => {
      const token = await session(),
        item = await seedVerification();
      const responses = await Promise.all([
        post(
          `/verifications/${item.id}/decision`,
          { decision: "APPROVED" },
          token,
        ),
        post(
          `/verifications/${item.id}/decision`,
          { decision: "REJECTED", reason_code: "SCRIPT_MISMATCH" },
          token,
        ),
      ]);
      assert.deepEqual(responses.map((r) => r.statusCode).sort(), [200, 409]);
      const other = await seedVerification();
      await owner.query(`CREATE FUNCTION fail_review_audit() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'Test audit failure'; END $$;
      CREATE TRIGGER fail_review_audit BEFORE INSERT ON host_verification_events FOR EACH ROW EXECUTE FUNCTION fail_review_audit()`);
      try {
        assert.equal(
          (
            await post(
              `/verifications/${other.id}/decision`,
              { decision: "APPROVED" },
              token,
            )
          ).statusCode,
          500,
        );
        assert.equal(
          (
            await owner.query(
              "SELECT status FROM host_verifications WHERE id=$1",
              [other.id],
            )
          ).rows[0].status,
          "PENDING",
        );
      } finally {
        await owner.query(
          "DROP TRIGGER fail_review_audit ON host_verification_events; DROP FUNCTION fail_review_audit()",
        );
      }
    });
    test("reviewed metadata remains available after video expiry; private playback is blocked", async () => {
      const token = await session(),
        item = await seedVerification();
      await post(
        `/verifications/${item.id}/decision`,
        { decision: "APPROVED" },
        token,
      );
      await owner.query(
        "UPDATE host_verifications SET decided_at=now()-interval '7 days' WHERE id=$1",
        [item.id],
      );
      const detail = await get(`/verifications/${item.id}`, token);
      assert.equal(detail.statusCode, 200, detail.body);
      assert.equal(detail.json().video.kind, "expired");
      assert.equal(detail.json().video.url, null);
      assert.equal(
        (await get(`/verifications/${item.id}/video`, token)).statusCode,
        410,
      );
    });
    test("commerce capabilities default denied and publication preserves prior prices with an audit", async () => {
      const token = await session();
      assert.equal((await get("/commerce", token)).statusCode, 403);
      await owner.query("UPDATE admins SET finance_read=true WHERE id=$1", [
        adminId,
      ]);
      const initial = await get("/commerce", token);
      assert.equal(initial.statusCode, 200, initial.body);
      const current = initial.json().pricing;
      const body = {
        previous_version: current.id,
        reason: "Client meeting test revision",
        voice_subunits_per_minute: 600,
        video_subunits_per_minute: 1200,
        voice_host_paise_per_minute: 148,
        video_host_paise_per_minute: 700,
        message_subunits: 5,
        message_host_paise: 2,
        free_messages: 10,
        bundles: initial
          .json()
          .bundles.map(
            (b: {
              code: string;
              name: string;
              amount_paise: string;
              credited_subunits: string;
            }) => ({
              code: b.code,
              name: b.name,
              amount_paise: Number(b.amount_paise),
              credited_subunits: Number(b.credited_subunits),
            }),
          ),
      };
      assert.equal(
        (await post("/commerce/publish", body, token)).statusCode,
        403,
      );
      await owner.query("UPDATE admins SET pricing_write=true WHERE id=$1", [
        adminId,
      ]);
      assert.equal(
        (
          await post(
            "/commerce/publish",
            { ...body, messages_per_block: 4 },
            token,
          )
        ).statusCode,
        422,
      );
      const published = await post("/commerce/publish", body, token);
      assert.equal(published.statusCode, 200, published.body);
      assert.notEqual(published.json().pricing_version, current.id);
      assert.equal(
        (await post("/commerce/publish", body, token)).statusCode,
        409,
      );
      const prior = (
        await owner.query("SELECT * FROM wallet_pricing_versions WHERE id=$1", [
          current.id,
        ])
      ).rows[0];
      assert.equal(prior.active, false);
      assert.equal(prior.voice_subunits_per_minute, "300");
      assert.equal(
        (
          await owner.query(
            "SELECT count(*)::int n FROM commercial_audit_events WHERE action='PRICING_PUBLISHED' AND actor_id=$1",
            [adminId],
          )
        ).rows[0].n,
        1,
      );
      await assert.rejects(
        app
          .get(AdminDatabase)
          .pool.query("UPDATE ledger_accounts SET balance=100 WHERE false"),
        { code: "42501" },
      );
      await owner.query(
        "UPDATE admins SET finance_read=false,pricing_write=false WHERE id=$1",
        [adminId],
      );
    });
    test("promotion publication and pause require capabilities, keep immutable versions and audit atomically", async () => {
      await owner.query(
        "UPDATE admins SET finance_read=false,pricing_write=false WHERE id=$1",
        [adminId],
      );
      const token = await session();
      assert.equal((await get("/commerce/promotions", token)).statusCode, 403);
      await owner.query("UPDATE admins SET finance_read=true WHERE id=$1", [
        adminId,
      ]);
      const initial = await get("/commerce/promotions", token);
      assert.equal(initial.statusCode, 200, initial.body);
      const current = initial
        .json()
        .campaigns.find((c: { kind: string }) => c.kind === "SPIN");
      const body = {
        previous_version: current.id,
        reason: "Development reward terms revision",
        percent: 5,
        segments: [2, 3, 4, 5, 7, 10],
        min_paise: 6200,
        max_discount_paise: 2000,
        daily_budget_paise: 100000,
        ttl_hours: 24,
        bundle_codes: current.bundle_codes,
        ends_at: null,
      };
      const denied = await post("/commerce/promotions/publish", body, token);
      assert.equal(denied.statusCode, 403, denied.body);
      await owner.query("UPDATE admins SET pricing_write=true WHERE id=$1", [
        adminId,
      ]);
      const published = await post("/commerce/promotions/publish", body, token);
      assert.equal(published.statusCode, 200, published.body);
      const id = published.json().campaign_version;
      assert.notEqual(id, current.id);
      assert.equal(
        (await post("/commerce/promotions/publish", body, token)).statusCode,
        409,
      );
      const prior = (
        await owner.query(
          "SELECT active,segments FROM wallet_promotion_campaigns WHERE id=$1",
          [current.id],
        )
      ).rows[0];
      assert.equal(prior.active, false);
      assert.deepEqual(prior.segments, current.segments);
      const pause = await post(
        `/commerce/promotions/${id}/pause`,
        { paused: true, reason: "Budget review" },
        token,
      );
      assert.equal(pause.statusCode, 200, pause.body);
      assert.equal(
        (
          await owner.query(
            "SELECT count(*)::int n FROM wallet_promotion_campaigns WHERE campaign_key=$1 AND NOT paused",
            [current.campaign_key],
          )
        ).rows[0].n,
        0,
      );
      assert.equal(
        (
          await owner.query(
            "SELECT count(*)::int n FROM commercial_audit_events WHERE action IN('PROMOTION_PUBLISHED','PROMOTION_PAUSED')",
          )
        ).rows[0].n,
        2,
      );
      await assert.rejects(
        app
          .get(AdminDatabase)
          .pool.query(
            "UPDATE wallet_promotion_campaigns SET percent=99 WHERE false",
          ),
        { code: "42501" },
      );
      await owner.query(`CREATE FUNCTION fail_promotion_audit() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'Test promotion audit failure'; END $$;
        CREATE TRIGGER fail_promotion_audit BEFORE INSERT ON commercial_audit_events FOR EACH ROW EXECUTE FUNCTION fail_promotion_audit()`);
      try {
        assert.equal(
          (
            await post(
              `/commerce/promotions/${id}/pause`,
              { paused: false, reason: "Must roll back" },
              token,
            )
          ).statusCode,
          500,
        );
        assert.equal(
          (
            await owner.query(
              "SELECT paused FROM wallet_promotion_campaigns WHERE id=$1",
              [id],
            )
          ).rows[0].paused,
          true,
        );
      } finally {
        await owner.query(
          "DROP TRIGGER fail_promotion_audit ON commercial_audit_events; DROP FUNCTION fail_promotion_audit()",
        );
        await owner.query(
          "UPDATE admins SET finance_read=false,pricing_write=false WHERE id=$1",
          [adminId],
        );
      }
    });
    test("admin contract omits mobile-only headers and the Dart client omits admin operations", () => {
      const spec = openapi(app);
      assert(spec.paths["/admin/v1/auth/login"]);
      assert(spec.paths["/admin/v1/verifications/{id}/decision"]);
      const parameters = spec.paths["/admin/v1/me"]!.get!.parameters ?? [];
      assert(!parameters.some((p) => "name" in p && p.name === "X-Device-Id"));
      const mobile = dartClient(spec);
      assert(!mobile.includes("adminLogin("));
      assert(!mobile.includes("callsLivekitWebhook("));
      assert(!mobile.includes("walletRazorpayWebhook("));
    });
  },
);
