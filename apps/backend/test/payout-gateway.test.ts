import "reflect-metadata";
import { test } from "node:test";
import assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import {
  RazorpayXGateway,
  PayoutGatewayFailure,
} from "../src/modules/payouts/infrastructure/razorpayx-gateway.js";
import type { Environment } from "../src/platform/config/environment.js";
import type { Database } from "../src/platform/database/prisma.service.js";

const account = "a1111111-1111-4111-8111-111111111111";
const contactRef = "22222222-2222-4222-8222-222222222222";
const fundRef = "33333333-3333-4333-8333-333333333333";
const payoutKey = "44444444-4444-4444-8444-444444444444";
const otherRef = "55555555-5555-4555-8555-555555555555";
const bank = {
  reference: fundRef,
  contactId: "cont_example1",
  type: "BANK" as const,
  holderName: "Rohit Example",
  accountNumber: "000001234567890",
  ifsc: "HDFC0000053",
};
const payout = {
  key: payoutKey,
  reference: otherRef,
  fundAccountId: "fa_example1",
  amountPaise: 10025,
  mode: "IMPS" as const,
};

function environment(values: NodeJS.ProcessEnv = {}): Environment {
  const settings: NodeJS.ProcessEnv = {
    PAYOUTS_MODE: "simulation",
    PAYOUTS_ACCOUNT_IDS: account,
    OTP_HMAC_KEY: "11".repeat(32),
    RAZORPAYX_KEY_ID: "rzp_test_unitonly",
    RAZORPAYX_KEY_SECRET: "test-secret-only",
    RAZORPAYX_SOURCE_ACCOUNT: "1234567890123456",
    RAZORPAYX_WEBHOOK_SECRET: "test-webhook-only",
    RAZORPAYX_MERCHANT_ID: "acc_testonly",
    ...values,
  };
  return {
    appEnv: settings.APP_ENV || "test",
    values: settings,
    required(key: string) {
      if (!settings[key]) throw new Error(`Missing ${key}`);
      return settings[key]!;
    },
  } as Environment;
}

type Row = {
  id: string;
  kind: string;
  request_hash: string;
  payload: Record<string, unknown>;
};
/** Minimal durable store boundary; a separate integration suite exercises the actual PostgreSQL table. */
class SimulatedDatabase {
  readonly rows = new Map<string, Row>();
  readonly keys = new Map<string, string>();
  async $executeRaw(_parts: TemplateStringsArray, ...values: unknown[]) {
    const [id, kind, key, hash, payload] = values as string[];
    if (!this.keys.has(key)) {
      this.keys.set(key, id);
      this.rows.set(id, {
        id,
        kind,
        request_hash: hash,
        payload: JSON.parse(payload),
      });
    }
    return 1;
  }
  async $queryRaw(parts: TemplateStringsArray, ...values: unknown[]) {
    const sql = parts.join("?");
    if (sql.includes("UPDATE payout_simulated_objects")) {
      const [status, , utr, id] = values as string[];
      const row = this.rows.get(id);
      if (!row || row.kind !== "PAYOUT") return [];
      row.payload = {
        ...row.payload,
        status,
        utr: status === "processed" ? utr : row.payload.utr,
      };
      return [{ payload: structuredClone(row.payload) }];
    }
    const row = sql.includes("request_key=")
      ? this.rows.get(this.keys.get(values[0] as string) || "")
      : this.rows.get(values[0] as string);
    if (!row || (!sql.includes("request_key=") && row.kind !== values[1]))
      return [];
    return [structuredClone(row)];
  }
}
const gateway = (env = environment(), db = new SimulatedDatabase()) =>
  new RazorpayXGateway(env, db as unknown as Database);
const response = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
const providerEntity = (changes: Record<string, unknown> = {}) => ({
  id: "pout_example1",
  entity: "payout",
  fund_account_id: payout.fundAccountId,
  amount: payout.amountPaise,
  currency: "INR",
  status: "processing",
  reference_id: payout.reference,
  utr: null,
  fees: 0,
  tax: 0,
  ...changes,
});
const failure =
  (outcome: "REJECTED" | "UNCERTAIN", retryable: boolean) => (error: unknown) =>
    error instanceof PayoutGatewayFailure &&
    error.outcome === outcome &&
    error.retryable === retryable;

test("payout adapter rejects live modes, live credentials, unsupported environments and malformed allowlists", () => {
  for (const settings of [
    { PAYOUTS_MODE: "live" },
    { RAZORPAYX_KEY_ID: "rzp_live_neverallowed" },
    { PAYOUTS_MODE: "disabled", RAZORPAYX_KEY_ID: "rzp_live_neverallowed" },
    { APP_ENV: "production" },
    { APP_ENV: "staging", PAYOUTS_MODE: "razorpayx_test" },
    { PAYOUTS_ACCOUNT_IDS: "not-an-account" },
    { RAZORPAYX_UPI_ENABLED: "yes" },
    { RAZORPAYX_BANK_MODES: "IMPS,IMPS" },
    { RAZORPAYX_BANK_MODES: "IMPS,CARD" },
    { RAZORPAYX_BANK_MODES: "," },
  ])
    assert.throws(() => gateway(environment(settings)));
  assert.equal(
    gateway(environment({ APP_ENV: "production", PAYOUTS_MODE: "disabled" }))
      .ready,
    false,
  );
});

test("admission requires configured TEST readiness and explicit account allowlisting; UPI is opt-in", async () => {
  const instance = gateway();
  assert.equal(instance.mode, "simulation");
  assert.equal(instance.ready, true);
  assert.equal(instance.admits(account.toUpperCase()), true);
  assert.equal(instance.admits(otherRef), false);
  assert.deepEqual(instance.supportedTypes, ["BANK"]);
  assert.deepEqual(
    gateway(environment({ RAZORPAYX_UPI_ENABLED: "true" })).supportedTypes,
    ["BANK", "UPI"],
  );
  assert.equal(
    gateway(environment({ PAYOUTS_MODE: "disabled" })).admits(account),
    false,
  );
  const unconfigured = gateway(
    environment({
      PAYOUTS_MODE: "razorpayx_test",
      RAZORPAYX_SOURCE_ACCOUNT: "",
    }),
  );
  assert.equal(unconfigured.ready, false);
  await assert.rejects(
    unconfigured.createPayout(payout),
    failure("REJECTED", false),
  );
});

test("simulation persists idempotent contact, masked fund account and payout across adapter recreation", async () => {
  const db = new SimulatedDatabase(),
    env = environment(),
    first = gateway(env, db);
  const contactId = await first.createContact({
    reference: contactRef,
    name: bank.holderName,
  });
  const fundId = await first.createFundAccount({ ...bank, contactId });
  const request = { ...payout, fundAccountId: fundId };
  const created = await first.createPayout(request);
  assert.equal(created.id, `pout_sim${payoutKey.replaceAll("-", "")}`);
  assert.equal(created.status, "processing");
  assert.equal(created.amountPaise, 10025);
  const restarted = gateway(env, db);
  assert.equal(
    await restarted.createContact({
      reference: contactRef,
      name: bank.holderName,
    }),
    contactId,
  );
  assert.equal(
    await restarted.createFundAccount({ ...bank, contactId }),
    fundId,
  );
  assert.deepEqual(await restarted.createPayout(request), created);
  const completed = await restarted.simulate(created.id, "processed");
  assert.equal(completed.status, "processed");
  assert.match(completed.utr!, /^SIM/);
  assert.deepEqual(await gateway(env, db).fetchPayout(created.id), completed);
  assert.deepEqual(await restarted.createPayout(request), completed);
  const reversed = await gateway(env, db).simulate(created.id, "reversed");
  assert.equal(reversed.utr, completed.utr);
  assert.equal(reversed.status, "reversed");
  const persisted = JSON.stringify([...db.rows.values()]);
  assert(!persisted.includes(bank.accountNumber));
  assert(!persisted.includes(bank.holderName));
  assert(persisted.includes("****7890"));
  const paused = gateway(environment({ PAYOUTS_MODE: "disabled" }), db);
  assert.deepEqual(await paused.fetchPayout(created.id), reversed);
  await assert.rejects(
    paused.createPayout(request),
    failure("REJECTED", false),
  );
});

test("simulation refuses changed payloads under a provisioning reference or payout key", async () => {
  const instance = gateway();
  const contactId = await instance.createContact({
    reference: contactRef,
    name: bank.holderName,
  });
  const fundId = await instance.createFundAccount({ ...bank, contactId });
  await instance.createPayout({ ...payout, fundAccountId: fundId });
  for (const request of [
    instance.createContact({
      reference: contactRef,
      name: "Another Test Host",
    }),
    instance.createFundAccount({
      ...bank,
      contactId,
      accountNumber: "999991234567890",
    }),
    instance.createPayout({
      ...payout,
      fundAccountId: fundId,
      amountPaise: 10026,
    }),
  ])
    await assert.rejects(
      request,
      (error) =>
        error instanceof PayoutGatewayFailure &&
        error.code === "PAYOUT_PROVIDER_REQUEST_CONFLICT",
    );
});

test("test-provider payout requests use stable idempotency, source binding, exact paise and no low-balance queue", async (t) => {
  const requests: { url: string; init?: RequestInit }[] = [];
  t.mock.method(
    globalThis,
    "fetch",
    async (url: string | URL | Request, init?: RequestInit) => {
      requests.push({ url: String(url), init });
      return response(providerEntity());
    },
  );
  const instance = gateway(environment({ PAYOUTS_MODE: "razorpayx_test" }));
  assert.equal(instance.merchantId, "acc_testonly");
  assert.deepEqual(
    await instance.createPayout(payout),
    await instance.createPayout(payout),
  );
  assert.equal(requests.length, 2);
  assert.equal(requests[0].url, "https://api.razorpay.com/v1/payouts");
  assert.equal(requests[0].init!.body, requests[1].init!.body);
  assert.deepEqual(JSON.parse(requests[0].init!.body as string), {
    account_number: "1234567890123456",
    fund_account_id: "fa_example1",
    amount: 10025,
    currency: "INR",
    mode: "IMPS",
    purpose: "payout",
    queue_if_low_balance: false,
    reference_id: otherRef,
  });
  for (const request of requests) {
    assert.equal(
      (request.init!.headers as Record<string, string>)["X-Payout-Idempotency"],
      payoutKey,
    );
    assert.equal(request.init!.redirect, "error");
    assert(request.init!.signal instanceof AbortSignal);
  }
  const fetched = await instance.fetchPayout("pout_example1");
  assert.equal(fetched.id, "pout_example1");
  assert.equal(
    requests[2].url,
    "https://api.razorpay.com/v1/payouts/pout_example1",
  );
  assert.equal(requests[2].init!.method, "GET");
});

test("an accepted source snapshot cannot follow changed configuration into another debit account", async (t) => {
  const env = environment({ PAYOUTS_MODE: "razorpayx_test" });
  const instance = gateway(env);
  const request = { ...payout, sourceAccount: instance.sourceAccount };
  let calls = 0;
  t.mock.method(globalThis, "fetch", async (_url: string | URL | Request, init?: RequestInit) => {
    calls++;
    assert.equal(JSON.parse(init!.body as string).account_number, request.sourceAccount);
    return response(providerEntity());
  });
  env.values.RAZORPAYX_SOURCE_ACCOUNT = "9999999999999999";
  await assert.rejects(instance.createPayout(request), failure("REJECTED", false));
  assert.equal(calls, 0, "A changed source must fail before HTTP dispatch");
  env.values.RAZORPAYX_SOURCE_ACCOUNT = request.sourceAccount;
  assert.equal((await instance.createPayout(request)).amountPaise, 10025);
  assert.equal(calls, 1);
});

test("holder validation rejects unsupported names before contact transport and accepts its exact boundaries", async (t) => {
  const instance = gateway(environment({ PAYOUTS_MODE: "razorpayx_test" }));
  let calls = 0;
  t.mock.method(globalThis, "fetch", async (_url: string | URL | Request, init?: RequestInit) => {
    calls++;
    const body = JSON.parse(init!.body as string);
    return response({ id: bank.contactId, entity: "contact", reference_id: contactRef, name: body.name, active: true });
  });
  for (const name of ["A", "Li", "A".repeat(51), "नाम Invalid", "Invalid Name!"]) {
    await assert.rejects(instance.createContact({ reference: contactRef, name }), failure("REJECTED", false));
  }
  assert.equal(calls, 0);
  for (const name of ["Abe", "A".repeat(50)]) {
    assert.equal(await instance.createContact({ reference: contactRef, name }), bank.contactId);
  }
  assert.equal(calls, 2);
});

test("provider contact and bank creation use documented immutable fields and preserve account leading zeros", async (t) => {
  const requests: Record<string, unknown>[] = [];
  t.mock.method(
    globalThis,
    "fetch",
    async (url: string | URL | Request, init?: RequestInit) => {
      const body = JSON.parse(init!.body as string);
      requests.push(body);
      if (String(url).endsWith("/contacts"))
        return response({
          id: bank.contactId,
          entity: "contact",
          reference_id: contactRef,
          name: bank.holderName,
          active: true,
        });
      return response({
        id: payout.fundAccountId,
        entity: "fund_account",
        contact_id: bank.contactId,
        account_type: "bank_account",
        bank_account: body.bank_account,
        active: true,
      });
    },
  );
  const instance = gateway(environment({ PAYOUTS_MODE: "razorpayx_test" }));
  const contactId = await instance.createContact({
    reference: contactRef,
    name: bank.holderName,
  });
  await instance.createFundAccount({ ...bank, contactId });
  assert.deepEqual(requests[0], {
    name: bank.holderName,
    type: "vendor",
    reference_id: contactRef,
  });
  assert.deepEqual(requests[1], {
    contact_id: bank.contactId,
    account_type: "bank_account",
    bank_account: {
      name: bank.holderName,
      ifsc: bank.ifsc,
      account_number: bank.accountNumber,
    },
  });
});

test("UPI remains disabled unless explicitly enabled and its simulation stores only a masked destination", async () => {
  const db = new SimulatedDatabase(),
    instance = gateway(environment({ RAZORPAYX_UPI_ENABLED: "true" }), db);
  const contactId = await instance.createContact({
    reference: contactRef,
    name: bank.holderName,
  });
  const input = {
    reference: fundRef,
    contactId,
    type: "UPI" as const,
    holderName: bank.holderName,
    upiId: "synthetic.person@exampleupi",
  };
  const fundId = await instance.createFundAccount(input);
  assert(!JSON.stringify([...db.rows.values()]).includes(input.upiId));
  await assert.rejects(
    gateway().createFundAccount(input),
    failure("REJECTED", false),
  );
  await assert.rejects(
    instance.createPayout({ ...payout, fundAccountId: fundId }),
    failure("REJECTED", false),
  );
  assert.equal(
    (
      await instance.createPayout({
        ...payout,
        fundAccountId: fundId,
        mode: "UPI",
      })
    ).status,
    "processing",
  );
});

test("HTTP, malformed schema, mismatched evidence and native failures produce sanitized typed outcomes", async (t) => {
  let answer: () => Response | Promise<Response> = () =>
    response(
      { error: { description: "never expose this provider message" } },
      400,
    );
  t.mock.method(globalThis, "fetch", async () => answer());
  const instance = gateway(environment({ PAYOUTS_MODE: "razorpayx_test" }));
  for (const [status, outcome, retryable] of [
    [400, "REJECTED", false],
    [401, "REJECTED", false],
    [408, "UNCERTAIN", true],
    [409, "UNCERTAIN", false],
    [429, "UNCERTAIN", true],
    [500, "UNCERTAIN", true],
    [302, "UNCERTAIN", false],
  ] as const) {
    answer = () =>
      response({ error: { description: "secret provider body" } }, status);
    await assert.rejects(
      instance.createPayout(payout),
      failure(outcome, retryable),
    );
  }
  for (const changes of [
    { amount: 100.25 },
    { status: "unknown" },
    { currency: "USD" },
    { entity: "payment" },
    { amount: 20000 },
    { reference_id: contactRef },
  ]) {
    answer = () => response(providerEntity(changes));
    await assert.rejects(
      instance.createPayout(payout),
      (error) =>
        error instanceof PayoutGatewayFailure && error.outcome === "UNCERTAIN",
    );
  }
  answer = () => new Response("x".repeat(65537));
  await assert.rejects(
    instance.fetchPayout("pout_example1"),
    failure("UNCERTAIN", true),
  );
  answer = () => {
    throw new Error("https://test-secret-only:account-number@provider.example");
  };
  await assert.rejects(
    instance.createPayout(payout),
    (error) =>
      error instanceof PayoutGatewayFailure &&
      error.message === "PAYOUT_PROVIDER_UNAVAILABLE" &&
      !JSON.stringify(error).includes("test-secret-only"),
  );
});

test("raw webhook authentication keeps paused TEST jobs reconcilable and rejects changed bodies and non-test environments", () => {
  const raw = Buffer.from('{"event":"payout.processed"}');
  const signature = createHmac("sha256", "test-webhook-only")
    .update(raw)
    .digest("hex");
  const instance = gateway(environment({ PAYOUTS_MODE: "razorpayx_test" }));
  assert.equal(instance.verifyWebhook(raw, signature), true);
  assert.equal(instance.verifyWebhook(Buffer.from("{}"), signature), false);
  assert.equal(instance.verifyWebhook(raw, "not-hex"), false);
  assert.equal(instance.verifyWebhook(Buffer.alloc(100001), signature), false);
  assert.equal(
    gateway(environment({ PAYOUTS_MODE: "disabled" })).verifyWebhook(
      raw,
      signature,
    ),
    true,
  );
  assert.equal(
    gateway(
      environment({ PAYOUTS_MODE: "disabled", APP_ENV: "production" }),
    ).verifyWebhook(raw, signature),
    false,
  );
});

test("disabled admission retains test-provider read access without allowing a new transfer", async (t) => {
  let calls = 0;
  t.mock.method(globalThis, "fetch", async () => {
    calls++;
    return response(providerEntity());
  });
  const paused = gateway(environment({ PAYOUTS_MODE: "disabled" }));
  assert.equal(paused.ready, false);
  assert.equal((await paused.fetchPayout("pout_example1")).id, "pout_example1");
  await assert.rejects(paused.createPayout(payout), failure("REJECTED", false));
  assert.equal(calls, 1);
});

test("invalid payout inputs and simulation controls cannot reach the real HTTP transport", async (t) => {
  let calls = 0;
  t.mock.method(globalThis, "fetch", async () => {
    calls++;
    return response(providerEntity());
  });
  const instance = gateway(environment({ PAYOUTS_MODE: "razorpayx_test" }));
  for (const input of [
    { ...payout, amountPaise: 99 },
    { ...payout, amountPaise: 100.5 },
    { ...payout, key: "changed-key" },
    { ...payout, reference: "x".repeat(41) },
    { ...payout, mode: "UPI" as const },
  ])
    await assert.rejects(
      instance.createPayout(input),
      failure("REJECTED", false),
    );
  await assert.rejects(
    instance.fetchPayout("../other-resource"),
    failure("REJECTED", false),
  );
  await assert.rejects(
    instance.simulate("pout_example1", "processed"),
    failure("REJECTED", false),
  );
  assert.equal(calls, 0);
});

test('RazorpayX TEST refuses simulation fund accounts before making an HTTP request', async t => {
  const instance = gateway(environment({ PAYOUTS_MODE: 'razorpayx_test' }));
  let calls = 0;
  t.mock.method(globalThis, 'fetch', async () => { calls++; throw new Error('No provider request is allowed'); });
  await assert.rejects(instance.createPayout({ ...payout, fundAccountId: 'fa_sim' + '1'.repeat(24) }),
    (error: unknown) => error instanceof PayoutGatewayFailure && error.outcome === 'REJECTED');
  assert.equal(calls, 0);
});
