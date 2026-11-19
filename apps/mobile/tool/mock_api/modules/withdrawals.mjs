/**
 * Withdrawals (34 Withdrawal Confirm, 35 Withdrawal History). DEVELOPMENT ONLY: this module serves sample
 * data by design and must never be imported by the app. Contract and scenarios: withdrawals.md.
 */

import { isStepUpToken, stepUpTokenFor } from './step_up.mjs';

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

// GET /v1/host/kyc, which 34 reads first, is served by payouts.mjs (scenario `payout_kyc`; `verified` opens the form).
export const scenarios = {
  wd_options: {
    endpoint: 'GET /v1/host/withdrawals/options, GET /v1/host/withdrawals/quote',
    default: 'ok',
    values: {
      ok: '200, 12,400 available, 5,000 minimum, UPI ••• 1234; quotes at 0.7 US cent per diamond, $1.00 fee (34 Default)',
      bank: '200 like ok with a bank account ••• 4521',
      low_balance: '200 like ok with 3,200 available, below the minimum (34 Below-Minimum on any amount)',
      quote_error: 'options like ok; the quote answers 500 SERVER_ERROR (34 estimate failed)',
      contract_error: '200 with a negative available balance (34 load error)',
      slow: 'Waits 3 s on both, then answers like ok (34 loading, estimate skeleton)',
      drop: 'Closes the connection without a response (34 load error)',
      server_error: '500 SERVER_ERROR (34 load error)',
    },
  },
  wd_create: {
    endpoint: 'POST /v1/host/withdrawals',
    default: 'ok',
    values: {
      ok: '201, the withdrawal WD-30215 with the net payout and the destination (34.1 Requested)',
      kyc_not_verified: '403 KYC_NOT_VERIFIED (34 KYC-Blocked)',
      insufficient: '409 INSUFFICIENT_BALANCE (34 reloads the limits)',
      below_minimum: '422 WITHDRAWAL_BELOW_MINIMUM (34 reloads the limits)',
      step_up_invalid: '403 STEP_UP_INVALID (34 request failed)',
      drop: 'Closes the connection without a response (34 request failed; the retry reuses the Idempotency-Key)',
      server_error: '500 SERVER_ERROR (34 request failed)',
    },
  },
  wd_history: {
    endpoint: 'GET /v1/host/withdrawals',
    default: 'list',
    values: {
      list: '200, six withdrawals in two pages of four: Pending, Processing, Completed, Failed, then two Completed (35 Default)',
      empty: '200, no withdrawals (35 Empty)',
      contract_error: '200 with a row of an unknown status (35 error)',
      slow: 'Waits 3 s, then answers like list (35 Loading)',
      drop: 'Closes the connection without a response (35 error)',
      server_error: '500 SERVER_ERROR (35 error)',
    },
  },
};

// ------------------------------------------------------------------ options

const USD = (cents) => ({ amount_minor: cents, currency: 'USD' });
const UPI = { method_type: 'UPI', masked_account: '••• 1234' };
const BANK = { method_type: 'BANK', masked_account: '••• 4521' };
const MINIMUM = 5000;
const FEE_CENTS = 100;

function available(scenario) {
  if (scenario === 'low_balance') return 3200;
  if (scenario === 'contract_error') return -1;
  return 12400;
}

async function optionsScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wd_options;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return scenario;
}

/** GET /v1/host/withdrawals/options (Bearer auth). */
async function getOptions(ctx) {
  const scenario = await optionsScenario(ctx);
  return lib.json(200, {
    available_diamonds: available(scenario),
    minimum_diamonds: MINIMUM,
    destination: scenario === 'bank' ? BANK : UPI,
  });
}

/** GET /v1/host/withdrawals/quote?amount_diamonds= (Bearer auth): 0.7 US cent per diamond, minus a flat fee. */
async function getQuote(ctx) {
  const scenario = await optionsScenario(ctx);
  if (scenario === 'quote_error') throw lib.errors.serverError();
  const raw = ctx.query.get('amount_diamonds');
  if (raw === null || !/^[1-9]\d{0,8}$/.test(raw)) throw lib.errors.badRequest('amount_diamonds must be a positive integer.');
  const amount = Number(raw);
  const gross = Math.round(amount * 0.7);
  return lib.json(200, {
    quote: { amount_diamonds: amount, fiat_amount: USD(gross), fee: USD(FEE_CENTS), net: USD(Math.max(gross - FEE_CENTS, 0)) },
  });
}

// ------------------------------------------------------------------ create

// Idempotency-Key -> the withdrawal created for it, so a retried request is answered with the same one.
const created = new Map();

/** POST /v1/host/withdrawals (Bearer auth, X-Step-Up-Token, Idempotency-Key). */
async function createWithdrawal(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wd_create;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const key = ctx.req.headers['idempotency-key'];
  if (typeof key !== 'string' || key.trim() === '') throw lib.errors.badRequest('Idempotency-Key is required.');
  // A token of a passed step-up for WITHDRAWAL (step_up.mjs); another purpose's token is refused.
  if (!isStepUpToken(ctx.req, 'WITHDRAWAL') || scenario === 'step_up_invalid') {
    throw new lib.ApiError(403, 'STEP_UP_INVALID', 'Confirm it is you again.');
  }
  const amount = lib.bodyObject(ctx.body).amount_diamonds;
  if (!Number.isInteger(amount) || amount <= 0) throw lib.errors.badRequest('amount_diamonds must be a positive integer.');
  if (scenario === 'kyc_not_verified') throw new lib.ApiError(403, 'KYC_NOT_VERIFIED', 'Complete KYC to withdraw.');
  if (scenario === 'insufficient' || amount > 12400) {
    throw new lib.ApiError(409, 'INSUFFICIENT_BALANCE', 'You do not have that many diamonds.');
  }
  if (scenario === 'below_minimum' || amount < MINIMUM) {
    throw new lib.ApiError(422, 'WITHDRAWAL_BELOW_MINIMUM', `The minimum withdrawal is ${MINIMUM} diamonds.`);
  }
  if (!created.has(key)) {
    created.set(key, { id: 'WD-30215', net: USD(Math.round(amount * 0.7) - FEE_CENTS), destination: UPI });
  }
  return lib.json(201, { withdrawal: created.get(key) });
}

// ------------------------------------------------------------------ history

const HISTORY = [
  { id: 'W-6', reference: 'WD-30215', amount_diamonds: 10000, created_at: '2026-10-09T06:30:00Z', status: 'PENDING', payout: USD(6900), destination: UPI },
  { id: 'W-5', reference: 'WD-30102', amount_diamonds: 8000, created_at: '2026-10-01T06:30:00Z', status: 'PROCESSING', payout: USD(5500), destination: UPI },
  { id: 'W-4', reference: 'WD-29870', amount_diamonds: 12500, created_at: '2026-09-15T06:30:00Z', status: 'COMPLETED', payout: USD(8650), destination: UPI, receipt_url: 'https://frndu.app/receipts/WD-29870.pdf' },
  { id: 'W-3', reference: 'WD-29711', amount_diamonds: 6000, created_at: '2026-09-02T06:30:00Z', status: 'FAILED', payout: USD(4100), destination: UPI, failure_reason: 'The bank rejected this payout.' },
  { id: 'W-2', reference: 'WD-29104', amount_diamonds: 7000, created_at: '2026-08-12T06:30:00Z', status: 'COMPLETED', payout: USD(4800), destination: BANK },
  { id: 'W-1', reference: 'WD-28630', amount_diamonds: 5000, created_at: '2026-07-28T06:30:00Z', status: 'COMPLETED', payout: USD(3400), destination: BANK },
];
const PAGE = 4;
const CURSOR = 'wd-page-2';

/** GET /v1/host/withdrawals?cursor= (Bearer auth). */
async function listWithdrawals(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wd_history;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const cursor = ctx.query.get('cursor');
  if (cursor !== null && cursor !== CURSOR) throw lib.errors.badRequest('Unknown cursor.');
  if (scenario === 'empty') return lib.json(200, { items: [], next_cursor: null });
  const start = cursor === null ? 0 : PAGE;
  const items = structuredClone(HISTORY.slice(start, start + PAGE));
  if (scenario === 'contract_error') items[0].status = 'ON_HOLD';
  return lib.json(200, { items, next_cursor: HISTORY.length > start + PAGE ? CURSOR : null });
}

export const routes = [
  { method: 'GET', path: '/v1/host/withdrawals/options', keys: ['wd_options'], handler: getOptions },
  { method: 'GET', path: '/v1/host/withdrawals/quote', keys: ['wd_options'], handler: getQuote },
  { method: 'POST', path: '/v1/host/withdrawals', keys: ['wd_create'], handler: createWithdrawal },
  { method: 'GET', path: '/v1/host/withdrawals', keys: ['wd_history'], handler: listWithdrawals },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const createWith = (key, amount = 10000) => ({
    ...auth,
    body: { amount_diamonds: amount },
    headers: { 'Idempotency-Key': key, 'X-Step-Up-Token': stepUpTokenFor('WITHDRAWAL') },
  });

  await t.check('withdrawals without a token -> 401 on every endpoint', async () => {
    await t.resetMock();
    for (const r of routes) {
      const path = r.path.endsWith('/quote') ? `${r.path}?amount_diamonds=10000` : r.path;
      t.assertError(await t.call(r.method, path, r.method === 'GET' ? {} : { body: {} }), 401, 'AUTH_UNAUTHENTICATED');
    }
  });
  await t.check('34 reads GET /v1/host/kyc from payouts.mjs: payout_kyc=verified -> status VERIFIED', async () => {
    await t.resetMock();
    await t.setState({ payout_kyc: 'verified' });
    assert.equal((await t.call('GET', '/v1/host/kyc', auth)).json.status, 'VERIFIED');
  });
  await t.check('wd_options=ok -> limits and UPI; the quote of 10,000 is $70.00 - $1.00 = $69.00', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/host/withdrawals/options', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, { available_diamonds: 12400, minimum_diamonds: 5000, destination: UPI });
    const quote = await t.call('GET', '/v1/host/withdrawals/quote?amount_diamonds=10000', auth);
    assert.deepEqual(quote.json.quote, { amount_diamonds: 10000, fiat_amount: USD(7000), fee: USD(100), net: USD(6900) });
    t.assertError(await t.call('GET', '/v1/host/withdrawals/quote?amount_diamonds=0', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/host/withdrawals/quote', auth), 400, 'BAD_REQUEST');
  });
  await t.check('wd_options: bank, low_balance, contract_error, quote_error, drop', async () => {
    await t.setState({ wd_options: 'bank' });
    assert.deepEqual((await t.call('GET', '/v1/host/withdrawals/options', auth)).json.destination, BANK);
    await t.setState({ wd_options: 'low_balance' });
    assert.equal((await t.call('GET', '/v1/host/withdrawals/options', auth)).json.available_diamonds, 3200);
    await t.setState({ wd_options: 'contract_error' });
    assert.equal((await t.call('GET', '/v1/host/withdrawals/options', auth)).json.available_diamonds, -1);
    await t.setState({ wd_options: 'quote_error' });
    assert.equal((await t.call('GET', '/v1/host/withdrawals/options', auth)).status, 200);
    t.assertError(await t.call('GET', '/v1/host/withdrawals/quote?amount_diamonds=10000', auth), 500, 'SERVER_ERROR');
    await t.setState({ wd_options: 'drop' });
    await t.assertDropped('GET', '/v1/host/withdrawals/options', auth);
  });
  await t.check('wd_create=ok -> 201; the same Idempotency-Key answers the same withdrawal', async () => {
    await t.resetMock();
    const first = await t.call('POST', '/v1/host/withdrawals', createWith('smoke-key-1'));
    assert.equal(first.status, 201, first.text);
    assert.deepEqual(first.json.withdrawal, { id: 'WD-30215', net: USD(6900), destination: UPI });
    const again = await t.call('POST', '/v1/host/withdrawals', createWith('smoke-key-1', 9000));
    assert.deepEqual(again.json.withdrawal, first.json.withdrawal);
  });
  await t.check('wd_create: missing headers, bad amount and the limits', async () => {
    await t.resetMock();
    const noKey = { ...auth, body: { amount_diamonds: 10000 }, headers: { 'X-Step-Up-Token': 'x' } };
    t.assertError(await t.call('POST', '/v1/host/withdrawals', noKey), 400, 'BAD_REQUEST');
    const noStepUp = { ...auth, body: { amount_diamonds: 10000 }, headers: { 'Idempotency-Key': 'k' } };
    t.assertError(await t.call('POST', '/v1/host/withdrawals', noStepUp), 403, 'STEP_UP_INVALID');
    const deletionToken = { ...auth, body: { amount_diamonds: 10000 }, headers: { 'Idempotency-Key': 'k5', 'X-Step-Up-Token': stepUpTokenFor('ACCOUNT_DELETION') } };
    t.assertError(await t.call('POST', '/v1/host/withdrawals', deletionToken), 403, 'STEP_UP_INVALID');
    t.assertError(await t.call('POST', '/v1/host/withdrawals', createWith('k2', 0)), 400, 'BAD_REQUEST');
    t.assertError(await t.call('POST', '/v1/host/withdrawals', createWith('k3', 2000)), 422, 'WITHDRAWAL_BELOW_MINIMUM');
    t.assertError(await t.call('POST', '/v1/host/withdrawals', createWith('k4', 15000)), 409, 'INSUFFICIENT_BALANCE');
  });
  await t.check('wd_create error scenarios', async () => {
    const cases = {
      kyc_not_verified: [403, 'KYC_NOT_VERIFIED'],
      insufficient: [409, 'INSUFFICIENT_BALANCE'],
      below_minimum: [422, 'WITHDRAWAL_BELOW_MINIMUM'],
      step_up_invalid: [403, 'STEP_UP_INVALID'],
      server_error: [500, 'SERVER_ERROR'],
    };
    for (const [value, [status, code]] of Object.entries(cases)) {
      await t.setState({ wd_create: value });
      t.assertError(await t.call('POST', '/v1/host/withdrawals', createWith(`k-${value}`)), status, code);
    }
    await t.setState({ wd_create: 'drop' });
    await t.assertDropped('POST', '/v1/host/withdrawals', createWith('k-drop'));
  });
  await t.check('wd_history=list -> four rows and a cursor, then the last two', async () => {
    await t.resetMock();
    const first = await t.call('GET', '/v1/host/withdrawals', auth);
    assert.equal(first.status, 200, first.text);
    assert.deepEqual(first.json.items.map((x) => x.status), ['PENDING', 'PROCESSING', 'COMPLETED', 'FAILED']);
    assert.equal(first.json.items[3].failure_reason, 'The bank rejected this payout.');
    assert.equal(first.json.next_cursor, CURSOR);
    const second = await t.call('GET', `/v1/host/withdrawals?cursor=${CURSOR}`, auth);
    assert.deepEqual(second.json.items.map((x) => x.reference), ['WD-29104', 'WD-28630']);
    assert.equal(second.json.next_cursor, null);
    t.assertError(await t.call('GET', '/v1/host/withdrawals?cursor=x', auth), 400, 'BAD_REQUEST');
  });
  await t.check('wd_history: empty, contract_error, server_error, drop', async () => {
    await t.setState({ wd_history: 'empty' });
    assert.deepEqual((await t.call('GET', '/v1/host/withdrawals', auth)).json.items, []);
    await t.setState({ wd_history: 'contract_error' });
    assert.equal((await t.call('GET', '/v1/host/withdrawals', auth)).json.items[0].status, 'ON_HOLD');
    await t.setState({ wd_history: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/withdrawals', auth), 500, 'SERVER_ERROR');
    await t.setState({ wd_history: 'drop' });
    await t.assertDropped('GET', '/v1/host/withdrawals', auth);
  });
}
