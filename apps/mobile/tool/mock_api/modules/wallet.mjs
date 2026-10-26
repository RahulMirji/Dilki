/**
 * Wallet (48 Payment Result). DEVELOPMENT ONLY: this module serves sample data by design and must
 * never be imported by the app. Contract and scenarios: wallet.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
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

export const routes = [{ method: 'GET', path: '/v1/wallet/orders/:id', keys: ['wallet_order'], handler: getOrder }];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const path = '/v1/wallet/orders/ORD-88415';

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
