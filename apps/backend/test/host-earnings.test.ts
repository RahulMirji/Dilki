import "reflect-metadata";
import { before, after, test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID, createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import { resolve } from "node:path";
import { config } from "dotenv";
import { Pool } from "pg";
import {
  Environment,
  backendRoot,
} from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { WalletService } from "../src/modules/wallet/application/wallet.service.js";
import {
  HostEarningsService,
  earningsBounds,
} from "../src/modules/wallet/application/host-earnings.service.js";
import type { WalletGateway } from "../src/modules/wallet/infrastructure/razorpay-gateway.js";
import type { UserRecord } from "../src/modules/auth/application/ports.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
const databaseName = `dilki_earnings_test_${process.pid}`;
const caller = randomUUID(),
  host = randomUUID(),
  otherHost = randomUUID(),
  chat = randomUUID();
const now = new Date("2026-12-04T15:00:00.000Z");
let admin: Pool,
  owner: Pool,
  db: Database,
  wallet: WalletService,
  earnings: HostEarningsService;
let person: UserRecord,
  hostPerson: UserRecord,
  otherPerson: UserRecord,
  account: string,
  clearing: string,
  pricing: string;
let mixed: string,
  created = false,
  sequence = 0;

async function credit(
  source: string,
  sourceId: string,
  amount: number,
  at: string,
  operation: string = randomUUID(),
  ownerId = host,
) {
  const destination =
    ownerId === host
      ? account
      : (await wallet.account(db, ownerId, "EARNINGS", "INR_PAISE")).id;
  const connection = await owner.connect();
  try {
    await connection.query("BEGIN");
    const id = randomUUID();
    await connection.query(
      `INSERT INTO ledger_journals(id,operation_key,realm,unit,source,source_id,pricing_version_id,created_at)
      VALUES($1,$2,'TEST','INR_PAISE',$3,$4,$5,$6)`,
      [id, operation, source, sourceId, pricing, at],
    );
    await connection.query(
      "INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES($1,$2,$3),($1,$4,$5)",
      [id, destination, amount, clearing, -amount],
    );
    await connection.query(
      "UPDATE ledger_accounts SET balance=balance+$1 WHERE id=$2",
      [amount, destination],
    );
    await connection.query("COMMIT");
  } catch (error) {
    await connection.query("ROLLBACK");
    throw error;
  } finally {
    connection.release();
  }
}
async function callCredit(
  id: string,
  tick: number,
  mode: string,
  seconds: number,
  amount: number,
  at: string,
) {
  await owner.query(
    `INSERT INTO call_usage_charges(call_id,sequence,mode,seconds,charged_subunits,host_earned_paise)
    VALUES($1,$2,$3,$4,$5,$6)`,
    [id, tick, mode, seconds, seconds * (mode === "video" ? 15 : 5), amount],
  );
  await credit("CALL", id, amount, at, `call:${id}:${tick}:earn`);
}
async function call() {
  const id = randomUUID();
  await owner.query(
    `INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,
    host_device_id,idempotency_key,room_name,ring_expires_at,state,connected_at,ended_at,end_reason,billing_mode)
    VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,now(),'ENDED',now()-interval '2 minutes',now(),'HUNG_UP','PAID_TEST')`,
    [
      id,
      caller,
      host,
      randomUUID(),
      randomUUID(),
      randomUUID(),
      randomUUID(),
      randomUUID(),
      `earnings-${id}`,
    ],
  );
  return id;
}
async function message(at: string) {
  const id = randomUUID();
  await owner.query(
    `INSERT INTO chat_messages(id,chat_id,sender_id,client_msg_id,seq,text,masked,request_hash)
    VALUES($1,$2,$3,$4,$5,'private message not returned',false,$6)`,
    [id, chat, caller, randomUUID(), ++sequence, "a".repeat(64)],
  );
  await credit("CHAT", id, 2, at, `message:${id}:earn`);
  return id;
}
before(async () => {
  const url = new URL(process.env.MIGRATE_DATABASE_URL!),
    runtime = new URL(process.env.DATABASE_URL!);
  if (!["localhost", "127.0.0.1"].includes(url.hostname))
    throw new Error("Local database required");
  admin = new Pool({ connectionString: url.toString() });
  await admin.query(`CREATE DATABASE ${databaseName} OWNER dilki_owner`);
  created = true;
  url.pathname = runtime.pathname = "/" + databaseName;
  owner = new Pool({ connectionString: url.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  const values = {
    ...process.env,
    APP_ENV: "test",
    DATABASE_URL: runtime.toString(),
    MIGRATE_DATABASE_URL: url.toString(),
    WALLET_ENABLED: "true",
    WALLET_PAID_ACCOUNTS: [caller, host, otherHost].join(","),
  };
  execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
    cwd: backendRoot,
    env: values,
    stdio: "pipe",
  });
  for (const [id, role, phone, name] of [
    [caller, "USER", "+919880000001", "Caller One"],
    [host, "HOST", "+919880000002", "Host One"],
    [otherHost, "HOST", "+919880000003", "Host Two"],
  ])
    await owner.query(
      `INSERT INTO users(id,phone_e164,phone_hash,role,nickname,onboarding_step,profile_completed_at,legal_acceptance_required)
      VALUES($1,$2,$3,$4,$5,'DONE',now(),false)`,
      [id, phone, createHash("sha256").update(id!).digest("hex"), role, name],
    );
  await owner.query(
    "UPDATE users SET avatar_preset_id='avatar-01' WHERE id=$1",
    [caller],
  );
  person = (await owner.query("SELECT * FROM users WHERE id=$1", [caller]))
    .rows[0];
  hostPerson = (await owner.query("SELECT * FROM users WHERE id=$1", [host]))
    .rows[0];
  otherPerson = (
    await owner.query("SELECT * FROM users WHERE id=$1", [otherHost])
  ).rows[0];
  db = new Database(new Environment(values));
  await db.$connect();
  wallet = new WalletService(db, new Environment(values), {} as WalletGateway);
  earnings = new HostEarningsService(wallet);
  pricing = (await wallet.pricing()).id;
  account = (await wallet.account(db, host, "EARNINGS", "INR_PAISE")).id;
  clearing = randomUUID();
  await owner.query(
    `INSERT INTO ledger_accounts(id,platform_key,realm,kind,unit) VALUES($1,'earnings-fixtures','TEST','CLEARING','INR_PAISE')`,
    [clearing],
  );
  await owner.query(
    `INSERT INTO chat_threads(id,user_id,host_id,state) VALUES($1,$2,$3,'ACCEPTED')`,
    [chat, caller, host],
  );
  await owner.query(
    "INSERT INTO chat_participants(chat_id,user_id) VALUES($1,$2),($1,$3)",
    [chat, caller, host],
  );
  mixed = await call();
  await callCredit(mixed, 1, "voice", 60, 120, "2026-12-04T10:00:00Z");
  await callCredit(mixed, 2, "video", 30, 180, "2026-12-04T10:00:01Z");
  const midnight = await call();
  await callCredit(midnight, 1, "voice", 60, 120, "2026-12-03T18:29:59Z");
  await callCredit(midnight, 2, "voice", 30, 60, "2026-12-03T18:30:00Z");
  await message("2026-12-04T11:00:00Z");
  for (const [days, amount] of [
    [3, 11],
    [10, 7],
    [45, 5],
    [125, 3],
  ])
    await credit(
      "ADJUSTMENT",
      randomUUID(),
      amount!,
      new Date(now.getTime() - days! * 86_400_000).toISOString(),
    );
  await credit(
    "ADJUSTMENT",
    randomUUID(),
    9990,
    "2026-12-04T12:00:00Z",
    randomUUID(),
    otherHost,
  );
});
after(async () => {
  await db?.$disconnect();
  await owner?.end();
  // Do not force-terminate clients whose disconnect is still draining.
  if (created) await admin.query(`DROP DATABASE ${databaseName}`);
  await admin?.end();
});

test("India calendar ranges include today and have exact midnight boundaries", () => {
  const midnight = new Date("2026-12-03T18:30:00Z");
  assert.equal(
    earningsBounds("today", midnight).from.toISOString(),
    "2026-12-03T18:30:00.000Z",
  );
  assert.equal(
    earningsBounds("yesterday", midnight).to.toISOString(),
    "2026-12-03T18:30:00.000Z",
  );
  for (const [range, days] of [
    ["7d", 7],
    ["30d", 30],
    ["90d", 90],
    ["year", 365],
  ] as const) {
    const bounds = earningsBounds(range, now);
    assert.equal(
      bounds.to.getTime() - bounds.from.getTime(),
      days * 86_400_000,
    );
  }
});
test("ledger earnings group call ticks, preserve mode/time and reveal no message contents", async () => {
  const result = await earnings.list(hostPerson, {}, now);
  assert.equal(result.summary.total_paise, 362);
  assert.equal(result.summary.voice_paise, 180);
  assert.equal(result.summary.video_paise, 180);
  assert.equal(result.summary.message_paise, 2);
  assert.equal(result.summary.call_count, 2);
  assert.equal(result.summary.message_count, 1);
  const call = result.items.find((entry) => entry.kind === "MIXED")!;
  assert.equal(call.amount_paise, 300);
  assert.equal(call.duration_seconds, 90);
  assert.equal(call.voice_seconds, 60);
  assert.equal(call.video_seconds, 30);
  assert.equal(call.credited_at, "2026-12-04T10:00:01.000Z");
  assert.equal(call.counterpart_name, "Caller One");
  assert.equal(
    call.counterpart_photo_url,
    `/calls/${mixed}/peer-photo?v=avatar-01`,
  );
  assert.equal(
    result.items.find((entry) => entry.kind === "MESSAGE")!
      .counterpart_photo_url,
    `/chats/${chat}/peer-photo?v=avatar-01`,
  );
  assert.equal(
    JSON.stringify(result).includes("private message not returned"),
    false,
  );
});
test("all six date ranges filter credits, not merely the displayed totals", async () => {
  for (const [range, total] of [
    ["today", 362],
    ["yesterday", 120],
    ["7d", 493],
    ["30d", 500],
    ["90d", 505],
    ["year", 508],
  ] as const) {
    const report = await earnings.list(hostPerson, { range }, now);
    assert.equal(report.summary.total_paise, total, range);
    assert.equal(
      report.items.reduce((sum, entry) => sum + entry.amount_paise, 0),
      total,
      range,
    );
  }
});
test("report reads only the signed-in admitted host and requires completed consent", async () => {
  assert.equal(
    (await earnings.list(otherPerson, {}, now)).summary.total_paise,
    9990,
  );
  await assert.rejects(earnings.list(person, {}, now), /WALLET_UNAVAILABLE/);
  await assert.rejects(
    earnings.list({ ...hostPerson, id: randomUUID() }, {}, now),
    /WALLET_UNAVAILABLE/,
  );
  await assert.rejects(
    earnings.list({ ...hostPerson, legal_acceptance_required: true }, {}, now),
    /LEGAL_ACCEPTANCE_REQUIRED/,
  );
});
test("stable cursor pagination stays scoped and excludes subsequent accruals", async () => {
  for (let i = 0; i < 33; i++) await message("2026-12-04T12:00:00Z");
  const first = await earnings.list(hostPerson, {}, now);
  assert.equal(first.items.length, 30);
  assert.ok(first.next_cursor);
  await callCredit(mixed, 3, "voice", 30, 60, "2026-12-04T15:01:00Z");
  const second = await earnings.list(
    hostPerson,
    { cursor: first.next_cursor! },
    new Date("2026-12-04T15:02:00Z"),
  );
  assert.deepEqual(first.summary, second.summary);
  const entries = [...first.items, ...second.items];
  assert.equal(new Set(entries.map((entry) => entry.id)).size, 36);
  assert.equal(
    entries.reduce((sum, entry) => sum + entry.amount_paise, 0),
    428,
  );
  assert.equal(second.next_cursor, null);
  await assert.rejects(
    earnings.list(hostPerson, { range: "7d", cursor: first.next_cursor! }, now),
    /VALIDATION_FAILED/,
  );
  await assert.rejects(
    earnings.list(otherPerson, { cursor: first.next_cursor! }, now),
    /VALIDATION_FAILED/,
  );
  await assert.rejects(
    earnings.list(hostPerson, { cursor: "invalid" }, now),
    /VALIDATION_FAILED/,
  );
});
