/**
 * Wallet (30 Recharge Store, 31 Transaction History, 48 Payment Result). DEVELOPMENT ONLY: this module serves sample data by design and must
 * never be imported by the app. Contract and scenarios: wallet.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  wallet_store: {
    endpoint: 'GET /v1/wallet/store',
    default: 'ok',
    values: {
      ok: '200, balance 1250, the four bundles 100 / 550 / 1200 / 3000 (30 Tab-Root, Pushed)',
      balance_zero: '200 like ok with balance 0 (30 Balance-Zero)',
      balance_five_digit: '200 like ok with balance 12480 (30 Balance-Five-Digit)',
      negative_balance: '200 like ok with balance -120 after a refund reversal (30 Negative-Balance)',
      contract_error: '200 with a bundle that has no price (30 Prices-Failed)',
      slow: 'Waits 3 s, then answers like ok (30 Loading)',
      drop: 'Closes the connection without a response (30 Prices-Failed)',
      server_error: '500 SERVER_ERROR (30 Prices-Failed)',
    },
  },
  wallet_transactions: {
    endpoint: 'GET /v1/wallet/transactions, GET /v1/wallet/transactions/:id, POST /v1/wallet/receipts/export',
    default: 'list',
    values: {
      list: '200, eight transactions over October and September in two pages of six (31 All, Load-More)',
      empty: '200, no transactions (31 Empty)',
      contract_error: '200 with a row of an unknown kind (31 Error)',
      slow: 'Waits 3 s, then answers like list (31 Loading)',
      drop: 'Closes the connection without a response (31 Error)',
      server_error: '500 SERVER_ERROR (31 Error; the export toast says it failed)',
    },
  },
  wallet_order: {
    endpoint: 'GET /v1/wallet/orders/:id',
    default: 'succeeded',
    values: {
      succeeded: '200, SUCCEEDED, 550 diamonds with 50 bonus, new balance 1800 (48 Success-Bonus)',
      succeeded_no_bonus: '200, SUCCEEDED, 100 diamonds, no bonus, new balance 1350 (48 Success-No-Bonus)',
      pending: '200, PENDING (48 Pending; the app polls every 5 s)',
      pending_then_succeeded: '200 PENDING on the first read, SUCCEEDED from the second read on (48 polling)',
      failed_declined: '200, FAILED with DECLINED (48 Failed-Declined)',
      failed_funds: '200, FAILED with INSUFFICIENT_FUNDS (48 Failed-Funds)',
      failed_store: '200, FAILED with STORE_ERROR (48 Failed-Store)',
      failed_timeout: '200, FAILED with TIMEOUT (48 Failed-Timeout)',
      contract_error: '200 with an unknown status (48 load error)',
      slow: 'Waits 3 s, then answers like succeeded (48 loading)',
      drop: 'Closes the connection without a response (48 load error)',
      server_error: '500 SERVER_ERROR (48 load error)',
    },
  },
};

// ------------------------------------------------------------------ store

const INR = (rupees) => ({ amount_minor: rupees * 100, currency: 'INR' });
const BUNDLES = [
  { id: 'B100', diamonds: 100, bonus_percent: 0, price: INR(299), vip: false },
  { id: 'B550', diamonds: 550, bonus_percent: 10, price: INR(499), vip: false },
  { id: 'B1200', diamonds: 1200, bonus_percent: 20, price: INR(699), vip: false },
  { id: 'B3000', diamonds: 3000, bonus_percent: 30, price: INR(999), vip: true },
];
// The in-call sheet (22) offers small top-ups.
const MICRO = [
  { id: 'M50', diamonds: 50, bonus_percent: 0, price: INR(49), vip: false },
  { id: 'M120', diamonds: 120, bonus_percent: 0, price: INR(99), vip: false },
  { id: 'M300', diamonds: 300, bonus_percent: 0, price: INR(199), vip: false },
];
const BALANCE = { balance_zero: 0, balance_five_digit: 12480, negative_balance: -120 };

/** GET /v1/wallet/store?context=in_call (Bearer auth). */
async function getStore(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wallet_store;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const context = ctx.query.get('context');
  if (context !== null && context !== 'in_call') throw lib.errors.badRequest('context must be in_call.');
  const bundles = structuredClone(context === 'in_call' ? MICRO : BUNDLES);
  if (scenario === 'contract_error') delete bundles[1].price;
  return lib.json(200, { balance: BALANCE[scenario] ?? 1250, bundles });
}

// ------------------------------------------------------------------ transactions

const TX = [
  { id: 'TX-1', kind: 'RECHARGE', created_at: '2026-10-09T03:30:00Z', diamonds: 550, status: 'SUCCEEDED', receipt_id: 'RCPT-88415' },
  { id: 'TX-2', kind: 'CALL', created_at: '2026-10-08T16:11:00Z', diamonds: -480, counterpart_name: 'Priya', call_mode: 'VIDEO', duration_seconds: 760 },
  { id: 'TX-3', kind: 'CHAT', created_at: '2026-10-08T12:32:00Z', diamonds: -9, counterpart_name: 'Ananya', message_count: 3 },
  { id: 'TX-4', kind: 'RECHARGE', created_at: '2026-10-05T07:45:00Z', diamonds: 100, status: 'PENDING', receipt_id: 'RCPT-88102' },
  { id: 'TX-5', kind: 'CALL', created_at: '2026-10-04T16:50:00Z', diamonds: -200, counterpart_name: 'Meera', call_mode: 'VOICE', duration_seconds: 302 },
  { id: 'TX-6', kind: 'RECHARGE', created_at: '2026-10-01T14:30:00Z', diamonds: 1200, status: 'FAILED', receipt_id: 'RCPT-87730' },
  { id: 'TX-7', kind: 'CALL', created_at: '2026-09-28T15:00:00Z', diamonds: -320, counterpart_name: 'Priya', call_mode: 'VOICE', duration_seconds: 480 },
  { id: 'TX-8', kind: 'RECHARGE', created_at: '2026-09-20T10:00:00Z', diamonds: 3000, status: 'SUCCEEDED', receipt_id: 'RCPT-86001' },
];
const DETAILS = {
  'TX-1': { bundle_diamonds: 550, bonus_diamonds: 50, amount_paid: INR(499), payment_method: 'Google Play', order_id: 'ORD-88415', invoice_id: 'INV-2026-1009-15' },
  'TX-4': { bundle_diamonds: 100, amount_paid: INR(299), payment_method: 'UPI', order_id: 'ORD-88102' },
  'TX-6': { bundle_diamonds: 1200, amount_paid: INR(699), payment_method: 'Card', order_id: 'ORD-87730' },
  'TX-8': { bundle_diamonds: 3000, bonus_diamonds: 900, amount_paid: INR(999), payment_method: 'App Store', order_id: 'ORD-86001', invoice_id: 'INV-2026-0920-01' },
  'TX-2': { rate_per_minute: 80 },
  'TX-5': { rate_per_minute: 40 },
  'TX-7': { rate_per_minute: 40 },
};
const TX_PAGE = 6;
const TX_CURSOR = 'tx-page-2';

async function txScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wallet_transactions;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (scenario === 'server_error') throw new lib.ApiError(500, 'SERVER_ERROR', 'Something went wrong.');
  return scenario;
}

/** GET /v1/wallet/transactions?tab=all|purchases&type=&status=&cursor= (Bearer auth). */
async function listTransactions(ctx) {
  const scenario = await txScenario(ctx);
  const tab = ctx.query.get('tab') ?? 'all';
  const type = ctx.query.get('type');
  const status = ctx.query.get('status');
  const cursor = ctx.query.get('cursor');
  if (tab !== 'all' && tab !== 'purchases') throw lib.errors.badRequest('tab must be all or purchases.');
  if (type !== null && !['recharge', 'call', 'chat'].includes(type)) throw lib.errors.badRequest('type must be recharge, call or chat.');
  if (status !== null && !['SUCCEEDED', 'PENDING', 'FAILED'].includes(status)) {
    throw lib.errors.badRequest('status must be SUCCEEDED, PENDING or FAILED.');
  }
  if (cursor !== null && cursor !== TX_CURSOR) throw lib.errors.badRequest('Unknown cursor.');
  if (scenario === 'empty') return lib.json(200, { items: [], next_cursor: null });
  const matching = TX.filter(
    (t) =>
      (tab === 'all' || t.kind === 'RECHARGE') &&
      (type === null || t.kind === type.toUpperCase()) &&
      (status === null || t.status === status),
  );
  const start = cursor === null ? 0 : TX_PAGE;
  const items = structuredClone(matching.slice(start, start + TX_PAGE));
  if (scenario === 'contract_error' && items.length > 0) items[0].kind = 'GIFT';
  return lib.json(200, { items, next_cursor: matching.length > start + TX_PAGE ? TX_CURSOR : null });
}

/** GET /v1/wallet/transactions/:id (Bearer auth). */
async function getTransaction(ctx) {
  await txScenario(ctx);
  const tx = TX.find((t) => t.id === ctx.params.id);
  if (!tx || !DETAILS[tx.id] && tx.kind !== 'CHAT') throw new lib.ApiError(404, 'NOT_FOUND', 'No such transaction.');
  return lib.json(200, { transaction: { ...tx, ...(DETAILS[tx.id] ?? {}) } });
}

/** POST /v1/wallet/receipts/export (Bearer auth): emails the receipts. */
async function exportReceipts(ctx) {
  await txScenario(ctx);
  return lib.json(202, {});
}

// ------------------------------------------------------------------ orders

const FAILED = {
  failed_declined: 'DECLINED',
  failed_funds: 'INSUFFICIENT_FUNDS',
  failed_store: 'STORE_ERROR',
  failed_timeout: 'TIMEOUT',
};

// Reads per order id, for pending_then_succeeded. Reset when the scenario value changes.
let reads = new Map();
let readsFor = null;

function orderBody(id, scenario) {
  if (readsFor !== scenario) {
    reads = new Map();
    readsFor = scenario;
  }
  const seen = reads.get(id) ?? 0;
  reads.set(id, seen + 1);

  if (scenario === 'succeeded_no_bonus') return { id, status: 'SUCCEEDED', diamonds: 100, new_balance: 1350 };
  if (scenario === 'pending' || (scenario === 'pending_then_succeeded' && seen === 0)) {
    return { id, status: 'PENDING', diamonds: 550, bonus_diamonds: 50 };
  }
  if (Object.hasOwn(FAILED, scenario)) {
    return { id, status: 'FAILED', diamonds: 550, bonus_diamonds: 50, failure_reason: FAILED[scenario] };
  }
  if (scenario === 'contract_error') return { id, status: 'REFUNDED', diamonds: 550 };
  return { id, status: 'SUCCEEDED', diamonds: 550, bonus_diamonds: 50, new_balance: 1800 };
}

/** GET /v1/wallet/orders/:id (Bearer auth). */
async function getOrder(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wallet_order;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const id = ctx.params.id;
  if (!/^ORD-[A-Za-z0-9-]{1,40}$/.test(id)) throw new lib.ApiError(404, 'NOT_FOUND', 'No such order.');
  return lib.json(200, { order: orderBody(id, scenario) });
}

export const routes = [
  { method: 'GET', path: '/v1/wallet/store', keys: ['wallet_store'], handler: getStore },
  { method: 'GET', path: '/v1/wallet/transactions', keys: ['wallet_transactions'], handler: listTransactions },
  { method: 'GET', path: '/v1/wallet/transactions/:id', keys: ['wallet_transactions'], handler: getTransaction },
  { method: 'POST', path: '/v1/wallet/receipts/export', keys: ['wallet_transactions'], handler: exportReceipts },
  { method: 'GET', path: '/v1/wallet/orders/:id', keys: ['wallet_order'], handler: getOrder },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const path = '/v1/wallet/orders/ORD-88415';

  await t.check('wallet_store=ok -> 200, balance 1250 and four bundles, VIP last', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/wallet/store', auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.balance, 1250);
    assert.deepEqual(
      res.json.bundles.map((b) => [b.diamonds, b.price.amount_minor, b.vip]),
      [[100, 29900, false], [550, 49900, false], [1200, 69900, false], [3000, 99900, true]],
    );
  });
  await t.check('wallet_store context=in_call -> three micro-bundles; an unknown context -> 400', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/wallet/store?context=in_call', auth);
    assert.deepEqual(res.json.bundles.map((b) => b.diamonds), [50, 120, 300]);
    t.assertError(await t.call('GET', '/v1/wallet/store?context=x', auth), 400, 'BAD_REQUEST');
  });
  await t.check('wallet_store balances: zero, five digits, negative', async () => {
    for (const [value, balance] of Object.entries(BALANCE)) {
      await t.setState({ wallet_store: value });
      assert.equal((await t.call('GET', '/v1/wallet/store', auth)).json.balance, balance);
    }
  });
  await t.check('wallet_store=contract_error -> a bundle without a price', async () => {
    await t.setState({ wallet_store: 'contract_error' });
    assert.equal((await t.call('GET', '/v1/wallet/store', auth)).json.bundles[1].price, undefined);
  });
  await t.check('wallet_transactions=list -> six rows and a cursor, then the last two', async () => {
    await t.resetMock();
    const first = await t.call('GET', '/v1/wallet/transactions?tab=all', auth);
    assert.equal(first.status, 200, first.text);
    assert.equal(first.json.items.length, 6);
    assert.equal(first.json.next_cursor, 'tx-page-2');
    const second = await t.call('GET', '/v1/wallet/transactions?tab=all&cursor=tx-page-2', auth);
    assert.deepEqual(second.json.items.map((x) => x.id), ['TX-7', 'TX-8']);
    assert.equal(second.json.next_cursor, null);
  });
  await t.check('wallet_transactions filters: purchases, type, status; bad values -> 400', async () => {
    await t.resetMock();
    const purchases = await t.call('GET', '/v1/wallet/transactions?tab=purchases', auth);
    assert.ok(purchases.json.items.every((x) => x.kind === 'RECHARGE'));
    const calls = await t.call('GET', '/v1/wallet/transactions?tab=all&type=call', auth);
    assert.ok(calls.json.items.every((x) => x.kind === 'CALL'));
    const pending = await t.call('GET', '/v1/wallet/transactions?tab=purchases&status=PENDING', auth);
    assert.deepEqual(pending.json.items.map((x) => x.id), ['TX-4']);
    t.assertError(await t.call('GET', '/v1/wallet/transactions?tab=x', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/wallet/transactions?type=gift', auth), 400, 'BAD_REQUEST');
  });
  await t.check('wallet_transactions detail: a receipt, a call, and 404', async () => {
    await t.resetMock();
    const receipt = await t.call('GET', '/v1/wallet/transactions/TX-1', auth);
    assert.equal(receipt.json.transaction.order_id, 'ORD-88415');
    assert.equal(receipt.json.transaction.amount_paid.amount_minor, 49900);
    const call = await t.call('GET', '/v1/wallet/transactions/TX-2', auth);
    assert.equal(call.json.transaction.rate_per_minute, 80);
    t.assertError(await t.call('GET', '/v1/wallet/transactions/TX-99', auth), 404, 'NOT_FOUND');
  });
  await t.check('wallet_transactions export -> 202; empty -> no rows; contract_error -> unknown kind', async () => {
    await t.resetMock();
    assert.equal((await t.call('POST', '/v1/wallet/receipts/export', auth)).status, 202);
    await t.setState({ wallet_transactions: 'empty' });
    assert.deepEqual((await t.call('GET', '/v1/wallet/transactions', auth)).json.items, []);
    await t.setState({ wallet_transactions: 'contract_error' });
    assert.equal((await t.call('GET', '/v1/wallet/transactions', auth)).json.items[0].kind, 'GIFT');
  });
  await t.check('wallet_transactions=server_error -> 500 on the list and the export', async () => {
    await t.setState({ wallet_transactions: 'server_error' });
    t.assertError(await t.call('GET', '/v1/wallet/transactions', auth), 500, 'SERVER_ERROR');
    t.assertError(await t.call('POST', '/v1/wallet/receipts/export', auth), 500, 'SERVER_ERROR');
  });
  await t.check('wallet_store without a token -> 401; server_error -> 500', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/wallet/store'), 401, 'AUTH_UNAUTHENTICATED');
    await t.setState({ wallet_store: 'server_error' });
    t.assertError(await t.call('GET', '/v1/wallet/store', auth), 500, 'SERVER_ERROR');
  });

  await t.check('wallet_order without a token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', path), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('wallet_order=succeeded -> 200 with bonus and new balance', async () => {
    await t.resetMock();
    const res = await t.call('GET', path, auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json.order, {
      id: 'ORD-88415',
      status: 'SUCCEEDED',
      diamonds: 550,
      bonus_diamonds: 50,
      new_balance: 1800,
    });
  });
  await t.check('an id that is not an order id -> 404 NOT_FOUND', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/wallet/orders/nope', auth), 404, 'NOT_FOUND');
  });
  await t.check('wallet_order=pending_then_succeeded -> PENDING, then SUCCEEDED', async () => {
    await t.setState({ wallet_order: 'pending_then_succeeded' });
    assert.equal((await t.call('GET', path, auth)).json.order.status, 'PENDING');
    const second = await t.call('GET', path, auth);
    assert.equal(second.json.order.status, 'SUCCEEDED');
    assert.equal(second.json.order.new_balance, 1800);
  });
  await t.check('wallet_order=failed_* -> FAILED with each reason', async () => {
    for (const [value, reason] of Object.entries(FAILED)) {
      await t.setState({ wallet_order: value });
      const res = await t.call('GET', path, auth);
      assert.equal(res.json.order.status, 'FAILED');
      assert.equal(res.json.order.failure_reason, reason);
    }
  });
  await t.check('wallet_order=contract_error -> an unknown status', async () => {
    await t.setState({ wallet_order: 'contract_error' });
    assert.equal((await t.call('GET', path, auth)).json.order.status, 'REFUNDED');
  });
  await t.check('wallet_order=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ wallet_order: 'server_error' });
    t.assertError(await t.call('GET', path, auth), 500, 'SERVER_ERROR');
  });
  await t.check('wallet_order=drop -> connection closed', async () => {
    await t.setState({ wallet_order: 'drop' });
    await t.assertDropped('GET', path, auth);
  });
}
