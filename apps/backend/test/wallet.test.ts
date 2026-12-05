import "reflect-metadata";
import { before, after, test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID, createHash, createHmac } from "node:crypto";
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
import { UsageBilling } from "../src/modules/wallet/application/usage-billing.service.js";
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
    await tx.$executeRaw`UPDATE ledger_accounts SET reserved=balance WHERE id=${a.id}::uuid`;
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
  await db.$executeRaw`UPDATE ledger_accounts SET reserved=0 WHERE owner_id=${user}::uuid AND kind='SPENDING'`;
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
  assert.equal(earnings.balance, 2n);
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

test("promotion previews preserve paise and subunits without granting money, and legacy purchases still work", async () => {
  wallet.env.values.WALLET_PROMOTIONS_ENABLED = "true";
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
