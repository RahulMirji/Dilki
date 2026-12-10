import "reflect-metadata";
import { before, after, test } from "node:test";
import assert from "node:assert/strict";
import { createHash, randomBytes, randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { config } from "dotenv";
import { Pool } from "pg";
import sharp from "sharp";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { createApp } from "../src/bootstrap.js";
import { backendRoot } from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { grantAdminDatabase } from "../scripts/manage-admin.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import { PayoutCrypto } from "../src/modules/payouts/infrastructure/payout-crypto.js";
import {
  RazorpayXGateway,
  PayoutGatewayFailure,
} from "../src/modules/payouts/infrastructure/razorpayx-gateway.js";
import { WithdrawalsService } from "../src/modules/payouts/application/withdrawals.service.js";
import { FinancialAdminService } from "../src/modules/payouts/application/financial-admin.service.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
const database = `dilki_admin_fin_test_${process.pid}`,
  namespace = `admin-financial-${randomUUID()}:`;
const accounts = Array.from({ length: 50 }, () => randomUUID());
let accountIndex = 0;
let app: NestFastifyApplication,
  owner: Pool,
  operator: Pool,
  db: Database,
  redis: ValkeyClient,
  mediaRoot: string,
  adminRole = "",
  createdRole = false,
  created = false;
type Reviewer = { id: string; token: string; session: string };
const hash = (s: string | Buffer) =>
  createHash("sha256").update(s).digest("hex");
const request = (
  method: "GET" | "POST",
  path: string,
  reviewer: Reviewer,
  payload?: object,
) =>
  app.inject({
    method,
    url: "/admin/v1/payouts" + path,
    headers: { authorization: "Bearer " + reviewer.token },
    ...(payload ? { payload } : {}),
  });

before(async () => {
  const migration = new URL(process.env.MIGRATE_DATABASE_URL!),
    runtime = new URL(process.env.DATABASE_URL!);
  operator = new Pool({ connectionString: migration.toString() });
  const configured =
      process.env.ADMIN_TEST_DATABASE_URL || process.env.ADMIN_DATABASE_URL,
    reviewer = configured ? new URL(configured) : new URL(migration);
  if (!configured) {
    adminRole = `dilki_admin_financial_${process.pid}`;
    const secret = randomBytes(32).toString("hex");
    await operator.query(
      `CREATE ROLE "${adminRole}" LOGIN PASSWORD '${secret}'`,
    );
    createdRole = true;
    reviewer.username = adminRole;
    reviewer.password = secret;
  } else {
    assert.equal(reviewer.hostname, migration.hostname);
    assert.equal(reviewer.port, migration.port);
    adminRole = decodeURIComponent(reviewer.username);
  }
  await operator.query(`CREATE DATABASE ${database} OWNER dilki_owner`);
  created = true;
  migration.pathname = runtime.pathname = reviewer.pathname = "/" + database;
  owner = new Pool({ connectionString: migration.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  mediaRoot = await mkdtemp(resolve(tmpdir(), "dilki-admin-financial-"));
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migration.toString(),
    DATABASE_URL: runtime.toString(),
    ADMIN_DATABASE_URL: reviewer.toString(),
    APP_ENV: "test",
    HOST: "127.0.0.1",
    REDIS_KEY_PREFIX: namespace,
    OTP_PROVIDER: "fake",
    OTP_TEST_NUMBERS: "",
    APP_CHECK_MODE: "off",
    MEDIA_LOCAL_ROOT: mediaRoot,
    MEDIA_STORAGE_DRIVER: "local",
    MEDIA_SCANNER: "stub",
    MEDIA_MODERATION: "stub",
    LOCAL_VOICE_CALLS_ENABLED: "false",
    LOCAL_VOICE_RTC_CONFIG_PATH: "",
    LOCAL_CHAT_ENABLED: "false",
    LOCAL_CHAT_ACCOUNT_IDS: "",
    WALLET_ENABLED: "true",
    PAYOUTS_MODE: "simulation",
    PAYOUTS_DATA_KEY: "47".repeat(32),
    PAYOUTS_ACCOUNT_IDS: accounts.join(","),
    PAYOUTS_DISPATCH_ENABLED: "true",
    RAZORPAYX_UPI_ENABLED: "false",
    RAZORPAYX_MERCHANT_ID: "acc_fixturemerchant",
    RAZORPAYX_SOURCE_ACCOUNT: "SIMULATION",
    RAZORPAYX_BANK_MODES: "IMPS,NEFT",
    OUTBOUND_DELIVERY_MODE: "capture",
    PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
    PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
  });
  execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
    cwd: backendRoot,
    env: process.env,
    stdio: "pipe",
  });
  await grantAdminDatabase(owner, adminRole);
  app = await createApp(false);
  db = app.get(Database);
  redis = app.get(ValkeyClient);
  await redis.connect();
});
after(async () => {
  try {
    if (redis) {
      const keys = await redis.redis.keys(namespace + "*");
      if (keys.length) await redis.redis.del(...keys);
    }
  } finally {
    await Promise.all([app?.close(), owner?.end()]);
    try {
      if (created) {
        const until = Date.now() + 5000;
        while (
          (
            await operator.query(
              "SELECT count(*)::int n FROM pg_stat_activity WHERE datname=$1",
              [database],
            )
          ).rows[0].n
        ) {
          assert(
            Date.now() < until,
            "Financial test DB connections did not drain",
          );
          await delay(20);
        }
        await operator.query(`DROP DATABASE ${database}`);
      }
    } finally {
      if (createdRole) await operator.query(`DROP ROLE "${adminRole}"`);
      await operator?.end();
      if (mediaRoot) await rm(mediaRoot, { recursive: true, force: true });
    }
  }
});
async function reviewer(
  capability: "kyc_review" | "payout_review" | "both" | "none" = "both",
  id: string = randomUUID(),
): Promise<Reviewer> {
  const token = randomBytes(32).toString("base64url"),
    session = randomUUID();
  await owner.query(
    `INSERT INTO admins(id,email,name,password_hash,kyc_review,payout_review) VALUES($1,$2,'Synthetic financial reviewer','unused-fixture-password',$3,$4) ON CONFLICT(id) DO UPDATE SET active=true,kyc_review=EXCLUDED.kyc_review,payout_review=EXCLUDED.payout_review`,
    [
      id,
      `${id}@fixture.example.test`,
      ["both", "kyc_review"].includes(capability),
      ["both", "payout_review"].includes(capability),
    ],
  );
  await owner.query(
    "INSERT INTO admin_sessions(id,admin_id,auth_version,token_hash,expires_at) SELECT $1,id,auth_version,$3,clock_timestamp()+interval '1 hour' FROM admins WHERE id=$2",
    [session, id, hash(token)],
  );
  return { id, token, session };
}
async function account() {
  const id = accounts[accountIndex++]!;
  assert(id, "Fixture pool exhausted");
  await owner.query(
    `INSERT INTO users(id,phone_e164,phone_hash,role,nickname) VALUES($1,$2,$3,'HOST',$4)`,
    [
      id,
      `+9166${String(accountIndex).padStart(8, "0")}`,
      hash(id),
      `FinanceFixture_${accountIndex}`,
    ],
  );
  return id;
}
async function document(accountId: string, revision = 1) {
  const upload = randomUUID(),
    id: string = randomUUID(),
    bytes = await sharp({
      create: { width: 10, height: 10, channels: 3, background: "#d8e6f0" },
    })
      .webp()
      .toBuffer(),
    key = `kyc/${upload}.webp`;
  await app.get(StorageProvider).publish(key, bytes);
  await owner.query(
    `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,url,sha256,byte_size) VALUES($1,$2,'KYC_DOCUMENT','APPROVED','image/jpeg',$3,$4,$5,$6,NULL,$4,$3)`,
    [
      upload,
      accountId,
      bytes.length,
      hash(bytes),
      `quarantine/${upload}.bin`,
      key,
    ],
  );
  await owner.query(
    "INSERT INTO host_kyc_documents(id,account_id,revision,upload_id) VALUES($1,$2,$3,$4)",
    [id, accountId, revision, upload],
  );
  return { id, upload, key, bytes };
}
async function kyc(status = "IN_REVIEW") {
  const id = await account(),
    method = randomUUID(),
    gateway = app.get(RazorpayXGateway),
    contact = await gateway.createContact({
      reference: id,
      name: "Synthetic Test Host",
    }),
    fund = await gateway.createFundAccount({
      reference: method,
      contactId: contact,
      type: "BANK",
      holderName: "Synthetic Test Host",
      accountNumber: "123456789012",
      ifsc: "HDFC0000001",
    });
  await owner.query(
    `INSERT INTO host_financial_kyc(account_id,status,identity_encrypted,pan_masked,submitted_at,reviewed_at) VALUES($1,$2,$3,'*****1234F',clock_timestamp(),CASE WHEN $2 IN('VERIFIED','REJECTED') THEN clock_timestamp() ELSE NULL END)`,
    [
      id,
      status,
      app
        .get(PayoutCrypto)
        .seal({ name: "Synthetic Test Host", pan: "ABCDE1234F" }),
    ],
  );
  await owner.query(
    `INSERT INTO host_payout_methods(id,account_id,version,kyc_revision,type,details_encrypted,fingerprint,masked_account,idempotency_key,request_hash,state,verification,contact_id,fund_account_id) VALUES($1,$2,1,1,'BANK',$3,repeat('0',64),'•••• 9012',$4,repeat('0',64),'READY',$5,$6,$7)`,
    [
      method,
      id,
      app.get(PayoutCrypto).seal({
        type: "BANK",
        holder_name: "Synthetic Test Host",
        account_number: "123456789012",
        ifsc: "HDFC0000001",
      }),
      randomUUID(),
      status === "VERIFIED" ? "MANUAL_TEST" : "UNVERIFIED",
      contact,
      fund,
    ],
  );
  const doc = await document(id);
  return { id, method, fund, doc };
}
async function withdrawal() {
  const target = await kyc("VERIFIED"),
    id: string = randomUUID(),
    quote = randomUUID(),
    key = randomUUID(),
    amount = 10000,
    providerRequest = {
      key,
      reference: id,
      fundAccountId: target.fund,
      amountPaise: amount,
      mode: "IMPS",
    };
  const client = await owner.connect();
  try {
    await client.query("BEGIN");
    const {
      rows: [earnings],
    } = await client.query(
      "INSERT INTO ledger_accounts(owner_id,realm,kind,unit,balance,reserved) VALUES($1,'TEST','EARNINGS','INR_PAISE',100000,$2) RETURNING id",
      [target.id, amount],
    );
    await client.query(
      "INSERT INTO ledger_accounts(platform_key,realm,kind,unit) VALUES('admin-financial-fixture','TEST','CLEARING','INR_PAISE') ON CONFLICT DO NOTHING",
    );
    const {
      rows: [clearing],
    } = await client.query(
      "SELECT id FROM ledger_accounts WHERE platform_key='admin-financial-fixture'",
    );
    const {
      rows: [journal],
    } = await client.query(
      "INSERT INTO ledger_journals(operation_key,realm,unit,source,source_id) VALUES($1,'TEST','INR_PAISE','TEST_EARNING',$2) RETURNING id",
      [randomUUID(), target.id],
    );
    await client.query(
      "INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES($1,$2,100000),($1,$3,-100000)",
      [journal.id, earnings.id, clearing.id],
    );
    await client.query(
      `INSERT INTO withdrawal_quotes(id,account_id,session_id,realm,method_id,method_version,kyc_revision,policy_id,amount_paise,net_paise,consumed_at) VALUES($1,$2,$3,'TEST',$4,1,1,1,$5,$5,clock_timestamp())`,
      [quote, target.id, randomUUID(), target.method, amount],
    );
    await client.query(
      `INSERT INTO host_withdrawals(id,account_id,client_key,request_hash,quote_id,method_id,policy_id,amount_paise,net_paise,destination,provider_request,provider_key,accepted_at,next_withdrawal_at) VALUES($1,$2,$3,repeat('0',64),$4,$5,1,$6,$6,$7,$8,$9,now(),now()+interval '24 hours')`,
      [
        id,
        target.id,
        randomUUID(),
        quote,
        target.method,
        amount,
        JSON.stringify({
          method_type: "BANK",
          masked_account: "•••• 9012",
          method_id: target.method,
          version: 1,
        }),
        JSON.stringify(providerRequest),
        key,
      ],
    );
    await client.query(
      "INSERT INTO host_withdrawal_holds(withdrawal_id,account_id,amount_paise) VALUES($1,$2,$3)",
      [id, target.id, amount],
    );
    await client.query("COMMIT");
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
  return { ...target, withdrawal: id };
}
async function balance(id: string) {
  return (
    await owner.query(
      "SELECT balance::text,reserved::text FROM ledger_accounts WHERE owner_id=$1 AND realm='TEST' AND kind='EARNINGS'",
      [id],
    )
  ).rows[0];
}

// HTTP authorization and persisted PostgreSQL state, not mocked frontend responses.
test("financial permissions are separate and revocation applies to every sensitive route", async () => {
  const target = await kyc(),
    none = await reviewer("none"),
    onlyPayout = await reviewer("payout_review"),
    onlyKyc = await reviewer("kyc_review");
  for (const actor of [none, onlyPayout]) {
    assert.equal((await request("GET", "/kyc", actor)).statusCode, 403);
    assert.equal(
      (await request("GET", `/kyc/${target.id}`, actor)).statusCode,
      403,
    );
    assert.equal(
      (await request("GET", `/kyc/${target.id}/history`, actor)).statusCode,
      403,
    );
  }
  assert.equal((await request("GET", "/withdrawals", onlyKyc)).statusCode, 403);
  const detail = await request("GET", `/kyc/${target.id}`, onlyKyc);
  assert.equal(detail.statusCode, 200, detail.body);
  assert.equal(detail.json().identity.pan, "ABCDE1234F");
  await owner.query("UPDATE admins SET kyc_review=false WHERE id=$1", [
    onlyKyc.id,
  ]);
  assert.equal(
    (
      await request(
        "GET",
        detail.json().documents[0].read_path.replace("/admin/v1/payouts", ""),
        onlyKyc,
      )
    ).statusCode,
    403,
  );
  assert.equal(
    (await request("GET", "/summary", none)).json().kyc_pending,
    null,
  );
});

test("KYC pagination is stable, filter-bound and masked; restricted detail is read-only", async () => {
  const actor = await reviewer("kyc_review"),
    targets = await Promise.all([kyc(), kyc(), kyc()]);
  for (const target of targets)
    await owner.query(
      "UPDATE host_financial_kyc SET submitted_at='2026-01-01T00:00:00Z' WHERE account_id=$1",
      [target.id],
    );
  const first = await request("GET", "/kyc?limit=1&q=FinanceFixture", actor);
  assert.equal(first.statusCode, 200, first.body);
  assert(first.json().next_cursor);
  assert(!first.body.includes("ABCDE1234F"));
  const second = await request(
    "GET",
    `/kyc?limit=1&q=FinanceFixture&cursor=${first.json().next_cursor}`,
    actor,
  );
  assert.equal(second.statusCode, 200, second.body);
  assert.notEqual(
    first.json().items[0].account_id,
    second.json().items[0].account_id,
  );
  assert.equal(
    (
      await request(
        "GET",
        `/kyc?status=VERIFIED&limit=1&q=FinanceFixture&cursor=${first.json().next_cursor}`,
        actor,
      )
    ).statusCode,
    422,
  );
  const target = targets[0]!;
  await owner.query(
    "UPDATE users SET status='SUSPENDED',restriction=jsonb_build_object('reason','FRAUD','until','2099-01-01T00:00:00Z') WHERE id=$1",
    [target.id],
  );
  const detail = await request("GET", `/kyc/${target.id}`, actor);
  assert.equal(detail.statusCode, 200, detail.body);
  assert.equal(detail.json().identity, null);
  assert.deepEqual(detail.json().allowed_actions, []);
  assert.equal(detail.json().documents[0].read_path, null);
  assert.equal(
    (
      await request(
        "GET",
        `/kyc/${target.id}/documents/${target.doc.id}?revision=1`,
        actor,
      )
    ).statusCode,
    409,
  );
});

test("KYC manifest freezes evidence, validates storage before approval and preserves public/private reasons", async () => {
  const actor = await reviewer("kyc_review"),
    target = await kyc(),
    loaded = (await request("GET", `/kyc/${target.id}`, actor)).json();
  assert(loaded.allowed_actions.includes("APPROVE"));
  const stale = await request("POST", `/kyc/${target.id}/decision`, actor, {
    revision: 1,
    method_version: 1,
    decision: "APPROVED",
    reason: "Synthetic reviewed identity",
    manifest_token: "0".repeat(64),
    reviewed_document_ids: [target.doc.id],
  });
  assert.equal(stale.statusCode, 409, stale.body);
  // Deliberately corrupt only this disposable fixture's bytes; production publication stays immutable.
  await writeFile(
    resolve(mediaRoot, target.doc.key),
    Buffer.from("corrupt synthetic fixture"),
  );
  const corrupt = await request("POST", `/kyc/${target.id}/decision`, actor, {
    revision: 1,
    method_version: 1,
    decision: "APPROVED",
    reason: "Synthetic reviewed identity",
    manifest_token: loaded.document_manifest.token,
    reviewed_document_ids: [target.doc.id],
  });
  assert.equal(corrupt.statusCode, 409, corrupt.body);
  assert.equal(
    (
      await owner.query(
        "SELECT status FROM host_financial_kyc WHERE account_id=$1",
        [target.id],
      )
    ).rows[0].status,
    "IN_REVIEW",
  );
  const rejected = await request("POST", `/kyc/${target.id}/decision`, actor, {
    revision: 1,
    method_version: 1,
    decision: "REJECTED",
    reason_code: "DOCUMENT_UNCLEAR",
    reason: "Private synthetic note, not mobile text",
  });
  assert.equal(rejected.statusCode, 200, rejected.body);
  assert.equal(
    (
      await owner.query(
        "SELECT reason FROM host_financial_kyc WHERE account_id=$1",
        [target.id],
      )
    ).rows[0].reason,
    "DOCUMENT_UNCLEAR",
  );
  const history = await request("GET", `/kyc/${target.id}/history`, actor);
  assert.equal(history.statusCode, 200, history.body);
  const decision = history
    .json()
    .items.find((e: any) => e.action === "KYC_REJECTED");
  assert.equal(decision.kyc_revision, 1);
  assert.equal(decision.method_version, 1);
  assert.equal(decision.public_reason_code, "DOCUMENT_UNCLEAR");
  assert.match(decision.reason, /Private synthetic/);
});

test("oversized legacy manifests cannot be silently approved and remain correctable", async () => {
  const actor = await reviewer(),
    target = await kyc();
  for (let i = 0; i < 3; i++) await document(target.id);
  const detail = await request("GET", `/kyc/${target.id}`, actor);
  assert.equal(detail.statusCode, 200, detail.body);
  assert.equal(detail.json().document_manifest.total, 4);
  assert.equal(detail.json().document_manifest.available, false);
  assert(detail.json().allowed_actions.includes("REJECT"));
  assert(!detail.json().allowed_actions.includes("APPROVE"));
  const result = await request("POST", `/kyc/${target.id}/decision`, actor, {
    revision: 1,
    method_version: 1,
    decision: "APPROVED",
    reason: "Synthetic too-many evidence",
  });
  assert.equal(result.statusCode, 409, result.body);
});

test("matching approval commits one immutable decision and notice; terminal retries conflict", async () => {
  const actor = await reviewer(),
    target = await kyc(),
    detail = (await request("GET", `/kyc/${target.id}`, actor)).json();
  const body = {
    revision: 1,
    method_version: 1,
    decision: "APPROVED",
    reason: "Synthetic identity checked",
    manifest_token: detail.document_manifest.token,
    reviewed_document_ids: [target.doc.id],
  };
  const results = await Promise.all([
    request("POST", `/kyc/${target.id}/decision`, actor, body),
    request("POST", `/kyc/${target.id}/decision`, actor, body),
  ]);
  assert.deepEqual(results.map((r) => r.statusCode).sort(), [200, 409]);
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM payout_audit_events WHERE account_id=$1 AND action='KYC_APPROVED'",
        [target.id],
      )
    ).rows[0].n,
    1,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM system_notices WHERE account_id=$1 AND template='PAYOUT_KYC_REVIEWED'",
        [target.id],
      )
    ).rows[0].n,
    1,
  );
});

test("withdrawal reads retain exact amounts, accepted destination and filter-bound cursors", async () => {
  const actor = await reviewer("payout_review"),
    first = await withdrawal(),
    second = await withdrawal();
  await owner.query(
    "UPDATE host_withdrawals SET amount_paise=9007199254740993,net_paise=9007199254740993,status='COMPLETED',funds_status='DEBITED',failure_code='PAYOUT_EVIDENCE_MISMATCH' WHERE id=$1",
    [first.withdrawal],
  );
  const detail = await request(
    "GET",
    `/withdrawals/${first.withdrawal}`,
    actor,
  );
  assert.equal(detail.statusCode, 200, detail.body);
  assert.equal(detail.json().amount_paise, "9007199254740993");
  assert.equal(detail.json().tds_paise, "0");
  assert.equal(detail.json().gst_paise, "0");
  assert.equal(detail.json().attention, true);
  assert(!detail.body.includes("fundAccountId"));
  assert(!detail.body.includes("123456789012"));
  await owner.query(
    "UPDATE host_payout_methods SET masked_account='•••• 0000' WHERE id=$1",
    [first.method],
  );
  assert.equal(
    (await request("GET", `/withdrawals/${first.withdrawal}`, actor)).json()
      .destination.masked_account,
    "•••• 9012",
  );
  const page = await request("GET", "/withdrawals?limit=1", actor);
  assert.equal(page.statusCode, 200, page.body);
  assert(page.json().next_cursor);
  const next = await request(
    "GET",
    `/withdrawals?limit=1&cursor=${page.json().next_cursor}`,
    actor,
  );
  assert.equal(next.statusCode, 200, next.body);
  assert.notEqual(page.json().items[0].id, next.json().items[0].id);
  assert.equal(
    (
      await request(
        "GET",
        `/withdrawals?limit=1&tab=ATTENTION&cursor=${page.json().next_cursor}`,
        actor,
      )
    ).statusCode,
    422,
  );
  assert.equal(
    (await request("GET", `/withdrawals?account=${second.id}`, actor)).json()
      .items.length,
    1,
  );
});

test("durable reconcile acceptance is idempotent, by-key recoverable and privately audited", async () => {
  const actor = await reviewer("payout_review"),
    target = await withdrawal(),
    key = randomUUID(),
    body = { request_key: key, reason: "Synthetic lost-response recovery" };
  const results = await Promise.all([
    request(
      "POST",
      `/withdrawals/${target.withdrawal}/reconcile-requests`,
      actor,
      body,
    ),
    request(
      "POST",
      `/withdrawals/${target.withdrawal}/reconcile-requests`,
      actor,
      body,
    ),
  ]);
  for (const result of results)
    assert.equal(result.statusCode, 202, result.body);
  assert.equal(results[0].json().id, results[1].json().id);
  assert(!results[0].body.includes(body.reason));
  assert(!results[0].body.includes(actor.session));
  assert.equal(
    (
      await request(
        "GET",
        `/withdrawals/${target.withdrawal}/reconcile-requests/by-key/${key}`,
        actor,
      )
    ).json().id,
    results[0].json().id,
  );
  assert.equal(
    (
      await request(
        "POST",
        `/withdrawals/${target.withdrawal}/reconcile-requests`,
        actor,
        { ...body, reason: "Changed intent" },
      )
    ).statusCode,
    409,
  );
  assert.equal(
    (
      await request(
        "POST",
        `/withdrawals/${target.withdrawal}/reconcile-requests`,
        actor,
        { ...body, request_key: randomUUID() },
      )
    ).json().error.code,
    "ADMIN_RECONCILE_BUSY",
  );
  const other = await reviewer("payout_review");
  assert.equal(
    (
      await request(
        "GET",
        `/withdrawals/${target.withdrawal}/reconcile-requests/by-key/${key}`,
        other,
      )
    ).statusCode,
    404,
  );
  assert.equal(
    (
      await request(
        "GET",
        `/withdrawals/operations/${results[0].json().id}`,
        other,
      )
    ).statusCode,
    200,
  );
  await app.get(FinancialAdminService).runOperations();
  const done = (
    await request(
      "GET",
      `/withdrawals/operations/${results[0].json().id}`,
      actor,
    )
  ).json();
  assert.equal(done.state, "SUCCEEDED");
  assert.equal(done.outcome, "RECONCILED");
  assert.equal(
    (
      await owner.query("SELECT status FROM host_withdrawals WHERE id=$1", [
        target.withdrawal,
      ])
    ).rows[0].status,
    "PROCESSING",
  );
  assert.deepEqual(await balance(target.id), {
    balance: "100000",
    reserved: "10000",
  });
});

test("revocation and session purge cancel only operator commands while retaining receipts", async () => {
  const actor = await reviewer(),
    target = await withdrawal(),
    key = randomUUID(),
    accepted = await request(
      "POST",
      `/withdrawals/${target.withdrawal}/reconcile-requests`,
      actor,
      { request_key: key, reason: "Synthetic revoked command" },
    );
  assert.equal(accepted.statusCode, 202, accepted.body);
  await owner.query("DELETE FROM admin_sessions WHERE id=$1", [actor.session]);
  await app.get(FinancialAdminService).runOperations();
  const loggedIn = await reviewer("payout_review", actor.id),
    receipt = await request(
      "GET",
      `/withdrawals/${target.withdrawal}/reconcile-requests/by-key/${key}`,
      loggedIn,
    );
  assert.equal(receipt.statusCode, 200, receipt.body);
  assert.equal(receipt.json().state, "CANCELLED");
  assert.equal(receipt.json().outcome, "AUTHORIZATION_REVOKED");
  assert.deepEqual(await balance(target.id), {
    balance: "100000",
    reserved: "10000",
  });
  assert.equal(
    (
      await owner.query("SELECT attempts FROM host_withdrawals WHERE id=$1", [
        target.withdrawal,
      ])
    ).rows[0].attempts,
    0,
  );
});

test("completed payout reconciliation and repeated commands cannot debit twice", async () => {
  const actor = await reviewer(),
    target = await withdrawal(),
    service = app.get(WithdrawalsService),
    gateway = app.get(RazorpayXGateway);
  await service.reconcile(target.withdrawal);
  const provider = (
    await owner.query("SELECT provider_id FROM host_withdrawals WHERE id=$1", [
      target.withdrawal,
    ])
  ).rows[0].provider_id;
  await gateway.simulate(provider, "processed");
  for (let i = 0; i < 2; i++) {
    const op = await request(
      "POST",
      `/withdrawals/${target.withdrawal}/reconcile-requests`,
      actor,
      { request_key: randomUUID(), reason: "Synthetic settlement check" },
    );
    assert.equal(op.statusCode, 202, op.body);
    await app.get(FinancialAdminService).runOperations();
    assert.equal(
      (
        await request("GET", `/withdrawals/operations/${op.json().id}`, actor)
      ).json().state,
      "SUCCEEDED",
    );
  }
  assert.deepEqual(await balance(target.id), {
    balance: "90000",
    reserved: "0",
  });
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM ledger_journals WHERE source='WITHDRAWAL' AND source_id=$1",
        [target.withdrawal],
      )
    ).rows[0].n,
    1,
  );
});

test("unknown creates remain held; expired command leases never authorize another create", async () => {
  const actor = await reviewer(),
    target = await withdrawal(),
    accepted = await request(
      "POST",
      `/withdrawals/${target.withdrawal}/reconcile-requests`,
      actor,
      { request_key: randomUUID(), reason: "Synthetic crash recovery" },
    );
  assert.equal(accepted.statusCode, 202, accepted.body);
  await owner.query(
    "UPDATE host_withdrawals SET status='REVIEW',attempts=1,uncertain=true,failure_code='PROVIDER_OUTCOME_UNKNOWN' WHERE id=$1",
    [target.withdrawal],
  );
  await owner.query(
    "UPDATE payout_reconcile_operations SET state='RUNNING',lease_id=$2,lease_until=clock_timestamp()-interval '1 second' WHERE id=$1",
    [accepted.json().id, randomUUID()],
  );
  const gateway = app.get(RazorpayXGateway),
    original = gateway.createPayout;
  let creates = 0;
  gateway.createPayout = async () => {
    creates++;
    throw new Error("Must not create");
  };
  try {
    await app.get(FinancialAdminService).runOperations();
  } finally {
    gateway.createPayout = original;
  }
  assert.equal(creates, 0);
  const receipt = (
    await request("GET", `/withdrawals/operations/${accepted.json().id}`, actor)
  ).json();
  assert.equal(receipt.outcome, "REVIEW_REQUIRED");
  assert.deepEqual(await balance(target.id), {
    balance: "100000",
    reserved: "10000",
  });
  assert.equal(
    (
      await request(
        "POST",
        `/withdrawals/${target.withdrawal}/reconcile-requests`,
        actor,
        { request_key: randomUUID(), reason: "Do not replace unknown create" },
      )
    ).statusCode,
    409,
  );
});

test("busy commands retain their budget and expire; stale fence cannot overwrite a newer lease", async () => {
  const actor = await reviewer(),
    target = await withdrawal(),
    financial = app.get(FinancialAdminService),
    service = app.get(WithdrawalsService),
    original = service.reconcile;
  const accepted = await request(
    "POST",
    `/withdrawals/${target.withdrawal}/reconcile-requests`,
    actor,
    { request_key: randomUUID(), reason: "Synthetic lease contention" },
  );
  assert.equal(accepted.statusCode, 202, accepted.body);
  service.reconcile = async () => ({
    outcome: "BUSY",
    provider_checked: false,
  });
  try {
    await financial.runOperations();
    let receipt = (
      await request(
        "GET",
        `/withdrawals/operations/${accepted.json().id}`,
        actor,
      )
    ).json();
    assert.equal(receipt.state, "QUEUED");
    assert.equal(receipt.outcome, "BUSY");
    assert.equal(receipt.attempts, 0);
    await owner.query(
      "UPDATE payout_reconcile_operations SET next_attempt_at=clock_timestamp()-interval '1 second',deadline_at=clock_timestamp()-interval '1 second' WHERE id=$1",
      [accepted.json().id],
    );
    await financial.runOperations();
    receipt = (
      await request(
        "GET",
        `/withdrawals/operations/${accepted.json().id}`,
        actor,
      )
    ).json();
    assert.equal(receipt.state, "FAILED");
    assert.equal(receipt.outcome, "EXPIRED");
  } finally {
    service.reconcile = original;
  }
  const second = await request(
    "POST",
    `/withdrawals/${target.withdrawal}/reconcile-requests`,
    actor,
    { request_key: randomUUID(), reason: "Synthetic completion fencing" },
  );
  assert.equal(second.statusCode, 202, second.body);
  const newer = randomUUID();
  service.reconcile = async () => {
    await owner.query(
      "UPDATE payout_reconcile_operations SET lease_id=$2,lease_until=clock_timestamp()+interval '30 seconds' WHERE id=$1",
      [second.json().id, newer],
    );
    return { outcome: "NO_CHANGE", provider_checked: false };
  };
  try {
    await financial.runOperations();
  } finally {
    service.reconcile = original;
  }
  const fenced = (
    await owner.query(
      "SELECT state,lease_id FROM payout_reconcile_operations WHERE id=$1",
      [second.json().id],
    )
  ).rows[0];
  assert.deepEqual(fenced, { state: "RUNNING", lease_id: newer });
  // Remove this synthetic running lease from subsequent cases without changing payout state.
  await owner.query(
    "UPDATE payout_reconcile_operations SET state='FAILED',outcome='EXPIRED',lease_id=NULL,lease_until=NULL,completed_at=clock_timestamp() WHERE id=$1",
    [second.json().id],
  );
});

test("provider-read retries are bounded and preserve completed settlement on failure", async () => {
  const actor = await reviewer(),
    target = await withdrawal(),
    service = app.get(WithdrawalsService),
    gateway = app.get(RazorpayXGateway);
  await service.reconcile(target.withdrawal);
  const provider = (
    await owner.query("SELECT provider_id FROM host_withdrawals WHERE id=$1", [
      target.withdrawal,
    ])
  ).rows[0].provider_id;
  await gateway.simulate(provider, "processed");
  await service.reconcile(target.withdrawal);
  const accepted = await request(
    "POST",
    `/withdrawals/${target.withdrawal}/reconcile-requests`,
    actor,
    { request_key: randomUUID(), reason: "Synthetic transient read" },
  );
  assert.equal(accepted.statusCode, 202, accepted.body);
  const original = gateway.fetchPayout;
  let reads = 0;
  gateway.fetchPayout = async () => {
    reads++;
    throw new PayoutGatewayFailure("UNCERTAIN", true);
  };
  try {
    for (let i = 1; i <= 4; i++) {
      await owner.query(
        "UPDATE payout_reconcile_operations SET next_attempt_at=clock_timestamp()-interval '1 second' WHERE id=$1",
        [accepted.json().id],
      );
      await app.get(FinancialAdminService).runOperations();
      const receipt = (
        await request(
          "GET",
          `/withdrawals/operations/${accepted.json().id}`,
          actor,
        )
      ).json();
      assert.equal(receipt.attempts, i);
      assert.equal(receipt.state, i === 4 ? "FAILED" : "QUEUED");
      if (i < 4) {
        await app.get(FinancialAdminService).runOperations();
        assert.equal(reads, i);
      }
    }
  } finally {
    gateway.fetchPayout = original;
  }
  assert.equal(reads, 4);
  assert.deepEqual(await balance(target.id), {
    balance: "90000",
    reserved: "0",
  });
  assert.equal(
    (
      await owner.query("SELECT status FROM host_withdrawals WHERE id=$1", [
        target.withdrawal,
      ])
    ).rows[0].status,
    "COMPLETED",
  );
});

test("acceptance audit failure rolls back the durable command", async () => {
  const actor = await reviewer(),
    target = await withdrawal(),
    key = randomUUID();
  await owner.query(
    `CREATE FUNCTION reject_financial_command_audit() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN IF NEW.actor='${actor.id}' AND NEW.action='PAYOUT_RECONCILE_REQUESTED' THEN RAISE EXCEPTION 'fixture audit failure'; END IF; RETURN NEW; END $$; CREATE TRIGGER reject_financial_command_audit BEFORE INSERT ON payout_audit_events FOR EACH ROW EXECUTE FUNCTION reject_financial_command_audit()`,
  );
  try {
    const result = await request(
      "POST",
      `/withdrawals/${target.withdrawal}/reconcile-requests`,
      actor,
      { request_key: key, reason: "Synthetic audit rollback" },
    );
    assert.equal(result.statusCode, 500, result.body);
    assert.equal(
      (
        await owner.query(
          "SELECT count(*)::int n FROM payout_reconcile_operations WHERE actor_id=$1 AND request_key=$2",
          [actor.id, key],
        )
      ).rows[0].n,
      0,
    );
    assert.deepEqual(await balance(target.id), {
      balance: "100000",
      reserved: "10000",
    });
  } finally {
    await owner.query(
      "DROP TRIGGER reject_financial_command_audit ON payout_audit_events; DROP FUNCTION reject_financial_command_audit()",
    );
  }
});
