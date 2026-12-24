import "reflect-metadata";
import { before, after, test, describe } from "node:test";
import assert from "node:assert/strict";
import { randomUUID, createHash, createHmac } from "node:crypto";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { setTimeout as delay } from "node:timers/promises";
import { resolve } from "node:path";
import { config } from "dotenv";
import { Pool } from "pg";
import {
  Environment,
  backendRoot,
} from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { WalletService } from "../src/modules/wallet/application/wallet.service.js";
import { UsageBilling } from "../src/modules/wallet/application/usage-billing.service.js";
import { HostEarningsService } from "../src/modules/wallet/application/host-earnings.service.js";
import { RazorpayGateway, WalletGatewayError } from "../src/modules/wallet/infrastructure/razorpay-gateway.js";
import type {
  GatewayOrder,
  GatewayPayment,
  WalletGateway,
} from "../src/modules/wallet/infrastructure/razorpay-gateway.js";
import type { UserRecord } from "../src/modules/auth/application/ports.js";
config({ path: resolve(backendRoot, ".env"), quiet: true });
const databaseName = `dilki_wallet_test_${process.pid}`;
const user = randomUUID(),
  host = randomUUID();
let admin: Pool,
  owner: Pool,
  db: Database,
  wallet: WalletService,
  usage: UsageBilling,
  person: UserRecord,
  created = false;
class FakeGateway implements WalletGateway {
  ready = true;
  publicKey = "rzp_test_fake";
  orders = new Map<string, GatewayOrder>();
  payments = new Map<string, GatewayPayment>();
  creates = 0;
  async createOrder(amount: number, currency: string, receipt: string) {
    this.creates++;
    const row = {
      id: "order_" + receipt,
      amount,
      currency,
      receipt,
      status: "created",
    };
    this.orders.set(row.id, row);
    return row;
  }
  async findOrder(receipt: string) {
    return [...this.orders.values()].find((x) => x.receipt === receipt) ?? null;
  }
  async getPayment(id: string) {
    const p = this.payments.get(id);
    if (!p) throw new Error("Missing payment");
    return p;
  }
  async getOrderPayments(id: string) {
    return [...this.payments.values()].filter((x) => x.order_id === id);
  }
  async capturePayment(id: string) {
    return this.getPayment(id);
  }
  verifySignature(_o: string, _p: string, s: string) {
    return s === "verified";
  }
  verifyWebhook(_b: Buffer, s: string) {
    return s === "verified";
  }
}
const gateway = new FakeGateway();
before(async () => {
  const url = new URL(process.env.MIGRATE_DATABASE_URL!),
    runtime = new URL(process.env.DATABASE_URL!);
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
    WALLET_PAID_ACCOUNTS: [user, host].join(","),
  };
  execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
    cwd: backendRoot,
    env: values,
    stdio: "pipe",
  });
  for (const [id, role, phone] of [
    [user, "USER", "+919887700001"],
    [host, "HOST", "+919887700002"],
  ]) {
    await owner.query(
      `INSERT INTO users(id,phone_e164,phone_hash,role,nickname,onboarding_step,profile_completed_at,legal_acceptance_required) VALUES($1,$2,$3,$4,'Wallet Test','DONE',now(),false)`,
      [id, phone, createHash("sha256").update(id).digest("hex"), role],
    );
  }
  person = (await owner.query("SELECT * FROM users WHERE id=$1", [user]))
    .rows[0];
  db = new Database(new Environment(values));
  await db.$connect();
  wallet = new WalletService(db, new Environment(values), gateway);
  usage = new UsageBilling(wallet);
});
after(async () => {
  await db?.$disconnect();
  await owner?.end();
  // Normal DROP waits for disconnected clients without terminating another role’s session.
  if (created) await admin.query(`DROP DATABASE ${databaseName}`);
  await admin?.end();
});
test("catalog has twelve exact packages and no provisional bonus", async () => {
  const c = await wallet.catalog(person);
  assert.equal(c.bundles.length, 12);
  assert.equal(c.subunits_per_diamond, 300);
  for (const b of c.bundles) {
    assert.equal(
      b.price.amount_minor,
      b.name === "Premium" ? b.diamonds - 100 : b.diamonds,
    );
    assert.equal(b.bonus_percent, 0);
  }
});

test('public TEST signup admits a newly created account without a UUID list and grants no starting funds', async () => {
  const env = new Environment({
    ...wallet.env.values,
    TEST_PUBLIC_ACCESS_ENABLED: 'true',
    TEST_TEAM_ACCESS_ENABLED: 'false',
    TEST_TEAM_PHONE_HASHES: '',
    OTP_PROVIDER: 'two_factor',
    TWOFACTOR_API_KEY: 'test-provider-key',
    TWOFACTOR_BASE_URL: 'https://2factor.in/API/V1',
    RAZORPAY_KEY_ID: 'rzp_test_publicdemo',
    RAZORPAY_KEY_SECRET: 'test-provider-secret',
    WALLET_PAID_ACCOUNTS: '',
    PAYOUTS_MODE: 'disabled',
  });
  const open = new WalletService(db, env, gateway);
  const fresh = await checkoutBuyer();
  assert.equal(open.accounts.size, 0);
  assert(open.admits(fresh.id));
  assert.equal(open.admits('invalid-account'), false);
  assert.equal((await open.catalog(fresh)).bundles.length, 12);
  assert.equal((await open.balance(fresh.id)).balance_subunits, 0);
  assert.equal((await owner.query('SELECT id FROM ledger_accounts WHERE owner_id=$1', [fresh.id])).rowCount, 0);
  const paused = new WalletService(db, new Environment({ ...env.values, WALLET_ENABLED: 'false' }), gateway);
  assert.equal(paused.admits(fresh.id), false);
  assert.throws(() => open.assertUser({ ...fresh, role: 'HOST' }), /WALLET_UNAVAILABLE/);
  assert.throws(() => open.assertUser({ ...fresh, status: 'SUSPENDED' }), /WALLET_UNAVAILABLE/);
});
test("capture callback races with reconciliation and credits exactly once", async () => {
  const bundle = (await wallet.catalog(person)).bundles[0]!;
  const key = randomUUID();
  const first = await wallet.createOrder(person, bundle.id, key),
    retry = await wallet.createOrder(person, bundle.id, key);
  assert.equal(first.order.id, retry.order.id);
  assert.equal(gateway.creates, 1);
  const payment: GatewayPayment = {
    id: "pay_capture1",
    order_id: first.checkout!.order_id,
    amount: bundle.price.amount_minor,
    currency: "INR",
    status: "captured",
    captured: true,
    amount_refunded: 0,
    refund_status: null,
    method: "upi",
  };
  gateway.payments.set(payment.id, payment);
  await assert.rejects(
    wallet.verifyOrder(person, first.order.id, payment.id, "unsigned"),
    /PAYMENT_SIGNATURE_INVALID/,
  );
  await Promise.all([
    wallet.verifyOrder(person, first.order.id, payment.id, "verified"),
    wallet.getOrder(person, first.order.id),
    wallet.verifyOrder(person, first.order.id, payment.id, "verified"),
  ]);
  assert.equal((await wallet.balance(user)).balance_subunits, bundle.diamonds);
  const count = await owner.query(
    `SELECT count(*)::int n FROM ledger_journals WHERE operation_key=$1`,
    ["recharge:" + first.order.id],
  );
  assert.equal(count.rows[0].n, 1);
  await assert.rejects(
    wallet.createOrder(
      person,
      (await wallet.catalog(person)).bundles[1]!.id,
      key,
    ),
    /IDEMPOTENCY_KEY_REUSED/,
  );
});
test("wrong owner, uncaptured and wrong amount cannot credit", async () => {
  const b = (await wallet.catalog(person)).bundles[1]!;
  const order = await wallet.createOrder(person, b.id, randomUUID());
  const p: GatewayPayment = {
    id: "pay_pending1",
    order_id: order.checkout!.order_id,
    amount: b.price.amount_minor,
    currency: "INR",
    status: "authorized",
    captured: false,
    amount_refunded: 0,
    refund_status: null,
    method: "card",
  };
  gateway.payments.set(p.id, p);
  const before = (await wallet.balance(user)).balance_subunits;
  await wallet.verifyOrder(person, order.order.id, p.id, "verified");
  assert.equal((await wallet.balance(user)).balance_subunits, before);
  await assert.rejects(
    wallet.getOrder({ ...person, id: host }, order.order.id),
    /PAYMENT_ORDER_NOT_FOUND/,
  );
  gateway.payments.set(p.id, {
    ...p,
    amount: p.amount + 1,
    captured: true,
    status: "captured",
  });
  await assert.rejects(
    wallet.verifyOrder(person, order.order.id, p.id, "verified"),
    /PAYMENT_EVIDENCE_MISMATCH/,
  );
});
test("atomic posting protects reserved funds and duplicate operations", async () => {
  const p = await wallet.pricing();
  const before = (await wallet.balance(user)).balance_subunits;
  await db.$transaction(async (tx) => {
    await wallet.post(
      tx,
      user,
      "SPENDING",
      "DIAMOND_SUBUNIT",
      100,
      "credit:test",
      "RECHARGE",
      "test",
      p.id,
    );
    await wallet.post(
      tx,
      user,
      "SPENDING",
      "DIAMOND_SUBUNIT",
      100,
      "credit:test",
      "RECHARGE",
      "test",
      p.id,
    );
  });
  assert.equal((await wallet.balance(user)).balance_subunits, before + 100);
  await db.$transaction(async (tx) => {
    const a = await wallet.account(
      tx,
      user,
      "SPENDING",
      "DIAMOND_SUBUNIT",
      true,
    );
    await tx.$executeRaw`UPDATE ledger_accounts SET reserved=balance,legacy_reserved=legacy_balance WHERE id=${a.id}::uuid`;
  });
  await assert.rejects(
    db.$transaction((tx) =>
      wallet.post(
        tx,
        user,
        "SPENDING",
        "DIAMOND_SUBUNIT",
        -1,
        "spend:held",
        "CHAT",
        "test",
        p.id,
      ),
    ),
    /WALLET_INSUFFICIENT_BALANCE/,
  );
  await db.$executeRaw`UPDATE ledger_accounts SET reserved=0,legacy_reserved=0 WHERE owner_id=${user}::uuid AND kind='SPENDING'`;
});
test("journals cannot mutate, accept late lines, or commit unbalanced entries", async () => {
  const result = await owner.query(
    `SELECT j.id,l.account_id FROM ledger_journals j JOIN ledger_lines l ON l.journal_id=j.id LIMIT 1`,
  );
  const row = result.rows[0];
  await assert.rejects(
    db.$executeRaw`UPDATE ledger_journals SET source='OTHER' WHERE id=${row.id}::uuid`,
  );
  await assert.rejects(
    db.$executeRaw`INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES(${row.id}::uuid,${row.account_id}::uuid,1)`,
  );
  await assert.rejects(
    db.$transaction(async (tx) => {
      await tx.$executeRaw`INSERT INTO ledger_journals(operation_key,realm,unit,source,source_id) VALUES(${randomUUID()},'TEST','DIAMOND_SUBUNIT','TEST','empty')`;
    }),
  );
});
test("daily global chat allowance and host accrual share one transaction", async () => {
  const p = await wallet.pricing();
  const chat = randomUUID();
  await owner.query(
    `INSERT INTO chat_threads(id,user_id,host_id,state) VALUES($1,$2,$3,'ACCEPTED')`,
    [chat, user, host],
  );
  await owner.query(
    `INSERT INTO chat_participants(chat_id,user_id) VALUES($1,$2),($1,$3)`,
    [chat, user, host],
  );
  const before = (await wallet.balance(user)).balance_subunits;
  for (let i = 0; i < 11; i++) {
    await db.$transaction(async (tx) => {
      const id = randomUUID();
      await tx.$executeRaw`INSERT INTO chat_messages(id,chat_id,sender_id,client_msg_id,seq,text,masked,request_hash) VALUES(${id}::uuid,${chat}::uuid,${user}::uuid,${randomUUID()}::uuid,${BigInt(i + 1)},'Hello',false,${"a".repeat(64)})`;
      await usage.chargeMessage(tx, user, host, id, false, p.id);
    });
  }
  assert.equal((await wallet.balance(user)).balance_subunits, before - 5);
  const earnings = await wallet.account(db, host, "EARNINGS", "INR_PAISE");
  assert.equal(earnings.balance, 0n);
  await db.$transaction(tx=>usage.delivered(tx,chat,host,11n));
  assert.equal((await wallet.account(db,host,"EARNINGS","INR_PAISE")).balance,2n);
  await db.$transaction(tx=>usage.delivered(tx,chat,host,11n));
  assert.equal((await wallet.account(db,host,"EARNINGS","INR_PAISE")).balance,2n);
  const rows = await owner.query(
    "SELECT reason,count(*)::int n FROM chat_message_billing GROUP BY reason",
  );
  assert.equal(rows.rows.find((x) => x.reason === "FREE_ALLOWANCE").n, 10);
  assert.equal(rows.rows.find((x) => x.reason === "PAID").n, 1);
});
test("webhook duplicates and conflicting event IDs cannot add a second credit", async () => {
  const row = (
    await owner.query(
      "SELECT * FROM wallet_purchase_orders WHERE state='SUCCEEDED' LIMIT 1",
    )
  ).rows[0];
  const body = Buffer.from(
    JSON.stringify({
      event: "payment.captured",
      payload: { payment: { entity: { order_id: row.provider_order_id } } },
    }),
  );
  const before = (await wallet.balance(user)).balance_subunits;
  await assert.rejects(
    wallet.webhook(body, "invalid", "evt_wrong"),
    /PAYMENT_SIGNATURE_INVALID/,
  );
  await Promise.all([
    wallet.webhook(body, "verified", "evt_capture"),
    wallet.webhook(body, "verified", "evt_capture"),
  ]);
  assert.equal((await wallet.balance(user)).balance_subunits, before);
  await assert.rejects(
    wallet.webhook(Buffer.from("{}"), "verified", "evt_capture"),
    /PAYMENT_EVENT_CONFLICT/,
  );
});
test("gateway HMAC binds exact raw bytes, stored order and payment ID", () => {
  const gateway = new RazorpayGateway(
    new Environment({
      ...process.env,
      APP_ENV: "test",
      RAZORPAY_KEY_ID: "rzp_test_fixture",
      RAZORPAY_KEY_SECRET: "fixture-key-secret",
      RAZORPAY_WEBHOOK_SECRET: "fixture-webhook-secret",
    }),
  );
  const body = Buffer.from('{ "event": "payment.captured" }');
  const signature = createHmac("sha256", "fixture-webhook-secret")
    .update(body)
    .digest("hex");
  assert.equal(gateway.verifyWebhook(body, signature), true);
  assert.equal(
    gateway.verifyWebhook(
      Buffer.from(JSON.stringify(JSON.parse(body.toString()))),
      signature,
    ),
    false,
  );
  const signed = createHmac("sha256", "fixture-key-secret")
    .update("order_fixture|pay_fixture")
    .digest("hex");
  assert.equal(
    gateway.verifySignature("order_fixture", "pay_fixture", signed),
    true,
  );
  assert.equal(
    gateway.verifySignature("order_foreign", "pay_fixture", signed),
    false,
  );
  assert.equal(
    gateway.verifySignature("order_fixture", "pay_foreign", signed),
    false,
  );
  assert.equal(
    gateway.verifySignature("order_fixture", "pay_fixture", "x"),
    false,
  );
});

let buyerSequence = 0;
async function checkoutBuyer(): Promise<UserRecord> {
  const id = randomUUID();
  await owner.query(
    `INSERT INTO users(id,phone_e164,phone_hash,role,nickname,onboarding_step,profile_completed_at,legal_acceptance_required)
    VALUES($1,$2,$3,'USER','Checkout Test','DONE',now(),false)`,
    [
      id,
      "+9198866" + String(++buyerSequence).padStart(5, "0"),
      createHash("sha256").update(id).digest("hex"),
    ],
  );
  wallet.accounts.add(id);
  return (await owner.query("SELECT * FROM users WHERE id=$1", [id])).rows[0];
}
async function leaseExpired(id: string) {
  await owner.query(
    "UPDATE wallet_purchase_orders SET checkout_expires_at=now()-interval '1 second' WHERE id=$1",
    [id],
  );
}
test('late captures after erasure enter review without crediting an unusable wallet', async () => {
  const buyer = await checkoutBuyer(), bundle = (await wallet.catalog(buyer)).bundles[0]!;
  const order = await wallet.createOrder(buyer, bundle.id, randomUUID());
  await owner.query("UPDATE users SET status='DELETING' WHERE id=$1",[buyer.id]);
  await owner.query("INSERT INTO account_deletion_requests(user_id,requested_at,delete_at) VALUES($1,now()-interval '15 days',now()-interval '1 day')",[buyer.id]);
  assert.equal((await db.$queryRaw<{done:boolean}[]>`SELECT finalize_account_deletion(${buyer.id}::uuid) done`)[0]!.done,true);
  const payment=checkoutPayment('pay_closedaccount',order.checkout!.order_id,order.checkout!.amount);
  gateway.payments.set(payment.id,payment);
  await wallet.verifyOrder(buyer,order.order.id,payment.id,'verified');
  await wallet.verifyOrder(buyer,order.order.id,payment.id,'verified');
  const row=(await owner.query('SELECT state,review_reason,provider_payment_id FROM wallet_purchase_orders WHERE id=$1',[order.order.id])).rows[0];
  assert.equal(row.state,'REVIEW');assert.equal(row.review_reason,'ACCOUNT_CLOSED');assert.equal(row.provider_payment_id,payment.id);
  assert.equal((await wallet.balance(buyer.id)).balance_subunits,0);
  assert.equal((await owner.query('SELECT count(*)::int n FROM ledger_journals WHERE operation_key=$1',['recharge:'+order.order.id])).rows[0].n,0);
  const pricingId = (await wallet.pricing()).id;
  await assert.rejects(db.$transaction(tx=>wallet.post(tx,buyer.id,'SPENDING','DIAMOND_SUBUNIT',300,randomUUID(),'ADJUSTMENT',buyer.id,pricingId)),/WALLET_FROZEN/);
});

test('concurrent capture and due erasure preserve payment evidence without posting diamonds', async () => {
  const buyer=await checkoutBuyer(),bundle=(await wallet.catalog(buyer)).bundles[0]!;
  const order=await wallet.createOrder(buyer,bundle.id,randomUUID());
  await owner.query("UPDATE users SET status='DELETING' WHERE id=$1",[buyer.id]);
  await owner.query("INSERT INTO account_deletion_requests(user_id,requested_at,delete_at) VALUES($1,now()-interval '15 days',now()-interval '1 day')",[buyer.id]);
  const payment=checkoutPayment('pay_racingclosure',order.checkout!.order_id,order.checkout!.amount);
  gateway.payments.set(payment.id,payment);
  await Promise.all([
    wallet.verifyOrder(buyer,order.order.id,payment.id,'verified'),
    db.$queryRaw`SELECT finalize_account_deletion(${buyer.id}::uuid)`,
  ]);
  assert.equal((await owner.query('SELECT status FROM users WHERE id=$1',[buyer.id])).rows[0].status,'DELETED');
  const closed=(await owner.query('SELECT state,review_reason FROM wallet_purchase_orders WHERE id=$1',[order.order.id])).rows[0];
  assert.equal(closed.state,'REVIEW');assert.equal(closed.review_reason,'ACCOUNT_CLOSED');
  assert.equal((await wallet.balance(buyer.id)).balance_subunits,0);
});

function checkoutPayment(
  id: string,
  provider: string,
  amount: number,
  status = "captured",
): GatewayPayment {
  return {
    id,
    order_id: provider,
    amount,
    currency: "INR",
    status,
    captured: status === "captured",
    amount_refunded: 0,
    refund_status: null,
    method: "upi",
  };
}
test("five expired checkouts do not block a new plan, and reopening a request renews its original order", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[0]!,
    keys: string[] = [],
    ids: string[] = [];
  for (let i = 0; i < 5; i++) {
    const key = randomUUID();
    keys.push(key);
    ids.push((await wallet.createOrder(buyer, bundle.id, key)).order.id);
  }
  await assert.rejects(
    wallet.createOrder(buyer, bundle.id, randomUUID()),
    /WALLET_CHECKOUT_LIMIT/,
  );
  for (const id of ids) await leaseExpired(id);
  await owner.query(
    "UPDATE wallet_purchase_orders SET created_at=now()-interval '2 days' WHERE id=$1",
    [ids[0]],
  );
  const fresh = await wallet.createOrder(buyer, bundle.id, randomUUID());
  assert.ok(!ids.includes(fresh.order.id));
  const before = gateway.creates,
    resumed = await wallet.createOrder(buyer, bundle.id, keys[0]!);
  assert.equal(resumed.order.id, ids[0]);
  assert.equal(gateway.creates, before);
  const [renewed] = (
    await owner.query(
      "SELECT checkout_expires_at>now() AS active FROM wallet_purchase_orders WHERE id=$1",
      [ids[0]],
    )
  ).rows;
  assert.equal(renewed.active, true);
  for (let i = 0; i < 3; i++)
    await wallet.createOrder(buyer, bundle.id, randomUUID());
  await assert.rejects(
    wallet.createOrder(buyer, bundle.id, randomUUID()),
    /WALLET_CHECKOUT_LIMIT/,
  );
});
test("dismissing an unpaid checkout releases its slot, preserves evidence and accepts one late capture", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[0]!;
  const order = await wallet.createOrder(buyer, bundle.id, randomUUID());
  await assert.rejects(
    wallet.closeCheckout(person, order.order.id),
    /PAYMENT_ORDER_NOT_FOUND/,
  );
  const closed = await wallet.closeCheckout(buyer, order.order.id);
  assert.equal(closed.order.status, "FAILED");
  assert.equal(closed.order.checkout_incomplete, true);
  assert.equal(closed.order.failure_reason, "TIMEOUT");
  const closedHistory = await wallet.listTransactions(buyer, {
    tab: "purchases",
    status: "FAILED",
  });
  assert.ok(closedHistory.items.some((item) => item.id === order.order.id));
  assert.equal(
    (
      await wallet.listTransactions(buyer, {
        tab: "purchases",
        status: "PENDING",
      })
    ).items.length,
    0,
  );
  await wallet.closeCheckout(buyer, order.order.id);
  const [released] = (
    await owner.query(
      "SELECT state,checkout_expires_at<=now() AS released FROM wallet_purchase_orders WHERE id=$1",
      [order.order.id],
    )
  ).rows;
  assert.equal(released.state, "PENDING");
  assert.equal(released.released, true);
  assert.equal((await wallet.balance(buyer.id)).balance_subunits, 0);
  const payment = checkoutPayment(
    "pay_late" + randomUUID().replaceAll("-", ""),
    order.checkout!.order_id,
    bundle.price.amount_minor,
  );
  gateway.payments.set(payment.id, payment);
  await Promise.all([
    wallet.verifyOrder(buyer, order.order.id, payment.id, "verified"),
    wallet.getOrder(buyer, order.order.id),
  ]);
  assert.equal(
    (await wallet.balance(buyer.id)).balance_subunits,
    bundle.diamonds,
  );
  assert.equal(
    (await wallet.getOrder(buyer, order.order.id)).order.status,
    "SUCCEEDED",
  );
});
test("bank-pending payments remain protected after checkout expiry or client dismissal", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[0]!;
  for (let i = 0; i < 5; i++) {
    const order = await wallet.createOrder(buyer, bundle.id, randomUUID());
    const payment = checkoutPayment(
      "pay_wait" + randomUUID().replaceAll("-", ""),
      order.checkout!.order_id,
      bundle.price.amount_minor,
      "authorized",
    );
    gateway.payments.set(payment.id, payment);
    await leaseExpired(order.order.id);
    const bankPending = await wallet.closeCheckout(buyer, order.order.id);
    assert.equal(bankPending.order.status, "PENDING");
    assert.equal(bankPending.order.checkout_incomplete, false);
  }
  await assert.rejects(
    wallet.createOrder(buyer, bundle.id, randomUUID()),
    /WALLET_CHECKOUT_LIMIT/,
  );
  assert.equal((await wallet.balance(buyer.id)).balance_subunits, 0);
});
test("different purchase keys serialize the five-checkout cap and settled credits retain the daily amount cap", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[0]!;
  const attempts = await Promise.allSettled(
    Array.from({ length: 6 }, () =>
      wallet.createOrder(buyer, bundle.id, randomUUID()),
    ),
  );
  assert.equal(attempts.filter((a) => a.status === "fulfilled").length, 5);
  const rejected = attempts.find((a) => a.status === "rejected");
  assert.match(
    String((rejected as PromiseRejectedResult).reason),
    /WALLET_CHECKOUT_LIMIT/,
  );
  const spender = await checkoutBuyer(),
    expensive = (await wallet.catalog(spender)).bundles.at(-1)!;
  const order = await wallet.createOrder(spender, expensive.id, randomUUID());
  await owner.query(
    "UPDATE wallet_purchase_orders SET created_at=now()-interval '2 days' WHERE id=$1",
    [order.order.id],
  );
  const payment = checkoutPayment(
    "pay_budget" + randomUUID().replaceAll("-", ""),
    order.checkout!.order_id,
    expensive.price.amount_minor,
  );
  gateway.payments.set(payment.id, payment);
  await wallet.verifyOrder(spender, order.order.id, payment.id, "verified");
  await assert.rejects(
    wallet.createOrder(spender, expensive.id, randomUUID()),
    /WALLET_RECHARGE_LIMIT/,
  );
});

test("failed attempts and expired unpaid orders show failure, while later bank confirmation still wins", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[0]!;
  const expired = await wallet.createOrder(buyer, bundle.id, randomUUID());
  await leaseExpired(expired.order.id);
  const timeout = await wallet.getOrder(buyer, expired.order.id);
  assert.equal(timeout.order.status, "FAILED");
  assert.equal(timeout.order.checkout_incomplete, true);
  assert.equal((await wallet.listOrders(buyer)).items[0]!.status, "FAILED");
  const order = await wallet.createOrder(buyer, bundle.id, randomUUID());
  const failed = checkoutPayment(
    "pay_failure" + randomUUID().replaceAll("-", ""),
    order.checkout!.order_id,
    bundle.price.amount_minor,
    "failed",
  );
  gateway.payments.set(failed.id, failed);
  const decline = await wallet.getOrder(buyer, order.order.id);
  assert.equal(decline.order.status, "FAILED");
  assert.equal(decline.order.failure_reason, "DECLINED");
  assert.equal(decline.order.checkout_incomplete, false);
  const authorized = checkoutPayment(
    "pay_later" + randomUUID().replaceAll("-", ""),
    order.checkout!.order_id,
    bundle.price.amount_minor,
    "authorized",
  );
  gateway.payments.set(authorized.id, authorized);
  assert.equal(
    (await wallet.getOrder(buyer, order.order.id)).order.status,
    "PENDING",
  );
  gateway.payments.set(authorized.id, {
    ...authorized,
    status: "captured",
    captured: true,
  });
  assert.equal(
    (await wallet.getOrder(buyer, order.order.id)).order.status,
    "SUCCEEDED",
  );
  assert.equal(
    (await wallet.balance(buyer.id)).balance_subunits,
    bundle.diamonds,
  );
});

describe('wallet promotions and review regressions', () => {
  let previousPromotionFlag: string | undefined;
  before(() => { previousPromotionFlag=wallet.env.values.WALLET_PROMOTIONS_ENABLED; wallet.env.values.WALLET_PROMOTIONS_ENABLED='true'; });
  after(() => { if(previousPromotionFlag===undefined) delete wallet.env.values.WALLET_PROMOTIONS_ENABLED; else wallet.env.values.WALLET_PROMOTIONS_ENABLED=previousPromotionFlag; });
test("promotion previews preserve paise and subunits without granting money, and legacy purchases still work", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[1]!;
  const offer = await wallet.promotions.offer(buyer.id);
  assert.equal(offer.offer?.kind, "FIRST_RECHARGE");
  assert.equal(offer.offer?.price.amount_minor, 14155);
  assert.equal(offer.offer?.diamonds, 14900);
  const quote = await wallet.promotions.quote(buyer.id, bundle.id);
  assert.equal(quote.quote.price.amount_minor, 14155);
  assert.equal(quote.quote.diamonds, 14900);
  assert.equal((await wallet.balance(buyer.id)).balance_subunits, 0);
  assert.equal((await wallet.promotions.rewards(buyer.id)).items.length, 0);
});
test("one free India-day spin across concurrent devices, stable replay and exact shown segment", async () => {
  const buyer = await checkoutBuyer(),
    wheel = (await wallet.promotions.wheel(buyer.id)).wheel,
    key = randomUUID();
  assert.deepEqual(wheel.segments, [2, 3, 4, 5, 7, 10]);
  assert.equal(wheel.spins_left, 1);
  await assert.rejects(
    wallet.promotions.spin(buyer.id, randomUUID(), randomUUID()),
    /SPIN_CAMPAIGN_CHANGED/,
  );
  const attempts = await Promise.allSettled(
    [key, ...Array.from({ length: 4 }, () => randomUUID())].map((k) =>
      wallet.promotions.spin(buyer.id, wheel.version, k),
    ),
  );
  assert.equal(attempts.filter((a) => a.status === "fulfilled").length, 1);
  const winner = attempts.find(
    (a) => a.status === "fulfilled",
  ) as PromiseFulfilledResult<
    Awaited<ReturnType<typeof wallet.promotions.spin>>
  >;
  assert.ok(wheel.segments.includes(winner.value.prize.discount_percent));
  assert.equal(
    winner.value.prize.segment_id,
    String(winner.value.prize.discount_percent),
  );
  const stored = (
    await owner.query(
      "SELECT idempotency_key FROM wallet_spin_attempts WHERE user_id=$1",
      [buyer.id],
    )
  ).rows[0];
  assert.equal(
    (
      await wallet.promotions.spin(
        buyer.id,
        wheel.version,
        stored.idempotency_key,
      )
    ).prize.id,
    winner.value.prize.id,
  );
  assert.equal((await wallet.promotions.wheel(buyer.id)).wheel.spins_left, 0);
  assert.equal((await wallet.balance(buyer.id)).balance_subunits, 0);
});
test("a discounted captured recharge credits full package once and consumes one grant", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[1]!;
  const { quote } = await wallet.promotions.quote(buyer.id, bundle.id),
    key = randomUUID();
  const created = await wallet.createOrder(buyer, "", key, quote.id);
  assert.equal(created.checkout!.amount, 14155);
  const g = (
    await owner.query(
      "SELECT * FROM wallet_promotion_grants WHERE user_id=$1",
      [buyer.id],
    )
  ).rows[0];
  assert.equal(g.bound_order_id, created.order.id);
  await wallet.closeCheckout(buyer, created.order.id);
  const replay = await wallet.createOrder(buyer, "", randomUUID(), quote.id);
  assert.equal(replay.order.id, created.order.id);
  const p = checkoutPayment(
    "pay_promo" + randomUUID().replaceAll("-", ""),
    created.checkout!.order_id,
    14155,
  );
  gateway.payments.set(p.id, p);
  await Promise.all([
    wallet.verifyOrder(buyer, created.order.id, p.id, "verified"),
    wallet.getOrder(buyer, created.order.id),
  ]);
  assert.equal((await wallet.balance(buyer.id)).balance_subunits, 14900);
  assert.equal(
    (
      await owner.query(
        "SELECT used_discount_paise::text FROM wallet_promotion_grants WHERE id=$1",
        [g.id],
      )
    ).rows[0].used_discount_paise,
    "745",
  );
  assert.equal(
    (await wallet.promotions.offer(buyer.id)).offer?.kind,
    "RECHARGE_REMINDER",
  );
});
test("quotes cannot be stolen, altered, reused after expiry or raced for two welcome orders", async () => {
  const buyer = await checkoutBuyer(),
    other = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[0]!;
  const q1 = (await wallet.promotions.quote(buyer.id, bundle.id)).quote,
    q2 = (await wallet.promotions.quote(buyer.id, bundle.id)).quote;
  await assert.rejects(
    wallet.createOrder(other, "", randomUUID(), q1.id),
    /QUOTE_NOT_FOUND/,
  );
  const results = await Promise.allSettled(
    [q1, q2].map((q) => wallet.createOrder(buyer, "", randomUUID(), q.id)),
  );
  assert.equal(results.filter((r) => r.status === "fulfilled").length, 1);
  assert.equal(results.filter((r) => r.status === "rejected").length, 1);
  const expired = (await wallet.promotions.quote(other.id, bundle.id)).quote;
  await owner.query(
    "UPDATE wallet_recharge_quotes SET expires_at=now()-interval '1 second' WHERE id=$1",
    [expired.id],
  );
  await assert.rejects(
    wallet.createOrder(other, "", randomUUID(), expired.id),
    /QUOTE_EXPIRED/,
  );
});
test("discount caps, ownership, India reset and exhausted budget are enforced before spin award", async () => {
  const buyer = await checkoutBuyer(),
    other = await checkoutBuyer(),
    wheel = (await wallet.promotions.wheel(buyer.id)).wheel;
  const prize = (
    await wallet.promotions.spin(buyer.id, wheel.version, randomUUID())
  ).prize;
  const big = (await wallet.catalog(buyer)).bundles.at(-1)!;
  const quote = (await wallet.promotions.quote(buyer.id, big.id, prize.id))
    .quote;
  assert.equal(quote.discount_paise, 2000);
  assert.equal(quote.price.amount_minor, big.price.amount_minor - 2000);
  await assert.rejects(
    wallet.promotions.quote(other.id, big.id, prize.id),
    /PROMOTION_UNAVAILABLE/,
  );
  const [c] = (
    await owner.query("SELECT * FROM wallet_promotion_campaigns WHERE id=$1", [
      wheel.version,
    ])
  ).rows;
  await owner.query(
    "ALTER TABLE wallet_promotion_campaigns DISABLE TRIGGER wallet_campaign_immutable",
  );
  await owner.query(
    "UPDATE wallet_promotion_campaigns SET daily_budget_paise=2000 WHERE id=$1",
    [c.id],
  );
  await owner.query(
    "ALTER TABLE wallet_promotion_campaigns ENABLE TRIGGER wallet_campaign_immutable",
  );
  await assert.rejects(
    wallet.promotions.spin(other.id, wheel.version, randomUUID()),
    /PROMOTION_BUDGET_EXHAUSTED/,
  );
  assert.equal((await wallet.promotions.wheel(other.id)).wheel.spins_left, 0);
  await owner.query(
    "ALTER TABLE wallet_promotion_campaigns DISABLE TRIGGER wallet_campaign_immutable",
  );
  await owner.query(
    "UPDATE wallet_promotion_campaigns SET daily_budget_paise=$1 WHERE id=$2",
    [c.daily_budget_paise, c.id],
  );
  await owner.query(
    "ALTER TABLE wallet_promotion_campaigns ENABLE TRIGGER wallet_campaign_immutable",
  );
});

test("expired bound rewards resume their original order during a campaign pause and credit one late capture", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[1]!;
  const { quote } = await wallet.promotions.quote(buyer.id, bundle.id);
  const order = await wallet.createOrder(buyer, "", randomUUID(), quote.id);
  await wallet.closeCheckout(buyer, order.order.id);
  await owner.query(
    "UPDATE wallet_recharge_quotes SET expires_at=now()-interval '1 hour' WHERE id=$1",
    [quote.id],
  );
  await owner.query(
    "ALTER TABLE wallet_promotion_grants DISABLE TRIGGER wallet_grant_immutable",
  );
  await owner.query(
    "UPDATE wallet_promotion_grants SET expires_at=now()-interval '1 hour' WHERE bound_order_id=$1",
    [order.order.id],
  );
  await owner.query(
    "ALTER TABLE wallet_promotion_grants ENABLE TRIGGER wallet_grant_immutable",
  );
  await owner.query(
    "UPDATE wallet_promotion_campaigns SET paused=true WHERE kind='WELCOME'",
  );
  try {
    const resume = await wallet.createOrder(buyer, "", randomUUID(), quote.id);
    assert.equal(resume.order.id, order.order.id);
    assert.equal(resume.checkout!.amount, 14155);
    assert.equal(
      (await wallet.promotions.offer(buyer.id)).offer?.resume_quote_id,
      quote.id,
    );
    const p = checkoutPayment(
      "pay_latepromo" + randomUUID().replaceAll("-", ""),
      order.checkout!.order_id,
      14155,
    );
    gateway.payments.set(p.id, p);
    await Promise.all([
      wallet.verifyOrder(buyer, order.order.id, p.id, "verified"),
      wallet.getOrder(buyer, order.order.id),
    ]);
    assert.equal((await wallet.balance(buyer.id)).balance_subunits, 14900);
  } finally {
    await owner.query(
      "UPDATE wallet_promotion_campaigns SET paused=false WHERE kind='WELCOME'",
    );
  }
});
test("a definitive provider rejection releases only an order that never got a provider identity", async () => {
  const buyer = await checkoutBuyer(),
    bundle = (await wallet.catalog(buyer)).bundles[0]!;
  const { quote } = await wallet.promotions.quote(buyer.id, bundle.id),
    original = gateway.createOrder;
  gateway.createOrder = async () => {
    throw new WalletGatewayError("REJECTED");
  };
  try {
    const failed = await wallet.createOrder(buyer, "", randomUUID(), quote.id);
    assert.equal(failed.order.status, "FAILED");
  } finally {
    gateway.createOrder = original;
  }
  const grant = (
    await owner.query(
      "SELECT * FROM wallet_promotion_grants WHERE user_id=$1",
      [buyer.id],
    )
  ).rows[0];
  assert.equal(grant.bound_order_id, null);
  const again = (await wallet.promotions.quote(buyer.id, bundle.id)).quote;
  const order = await wallet.createOrder(buyer, "", randomUUID(), again.id);
  assert.equal(order.checkout!.amount, 5890);
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int AS n FROM wallet_promotion_grants WHERE user_id=$1",
        [buyer.id],
      )
    ).rows[0].n,
    1,
  );
});
test("runtime cannot rewrite campaigns, spin evidence, quotes or grant benefits", async () => {
  const buyer = await checkoutBuyer(),
    wheel = (await wallet.promotions.wheel(buyer.id)).wheel;
  const prize = (
    await wallet.promotions.spin(buyer.id, wheel.version, randomUUID())
  ).prize;
  await assert.rejects(
    db.$executeRaw`UPDATE wallet_promotion_campaigns SET active=false WHERE id=${wheel.version}::uuid`,
  );
  await assert.rejects(
    db.$executeRaw`DELETE FROM wallet_spin_attempts WHERE user_id=${buyer.id}::uuid`,
  );
  await assert.rejects(
    db.$executeRaw`UPDATE wallet_promotion_grants SET percent=99 WHERE id=${prize.id}::uuid`,
    /IMMUTABLE_REWARD/,
  );
  const quote = (
    await wallet.promotions.quote(
      buyer.id,
      (await wallet.catalog(buyer)).bundles[0]!.id,
    )
  ).quote;
  await assert.rejects(
    db.$executeRaw`UPDATE wallet_recharge_quotes SET payable_paise=100 WHERE id=${quote.id}::uuid`,
  );
});
test("daily entitlement resets at India midnight and campaign version changes cannot add a same-day spin", async () => {
  const buyer = await checkoutBuyer(),
    wheel = (await wallet.promotions.wheel(buyer.id)).wheel;
  assert.equal(new Date(wheel.reset_at).getUTCHours(), 18);
  assert.equal(new Date(wheel.reset_at).getUTCMinutes(), 30);
  await wallet.promotions.spin(buyer.id, wheel.version, randomUUID());
  await assert.rejects(
    wallet.promotions.spin(buyer.id, wheel.version, randomUUID()),
    /SPIN_USED/,
  );
  await owner.query(
    "UPDATE wallet_spin_attempts SET india_date=india_date-1 WHERE user_id=$1",
    [buyer.id],
  );
  assert.equal((await wallet.promotions.wheel(buyer.id)).wheel.spins_left, 1);
  await wallet.promotions.spin(buyer.id, wheel.version, randomUUID());
  assert.equal((await wallet.promotions.wheel(buyer.id)).wheel.spins_left, 0);
});

test('disabled balance reads never open TEST ledger accounts', async () => {
  const buyer = await checkoutBuyer(), prior = wallet.env.values.WALLET_ENABLED;
  try {
    wallet.env.values.WALLET_ENABLED = 'false';
    assert.equal((await wallet.balance(buyer.id)).balance_subunits, 0);
    assert.equal((await owner.query('SELECT count(*)::int n FROM ledger_accounts WHERE owner_id=$1', [buyer.id])).rows[0].n, 0);
  } finally { wallet.env.values.WALLET_ENABLED = prior; }
});
test('workers cannot claim an untouched first provider creation', async () => {
  const buyer = await checkoutBuyer(), bundle = (await wallet.catalog(buyer)).bundles[0]!, id = randomUUID(), key = randomUUID();
  await owner.query(`INSERT INTO wallet_purchase_orders(id,user_id,pricing_version_id,bundle_id,idempotency_key,request_hash,amount_paise,credited_subunits,currency,bundle_name,reconcile_at)
    VALUES($1,$2,(SELECT pricing_version_id FROM wallet_bundles WHERE id=$3),$3,$4,$5,$6,$7,'INR','Untouched request',now()-interval '1 day')`,
    [id,buyer.id,bundle.id,key,createHash('sha256').update(bundle.id).digest('hex'),bundle.price.amount_minor,bundle.diamonds]);
  const creates = gateway.creates;
  await wallet.reconcilePending();
  assert.equal(gateway.creates, creates);
  assert.equal((await owner.query('SELECT create_started_at FROM wallet_purchase_orders WHERE id=$1',[id])).rows[0].create_started_at, null);
  const result = await wallet.createOrder(buyer,bundle.id,key);
  assert(result.checkout);
  assert.equal(result.order.id,id);
  assert.equal(gateway.creates,creates+1);
});
test('a rejected receipt lookup cannot fail an uncertain creation or release its reward', async t => {
  const buyer=await checkoutBuyer(), bundle=(await wallet.catalog(buyer)).bundles[1]!;
  const {quote}=await wallet.promotions.quote(buyer.id,bundle.id);
  const create=t.mock.method(gateway,'createOrder',async()=>{throw new WalletGatewayError('UNCERTAIN');});
  const original=await wallet.createOrder(buyer,'',randomUUID(),quote.id);
  create.mock.restore();
  const lookup=t.mock.method(gateway,'findOrder',async()=>{throw new WalletGatewayError('REJECTED');});
  await wallet.getOrder(buyer,original.order.id);
  lookup.mock.restore();
  const stored=(await owner.query('SELECT state FROM wallet_purchase_orders WHERE id=$1',[original.order.id])).rows[0];
  assert.equal(stored.state,'CREATING');
  assert.equal((await owner.query('SELECT bound_order_id FROM wallet_promotion_grants WHERE user_id=$1',[buyer.id])).rows[0].bound_order_id,original.order.id);
  const provider={id:'order_late'+randomUUID().replaceAll('-',''),amount:quote.price.amount_minor,currency:'INR',receipt:original.order.id.replaceAll('-',''),status:'created'};
  gateway.orders.set(provider.id,provider);
  const payment=checkoutPayment('pay_late'+randomUUID().replaceAll('-',''),provider.id,provider.amount);
  gateway.payments.set(payment.id,payment);
  assert.equal((await wallet.getOrder(buyer,original.order.id)).order.status,'SUCCEEDED');
  assert.equal((await wallet.balance(buyer.id)).balance_subunits,bundle.diamonds);
});
test('provider order mismatches become durable review records',async t=>{
  const buyer=await checkoutBuyer(), bundle=(await wallet.catalog(buyer)).bundles[0]!;
  t.mock.method(gateway,'createOrder',async(amount:number,currency:string,receipt:string)=>({id:'order_mismatch',amount:amount+1,currency,receipt,status:'created'}));
  await assert.rejects(wallet.createOrder(buyer,bundle.id,randomUUID()),/PAYMENT_ORDER_REVIEW_REQUIRED/);
  const row=(await owner.query('SELECT state,review_reason FROM wallet_purchase_orders WHERE user_id=$1',[buyer.id])).rows[0];
  assert.deepEqual(row,{state:'REVIEW',review_reason:'PROVIDER_ORDER_MISMATCH'});
});
test('resuming a dismissed promotion still enforces checkout admission limits',async()=>{
  const buyer=await checkoutBuyer(), bundle=(await wallet.catalog(buyer)).bundles[0]!;
  const {quote}=await wallet.promotions.quote(buyer.id,bundle.id);
  const original=await wallet.createOrder(buyer,'',randomUUID(),quote.id);
  await wallet.closeCheckout(buyer,original.order.id);
  for(let i=0;i<5;i++)await wallet.createOrder(buyer,bundle.id,randomUUID());
  await assert.rejects(wallet.createOrder(buyer,'',randomUUID(),quote.id),/WALLET_CHECKOUT_LIMIT/);
});
test('reward binding and captured settlement share one lock order',async()=>{
  const buyer=await checkoutBuyer(), bundle=(await wallet.catalog(buyer)).bundles[0]!;
  const {wheel}=await wallet.promotions.wheel(buyer.id);
  const {prize}=await wallet.promotions.spin(buyer.id,wheel.version,randomUUID());
  const first=(await wallet.promotions.quote(buyer.id,bundle.id,prize.id)).quote;
  const second=(await wallet.promotions.quote(buyer.id,bundle.id,prize.id)).quote;
  const created=await wallet.createOrder(buyer,'',randomUUID(),first.id);
  const payment=checkoutPayment('pay_lock'+randomUUID().replaceAll('-',''),created.checkout!.order_id,created.checkout!.amount);
  gateway.payments.set(payment.id,payment);
  const [resume,settled]=await Promise.allSettled([wallet.createOrder(buyer,'',randomUUID(),second.id),wallet.verifyOrder(buyer,created.order.id,payment.id,'verified')]);
  assert.equal(settled.status,'fulfilled');
  if(resume.status==='rejected')assert.equal((resume.reason as {code?:string}).code,'PROMOTION_UNAVAILABLE');
  assert.equal((await wallet.getOrder(buyer,created.order.id)).order.status,'SUCCEEDED');
  assert.equal((await owner.query('SELECT count(*)::int n FROM ledger_journals WHERE operation_key=$1',['recharge:'+created.order.id])).rows[0].n,1);
});
test('runtime cannot publish prices or delete financial evidence',async()=>{
  for(const table of ['wallet_pricing_versions','wallet_bundles','commercial_audit_events'])
    await assert.rejects(db.$executeRawUnsafe(`INSERT INTO ${table} DEFAULT VALUES`),/42501|permission denied/);
  for(const table of ['ledger_accounts','wallet_purchase_orders','wallet_payment_attempts','webhook_events','call_billing_states','call_media_intervals','chat_daily_usage'])
    await assert.rejects(db.$executeRawUnsafe(`DELETE FROM ${table} WHERE false`),/42501|permission denied/);
});
test('signed invalid webhook envelopes fail safely and order-only events recover captures',async()=>{
  await assert.rejects(wallet.webhook(Buffer.from('null'),'verified','invalid-null'),/PAYMENT_EVIDENCE_INVALID/);
  const buyer=await checkoutBuyer(),bundle=(await wallet.catalog(buyer)).bundles[0]!;
  const created=await wallet.createOrder(buyer,bundle.id,randomUUID());
  const payment=checkoutPayment('pay_orderonly'+randomUUID().replaceAll('-',''),created.checkout!.order_id,created.checkout!.amount);
  gateway.payments.set(payment.id,payment);
  const event=Buffer.from(JSON.stringify({event:'order.paid',payload:{order:{entity:{id:created.checkout!.order_id}}}}));
  await wallet.webhook(event,'verified','order-only-'+randomUUID());
  assert.equal((await wallet.getOrder(buyer,created.order.id)).order.status,'SUCCEEDED');
});
test('Razorpay HTTP boundary encodes exact orders and exposes retryable provider errors',async t=>{
  const env=new Environment({...wallet.env.values,RAZORPAY_KEY_ID:'rzp_test_example',RAZORPAY_KEY_SECRET:'test-only'}), client=new RazorpayGateway(env);
  const provider={id:'order_http',amount:6200,currency:'INR',receipt:'receipt_http',status:'created'};
  const fetch=t.mock.method(globalThis,'fetch',async(url:unknown,init?:RequestInit)=>{
    assert.equal(new URL(String(url)).origin,'https://api.razorpay.com');
    if(init?.method==='POST')assert.deepEqual(JSON.parse(String(init.body)),{amount:6200,currency:'INR',receipt:'receipt_http',partial_payment:false});
    return new Response(JSON.stringify(init?.method==='POST'?provider:{items:[provider]}),{status:200});
  });
  assert.equal((await client.createOrder(6200,'INR','receipt_http')).amount,6200);
  assert.equal((await client.findOrder('receipt_http'))?.id,provider.id);
  for(const status of [400,429,503]){
    fetch.mock.mockImplementation(async()=>new Response('{}',{status}));
    await assert.rejects(client.getPayment('pay_example'),e=>e instanceof WalletGatewayError&&e.status===503&&e.outcome===(status===400?'REJECTED':'UNCERTAIN'));
  }
});

test('runtime startup rejects unsafe wallet grants',async()=>{
  await owner.query('GRANT INSERT ON wallet_pricing_versions TO dilki_app');
  try { await assert.rejects(db.onModuleInit(),/Runtime database role can rewrite wallet/); }
  finally { await owner.query('REVOKE INSERT ON wallet_pricing_versions FROM dilki_app'); }
});
test('spin day, budget reservation and issued grant use one transaction day across midnight',async t=>{
  const buyer=await checkoutBuyer(),{wheel}=await wallet.promotions.wheel(buyer.id);
  let reads=0;
  t.mock.method(wallet.promotions as unknown as {clock:()=>Promise<{now:Date;day:string;reset:Date}>},'clock',async()=>{
    reads++;
    return {now:new Date('2026-12-04T18:29:59.999Z'),day:reads===1?'2026-12-04':'2026-12-05',reset:new Date('2026-12-04T18:30:00Z')};
  });
  await wallet.promotions.spin(buyer.id,wheel.version,randomUUID());
  const row=(await owner.query('SELECT s.india_date::text,g.issued_on::text FROM wallet_spin_attempts s JOIN wallet_promotion_grants g ON g.id=s.grant_id WHERE s.user_id=$1',[buyer.id])).rows[0];
  assert.deepEqual(row,{india_date:'2026-12-04',issued_on:'2026-12-04'});
  assert.equal(reads,1);
});

test('reconciliation gives both a fresh order and the oldest backlog a slot',async()=>{
  const buyer=await checkoutBuyer(),bundle=(await wallet.catalog(buyer)).bundles[0]!;
  const ids:string[]=[];
  for(let i=0;i<13;i++){
    const id=randomUUID();ids.push(id);
    await owner.query(`INSERT INTO wallet_purchase_orders(id,user_id,pricing_version_id,bundle_id,idempotency_key,request_hash,amount_paise,credited_subunits,currency,bundle_name,state,provider_order_id,created_at,reconcile_at)
      VALUES($1,$2,(SELECT pricing_version_id FROM wallet_bundles WHERE id=$3),$3,$4,'fairness',$5,$6,'INR','Fairness','PENDING',$7,
        CASE WHEN $8 THEN clock_timestamp() ELSE clock_timestamp()-interval '2 hours' END,
        CASE WHEN $8 THEN clock_timestamp()-interval '1 second' ELSE clock_timestamp()-interval '1 year'+$9*interval '1 second' END)`,
      [id,buyer.id,bundle.id,randomUUID(),bundle.price.amount_minor,bundle.diamonds,'order_fair'+id.replaceAll('-',''),i===12,i]);
  }
  await wallet.reconcilePending();
  for(const id of [ids[0],ids[12]])
    assert.equal((await owner.query('SELECT reconcile_attempts FROM wallet_purchase_orders WHERE id=$1',[id])).rows[0].reconcile_attempts,1);
});

test('a wallet pause preserves read-only historical balances for settlement recovery',async()=>{
  const buyer=await checkoutBuyer(),pricing=await wallet.pricing(),prior=wallet.env.values.WALLET_ENABLED;
  await db.$transaction(tx=>wallet.post(tx,buyer.id,'SPENDING','DIAMOND_SUBUNIT',100,'pause-balance:'+buyer.id,'RECHARGE',buyer.id,pricing.id));
  try { wallet.env.values.WALLET_ENABLED='false'; assert.equal((await wallet.balance(buyer.id)).balance_subunits,100); }
  finally { wallet.env.values.WALLET_ENABLED=prior; }
});

test('an old purchase keeps its denomination after a new pricing version is published',async()=>{
  const buyer=await checkoutBuyer(),p=await wallet.pricing();
  const bundle=(await wallet.catalog(buyer)).bundles[0]!;
  const order=await wallet.createOrder(buyer,bundle.id,randomUUID());
  const next=randomUUID();
  await owner.query('BEGIN');
  try {
    await owner.query('UPDATE wallet_pricing_versions SET active=false WHERE id=$1',[p.id]);
    await owner.query(`INSERT INTO wallet_pricing_versions(id,version,subunits_per_diamond,voice_subunits_per_minute,video_subunits_per_minute,
      voice_host_paise_per_minute,video_host_paise_per_minute,message_subunits,message_host_paise,free_messages,introductions,active)
      SELECT $1,(SELECT max(version)+1 FROM wallet_pricing_versions),600,voice_subunits_per_minute,video_subunits_per_minute,
      voice_host_paise_per_minute,video_host_paise_per_minute,message_subunits,message_host_paise,free_messages,introductions,true
      FROM wallet_pricing_versions WHERE id=$2`,[next,p.id]);
    await owner.query('COMMIT');
  } catch(error) { await owner.query('ROLLBACK'); throw error; }
  try {
    assert.equal((await wallet.pricing()).subunits_per_diamond,600n);
    const recovered=await wallet.getOrder(buyer,order.order.id);
    assert.equal(recovered.order.subunits_per_diamond,300);
    assert.equal(recovered.order.diamonds,bundle.diamonds);
    assert.equal(recovered.order.amount_paid.amount_minor,bundle.price.amount_minor);
  } finally {
    await owner.query('UPDATE wallet_pricing_versions SET active=false WHERE id=$1',[next]);
    await owner.query('UPDATE wallet_pricing_versions SET active=true WHERE id=$1',[p.id]);
  }
});

});


test("fund unification preserves exact balances, holds and journal evidence with an audit", async () => {
  const buyer=await checkoutBuyer(),pricing=await wallet.pricing();
  await db.$transaction(tx=>wallet.post(tx,buyer.id,'SPENDING','DIAMOND_SUBUNIT',1005,randomUUID(),'RECHARGE',buyer.id,pricing.id));
  await owner.query("UPDATE ledger_accounts SET reserved=5,legacy_balance=1005,legacy_reserved=5,legacy_pricing_version_id=$2 WHERE owner_id=$1 AND kind='SPENDING'",[buyer.id,pricing.id]);
  const before=(await owner.query("SELECT id,balance,reserved,revision FROM ledger_accounts WHERE owner_id=$1 AND kind='SPENDING'",[buyer.id])).rows[0];
  const evidence=await owner.query('SELECT j.*,l.account_id,l.amount FROM ledger_journals j JOIN ledger_lines l ON l.journal_id=j.id WHERE j.source_id=$1 ORDER BY j.id,l.account_id',[buyer.id]);
  await owner.query(readFileSync(resolve(backendRoot,'prisma/migrations/202612240001_unified_spending_funds/migration.sql'),'utf8'));
  const after=(await owner.query("SELECT id,balance,reserved,legacy_balance,legacy_reserved,legacy_pricing_version_id,revision FROM ledger_accounts WHERE id=$1",[before.id])).rows[0];
  assert.equal(after.balance,before.balance);assert.equal(after.reserved,before.reserved);
  assert.equal(after.legacy_balance,'0');assert.equal(after.legacy_reserved,'0');assert.equal(after.legacy_pricing_version_id,null);
  assert.equal(BigInt(after.revision),BigInt(before.revision)+1n);
  assert.deepEqual((await owner.query('SELECT j.*,l.account_id,l.amount FROM ledger_journals j JOIN ledger_lines l ON l.journal_id=j.id WHERE j.source_id=$1 ORDER BY j.id,l.account_id',[buyer.id])).rows,evidence.rows);
  const audit=(await owner.query("SELECT payload FROM commercial_audit_events WHERE action='SPENDING_FUNDS_UNIFIED' AND target_id=$1",[before.id])).rows;
  assert.equal(audit.length,1);assert.equal(audit[0].payload.previous_legacy_balance_subunits,'1005');assert.equal(audit[0].payload.reserved_subunits,'5');
  await owner.query(readFileSync(resolve(backendRoot,'prisma/migrations/202612240001_unified_spending_funds/migration.sql'),'utf8'));
  assert.equal((await owner.query("SELECT count(*)::int n FROM commercial_audit_events WHERE action='SPENDING_FUNDS_UNIFIED' AND target_id=$1",[before.id])).rows[0].n,1);
});

test("wallet notifications lock recipients in UUID order before inserting events", async () => {
  await wallet.deliverUpdates();
  const recipients = [await checkoutBuyer(), await checkoutBuyer()].sort((a,b)=>a.id.localeCompare(b.id));
  const operations = [randomUUID(), randomUUID()];
  for (const [index, buyer] of [...recipients].reverse().entries()) {
    await owner.query(`INSERT INTO outbox_events(operation_key,recipient_id,type,payload,created_at)
      VALUES($1,$2,'wallet.updated','{}',clock_timestamp()+$3*interval '1 second')`,[operations[index],buyer.id,index]);
  }
  const blocker = await owner.connect();
  let delivery: Promise<{error?:unknown}> | undefined;
  try {
    await blocker.query('BEGIN');
    await blocker.query("SET LOCAL statement_timeout='4s'");
    const pid=(await blocker.query('SELECT pg_backend_pid() AS pid')).rows[0].pid;
    await blocker.query('SELECT id FROM users WHERE id=$1 FOR UPDATE',[recipients[0]!.id]);
    // The old worker first locks the larger UUID through the chat_events FK.
    delivery=wallet.deliverUpdates().then(()=>({}),error=>({error}));
    let waiting=false;
    for(let attempt=0;attempt<100;attempt++){
      waiting=(await owner.query('SELECT EXISTS(SELECT 1 FROM pg_stat_activity WHERE $1=ANY(pg_blocking_pids(pid))) AS waiting',[pid])).rows[0].waiting;
      if(waiting)break;
      await delay(10);
    }
    assert(waiting,'Notification delivery must reach the held user lock');
    await blocker.query('SELECT id FROM users WHERE id=$1 FOR UPDATE',[recipients[1]!.id]);
    await blocker.query('COMMIT');
    const result=await delivery;
    assert.ifError(result.error);
    await wallet.deliverUpdates();
    for(const buyer of recipients){
      assert.equal((await owner.query("SELECT count(*)::int n FROM chat_events WHERE recipient_id=$1 AND type='wallet.updated'",[buyer.id])).rows[0].n,1);
    }
    assert.equal((await owner.query('SELECT count(*)::int n FROM outbox_events WHERE operation_key=ANY($1) AND completed_at IS NOT NULL',[operations])).rows[0].n,2);
  } finally {
    await blocker.query('ROLLBACK');
    blocker.release();
    if(delivery)await delivery;
  }
});

describe("MVP funds and delivered chat blocks",()=>{
  let previous:string,pricing:string;
  let legacyBuyer:UserRecord,legacyPending:Awaited<ReturnType<WalletService["createOrder"]>>;
  before(async()=>{
    previous=(await wallet.pricing()).id;
    legacyBuyer=await checkoutBuyer();
    legacyPending=await wallet.createOrder(legacyBuyer,(await wallet.catalog(legacyBuyer)).bundles[0]!.id,randomUUID());
    execFileSync(process.execPath,[resolve(backendRoot,"dist/scripts/publish-mvp-pricing.js")],{
      cwd:backendRoot,env:{...process.env,APP_ENV:"test",MIGRATE_DATABASE_URL:(owner.options as {connectionString:string}).connectionString},stdio:"pipe",
    });
    pricing=(await wallet.pricing()).id;
  });
  after(async()=>{
    if(pricing)await owner.query("UPDATE wallet_pricing_versions SET active=false WHERE id=$1",[pricing]);
    if(previous)await owner.query("UPDATE wallet_pricing_versions SET active=true WHERE id=$1",[previous]);
  });
  async function conversation(buyer:UserRecord){
    const chat=randomUUID();
    await owner.query("INSERT INTO chat_threads(id,user_id,host_id,state) VALUES($1,$2,$3,'ACCEPTED')",[chat,buyer.id,host]);
    await owner.query("INSERT INTO chat_participants(chat_id,user_id) VALUES($1,$2),($1,$3)",[chat,buyer.id,host]);
    return chat;
  }
  async function send(buyer:UserRecord,chat:string,seq:number,version=pricing){
    return db.$transaction(async tx=>{
      const id=randomUUID();
      await tx.$executeRaw`INSERT INTO chat_messages(id,chat_id,sender_id,client_msg_id,seq,text,masked,request_hash)
        VALUES(${id}::uuid,${chat}::uuid,${buyer.id}::uuid,${randomUUID()}::uuid,${BigInt(seq)},'Hello',false,${"f".repeat(64)})`;
      await usage.chargeMessage(tx,buyer.id,host,id,false,version);
      return id;
    });
  }
  async function credit(buyer:UserRecord,amount:number,version=pricing){
    await db.$transaction(tx=>wallet.post(tx,buyer.id,'SPENDING','DIAMOND_SUBUNIT',amount,randomUUID(),'RECHARGE',buyer.id,version));
  }
  test("new catalog gives exact whole quantities independently of INR prices",async()=>{
    const buyer=await checkoutBuyer(),catalog=await wallet.catalog(buyer);
    const ultimate=catalog.bundles.find(b=>b.name==='Ultimate')!;
    assert.equal(ultimate.price.amount_minor,427500);assert.equal(ultimate.diamonds,7500000);
    assert.equal(catalog.bundles.at(-1)!.diamonds,10500000);
    for(const b of catalog.bundles)assert.equal(b.diamonds%300,0);
    assert.equal((await wallet.pricing()).messages_per_block,4);
    assert.deepEqual(catalog.usage_rates,{
      voice_subunits_per_minute:3000,video_subunits_per_minute:18000,
      chat_subunits_per_block:300,chat_messages_per_block:4,
    });
    const previousFlag=wallet.env.values.WALLET_PROMOTIONS_ENABLED;
    wallet.env.values.WALLET_PROMOTIONS_ENABLED='true';
    try {
      await credit(buyer,100,previous);
      assert.equal((await wallet.pricingForService(buyer.id,'voice')).id,pricing);
      const journals=(await owner.query('SELECT count(*)::integer n FROM ledger_journals')).rows[0].n;
      const orders=(await owner.query('SELECT count(*)::integer n FROM wallet_purchase_orders')).rows[0].n;
      const basic=catalog.bundles.find(b=>b.name==='Basic')!;
      const preview=await wallet.promotions.quote(buyer.id,basic.id);
      assert.equal(preview.quote.bundle_name,'Basic');
      assert.equal(preview.quote.price.amount_minor,4900);
      assert.equal(preview.quote.diamonds,60000);
      assert.deepEqual(preview.quote.usage_rates,catalog.usage_rates);
      assert.equal((await owner.query('SELECT count(*)::integer n FROM ledger_journals')).rows[0].n,journals);
      assert.equal((await owner.query('SELECT count(*)::integer n FROM wallet_purchase_orders')).rows[0].n,orders);
    } finally {
      if(previousFlag===undefined)delete wallet.env.values.WALLET_PROMOTIONS_ENABLED;
      else wallet.env.values.WALLET_PROMOTIONS_ENABLED=previousFlag;
    }
  });
  test("captured Ultimate credits its whole quantity once and never pays the host on recharge",async()=>{
    const buyer=await checkoutBuyer(),ultimate=(await wallet.catalog(buyer)).bundles.find(b=>b.name==='Ultimate')!;
    const order=await wallet.createOrder(buyer,ultimate.id,randomUUID());
    assert.equal(order.checkout!.amount,427500);
    const earnings=(await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance;
    const payment:GatewayPayment={id:'pay_mvpultimate',order_id:order.checkout!.order_id,amount:427500,currency:'INR',status:'captured',captured:true,amount_refunded:0,refund_status:null,method:'upi'};
    gateway.payments.set(payment.id,payment);
    await Promise.all([wallet.verifyOrder(buyer,order.order.id,payment.id,'verified'),wallet.verifyOrder(buyer,order.order.id,payment.id,'verified')]);
    const balance=await wallet.balance(buyer.id);
    assert.equal(balance.new_balance_subunits,7500000);assert.equal(balance.legacy_balance_subunits,0);
    assert.equal((await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance,earnings);
    assert.equal((await owner.query('SELECT count(*)::integer n FROM ledger_journals WHERE operation_key=$1',['recharge:'+order.order.id])).rows[0].n,1);
  });
  test("late capture preserves the exact old order quantity and uses current service pricing",async()=>{
    const payment:GatewayPayment={id:'pay_legacyafterpublication',order_id:legacyPending.checkout!.order_id,amount:legacyPending.checkout!.amount,currency:'INR',status:'captured',captured:true,amount_refunded:0,refund_status:null,method:'upi'};
    gateway.payments.set(payment.id,payment);
    await wallet.verifyOrder(legacyBuyer,legacyPending.order.id,payment.id,'verified');
    const balance=await wallet.balance(legacyBuyer.id);
    assert.equal(balance.legacy_balance_subunits,0);assert.equal(balance.new_balance_subunits,legacyPending.order.diamonds);
    assert.equal((await wallet.pricingForService(legacyBuyer.id,'voice')).id,pricing);
  });
  test("old fractional funds combine with new credits without changing financial history",async()=>{
    const buyer=await checkoutBuyer();await credit(buyer,100,previous);await credit(buyer,600);
    const journals=(await owner.query('SELECT id,pricing_version_id FROM ledger_journals WHERE source_id=$1 ORDER BY id',[buyer.id])).rows;
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,700);
    assert.equal((await wallet.balance(buyer.id)).legacy_balance_subunits,0);
    assert.equal((await wallet.pricingForService(buyer.id,'voice')).id,pricing);
    await db.$transaction(tx=>wallet.post(tx,buyer.id,'SPENDING','DIAMOND_SUBUNIT',-600,randomUUID(),'CHAT',randomUUID(),pricing));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,100);
    await credit(buyer,200,previous);
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,300);
    await db.$transaction(tx=>wallet.post(tx,buyer.id,'SPENDING','DIAMOND_SUBUNIT',-300,randomUUID(),'CHAT',randomUUID(),pricing));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,0);
    assert.deepEqual((await owner.query('SELECT id,pricing_version_id FROM ledger_journals WHERE id=ANY($1::uuid[]) ORDER BY id',[journals.map(j=>j.id)])).rows,journals);
    assert.equal((await wallet.pricingForService(buyer.id,'chat')).id,pricing);
  });
  test("publication waits for financial snapshots and existing chat blocks retain their price",async()=>{
    const publisher=await owner.connect();
    let snapshot:Promise<string>|undefined,next:string|undefined;
    try {
      await publisher.query('BEGIN');
      const pid=(await publisher.query('SELECT pg_backend_pid() AS pid')).rows[0].pid;
      await publisher.query("SELECT pg_advisory_xact_lock(hashtextextended('wallet:pricing-publication',0))");
      snapshot=db.$transaction(async tx=>(await wallet.pricingForService(user,'chat',tx)).id);
      let waiting=false;
      for(let attempt=0;attempt<100;attempt++){
        waiting=(await owner.query('SELECT EXISTS(SELECT 1 FROM pg_stat_activity WHERE $1=ANY(pg_blocking_pids(pid))) AS waiting',[pid])).rows[0].waiting;
        if(waiting)break;
        await delay(10);
      }
      assert(waiting,'New financial snapshots must wait for pricing publication');
      await publisher.query('COMMIT');
      assert.equal(await snapshot,pricing);
      const buyer=await checkoutBuyer(),chat=await conversation(buyer);await credit(buyer,1200);
      for(let i=1;i<=11;i++)await send(buyer,chat,i);
      next=randomUUID();
      await publisher.query('BEGIN');
      await publisher.query('UPDATE wallet_pricing_versions SET active=false WHERE id=$1',[pricing]);
      await publisher.query(`INSERT INTO wallet_pricing_versions(id,version,subunits_per_diamond,voice_subunits_per_minute,video_subunits_per_minute,
        voice_host_paise_per_minute,video_host_paise_per_minute,message_subunits,message_host_paise,free_messages,introductions,billing_policy,messages_per_block,active)
        SELECT $1,(SELECT max(version)+1 FROM wallet_pricing_versions),subunits_per_diamond,voice_subunits_per_minute,video_subunits_per_minute,
        voice_host_paise_per_minute,video_host_paise_per_minute,600,20,free_messages,introductions,billing_policy,messages_per_block,true FROM wallet_pricing_versions WHERE id=$2`,[next,pricing]);
      await publisher.query('COMMIT');
      for(let i=12;i<=14;i++)await send(buyer,chat,i,randomUUID());
      await db.$transaction(tx=>usage.delivered(tx,chat,host,14n));
      assert.equal((await wallet.balance(buyer.id)).balance_subunits,900);
      for(let i=15;i<=18;i++)await send(buyer,chat,i);
      assert.equal((await usage.chatMeta(db,buyer.id,chat))!.pricing_version,next);
      assert.equal((await wallet.balance(buyer.id)).reserved_subunits,600);
      await db.$transaction(tx=>usage.delivered(tx,chat,host,18n));
      assert.equal((await wallet.balance(buyer.id)).balance_subunits,300);
      assert.deepEqual((await owner.query('SELECT pricing_version_id,reserved_subunits::text FROM chat_paid_blocks WHERE chat_id=$1 ORDER BY created_at,id',[chat])).rows,
        [{pricing_version_id:pricing,reserved_subunits:'300'},{pricing_version_id:next,reserved_subunits:'600'}]);
    } finally {
      await publisher.query('ROLLBACK');
      publisher.release();
      if(snapshot)await snapshot;
      if(next)await owner.query('UPDATE wallet_pricing_versions SET active=false WHERE id=$1',[next]);
      await owner.query('UPDATE wallet_pricing_versions SET active=true WHERE id=$1',[pricing]);
    }
  });
  test("10 free, then a funded block settles only after four deliveries, exactly once",async()=>{
    const buyer=await checkoutBuyer(),chat=await conversation(buyer);await credit(buyer,900);
    const earnedBefore=(await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance;
    for(let i=1;i<=10;i++)await send(buyer,chat,i);
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,900);
    for(let i=11;i<=13;i++)await send(buyer,chat,i);
    assert.equal((await wallet.balance(buyer.id)).reserved_subunits,300);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,13n));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,900);
    assert.equal((await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance,earnedBefore);
    await send(buyer,chat,14);
    await Promise.all([db.$transaction(tx=>usage.delivered(tx,chat,host,14n)),db.$transaction(tx=>usage.delivered(tx,chat,host,14n))]);
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,600);
    assert.equal((await wallet.balance(buyer.id)).reserved_subunits,0);
    assert.equal((await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance,earnedBefore+10n);
    for(let i=15;i<=18;i++)await send(buyer,chat,i);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,18n));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,300);
    for(let i=19;i<=22;i++)await send(buyer,chat,i);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,22n));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,0);
    assert.equal((await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance,earnedBefore+30n);
    await assert.rejects(send(buyer,chat,23),/WALLET_INSUFFICIENT_BALANCE/);
  });
  test('a fully sent block remains visible while the next block reserves its own diamond',async()=>{
    const buyer=await checkoutBuyer(),chat=await conversation(buyer);await credit(buyer,900);
    for(let i=1;i<=14;i++)await send(buyer,chat,i);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,13n));
    let meta=(await usage.chatMeta(db,buyer.id,chat))!;
    assert.equal(meta.quota.block_sent,4);assert.equal(meta.quota.block_delivered,3);
    assert.equal(meta.quota.pending_blocks,1);assert.equal(meta.quota.pending_delivered,3);assert.equal(meta.quota.pending_messages,4);
    assert.equal(meta.quota.next_send_required_subunits,300);
    await send(buyer,chat,15);
    meta=(await usage.chatMeta(db,buyer.id,chat))!;
    assert.equal(meta.quota.pending_blocks,2);assert.equal(meta.quota.pending_delivered,3);assert.equal(meta.quota.pending_messages,8);
    assert.equal((await wallet.balance(buyer.id)).reserved_subunits,600);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,14n));
    meta=(await usage.chatMeta(db,buyer.id,chat))!;
    assert.equal(meta.quota.pending_blocks,1);assert.equal(meta.quota.pending_delivered,0);assert.equal(meta.quota.pending_messages,4);
    assert.equal((await wallet.balance(buyer.id)).reserved_subunits,300);
  });
  test("incomplete blocks survive a daily reset and an already reserved block needs no new diamond",async()=>{
    const buyer=await checkoutBuyer(),chat=await conversation(buyer);await credit(buyer,300);
    for(let i=1;i<=11;i++)await send(buyer,chat,i);
    let meta=await usage.chatMeta(db,buyer.id,chat);
    assert.equal(meta!.quota.next_send_required_subunits,0);assert.equal(meta!.quota.block_sent,1);
    // Simulate the old quota row belonging to the previous IST day; the block has no daily expiry.
    await owner.query("UPDATE chat_daily_usage SET ist_date=ist_date-1 WHERE user_id=$1",[buyer.id]);
    for(let i=12;i<=21;i++)await send(buyer,chat,i);
    assert.equal((await wallet.balance(buyer.id)).reserved_subunits,300);
    for(let i=22;i<=24;i++)await send(buyer,chat,i);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,24n));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,0);
  });
  test("recipient acknowledgement of more than 100 messages settles every eligible block",async()=>{
    const buyer=await checkoutBuyer(),chat=await conversation(buyer);await credit(buyer,9000);
    const earnings=(await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance;
    const hostUser=(await owner.query('SELECT * FROM users WHERE id=$1',[host])).rows[0] as UserRecord;
    const reports=new HostEarningsService(wallet);
    const messagesBefore=(await reports.list(hostUser,{})).summary.message_count;
    for(let i=1;i<=114;i++)await send(buyer,chat,i);
    assert.equal((await wallet.balance(buyer.id)).reserved_subunits,7800);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,50n));
    assert.equal((await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance,earnings+100n);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,110n));
    assert.equal((await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance,earnings+250n);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,114n));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,1200);
    assert.equal((await wallet.account(db,host,'EARNINGS','INR_PAISE')).balance,earnings+260n);
    assert.equal((await reports.list(hostUser,{})).summary.message_count,messagesBefore+104);
    await db.$transaction(tx=>usage.delivered(tx,chat,host,114n));
    assert.equal((await wallet.balance(buyer.id)).balance_subunits,1200);
  });
});
