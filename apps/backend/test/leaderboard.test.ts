import "reflect-metadata";
import { before, after, beforeEach, test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID, createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import { resolve } from "node:path";
import { config } from "dotenv";
import { Pool } from "pg";
import { Database } from "../src/platform/database/prisma.service.js";
import {
  Environment,
  backendRoot,
} from "../src/platform/config/environment.js";
import type { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { WalletService } from "../src/modules/wallet/application/wallet.service.js";
import type { WalletGateway } from "../src/modules/wallet/infrastructure/razorpay-gateway.js";
import type { UserRecord } from "../src/modules/auth/application/ports.js";
import {
  GetHostLeaderboardUseCase,
  leaderboardBounds,
} from "../src/modules/leaderboard/application/get-host-leaderboard.use-case.js";
import { seedLegalSamples } from "../scripts/seed-legal-samples.js";
import { seedLeaderboardDemo } from "../scripts/seed-leaderboard-demo.js";
config({ path: resolve(backendRoot, ".env"), quiet: true });
const databaseName = `dilki_leaderboard_test_${process.pid}`,
  ids = Array.from({ length: 106 }, () => randomUUID()),
  caller = randomUUID();
const now = new Date("2026-12-06T12:00:00Z");
let admin: Pool,
  owner: Pool,
  db: Database,
  wallet: WalletService,
  board: GetHostLeaderboardUseCase,
  person: UserRecord,
  pricing: string,
  clearing: string,
  created = false;
const cache = new Map<string, string>();
let cacheDown = false;
const fake = {
  connect: async () => {
    if (cacheDown) throw Error("offline");
  },
  redis: {
    get: async (k: string) => cache.get(k) ?? null,
    set: async (k: string, v: string) => {
      cache.set(k, v);
    },
  },
} as unknown as ValkeyClient;
async function credit(
  id: string,
  amount: number,
  source = "CHAT",
  at = "2026-12-06T10:00:00Z",
  sourceId = randomUUID(),
  realm = "TEST",
) {
  let accountId: string,
    clearId = clearing;
  if (realm === "TEST")
    accountId = (await wallet.account(db, id, "EARNINGS", "INR_PAISE")).id;
  else {
    accountId = randomUUID();
    clearId = randomUUID();
    await owner.query(
      "INSERT INTO ledger_accounts(id,owner_id,realm,kind,unit) VALUES($1,$2,'LIVE','EARNINGS','INR_PAISE')",
      [accountId, id],
    );
    await owner.query(
      "INSERT INTO ledger_accounts(id,platform_key,realm,kind,unit) VALUES($1,$2,'LIVE','CLEARING','INR_PAISE')",
      [clearId, randomUUID()],
    );
  }
  const j = randomUUID(),
    connection = await owner.connect();
  try {
    await connection.query("BEGIN");
    await connection.query(
      "INSERT INTO ledger_journals(id,operation_key,realm,unit,source,source_id,pricing_version_id,created_at) VALUES($1::uuid,$1::text,$2,'INR_PAISE',$3,$4,$5,$6)",
      [j, realm, source, sourceId, pricing, at],
    );
    await connection.query(
      "INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES($1,$2,$3),($1,$4,$5)",
      [j, accountId, amount, clearId, -amount],
    );
    await connection.query(
      "UPDATE ledger_accounts SET balance=balance+$1 WHERE id=$2",
      [amount, accountId],
    );
    await connection.query("COMMIT");
  } catch (error) {
    await connection.query("ROLLBACK");
    throw error;
  } finally {
    connection.release();
  }
}
async function call(host: string, settled: boolean) {
  const id = randomUUID();
  await owner.query(
    `INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,host_device_id,idempotency_key,room_name,ring_expires_at,state,billing_mode,connected_at,ended_at,end_reason)
 VALUES($1::uuid,$2,$3,$4,$5,$6,$7,$8,$1::text,now(),'ENDED','PAID_TEST',now()-interval '2 minutes',now(),'HUNG_UP')`,
    [
      id,
      caller,
      host,
      randomUUID(),
      randomUUID(),
      randomUUID(),
      randomUUID(),
      randomUUID(),
    ],
  );
  await owner.query(
    "INSERT INTO call_billing_states(call_id,pricing_version_id,mode,settled_at) VALUES($1,$2,'voice',$3)",
    [id, pricing, settled ? "2026-12-06T10:00:00Z" : null],
  );
  return id;
}
before(async () => {
  const migration = new URL(process.env.MIGRATE_DATABASE_URL!),
    runtime = new URL(process.env.DATABASE_URL!);
  if (!["127.0.0.1", "localhost"].includes(migration.hostname))
    throw Error("local database required");
  admin = new Pool({ connectionString: migration.toString() });
  await admin.query(`CREATE DATABASE ${databaseName} OWNER dilki_owner`);
  created = true;
  migration.pathname = runtime.pathname = "/" + databaseName;
  owner = new Pool({ connectionString: migration.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  const values = {
    ...process.env,
    APP_ENV: "test",
    DATABASE_URL: runtime.toString(),
    MIGRATE_DATABASE_URL: migration.toString(),
    WALLET_ENABLED: "true",
    WALLET_PAID_ACCOUNTS: ids.join(","),
  };
  execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
    cwd: backendRoot,
    env: values,
    stdio: "pipe",
  });
  await seedLegalSamples(owner, "test");
  for (const [i, id] of [...ids, caller].entries()) {
    await owner.query(
      "INSERT INTO users(id,phone_e164,phone_hash,role,nickname,onboarding_step,profile_completed_at,legal_acceptance_required) VALUES($1,$2,$3,$4,$5,'DONE',now(),false)",
      [
        id,
        "+9198400" + String(i).padStart(5, "0"),
        createHash("sha256").update(id).digest("hex"),
        id === caller ? "USER" : "HOST",
        "Host " + i,
      ],
    );
    if (id === caller) continue;
    await owner.query(
      "INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash) SELECT $1,id,$2,'leaderboard-test' FROM legal_documents WHERE type IN ('terms','host_terms') AND published_at<=now() AND effective_date<=(now() AT TIME ZONE 'UTC')::date",
      [id, randomUUID()],
    );
    const asset = randomUUID(),
      challenge = randomUUID();
    await owner.query(
      "INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size) VALUES($1::uuid,$2,'HOST_VERIFICATION_VIDEO','APPROVED','video/mp4',1,$3,$1::text,$1::text,$3,1)",
      [asset, id, "a".repeat(64)],
    );
    await owner.query(
      "INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at) VALUES($1,$2,'en',ARRAY['one','two','three'],now())",
      [challenge, id],
    );
    await owner.query(
      "INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,status,decided_at,reviewer_id) VALUES($1,$2,$3,$4,'APPROVED',now(),'leaderboard-test')",
      [randomUUID(), id, asset, challenge],
    );
    await owner.query(
      "INSERT INTO host_profiles(user_id,languages,languages_confirmed_at,activated_at) VALUES($1,ARRAY['en'],now(),now())",
      [id],
    );
  }
  db = new Database(new Environment(values));
  await db.$connect();
  wallet = new WalletService(db, new Environment(values), {} as WalletGateway);
  pricing = (await wallet.pricing()).id;
  clearing = randomUUID();
  await owner.query(
    "INSERT INTO ledger_accounts(id,platform_key,realm,kind,unit) VALUES($1,'leaderboard-fixture','TEST','CLEARING','INR_PAISE')",
    [clearing],
  );
  person = (await owner.query("SELECT * FROM users WHERE id=$1", [ids[0]]))
    .rows[0];
  board = new GetHostLeaderboardUseCase(wallet, fake);
  await credit(ids[0]!, 1000);
  await credit(ids[1]!, 1000);
  await credit(ids[2]!, 1000);
  await credit(ids[0]!, 200, "CALL", undefined, await call(ids[0]!, true));
  await credit(ids[0]!, 60000, "CALL", undefined, await call(ids[0]!, false));
  await credit(ids[0]!, 50000, "ADJUSTMENT");
  await credit(ids[0]!, -100, "WITHDRAWAL");
  await credit(ids[0]!, 400, "CHAT", "2026-12-05T10:00:00Z");
  await credit(ids[0]!, 300, "CHAT", "2026-11-30T12:00:00Z");
  await credit(ids[0]!, 9999, "CHAT", "2026-12-06T18:30:00Z");
  await credit(ids[0]!, 8888, "CHAT", undefined, undefined, "LIVE");
});
beforeEach(() => {
  cache.clear();
  cacheDown = false;
});
after(async () => {
  await db?.$disconnect();
  await owner?.end();
  if (created) {
    for (let i = 0; i < 50; i++) {
      const n = (
        await admin.query(
          "SELECT count(*)::int n FROM pg_stat_activity WHERE datname=$1",
          [databaseName],
        )
      ).rows[0].n;
      if (!n) break;
      await new Promise((resolve) => setTimeout(resolve, 20));
    }
    await admin.query(`DROP DATABASE ${databaseName}`);
  }
  await admin?.end();
});
test("IST calendar periods use midnight, Monday and calendar-month boundaries", () => {
  for (const [period, from, to] of [
    ["DAILY", "2026-12-05T18:30:00.000Z", "2026-12-06T18:30:00.000Z"],
    ["WEEKLY", "2026-11-29T18:30:00.000Z", "2026-12-06T18:30:00.000Z"],
    ["MONTHLY", "2026-11-30T18:30:00.000Z", "2026-12-31T18:30:00.000Z"],
  ] as const) {
    const b = leaderboardBounds(period, now);
    assert.equal(b.from.toISOString(), from);
    assert.equal(b.to.toISOString(), to);
  }
  assert.equal(
    leaderboardBounds(
      "DAILY",
      new Date("2026-12-06T18:30:00Z"),
    ).from.toISOString(),
    "2026-12-06T18:30:00.000Z",
  );
  assert.throws(
    () => leaderboardBounds("BAD" as never, now),
    /VALIDATION_FAILED/,
  );
});
test("scores use settled service paise; active calls, withdrawals, adjustments and other realms do not count", async () => {
  const b = await board.execute(person, "DAILY", now);
  assert.equal(b.me.earnings_paise, 1200);
  assert.equal(b.me.rank, 1);
  assert.equal(b.entries.length, 3);
  assert.equal(
    (await board.execute(person, "WEEKLY", now)).me.earnings_paise,
    1900,
  );
  assert.equal(
    (await board.execute(person, "MONTHLY", now)).me.earnings_paise,
    1600,
  );
});
test("equal earnings share rank with stable identity ordering", async () => {
  const b = await board.execute(person, "DAILY", now);
  assert.deepEqual(
    b.entries.map((e) => e.rank),
    [1, 2, 2],
  );
  assert.deepEqual(
    b.entries.slice(1).map((e) => e.host_id),
    [ids[1], ids[2]].sort(),
  );
  const other = { ...person, id: ids[1]! };
  assert.equal(
    (await board.execute(other, "DAILY", now)).me.to_next_paise,
    201,
  );
});
test("local demo credits are labelled, balanced, idempotent and reversible without customer deductions", async () => {
  const spending = async () =>
    (
      await owner.query(
        "SELECT md5(COALESCE(string_agg(id::text||':'||balance::text||':'||reserved::text,',' ORDER BY id),'')) AS f FROM ledger_accounts WHERE kind='SPENDING'",
      )
    ).rows[0].f;
  const beforeSpending = await spending();
  const before = await wallet.earningsBalance(person.id);
  const preview = await seedLeaderboardDemo(wallet, { apply: false });
  assert.equal(preview.posted, 0);
  assert.deepEqual(await wallet.earningsBalance(person.id), before);
  const seeded = await seedLeaderboardDemo(wallet, { apply: true });
  const amount = seeded.credits.find(
    (host) => host.id === person.id,
  )!.amount_paise;
  assert.equal(seeded.posted, seeded.credits.length);
  assert.equal(
    (await wallet.earningsBalance(person.id)).available_paise,
    before.available_paise + amount,
  );
  assert.equal((await seedLeaderboardDemo(wallet, { apply: true })).posted, 0);
  const balances = await owner.query(
    "SELECT j.id,sum(l.amount)::text AS total FROM ledger_journals j JOIN ledger_lines l ON l.journal_id=j.id WHERE j.source='LOCAL_DEMO' GROUP BY j.id",
  );
  assert(balances.rows.every((row) => row.total === "0"));
  cache.clear();
  const liveAt = new Date(seeded.now.getTime() + 60_000);
  const liveBounds = leaderboardBounds("DAILY", liveAt);
  const seededBounds = leaderboardBounds("DAILY", seeded.now);
  const baseline = now >= liveBounds.from && now < liveBounds.to ? 1200 : 0;
  const seededInDay =
    seeded.now >= liveBounds.from && seeded.now < liveBounds.to ? amount : 0;
  const live = await board.execute(person, "DAILY", liveAt);
  assert.equal(live.me.earnings_paise, baseline + seededInDay);
  assert.equal(await spending(), beforeSpending);
  assert.equal(
    (
      await seedLeaderboardDemo(wallet, {
        apply: true,
        remove: true,
        date: seeded.date,
      })
    ).posted,
    seeded.credits.length,
  );
  assert.equal(
    (await wallet.earningsBalance(person.id)).available_paise,
    before.available_paise,
  );
  assert.equal(
    (
      await seedLeaderboardDemo(wallet, {
        apply: true,
        remove: true,
        date: seeded.date,
      })
    ).posted,
    0,
  );
  assert.equal(await spending(), beforeSpending);
  cache.clear();
  const restored = await board.execute(person, "DAILY", liveAt);
  assert.equal(restored.me.earnings_paise, baseline);
  assert.equal(
    seededBounds.from.toISOString(),
    leaderboardBounds("DAILY", seeded.now).from.toISOString(),
  );
  await assert.rejects(
    seedLeaderboardDemo(
      new WalletService(
        db,
        new Environment({
          ...wallet.env.values,
          APP_ENV: "test",
          WALLET_ENABLED: "false",
        }),
        wallet.gateway,
      ),
      { apply: true },
    ),
    /local\/test wallet/,
  );
});
test("cache refreshes after five minutes and remains useful during cache outages", async () => {
  const first = await board.execute(person, "DAILY", now);
  await credit(ids[3]!, 700);
  assert.equal(
    (await board.execute(person, "DAILY", new Date(now.getTime() + 60_000)))
      .entries.length,
    first.entries.length,
  );
  assert.equal(
    (await board.execute(person, "DAILY", new Date(now.getTime() + 300_000)))
      .entries.length,
    4,
  );
  cache.clear();
  cacheDown = true;
  assert.equal((await board.execute(person, "DAILY", now)).entries.length, 4);
});
test("visibility changes bypass cached scores and retain private own earnings", async () => {
  await board.execute(person, "DAILY", now);
  await board.setVisibility(person, false);
  try {
    const b = await board.execute(person, "DAILY", now);
    assert.equal(b.me.visible, false);
    assert.equal(b.me.rank, null);
    assert.equal(b.me.earnings_paise, 1200);
    assert(!b.entries.some((e) => e.host_id === person.id));
  } finally {
    await board.setVisibility(person, true);
  }
  assert(
    (await board.execute(person, "DAILY", now)).entries.some(
      (e) => e.host_id === person.id,
    ),
  );
});
test("suspension and changed legal eligibility remove cached hosts immediately", async () => {
  await board.execute(person, "DAILY", now);
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [
    ids[1],
  ]);
  try {
    assert(
      !(await board.execute(person, "DAILY", now)).entries.some(
        (e) => e.host_id === ids[1],
      ),
    );
  } finally {
    await owner.query("UPDATE users SET status='ACTIVE' WHERE id=$1", [ids[1]]);
  }
  await owner.query(
    "UPDATE users SET legal_acceptance_required=true WHERE id=$1",
    [person.id],
  );
  try {
    await assert.rejects(
      board.execute(person, "DAILY", now),
      /LEADERBOARD_UNAVAILABLE/,
    );
  } finally {
    await owner.query(
      "UPDATE users SET legal_acceptance_required=false WHERE id=$1",
      [person.id],
    );
  }
});
test("production hosts receive an explicit unavailable board without TEST scores or a retry error", async () => {
  const env = new Environment({
    ...wallet.env.values,
    APP_ENV: "production",
    WALLET_ENABLED: "false",
    WALLET_PROMOTIONS_ENABLED: "false",
    OTP_PROVIDER: "two_factor",
    TWOFACTOR_API_KEY: "unused-test-key",
    TWOFACTOR_BASE_URL: "https://2factor.in/API/V1",
    OTP_TEST_NUMBERS: "",
    APP_CHECK_MODE: "enforce",
    FIREBASE_PROJECT_ID: "test-project",
    TRUSTED_PROXY_CIDRS: "127.0.0.1/32",
  });
  const closed = new GetHostLeaderboardUseCase(
    new WalletService(db, env, wallet.gateway),
    fake,
  );
  const result = await closed.execute(person, "DAILY", now);
  assert.equal(result.available, false);
  assert.deepEqual(result.entries, []);
  assert.equal(result.me.earnings_paise, 0);
  assert.equal(result.me.rank, null);
});
test("caller admission, missing activation and malformed visibility are rejected", async () => {
  await assert.rejects(
    board.execute({ ...person, role: "USER" }, "DAILY", now),
    /LEADERBOARD_UNAVAILABLE/,
  );
  await assert.rejects(
    board.execute({ ...person, legal_acceptance_required: true }, "DAILY", now),
    /LEGAL_ACCEPTANCE_REQUIRED/,
  );
  await assert.rejects(
    board.execute({ ...person, id: caller }, "DAILY", now),
    /LEADERBOARD_UNAVAILABLE/,
  );
  await assert.rejects(
    board.setVisibility(person, 1 as never),
    /VALIDATION_FAILED/,
  );
});
test("top 100 retains the requesting host rank outside the public slice and does not write money", async () => {
  for (const [i, id] of ids.entries()) if (i > 3) await credit(id, 10000 + i);
  const fingerprint = async () =>
    (
      await owner.query(
        "SELECT md5(string_agg(id::text||':'||balance::text||':'||reserved::text,',' ORDER BY id)) f FROM ledger_accounts",
      )
    ).rows[0].f;
  const before = await fingerprint();
  const count = (await owner.query("SELECT count(*) n FROM ledger_journals"))
    .rows[0].n;
  const b = await board.execute(person, "DAILY", now);
  assert.equal(b.entries.length, 100);
  assert(b.me.rank! > 100);
  assert.equal(await fingerprint(), before);
  assert.equal(
    (await owner.query("SELECT count(*) n FROM ledger_journals")).rows[0].n,
    count,
  );
});
