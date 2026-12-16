import { NestFactory } from "@nestjs/core";
import { WorkerModule } from "../src/worker.module.js";
import { ReceiptExportsJob } from "../src/modules/wallet/jobs/receipt-exports.job.js";
import { NonPayoutMaintenanceJob } from "../src/modules/safety/jobs/non-payout-maintenance.job.js";
import "reflect-metadata";
import { after, before, test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { Pool } from "pg";
import { config } from "dotenv";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { createApp } from "../src/bootstrap.js";
import {
  Environment,
  backendRoot,
} from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import {
  OtpProvider,
  type SessionRecord,
  type UserRecord,
} from "../src/modules/auth/application/ports.js";
import { OtpPolicy } from "../src/modules/auth/domain/otp-policy.js";
import { FakeOtpProvider } from "../src/modules/auth/infrastructure/fake-otp.provider.js";
import {
  OutboundDelivery,
  OutboundFailure,
} from "../src/modules/notifications/index.js";
import {
  ReceiptExportsService,
  receiptCsv,
} from "../src/modules/wallet/application/receipt-exports.service.js";
import { WalletService } from "../src/modules/wallet/application/wallet.service.js";
import { DeletionReminderJob } from "../src/modules/account/jobs/deletion-reminder.job.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
const database = `dilki_non_payout_delivery_test_${process.pid}`;
const namespace = `non-payout-delivery-${randomUUID()}:`;
let app: NestFastifyApplication,
  admin: Pool,
  owner: Pool,
  db: Database,
  redis: ValkeyClient;
let fake: FakeOtpProvider,
  policy: OtpPolicy,
  outbound: OutboundDelivery,
  receipts: ReceiptExportsService;
let created = false,
  mediaRoot: string,
  number = 6200000000;
type Actor = {
  phone: string;
  h: Record<string, string>;
  user: UserRecord;
  session: SessionRecord;
};

before(async () => {
  const migration = new URL(process.env.MIGRATE_DATABASE_URL!);
  const runtime = new URL(process.env.DATABASE_URL!);
  admin = new Pool({ connectionString: migration.toString() });
  await admin.query(`CREATE DATABASE ${database} OWNER dilki_owner`);
  created = true;
  migration.pathname = runtime.pathname = "/" + database;
  owner = new Pool({ connectionString: migration.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  mediaRoot = await mkdtemp(resolve(tmpdir(), "dilki-non-payout-delivery-"));
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migration.toString(),
    DATABASE_URL: runtime.toString(),
    REDIS_KEY_PREFIX: namespace,
    APP_ENV: "test",
    APP_CHECK_MODE: "off",
    HOST: "127.0.0.1",
    OTP_PROVIDER: "fake",
    OTP_TEST_NUMBERS: "",
    MEDIA_STORAGE_DRIVER: "local",
    MEDIA_LOCAL_ROOT: mediaRoot,
    OUTBOUND_DELIVERY_MODE: "capture",
    FCM_LOCAL_GCLOUD: "false",
    LOCAL_VOICE_CALLS_ENABLED: "false",
    LOCAL_VOICE_RTC_CONFIG_PATH: "",
    LOCAL_CHAT_ENABLED: "false",
    LOCAL_CHAT_ACCOUNT_IDS: "",
    WALLET_ENABLED: "false",
    OTP_SEND_PER_IP_PER_H: "10000",
    OTP_SEND_PER_SUBNET_PER_H: "10000",
    OTP_SEND_PER_DEVICE_PER_H: "10000",
    OTP_SEND_PER_PHONE_PER_H: "10000",
    OTP_VERIFY_PER_IP_PER_MIN: "10000",
    OTP_VERIFY_PER_DEVICE_PER_MIN: "10000",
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
  outbound = app.get(OutboundDelivery);
  receipts = app.get(ReceiptExportsService);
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
      if (
        !(
          await admin.query(
            "SELECT count(*)::int n FROM pg_stat_activity WHERE datname=$1",
            [database],
          )
        ).rows[0].n
      )
        break;
      await delay(20);
    }
    await admin.query(`DROP DATABASE ${database}`);
  }
  await admin?.end();
  if (mediaRoot) await rm(mediaRoot, { recursive: true, force: true });
});

async function actor(phone = "+91" + number++): Promise<Actor> {
  const h = { "x-device-id": randomUUID(), "x-app-version": "1.0.0+1" };
  await redis.redis.del(namespace + "otp:cooldown:" + policy.hashPhone(phone));
  const sent = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/send",
    headers: h,
    payload: { phone },
  });
  assert.equal(sent.statusCode, 200, sent.body);
  const verified = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/verify",
    headers: h,
    payload: {
      phone,
      code: fake.outbox.findLast((message) => message.phone === phone)!.code,
      device: {
        id: h["x-device-id"],
        platform: "ANDROID",
        app_version: "1.0.0+1",
      },
    },
  });
  assert.equal(verified.statusCode, 200, verified.body);
  const body = verified.json();
  await owner.query(
    "UPDATE users SET onboarding_step='DONE',profile_completed_at=clock_timestamp(),legal_acceptance_required=false WHERE id=$1",
    [body.session.account_id],
  );
  const session = (
    await owner.query(
      "SELECT * FROM sessions WHERE user_id=$1 AND device_id=$2 AND revoked_at IS NULL ORDER BY created_at DESC LIMIT 1",
      [body.session.account_id, h["x-device-id"]],
    )
  ).rows[0];
  assert.ok(
    session,
    "successful OTP login must create an active device session",
  );
  return {
    phone,
    h: { ...h, authorization: "Bearer " + body.access_token },
    user: (
      await owner.query("SELECT * FROM users WHERE id=$1", [
        body.session.account_id,
      ])
    ).rows[0],
    session,
  };
}

async function emailChallenge(person: Actor) {
  const challenge = await receipts.challenge(
    person,
    `receipts-${randomUUID()}@example.invalid`,
  );
  const message = outbound.captured.get(
    "receipt-code/" + challenge.challenge_id,
  );
  assert.equal(message?.channel, "EMAIL");
  const code = (message!.body as { text: string }).text.match(/\b\d{6}\b/)![0];
  return { ...challenge, code };
}
async function grant(person: Actor) {
  const challenge = await emailChallenge(person);
  return (await receipts.verify(person, challenge.challenge_id, challenge.code))
    .destination_grant;
}
async function order(
  person: Actor,
  bundleName = '=HYPERLINK("https://example.invalid")',
) {
  const id = randomUUID();
  const result = await owner.query(
    `INSERT INTO wallet_purchase_orders(id,user_id,pricing_version_id,bundle_id,
    idempotency_key,request_hash,amount_paise,credited_subunits,currency,bundle_name,state,fulfilled_at)
    SELECT $1,$2,p.id,b.id,$3,'delivery-test-snapshot',12345,3000000,'INR',$4,'SUCCEEDED',clock_timestamp()-interval '1 minute'
    FROM wallet_pricing_versions p JOIN wallet_bundles b ON b.pricing_version_id=p.id ORDER BY p.version DESC,b.sort_order LIMIT 1 RETURNING *`,
    [id, person.user.id, randomUUID(), bundleName],
  );
  assert.equal(
    result.rowCount,
    1,
    "test fixture must reference a real migrated package and pricing snapshot",
  );
  return id;
}
async function deletion(person: Actor, ageDays: number) {
  await owner.query("UPDATE users SET status='DELETING' WHERE id=$1", [
    person.user.id,
  ]);
  return (
    await owner.query(
      `INSERT INTO account_deletion_requests(user_id,requested_at,delete_at)
    VALUES($1,clock_timestamp()-$2::numeric*interval '1 day',clock_timestamp()+(14-$2::numeric)*interval '1 day') RETURNING id`,
      [person.user.id, ageDays],
    )
  ).rows[0].id as string;
}
const reminder = (request: string) =>
  owner.query(
    "SELECT * FROM deletion_reminder_deliveries WHERE request_id=$1 ORDER BY reminder_day",
    [request],
  );
const exportRow = async (id: string) =>
  (await owner.query("SELECT * FROM receipt_exports WHERE id=$1", [id]))
    .rows[0];
const worker = (sender = outbound) => new DeletionReminderJob(db, sender);

test("receipt codes persist wrong attempts, lock at five and bind account/session/device", async () => {
  const person = await actor(),
    other = await actor(),
    challenge = await emailChallenge(person);
  const wrong = challenge.code === "000000" ? "111111" : "000000";
  const secondSession = await actor(person.phone);
  for (const principal of [other, secondSession]) {
    await assert.rejects(
      receipts.verify(principal, challenge.challenge_id, challenge.code),
      /RECEIPT_EMAIL_CODE_INVALID/,
    );
  }
  await assert.rejects(
    receipts.verify(
      { ...person, session: { ...person.session, device_id: randomUUID() } },
      challenge.challenge_id,
      challenge.code,
    ),
    /AUTH_UNAUTHENTICATED/,
  );
  for (let i = 1; i <= 5; i++) {
    await assert.rejects(
      receipts.verify(person, challenge.challenge_id, wrong),
      /RECEIPT_EMAIL_CODE_INVALID/,
    );
    assert.equal(
      (
        await owner.query(
          "SELECT attempts FROM receipt_email_challenges WHERE id=$1",
          [challenge.challenge_id],
        )
      ).rows[0].attempts,
      i,
    );
  }
  await assert.rejects(
    receipts.verify(person, challenge.challenge_id, challenge.code),
    /RECEIPT_EMAIL_CODE_INVALID/,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT verified_at FROM receipt_email_challenges WHERE id=$1",
        [challenge.challenge_id],
      )
    ).rows[0].verified_at,
    null,
  );
});

test("receipt grants are single-use while export retries return the original job and empty results stay truthful", async () => {
  const person = await actor(),
    other = await actor(),
    destination_grant = await grant(person),
    key = randomUUID();
  const secondSession = await actor(person.phone);
  for (const principal of [other, secondSession]) {
    await assert.rejects(
      receipts.create(principal, { destination_grant }, randomUUID()),
      /RECEIPT_EMAIL_GRANT_INVALID/,
    );
  }
  await assert.rejects(
    receipts.create(
      { ...person, session: { ...person.session, device_id: randomUUID() } },
      { destination_grant },
      randomUUID(),
    ),
    /AUTH_UNAUTHENTICATED/,
  );
  const first = await receipts.create(person, { destination_grant }, key);
  assert.equal(first.status, "EMPTY");
  assert.equal(first.captured, false);
  assert.deepEqual(
    await receipts.create(person, { destination_grant }, key),
    first,
  );
  await assert.rejects(
    receipts.create(person, { destination_grant }, randomUUID()),
    /RECEIPT_EMAIL_GRANT_INVALID/,
  );
  await assert.rejects(
    receipts.create(
      person,
      { destination_grant, from: "2026-01-01T00:00:00Z" },
      key,
    ),
    /RECEIPT_EXPORT_CONFLICT/,
  );
  await assert.rejects(
    receipts.status(other.user, first.export_id),
    /RECEIPT_EXPORT_NOT_FOUND/,
  );
  await receipts.run();
  assert.equal(
    outbound.captured.has("receipt-export/" + first.export_id),
    false,
  );
  const bodyless = await app.inject({
    method: "POST",
    url: "/v1/wallet/receipts/export",
    headers: { ...person.h, "idempotency-key": randomUUID() },
    payload: {},
  });
  assert.equal(bodyless.statusCode, 422, bodyless.body);
});

test("expired destination challenges and grants cannot be redeemed", async () => {
  const expired = await actor(),
    challenge = await emailChallenge(expired);
  await owner.query(
    "UPDATE receipt_email_challenges SET expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [challenge.challenge_id],
  );
  await assert.rejects(
    receipts.verify(expired, challenge.challenge_id, challenge.code),
    /RECEIPT_EMAIL_CODE_INVALID/,
  );
  const person = await actor(),
    destination_grant = await grant(person);
  await owner.query(
    "UPDATE receipt_email_challenges SET grant_expires_at=clock_timestamp()-interval '1 second' WHERE account_id=$1",
    [person.user.id],
  );
  await assert.rejects(
    receipts.create(person, { destination_grant }, randomUUID()),
    /RECEIPT_EMAIL_GRANT_INVALID/,
  );
});

test("receipt export freezes owned purchase facts, escapes formulas and recovers provider failure using one key", async () => {
  const person = await actor(),
    other = await actor();
  const source = await order(person);
  const unrelated = await order(other, "Other account");
  const queued = await receipts.create(
    person,
    { destination_grant: await grant(person) },
    randomUUID(),
  );
  assert.equal(queued.status, "QUEUED");
  const snapshot = (await exportRow(queued.export_id)).receipt_snapshot;
  assert.equal(snapshot.length, 1);
  assert.equal(snapshot[0].order_id, source);
  assert.equal(snapshot[0].paid_paise, "12345");
  assert.equal(snapshot[0].credited_subunits, "3000000");
  await order(person, "Purchase after export request");
  const original = outbound.email.bind(outbound),
    keys: string[] = [];
  let attempts = 0;
  outbound.email = async (message, key) => {
    keys.push(key);
    if (++attempts === 1)
      throw new OutboundFailure("OUTBOUND_RATE_LIMITED", true);
    return original(message, key);
  };
  try {
    await receipts.run();
    assert.equal((await exportRow(queued.export_id)).state, "QUEUED");
    await owner.query(
      "UPDATE receipt_exports SET next_attempt_at=clock_timestamp() WHERE id=$1",
      [queued.export_id],
    );
    await receipts.run();
    assert.equal(
      (await receipts.status(person.user, queued.export_id)).status,
      "ACCEPTED",
    );
    await receipts.run();
    assert.deepEqual(keys, [
      `receipt-export/${queued.export_id}`,
      `receipt-export/${queued.export_id}`,
    ]);
    const message = outbound.captured.get(
      "receipt-export/" + queued.export_id,
    )!;
    const csv = Buffer.from(
      (message.body as { attachment: { content: string } }).attachment.content,
      "base64",
    ).toString();
    assert.ok(csv.includes(source));
    assert.ok(!csv.includes(unrelated));
    assert.ok(!csv.includes("Purchase after export request"));
    assert.ok(csv.includes('"12345"'));
    assert.ok(csv.includes("\"'=HYPERLINK("));
    assert.match(csv, /"TEST"/);
  } finally {
    outbound.email = original;
  }
});

test("receipt CSV preserves exact integer money and quotes formula-like names as text", () => {
  const csv = receiptCsv([
    {
      order_id: "order",
      realm: "TEST",
      currency: "INR",
      paid_paise: "9007199254740991",
      bundle_name: ' \t=1+1,"quoted"',
      credited_diamonds: "10000",
      credited_subunits: "3000000",
      subunits_per_diamond: "300",
      purchased_at: "2026-12-08T00:00:00Z",
    },
  ]);
  assert.ok(csv.includes('"9007199254740991"'));
  assert.ok(csv.includes('"\' \t=1+1,""quoted"""'));
  assert.ok(csv.endsWith("\r\n"));
});

test("account closure cancels queued exports and final erasure removes receipt contact data while keeping orders", async () => {
  const person = await actor(),
    source = await order(person);
  const queued = await receipts.create(
    person,
    { destination_grant: await grant(person) },
    randomUUID(),
  );
  await deletion(person, 15);
  await receipts.run();
  assert.equal((await exportRow(queued.export_id)).state, "CANCELLED");
  assert.equal(
    outbound.captured.has("receipt-export/" + queued.export_id),
    false,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT finalize_account_deletion($1::uuid) finalized",
        [person.user.id],
      )
    ).rows[0].finalized,
    true,
  );
  const erased = await exportRow(queued.export_id);
  assert.equal(erased.email, null);
  assert.deepEqual(erased.receipt_snapshot, []);
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM receipt_email_challenges WHERE account_id=$1",
        [person.user.id],
      )
    ).rows[0].n,
    0,
  );
  assert.equal(
    (
      await owner.query("SELECT id FROM wallet_purchase_orders WHERE id=$1", [
        source,
      ])
    ).rowCount,
    1,
  );
});

test("reminders send once at day seven and thirteen, restart safely and catch up only the latest day", async () => {
  const person = await actor(),
    request = await deletion(person, 6);
  await worker().run();
  assert.equal((await reminder(request)).rowCount, 0);
  await owner.query(
    "UPDATE account_deletion_requests SET requested_at=clock_timestamp()-interval '7 days 1 hour',delete_at=clock_timestamp()+interval '6 days 23 hours' WHERE id=$1",
    [request],
  );
  await worker().run();
  assert.deepEqual(
    (await reminder(request)).rows.map((row) => [
      row.reminder_day,
      row.state,
      row.attempts,
    ]),
    [[7, "ACCEPTED", 1]],
  );
  await worker().run();
  assert.equal((await reminder(request)).rows[0].attempts, 1);
  await owner.query(
    "UPDATE account_deletion_requests SET requested_at=clock_timestamp()-interval '13 days 1 hour',delete_at=clock_timestamp()+interval '23 hours' WHERE id=$1",
    [request],
  );
  await worker().run();
  assert.deepEqual(
    (await reminder(request)).rows.map((row) => [row.reminder_day, row.state]),
    [
      [7, "ACCEPTED"],
      [13, "ACCEPTED"],
    ],
  );
  assert.equal(
    outbound.captured.get(`deletion/${request}/7`)!.destination,
    person.phone,
  );
  assert.equal(outbound.captured.get(`deletion/${request}/13`)!.channel, "SMS");
  const late = await actor(),
    lateRequest = await deletion(late, 13.5);
  await worker().run();
  assert.deepEqual(
    (await reminder(lateRequest)).rows.map((row) => row.reminder_day),
    [13],
  );
});

test("expired restored and completed deletion requests never dispatch reminders", async () => {
  for (const state of ["expired", "restored", "completed"]) {
    const person = await actor(),
      request = await deletion(person, state === "expired" ? 15 : 8);
    if (state !== "expired")
      await owner.query(
        `UPDATE account_deletion_requests SET ${state === "restored" ? "restored_at" : "completed_at"}=clock_timestamp() WHERE id=$1`,
        [request],
      );
    await worker().run();
    assert.equal((await reminder(request)).rowCount, 0);
    assert.equal(outbound.captured.has(`deletion/${request}/7`), false);
  }
});

test("restoration cancels the exact pending request and a later deletion gets a fresh schedule", async () => {
  const person = await actor(),
    first = await deletion(person, 8);
  await owner.query(
    "INSERT INTO deletion_reminder_deliveries(request_id,reminder_day) VALUES($1,7)",
    [first],
  );
  await owner.query(
    "UPDATE account_deletion_requests SET restored_at=clock_timestamp() WHERE id=$1",
    [first],
  );
  assert.equal((await reminder(first)).rows[0].state, "CANCELLED");
  const second = await deletion(person, 8);
  await worker().run();
  assert.equal((await reminder(first)).rows[0].state, "CANCELLED");
  assert.equal((await reminder(second)).rows[0].state, "ACCEPTED");
  assert.equal(outbound.captured.has(`deletion/${first}/7`), false);
  assert.equal(outbound.captured.has(`deletion/${second}/7`), true);
});

test("reminder retries and expired leases reuse the provider key without duplicating completed work", async () => {
  const person = await actor(),
    request = await deletion(person, 8);
  const original = outbound.sms.bind(outbound),
    keys: string[] = [];
  let calls = 0;
  outbound.sms = async (phone, deadline, key) => {
    keys.push(key);
    if (++calls === 1) throw new OutboundFailure("OUTBOUND_RATE_LIMITED", true);
    return original(phone, deadline, key);
  };
  try {
    await worker().run();
    assert.equal((await reminder(request)).rows[0].state, "PENDING");
    await owner.query(
      "UPDATE deletion_reminder_deliveries SET next_attempt_at=clock_timestamp() WHERE request_id=$1",
      [request],
    );
    await worker().run();
    assert.equal((await reminder(request)).rows[0].state, "ACCEPTED");
    await owner.query(
      "UPDATE deletion_reminder_deliveries SET state='PROCESSING',lease_id=gen_random_uuid(),lease_until=clock_timestamp()-interval '1 second',next_attempt_at=clock_timestamp() WHERE request_id=$1",
      [request],
    );
    await worker().run();
    await worker().run();
    assert.deepEqual(keys, Array(3).fill(`deletion/${request}/7`));
    assert.equal((await reminder(request)).rows[0].attempts, 3);
  } finally {
    outbound.sms = original;
  }
});

test("reminders stop after five failures and unavailable transactional SMS is visibly failed", async () => {
  const person = await actor(),
    request = await deletion(person, 8),
    original = outbound.sms.bind(outbound);
  let attempts = 0;
  outbound.sms = async () => {
    attempts++;
    throw new OutboundFailure("OUTBOUND_RATE_LIMITED", true);
  };
  try {
    for (let i = 0; i < 5; i++) {
      await owner.query(
        "UPDATE deletion_reminder_deliveries SET next_attempt_at=clock_timestamp() WHERE request_id=$1",
        [request],
      );
      await worker().run();
    }
    assert.equal((await reminder(request)).rows[0].state, "FAILED");
    await worker().run();
    assert.equal(attempts, 5);
  } finally {
    outbound.sms = original;
  }
  const unavailable = new OutboundDelivery(
    new Environment({
      ...process.env,
      OUTBOUND_DELIVERY_MODE: "",
      TRANSACTIONAL_SMS_URL: "",
      TRANSACTIONAL_SMS_KEY: "",
      DELETION_SMS_TEMPLATE_ID: "",
      TRANSACTIONAL_SMS_ENTITY_ID: "",
    }),
  );
  const another = await actor(),
    disabled = await deletion(another, 8);
  await worker(unavailable).run();
  const failed = (await reminder(disabled)).rows[0];
  assert.equal(failed.state, "FAILED");
  assert.equal(failed.failure_code, "DELETION_SMS_UNAVAILABLE");
  assert.equal(unavailable.captured.size, 0);
});

test("uncertain deliveries outside the provider deduplication window require review without another send", async () => {
  const person = await actor();
  await order(person);
  const queued = await receipts.create(
    person,
    { destination_grant: await grant(person) },
    randomUUID(),
  );
  await owner.query(
    "UPDATE receipt_exports SET state='PROCESSING',created_at=clock_timestamp()-interval '24 hours',lease_until=clock_timestamp()-interval '1 second' WHERE id=$1",
    [queued.export_id],
  );
  await receipts.run();
  assert.equal((await exportRow(queued.export_id)).state, "REVIEW");
  assert.equal(
    outbound.captured.has(`receipt-export/${queued.export_id}`),
    false,
  );
  const pending = await actor(),
    request = await deletion(pending, 8);
  await owner.query(
    "INSERT INTO deletion_reminder_deliveries(request_id,reminder_day,state,attempts,created_at,lease_until) VALUES($1,7,'PROCESSING',1,clock_timestamp()-interval '24 hours',clock_timestamp()-interval '1 second')",
    [request],
  );
  await worker().run();
  assert.equal((await reminder(request)).rows[0].state, "REVIEW");
  assert.equal(outbound.captured.has(`deletion/${request}/7`), false);
});

for (const kind of ["receipt", "reminder"] as const) {
  test(
    `claimed ${kind} dispatch waits for account contention and rechecks restrictions`,
    { timeout: 10_000 },
    async () => {
      for (const restricted of [false, true]) {
        const person = await actor();
        let deliveryId: string;
        let providerKey: string;
        if (kind === "receipt") {
          await order(person);
          const queued = await receipts.create(
            person,
            { destination_grant: await grant(person) },
            randomUUID(),
          );
          deliveryId = queued.export_id;
          providerKey = `receipt-export/${deliveryId}`;
        } else {
          deliveryId = await deletion(person, 8);
          providerKey = `deletion/${deliveryId}/7`;
        }
        const locker = await owner.connect();
        let claimed!: () => void;
        const claimCommitted = new Promise<void>((resolve) => {
          claimed = resolve;
        });
        let transactionOpen = false;
        let settled = false;
        // Hold a real competing account lock after the durable claim commits, before provider I/O.
        const contended = new Proxy(db, {
          get(target, property) {
            const member = Reflect.get(target, property);
            if (property !== "$transaction")
              return typeof member === "function"
                ? member.bind(target)
                : member;
            return async (...args: unknown[]) => {
              const result = await Reflect.apply(member, target, args);
              if (result && typeof result === "object" && "lease" in result) {
                await locker.query("BEGIN");
                transactionOpen = true;
                await locker.query(
                  "SELECT id FROM users WHERE id=$1 FOR UPDATE",
                  [person.user.id],
                );
                claimed();
              }
              return result;
            };
          },
        });
        const dispatch = (
          kind === "receipt"
            ? new ReceiptExportsService(
                contended,
                app.get(Environment),
                outbound,
              ).run()
            : new DeletionReminderJob(contended, outbound).run()
        ).finally(() => {
          settled = true;
        });
        try {
          await Promise.race([
            claimCommitted,
            dispatch.then(() => {
              throw new Error("The delivery did not commit a claim");
            }),
          ]);
          let waiting = false;
          for (let attempt = 0; attempt < 200 && !settled; attempt++) {
            const result =
              await owner.query(`SELECT EXISTS(SELECT 1 FROM pg_stat_activity
            WHERE datname=current_database() AND pid<>pg_backend_pid() AND wait_event_type='Lock'
              AND query LIKE '%FROM users%') AS waiting`);
            if (result.rows[0].waiting) {
              waiting = true;
              break;
            }
            await delay(5);
          }
          assert(
            waiting || settled,
            "The dispatch did not reach the contended account lock",
          );
          if (restricted) {
            if (kind === "receipt")
              await locker.query(
                "UPDATE users SET status='BANNED' WHERE id=$1",
                [person.user.id],
              );
            else {
              await locker.query(
                "UPDATE users SET status='ACTIVE' WHERE id=$1",
                [person.user.id],
              );
              await locker.query(
                "UPDATE account_deletion_requests SET restored_at=clock_timestamp() WHERE id=$1",
                [deliveryId],
              );
            }
          }
          await locker.query("COMMIT");
          transactionOpen = false;
          await dispatch;
          const row =
            kind === "receipt"
              ? await exportRow(deliveryId)
              : (await reminder(deliveryId)).rows[0];
          assert.equal(row.state, restricted ? "CANCELLED" : "ACCEPTED");
          assert.equal(row.attempts, 1);
          assert.equal(outbound.captured.has(providerKey), !restricted);
        } finally {
          if (transactionOpen) await locker.query("ROLLBACK");
          locker.release();
          await dispatch;
        }
      }
    },
  );
}

test("competing receipt and reminder workers dispatch each durable delivery once", async () => {
  const person = await actor();
  await order(person);
  const queued = await receipts.create(
    person,
    { destination_grant: await grant(person) },
    randomUUID(),
  );
  const email = outbound.email.bind(outbound);
  const emailKeys: string[] = [];
  outbound.email = async (message, key) => {
    emailKeys.push(key);
    await delay(20);
    return email(message, key);
  };
  try {
    await Promise.all([receipts.run(), receipts.run()]);
    assert.deepEqual(emailKeys, [`receipt-export/${queued.export_id}`]);
    const exported = await exportRow(queued.export_id);
    assert.equal(exported.state, "ACCEPTED");
    assert.equal(exported.attempts, 1);
  } finally {
    outbound.email = email;
  }
  const deleting = await actor(),
    request = await deletion(deleting, 8);
  const sms = outbound.sms.bind(outbound);
  const smsKeys: string[] = [];
  outbound.sms = async (phone, deadline, key) => {
    smsKeys.push(key);
    await delay(20);
    return sms(phone, deadline, key);
  };
  try {
    await Promise.all([worker().run(), worker().run()]);
    assert.deepEqual(smsKeys, [`deletion/${request}/7`]);
    const delivered = (await reminder(request)).rows;
    assert.equal(delivered.length, 1);
    assert.equal(delivered[0].state, "ACCEPTED");
    assert.equal(delivered[0].attempts, 1);
  } finally {
    outbound.sms = sms;
  }
});

test("earlier uncertain receipt and reminder sends remain REVIEW after later rejections or retry exhaustion", async () => {
  for (const permanent of [false, true]) {
    const person = await actor();
    await order(person);
    const queued = await receipts.create(
      person,
      { destination_grant: await grant(person) },
      randomUUID(),
    );
    const deleting = await actor(),
      request = await deletion(deleting, 8);
    const email = outbound.email.bind(outbound),
      sms = outbound.sms.bind(outbound);
    let emailAttempts = 0,
      smsAttempts = 0;
    const fail = (attempt: number): never => {
      if (attempt === 1)
        throw new OutboundFailure("OUTBOUND_PROVIDER_UNCERTAIN", true, true);
      throw new OutboundFailure(
        permanent ? "OUTBOUND_REJECTED" : "OUTBOUND_RATE_LIMITED",
        !permanent,
      );
    };
    outbound.email = async () => fail(++emailAttempts);
    outbound.sms = async () => fail(++smsAttempts);
    try {
      const limit = permanent ? 2 : 5;
      for (let i = 0; i < limit; i++) {
        await owner.query(
          "UPDATE receipt_exports SET next_attempt_at=clock_timestamp() WHERE id=$1",
          [queued.export_id],
        );
        await owner.query(
          "UPDATE deletion_reminder_deliveries SET next_attempt_at=clock_timestamp() WHERE request_id=$1",
          [request],
        );
        await receipts.run();
        await worker().run();
      }
      assert.equal((await exportRow(queued.export_id)).state, "REVIEW");
      assert.equal((await reminder(request)).rows[0].state, "REVIEW");
      assert.match(
        (await exportRow(queued.export_id)).failure_code,
        /^AMBIGUOUS\//,
      );
      assert.equal(
        (
          await owner.query(
            "SELECT count(*)::int n FROM system_notices WHERE event_key=$1",
            [`receipt:${queued.export_id}`],
          )
        ).rows[0].n,
        0,
      );
      assert.equal(emailAttempts, limit);
      assert.equal(smsAttempts, limit);
    } finally {
      outbound.email = email;
      outbound.sms = sms;
    }
  }
});

test("a provider acceptance followed by a rolled-back completion retains durable claims and uncertainty", async () => {
  const person = await actor();
  await order(person);
  const queued = await receipts.create(
    person,
    { destination_grant: await grant(person) },
    randomUUID(),
  );
  const deleting = await actor(),
    request = await deletion(deleting, 8);
  const email = outbound.email.bind(outbound),
    sms = outbound.sms.bind(outbound);
  await owner.query(`CREATE FUNCTION fail_delivery_completion() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
    IF NEW.state='ACCEPTED' THEN RAISE EXCEPTION 'simulated process loss before completion'; END IF; RETURN NEW; END $$;
    CREATE TRIGGER fail_receipt_completion BEFORE UPDATE ON receipt_exports FOR EACH ROW EXECUTE FUNCTION fail_delivery_completion();
    CREATE TRIGGER fail_reminder_completion BEFORE UPDATE ON deletion_reminder_deliveries FOR EACH ROW EXECUTE FUNCTION fail_delivery_completion()`);
  try {
    await assert.rejects(receipts.run());
    await worker().run();
    for (const row of [
      await exportRow(queued.export_id),
      (await reminder(request)).rows[0],
    ]) {
      assert.equal(row.state, "PROCESSING");
      assert.equal(row.attempts, 1);
      assert.equal(row.failure_code, "AMBIGUOUS/OUTBOUND_PROVIDER_UNCERTAIN");
    }
    assert(outbound.captured.has(`receipt-export/${queued.export_id}`));
    assert(outbound.captured.has(`deletion/${request}/7`));
  } finally {
    await owner.query(
      "DROP TRIGGER fail_receipt_completion ON receipt_exports; DROP TRIGGER fail_reminder_completion ON deletion_reminder_deliveries; DROP FUNCTION fail_delivery_completion()",
    );
  }
  outbound.email = async () => {
    throw new OutboundFailure("OUTBOUND_REJECTED");
  };
  outbound.sms = async () => {
    throw new OutboundFailure("OUTBOUND_REJECTED");
  };
  try {
    await owner.query(
      "UPDATE receipt_exports SET lease_until=clock_timestamp()-interval '1 second' WHERE id=$1",
      [queued.export_id],
    );
    await owner.query(
      "UPDATE deletion_reminder_deliveries SET lease_until=clock_timestamp()-interval '1 second' WHERE request_id=$1",
      [request],
    );
    await receipts.run();
    await worker().run();
    assert.equal((await exportRow(queued.export_id)).state, "REVIEW");
    assert.equal((await reminder(request)).rows[0].state, "REVIEW");
  } finally {
    outbound.email = email;
    outbound.sms = sms;
  }
});

test("capture delivery cannot be enabled in staging or production", () => {
  for (const appEnv of ["staging", "production"]) {
    const env = new Environment({
      ...process.env,
      APP_ENV: appEnv,
      OUTBOUND_DELIVERY_MODE: "capture",
      OTP_PROVIDER: "two_factor",
      OTP_TEST_NUMBERS: "",
      APP_CHECK_MODE: appEnv === "production" ? "enforce" : "monitor",
      FIREBASE_PROJECT_ID: "non-payout-delivery-test",
      TRUSTED_PROXY_CIDRS: "127.0.0.1/32",
      TWOFACTOR_API_KEY: "unused-constructor-test",
      TWOFACTOR_BASE_URL: "https://sms.example.invalid",
    });
    assert.throws(
      () => new OutboundDelivery(env),
      /Capture delivery requires local or test environment/,
    );
  }
});

test("wallet realtime delivery leaves unknown outbox event types pending for their owner", async () => {
  const person = await actor(),
    type = "unowned." + randomUUID();
  const pending = (
    await owner.query(
      `INSERT INTO outbox_events(operation_key,recipient_id,type,payload)
    VALUES($1,$2,$3,'{}') RETURNING id`,
      ["delivery-test:" + randomUUID(), person.user.id, type],
    )
  ).rows[0].id;
  await app.get(WalletService).deliverUpdates();
  assert.equal(
    (
      await owner.query("SELECT completed_at FROM outbox_events WHERE id=$1", [
        pending,
      ])
    ).rows[0].completed_at,
    null,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM chat_events WHERE recipient_id=$1 AND type=$2",
        [person.user.id, type],
      )
    ).rows[0].n,
    0,
  );
});

test("the real worker module starts and owns all three non-payout maintenance jobs", async () => {
  const context = await NestFactory.createApplicationContext(WorkerModule, {
    logger: false,
    abortOnError: false,
  });
  try {
    assert(context.get(ReceiptExportsJob));
    assert(context.get(DeletionReminderJob));
    assert(context.get(NonPayoutMaintenanceJob));
    await Promise.all([
      context.get(ReceiptExportsJob).run(),
      context.get(DeletionReminderJob).run(),
      context.get(NonPayoutMaintenanceJob).run(),
    ]);
  } finally {
    await context.close();
  }
});
