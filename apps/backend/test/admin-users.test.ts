import "reflect-metadata";
import { after, before, beforeEach, describe, test } from "node:test";
import assert from "node:assert/strict";
import { createHash, randomBytes, randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { Pool } from "pg";
import { config } from "dotenv";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { backendRoot } from "../src/platform/config/environment.js";
import { createApp } from "../src/bootstrap.js";
import { grantAdminDatabase } from "../scripts/manage-admin.js";
import { TokenSigner } from "../src/modules/auth/infrastructure/token-signer.js";
import type {
  UserRecord,
  SessionRecord,
} from "../src/modules/auth/application/ports.js";
import { AccountErasureJob } from "../src/modules/account/account-erasure.job.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import { CallsService } from "../src/modules/calls/application/calls.service.js";
import { CallRtc } from "../src/modules/calls/application/ports.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });

describe(
  "Users admin commands and lifecycle",
  { skip: !process.env.ADMIN_TEST_DATABASE_URL && process.env.CI !== "true" },
  () => {
    let operator: Pool,
      owner: Pool,
      restricted: Pool,
      runtime: Pool,
      app: NestFastifyApplication;
    let adminUrl: URL,
      createdRole = false,
      created = false,
      mediaRoot: string;
    const name = `dilki_users_admin_${process.pid}`;
    const actor = randomUUID(),
      session = randomUUID(),
      token = randomBytes(32).toString("base64url");
    const hash = createHash("sha256").update(token).digest("hex");
    let phoneCounter = 6500000000;
    const h = { authorization: `Bearer ${token}` };
    const get = (path: string, headers: Record<string, string> = h) =>
      app.inject({ url: "/admin/v1/users" + path, headers });
    const post = (
      path: string,
      payload: object,
      headers: Record<string, string> = h,
    ) =>
      app.inject({
        method: "POST",
        url: "/admin/v1/users" + path,
        headers,
        payload,
      });
    const detail = async (id: string) => {
      const response = await get("/" + id);
      assert.equal(response.statusCode, 200, response.body);
      return response.json();
    };
    async function command(id: string, action: string, extra: object = {}) {
      const current = await detail(id);
      return {
        request_key: randomUUID(),
        expected_revision: current.user.admin_revision,
        action,
        private_note: "Synthetic reviewed operation",
        ...extra,
      };
    }
    async function seed(status = "ACTIVE", role = "USER") {
      const id = randomUUID(),
        phone = "+91" + phoneCounter++;
      const {
        rows: [row],
      } = await owner.query<UserRecord & { phone_e164: string }>(
        "INSERT INTO users(id,phone_e164,phone_hash,nickname,status,role) VALUES($1,$2,$3,'Synthetic account',$4,$5) RETURNING *",
        [
          id,
          phone,
          createHash("sha256").update(phone).digest("hex"),
          status,
          role,
        ],
      );
      return { ...row, phone };
    }
    async function mobile(account: UserRecord & { id: string }) {
      const device = randomUUID(),
        id = randomUUID(),
        rawRefresh = randomBytes(32).toString("base64url");
      await owner.query(
        "INSERT INTO devices(id,user_id,device_id,platform,app_version,push_token,voip_token) VALUES($1,$2,$3,'ANDROID','1.0.0',$4,$5)",
        [
          randomUUID(),
          account.id,
          device,
          "synthetic-push-" + device,
          "synthetic-voip-" + device,
        ],
      );
      const {
        rows: [record],
      } = await owner.query<SessionRecord>(
        "INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,clock_timestamp()+interval '1 day') RETURNING *",
        [id, account.id, device],
      );
      await owner.query(
        "INSERT INTO refresh_tokens(id,session_id,token_hash,expires_at) VALUES($1,$2,$3,clock_timestamp()+interval '1 day')",
        [
          randomUUID(),
          id,
          createHash("sha256").update(rawRefresh).digest("hex"),
        ],
      );
      const jwt = await app.get(TokenSigner).access(account, record);
      return {
        record,
        refresh: rawRefresh,
        headers: {
          authorization: `Bearer ${jwt}`,
          "x-device-id": device,
          "x-app-version": "1.0.0",
        },
      };
    }
    async function call(
      a: Awaited<ReturnType<typeof seed>>,
      b: Awaited<ReturnType<typeof seed>>,
      state = "ENDED",
    ) {
      const id = randomUUID();
      await owner.query(
        `INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,host_device_id,idempotency_key,room_name,state,ring_expires_at,connected_at,ended_at,end_reason)
      VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,clock_timestamp()+interval '1 minute',clock_timestamp(),CASE WHEN $10='ENDED' THEN clock_timestamp() ELSE NULL END,CASE WHEN $10='ENDED' THEN 'HUNG_UP' ELSE NULL END)`,
        [
          id,
          a.id,
          b.id,
          randomUUID(),
          randomUUID(),
          randomUUID(),
          randomUUID(),
          randomUUID(),
          "synthetic-" + id,
          state,
        ],
      );
      return id;
    }
    before(async () => {
      const migrate = new URL(process.env.MIGRATE_DATABASE_URL!),
        appUrl = new URL(process.env.DATABASE_URL!);
      operator = new Pool({ connectionString: migrate.toString() });
      adminUrl = process.env.ADMIN_TEST_DATABASE_URL
        ? new URL(process.env.ADMIN_TEST_DATABASE_URL)
        : new URL(migrate);
      if (!process.env.ADMIN_TEST_DATABASE_URL) {
        adminUrl.username = "dilki_admin_users_" + process.pid;
        adminUrl.password = randomBytes(32).toString("hex");
        await operator.query(
          `CREATE ROLE "${adminUrl.username}" LOGIN PASSWORD '${adminUrl.password}'`,
        );
        createdRole = true;
      }
      await operator.query(`CREATE DATABASE ${name} OWNER dilki_owner`);
      created = true;
      migrate.pathname = appUrl.pathname = adminUrl.pathname = "/" + name;
      owner = new Pool({ connectionString: migrate.toString() });
      await owner.query(
        "REVOKE CREATE ON SCHEMA public FROM PUBLIC;GRANT USAGE ON SCHEMA public TO dilki_app;ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
      );
      mediaRoot = await mkdtemp(resolve(tmpdir(), "dilki-users-admin-"));
      Object.assign(process.env, {
        MIGRATE_DATABASE_URL: migrate.toString(),
        DATABASE_URL: appUrl.toString(),
        ADMIN_DATABASE_URL: adminUrl.toString(),
        APP_ENV: "test",
        APP_CHECK_MODE: "off",
        OTP_PROVIDER: "fake",
        MEDIA_STORAGE_DRIVER: "local",
        MEDIA_LOCAL_ROOT: mediaRoot,
        REDIS_KEY_PREFIX: `users-admin-${randomUUID()}:`,
        PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
        PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
      });
      for (let i = 0; i < 2; i++)
        execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
          cwd: backendRoot,
          env: process.env,
          stdio: "pipe",
        });
      await grantAdminDatabase(owner, decodeURIComponent(adminUrl.username));
      await owner.query(
        "INSERT INTO admins(id,email,name,password_hash,users_read,users_manage,users_delete) VALUES($1,'users-reviewer@example.test','Synthetic operator','unused-test-fixture',true,true,true)",
        [actor],
      );
      await owner.query(
        "INSERT INTO admin_sessions(id,admin_id,auth_version,token_hash,expires_at) VALUES($1,$2,1,$3,clock_timestamp()+interval '8 hours')",
        [session, actor, hash],
      );
      restricted = new Pool({ connectionString: adminUrl.toString() });
      runtime = new Pool({ connectionString: appUrl.toString() });
      app = await createApp(false);
    });
    beforeEach(async () => {
      await owner.query(
        "UPDATE admins SET active=true,auth_version=1,users_read=true,users_manage=true,users_delete=true,finance_read=false WHERE id=$1",
        [actor],
      );
      await owner.query(
        "UPDATE admin_sessions SET revoked_at=NULL,auth_version=1,expires_at=clock_timestamp()+interval '8 hours' WHERE id=$1",
        [session],
      );
    });
    after(async () => {
      await app?.close();
      await Promise.all([owner?.end(), restricted?.end(), runtime?.end()]);
      if (created) {
        // Pool shutdown can finish before PostgreSQL observes the final socket close.
        // Wait for our disposable clients instead of requiring cross-role terminate privileges.
        for (let attempt = 0; attempt < 80; attempt++) {
          const { rows } = await operator.query(
            "SELECT count(*)::int n FROM pg_stat_activity WHERE datname=$1",
            [name],
          );
          if (rows[0].n === 0) break;
          await delay(25);
        }
        await operator.query(`DROP DATABASE ${name}`);
      }
      if (createdRole) await operator.query(`DROP ROLE "${adminUrl.username}"`);
      await operator?.end();
      if (mediaRoot) await rm(mediaRoot, { recursive: true, force: true });
    });

    test("reports India-time registration cohorts and counts repeat recharges once per paying account", async () => {
      await owner.query("UPDATE admins SET finance_read=true WHERE id=$1", [
        actor,
      ]);
      const boundary = (
        await owner.query(
          "SELECT date_trunc('day',clock_timestamp() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata' midnight",
        )
      ).rows[0].midnight as Date;
      const at = (days: number, milliseconds = 0) =>
        new Date(
          boundary.getTime() + days * 86400000 + milliseconds,
        ).toISOString();
      const accounts = [];
      for (const [days, ms] of [
        [0, 1],
        [0, -1],
        [-2, 0],
        [-6, 0],
        [-7, 0],
        [1, 1],
      ]) {
        const user = await seed();
        await owner.query("UPDATE users SET created_at=$2 WHERE id=$1", [
          user.id,
          at(days, ms),
        ]);
        accounts.push(user);
      }
      async function purchase(
        account: string,
        state = "SUCCEEDED",
        amount = "10000",
        realm = "TEST",
      ) {
        const id = randomUUID();
        await owner.query(
          `INSERT INTO wallet_purchase_orders(id,user_id,pricing_version_id,bundle_id,idempotency_key,request_hash,amount_paise,credited_subunits,currency,bundle_name,realm,state,fulfilled_at)
          SELECT $1,$2,b.pricing_version_id,b.id,$3,'synthetic-report-fixture',$4,b.credited_subunits,'INR','Synthetic recharge',$5,$6,CASE WHEN $6='SUCCEEDED' THEN clock_timestamp() END FROM wallet_bundles b ORDER BY b.sort_order LIMIT 1`,
          [id, account, randomUUID(), amount, realm, state],
        );
        return id;
      }
      await purchase(accounts[0].id, "SUCCEEDED", "10000");
      await purchase(accounts[0].id, "SUCCEEDED", "1");
      await purchase(accounts[1].id, "FAILED");
      await purchase(accounts[1].id, "PENDING");
      await purchase(accounts[1].id, "REVIEW");
      await purchase(accounts[1].id, "SUCCEEDED", "10000", "LIVE");
      await purchase(accounts[2].id);
      const response = await get("/insights");
      assert.equal(response.statusCode, 200, response.body);
      const cohorts = response.json().periods;
      const daily = response.json().daily;
      assert.equal(daily.length, 7);
      assert.deepEqual(
        daily.map((day: { registered: number }) => day.registered),
        [1, 0, 0, 0, 1, 1, 1],
      );
      assert.deepEqual(
        daily.map((day: { paid: number }) => day.paid),
        [0, 0, 0, 0, 1, 0, 1],
      );
      assert.equal(Date.parse(daily[6].from), boundary.getTime());
      assert.deepEqual(
        cohorts.map((x: { registered: number }) => x.registered),
        [1, 1, 3, 4, 5],
      );
      assert.deepEqual(
        cohorts.map((x: { paid: number }) => x.paid),
        [1, 0, 2, 2, 2],
      );
      assert.equal(cohorts[0].recharged_paise, "10001");
      assert.equal(cohorts[1].unpaid, 1);
      assert.equal(cohorts[2].recharged_paise, "20001");
      assert.equal(Date.parse(cohorts[0].from), boundary.getTime());
      for (const cohort of cohorts)
        assert.equal(cohort.registered, cohort.paid + cohort.unpaid);
      const query = new URLSearchParams({
        from: cohorts[0].from,
        to: cohorts[0].to,
        payment: "PAID",
        limit: "1",
      });
      const listed = await get("?" + query);
      assert.equal(listed.statusCode, 200, listed.body);
      assert.equal(listed.json().total, 1);
      assert.equal(listed.json().items[0].id, accounts[0].id);
      assert.equal(listed.json().items[0].has_paid, true);
      const history = await get(`/${accounts[0].id}/purchases?limit=1`);
      assert.equal(history.statusCode, 200, history.body);
      assert.ok(history.json().next_cursor);
      const next = await get(
        `/${accounts[0].id}/purchases?limit=1&cursor=${history.json().next_cursor}`,
      );
      assert.notEqual(next.json().items[0].id, history.json().items[0].id);
      assert.equal(
        (
          await get(
            `/${accounts[0].id}/calls?cursor=${history.json().next_cursor}`,
          )
        ).statusCode,
        422,
      );
      const payments = (
        await get(`/${accounts[0].id}/financial-summary`)
      ).json().payments;
      assert.equal(payments.successful_count, 2);
      assert.equal(payments.total_paise, "10001");
      const unpaid = (await get(`/${accounts[1].id}/financial-summary`)).json()
        .payments;
      assert.equal(unpaid.successful_count, 0);
      assert.equal(unpaid.failed_count, 1);
      assert.equal(unpaid.pending_count, 1);
      assert.equal(unpaid.review_count, 1);
      assert.equal((await detail(accounts[0].id)).activity.messages_sent, 0);
      await owner.query("UPDATE admins SET finance_read=false WHERE id=$1", [
        actor,
      ]);
      const limited = (await get("/insights")).json();
      assert.equal(limited.can_view_payments, false);
      assert.equal(limited.periods[0].registered, 1);
      assert.equal(limited.periods[0].paid, null);
      assert.equal(limited.periods[0].unpaid, null);
      assert.equal(limited.periods[0].recharged_paise, null);
      assert.equal(limited.daily[6].paid, null);
      assert.equal(limited.daily[6].unpaid, null);
      assert.equal((await get("?" + query)).statusCode, 403);
      assert.equal((await get(`/${accounts[0].id}/purchases`)).statusCode, 403);
      assert.equal(
        (await get(`?query=${accounts[0].public_id}`)).json().items[0].has_paid,
        null,
      );
      assert.equal((await get("?payment=UNKNOWN")).statusCode, 422);
      await owner.query("UPDATE admins SET users_read=false WHERE id=$1", [
        actor,
      ]);
      assert.equal((await get("/insights")).statusCode, 403);
    });

    test("requires live permissions and keeps direct status/audit writes unavailable", async () => {
      const user = await seed();
      await assert.rejects(
        restricted.query("UPDATE users SET status='BANNED' WHERE id=$1", [
          user.id,
        ]),
        /permission denied/,
      );
      await assert.rejects(
        runtime.query("SELECT admin_users_read($1,$2,'list','{}')", [
          session,
          hash,
        ]),
        /permission denied/,
      );
      await assert.rejects(
        restricted.query(
          "UPDATE admin_user_events SET private_note='overwrite'",
        ),
        /permission denied/,
      );
      await owner.query("UPDATE admins SET users_read=false WHERE id=$1", [
        actor,
      ]);
      assert.equal((await get("/" + user.id)).statusCode, 403);
      assert.equal((await get("", {})).statusCode, 401);
    });
    test("phone lookup stays POST-only, masked and absent from audit payloads", async () => {
      const user = await seed();
      const response = await post("/lookup", { phone: user.phone });
      assert.equal(response.statusCode, 200, response.body);
      assert.equal(response.json().items[0].id, user.id);
      assert.equal(response.body.includes(user.phone), false);
      const audit = (
        await owner.query(
          "SELECT row_to_json(e)::text data FROM admin_user_events e WHERE actor_id=$1 AND action='PHONE_LOOKUP'",
          [actor],
        )
      ).rows;
      assert.equal(JSON.stringify(audit).includes(user.phone), false);
      assert.equal(
        (await get("?query=" + encodeURIComponent(user.phone))).statusCode,
        422,
      );
    });
    test("paginates stable filtered lists and rejects a cursor reused for a different scope", async () => {
      await seed();
      await seed();
      const first = await get("?limit=1&role=USER");
      assert.equal(first.statusCode, 200, first.body);
      assert.equal(first.json().items.length, 1);
      assert.ok(first.json().next_cursor);
      const next = await get(
        "?limit=1&role=USER&cursor=" + first.json().next_cursor,
      );
      assert.equal(next.statusCode, 200, next.body);
      assert.notEqual(next.json().items[0].id, first.json().items[0].id);
      assert.equal(
        (await get("?role=HOST&cursor=" + first.json().next_cursor)).statusCode,
        422,
      );
      assert.equal((await get("?limit=51")).statusCode, 422);
    });
    test("suspends both roles, revokes JWT/refresh/destinations and rejects stale commands", async () => {
      for (const role of ["USER", "HOST"]) {
        const user = await seed("ACTIVE", role),
          current = await mobile(user);
        const body = await command(user.id, "SUSPEND", {
          reason_code: "HARASSMENT",
          suspended_until: new Date(Date.now() + 3600000).toISOString(),
        });
        const response = await post(`/${user.id}/actions`, body);
        assert.equal(response.statusCode, 200, response.body);
        assert.equal(response.json().status, "SUSPENDED");
        assert.equal(response.json().revoked_sessions, 1);
        const read = await app.inject({
          url: "/v1/auth/session",
          headers: current.headers,
        });
        assert.equal(read.statusCode, 401, read.body);
        assert.ok(
          (
            await owner.query(
              "SELECT revoked_at FROM refresh_tokens WHERE session_id=$1",
              [current.record.id],
            )
          ).rows[0].revoked_at,
        );
        assert.equal(
          (
            await owner.query(
              "SELECT push_token FROM devices WHERE user_id=$1",
              [user.id],
            )
          ).rows[0].push_token,
          null,
        );
        const stale = await post(`/${user.id}/actions`, {
          ...body,
          request_key: randomUUID(),
        });
        assert.equal(stale.statusCode, 409);
        const resumed = await post(
          `/${user.id}/actions`,
          await command(user.id, "RESUME"),
        );
        assert.equal(resumed.statusCode, 200, resumed.body);
      }
    });
    test("logout recovery is actor/target bound and never revokes a subsequent fresh login", async () => {
      const user = await seed();
      await mobile(user);
      const body = await command(user.id, "FORCE_LOGOUT");
      const first = await post(`/${user.id}/actions`, body);
      assert.equal(first.statusCode, 200, first.body);
      const fresh = await mobile(user);
      const retry = await post(`/${user.id}/actions`, body);
      assert.equal(retry.statusCode, 200, retry.body);
      assert.deepEqual(retry.json(), first.json());
      assert.equal(
        (
          await owner.query("SELECT revoked_at FROM sessions WHERE id=$1", [
            fresh.record.id,
          ])
        ).rows[0].revoked_at,
        null,
      );
      const recovery = await get(
        `/${user.id}/operations/by-key/${body.request_key}`,
      );
      assert.deepEqual(recovery.json(), first.json());
      assert.equal(
        (
          await get(
            `/${(await seed()).id}/operations/by-key/${body.request_key}`,
          )
        ).statusCode,
        404,
      );
      assert.equal(
        (
          await post(`/${user.id}/actions`, {
            ...body,
            private_note: "Changed intent",
          })
        ).statusCode,
        409,
      );
    });
    test("ban/delete require typed target and never lift underage restriction via ordinary Unban", async () => {
      const user = await seed();
      assert.equal(
        (
          await post(
            `/${user.id}/actions`,
            await command(user.id, "BAN", { reason_code: "FRAUD" }),
          )
        ).statusCode,
        422,
      );
      const banned = await post(
        `/${user.id}/actions`,
        await command(user.id, "BAN", {
          reason_code: "FRAUD",
          confirmation: user.public_id,
        }),
      );
      assert.equal(banned.statusCode, 200, banned.body);
      const unbanned = await post(
        `/${user.id}/actions`,
        await command(user.id, "UNBAN"),
      );
      assert.equal(unbanned.json().status, "ACTIVE");
      const minor = await seed("UNDERAGE_BLOCKED");
      assert.equal(
        (await post(`/${minor.id}/actions`, await command(minor.id, "UNBAN")))
          .statusCode,
        409,
      );
    });
    test("expired suspension uses shared guarded expiry and cannot revive a later ban", async () => {
      const user = await seed();
      await post(
        `/${user.id}/actions`,
        await command(user.id, "SUSPEND", {
          reason_code: "FRAUD",
          suspended_until: new Date(Date.now() + 3600000).toISOString(),
        }),
      );
      await owner.query(
        "UPDATE users SET restriction=jsonb_set(restriction,'{suspended_until}',to_jsonb((clock_timestamp()-interval '1 minute')::text)) WHERE id=$1",
        [user.id],
      );
      assert.equal((await detail(user.id)).user.status, "ACTIVE");
      await post(
        `/${user.id}/actions`,
        await command(user.id, "BAN", {
          reason_code: "FRAUD",
          confirmation: user.public_id,
        }),
      );
      await runtime.query("SELECT expire_admin_suspensions(50)");
      assert.equal((await detail(user.id)).user.status, "BANNED");
      assert.equal(
        (
          await owner.query(
            "SELECT count(*)::int n FROM admin_user_events WHERE account_id=$1 AND action='SUSPENSION_EXPIRED'",
            [user.id],
          )
        ).rows[0].n,
        1,
      );
    });
    test("ordinary ACTIVE session reads do not acquire an expiry write lock", async () => {
      const user = await seed(),
        current = await mobile(user),
        lock = await owner.connect();
      try {
        await lock.query("BEGIN");
        await lock.query("SELECT id FROM users WHERE id=$1 FOR UPDATE", [
          user.id,
        ]);
        const response = await Promise.race([
          app.inject({ url: "/v1/auth/session", headers: current.headers }),
          delay(1500).then(() => {
            throw new Error(
              "ACTIVE session read waited for an unrelated account write lock",
            );
          }),
        ]);
        assert.equal(response.statusCode, 200, response.body);
      } finally {
        await lock.query("ROLLBACK");
        lock.release();
      }
    });
    test("admin deletion preserves prior restrictions, forbids mobile/legacy restore and suppresses reminders", async () => {
      for (const status of ["ACTIVE", "BANNED", "UNDERAGE_BLOCKED"]) {
        const user = await seed(status);
        const scheduled = await post(
          `/${user.id}/actions`,
          await command(user.id, "SCHEDULE_DELETION", {
            confirmation: user.public_id,
          }),
        );
        assert.equal(scheduled.statusCode, 200, scheduled.body);
        const active = await mobile({ ...user, status: "DELETING" });
        const info = await app.inject({
          url: "/v1/account/deletion",
          headers: active.headers,
        });
        assert.equal(info.statusCode, 200, info.body);
        assert.equal(info.json().can_restore, false);
        assert.equal(info.json().restore_block_reason, "ADMIN_ONLY");
        const restore = await app.inject({
          method: "POST",
          url: "/v1/account/restore",
          headers: active.headers,
        });
        assert.equal(restore.statusCode, 403);
        await assert.rejects(
          runtime.query(
            "UPDATE users SET status='ACTIVE',deletion=NULL WHERE id=$1",
            [user.id],
          ),
          /ADMIN_RESTORE_FORBIDDEN/,
        );
        const request = (
          await owner.query(
            "SELECT * FROM account_deletion_requests WHERE user_id=$1 AND restored_at IS NULL",
            [user.id],
          )
        ).rows[0];
        await runtime.query(
          "INSERT INTO deletion_reminder_deliveries(request_id,reminder_day) VALUES($1,7)",
          [request.id],
        );
        assert.equal(
          (
            await owner.query(
              "SELECT count(*)::int n FROM deletion_reminder_deliveries WHERE request_id=$1",
              [request.id],
            )
          ).rows[0].n,
          0,
        );
        const cancelled = await post(
          `/${user.id}/actions`,
          await command(user.id, "CANCEL_DELETION"),
        );
        assert.equal(cancelled.statusCode, 200, cancelled.body);
        assert.equal(cancelled.json().status, status);
        assert.equal(
          (
            await owner.query(
              "SELECT count(*)::int n FROM account_deletion_requests WHERE user_id=$1 AND origin='USER' AND restored_at IS NOT NULL",
              [user.id],
            )
          ).rows[0].n,
          0,
        );
      }
    });
    test("does not convert an existing user deletion into administrator-only recovery", async () => {
      const user = await seed("DELETING");
      await owner.query(
        "INSERT INTO account_deletion_requests(user_id) VALUES($1)",
        [user.id],
      );
      const response = await post(
        `/${user.id}/actions`,
        await command(user.id, "SCHEDULE_DELETION", {
          confirmation: user.public_id,
        }),
      );
      assert.equal(response.statusCode, 409);
      assert.equal(
        (
          await owner.query(
            "SELECT origin FROM account_deletion_requests WHERE user_id=$1",
            [user.id],
          )
        ).rows[0].origin,
        "USER",
      );
      assert.equal(
        (
          await post(
            `/${user.id}/actions`,
            await command(user.id, "CANCEL_DELETION"),
          )
        ).statusCode,
        409,
      );
    });
    test("an audit failure rolls back account status, session revocation and operation receipt", async () => {
      const user = await seed(),
        current = await mobile(user),
        body = await command(user.id, "FORCE_LOGOUT");
      await owner.query(`CREATE FUNCTION reject_test_user_audit() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'synthetic audit failure'; END $$;
      CREATE TRIGGER reject_test_user_audit BEFORE INSERT ON admin_user_events FOR EACH ROW EXECUTE FUNCTION reject_test_user_audit()`);
      try {
        const response = await post(`/${user.id}/actions`, body);
        assert.equal(response.statusCode, 500);
        assert.equal(
          (
            await owner.query("SELECT revoked_at FROM sessions WHERE id=$1", [
              current.record.id,
            ])
          ).rows[0].revoked_at,
          null,
        );
        assert.equal(
          (
            await owner.query(
              "SELECT count(*)::int n FROM admin_user_operations WHERE request_key=$1",
              [body.request_key],
            )
          ).rows[0].n,
          0,
        );
      } finally {
        await owner.query(
          "DROP TRIGGER reject_test_user_audit ON admin_user_events;DROP FUNCTION reject_test_user_audit()",
        );
      }
    });
    test("warnings remain ended-call bound, reversible and warning-only", async () => {
      const user = await seed(),
        host = await seed("ACTIVE", "HOST"),
        callId = await call(user, host);
      const current = await detail(user.id);
      const body = {
        request_key: randomUUID(),
        expected_revision: current.user.admin_revision,
        private_note: "Synthetic call evidence",
        call_id: callId,
        violation: "HARASSMENT",
        expires_at: new Date(Date.now() + 86400000).toISOString(),
      };
      const issued = await post(`/${user.id}/warnings`, body);
      assert.equal(issued.statusCode, 200, issued.body);
      const warning = (await get(`/${user.id}/warnings`)).json().items[0];
      assert.equal(warning.level, "WARNING");
      assert.equal(warning.consequence, "NONE");
      const reversed = await post(
        `/${user.id}/warnings/${warning.id}/reverse`,
        {
          request_key: randomUUID(),
          expected_revision: (await detail(user.id)).user.admin_revision,
          private_note: "Synthetic correction",
        },
      );
      assert.equal(reversed.statusCode, 200, reversed.body);
      assert.equal(
        (
          await owner.query(
            "SELECT strike_pending,status FROM users WHERE id=$1",
            [user.id],
          )
        ).rows[0].status,
        "ACTIVE",
      );
      const activeCall = await call(user, host, "ACTIVE");
      assert.equal(
        (
          await post(`/${user.id}/warnings`, {
            ...body,
            request_key: randomUUID(),
            expected_revision: (await detail(user.id)).user.admin_revision,
            call_id: activeCall,
          })
        ).statusCode,
        409,
      );
    });
    test("financial summary is separately protected and safe session projections contain no tokens", async () => {
      const user = await seed();
      await mobile(user);
      assert.equal(
        (await get(`/${user.id}/financial-summary`)).statusCode,
        403,
      );
      await owner.query("UPDATE admins SET finance_read=true WHERE id=$1", [
        actor,
      ]);
      assert.equal(
        (await get(`/${user.id}/financial-summary`)).statusCode,
        200,
      );
      const sessions = await get(`/${user.id}/sessions`);
      assert.equal(sessions.statusCode, 200, sessions.body);
      assert.equal(/token|phone_hash|password/.test(sessions.body), false);
    });
    test("account revocation lets the existing call worker end once and preserve cleanup retries", async () => {
      const user = await seed(),
        host = await seed("ACTIVE", "HOST"),
        id = await call(user, host, "ACTIVE");
      const response = await post(
        `/${user.id}/actions`,
        await command(user.id, "BAN", {
          reason_code: "FRAUD",
          confirmation: user.public_id,
        }),
      );
      assert.equal(response.statusCode, 200, response.body);
      assert.equal(response.json().call_termination_pending, true);
      let closes = 0;
      app.get(CallRtc).close = async () => {
        closes++;
        throw new Error("synthetic RTC outage");
      };
      app.get(CallRtc).participants = async () => [];
      await app.get(CallsService).sweep();
      const ended = (
        await owner.query(
          "SELECT state,version,cleanup_pending FROM call_sessions WHERE id=$1",
          [id],
        )
      ).rows[0];
      assert.equal(ended.state, "ENDED");
      assert.equal(ended.cleanup_pending, true);
      app.get(CallRtc).close = async () => {
        closes++;
      };
      // Make the retry due even when the millisecond column rounds the database clock up.
      await owner.query(
        "UPDATE call_sessions SET reconcile_at=clock_timestamp()-interval '1 second',lease_until=NULL WHERE id=$1",
        [id],
      );
      await app.get(CallsService).sweep();
      const after = (
        await owner.query(
          "SELECT state,version,cleanup_pending FROM call_sessions WHERE id=$1",
          [id],
        )
      ).rows[0];
      assert.equal(after.version, ended.version);
      assert.equal(after.cleanup_pending, false);
      assert.ok(closes >= 2);
    });
    test("due administrator deletion anonymizes through the existing finalizer and cannot be cancelled afterward", async () => {
      const user = await seed();
      await post(
        `/${user.id}/actions`,
        await command(user.id, "SCHEDULE_DELETION", {
          confirmation: user.public_id,
        }),
      );
      await owner.query(
        "UPDATE account_deletion_requests SET requested_at=clock_timestamp()-interval '15 days',delete_at=clock_timestamp()-interval '1 day' WHERE user_id=$1",
        [user.id],
      );
      const erasure = new AccountErasureJob(
        app.get(Database),
        app.get(StorageProvider),
      );
      await erasure.run();
      const deleted = await detail(user.id);
      assert.equal(deleted.user.status, "DELETED");
      assert.equal(deleted.user.phone_masked, null);
      assert.deepEqual(deleted.allowed_actions, []);
      assert.equal(
        (
          await post(`/${user.id}/actions`, {
            request_key: randomUUID(),
            expected_revision: deleted.user.admin_revision,
            action: "CANCEL_DELETION",
            private_note: "Too late",
          })
        ).statusCode,
        409,
      );
    });
  },
);
