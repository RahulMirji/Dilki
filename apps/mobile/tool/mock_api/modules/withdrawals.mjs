/**
 * Withdrawals (34 Withdrawal Confirm, 34.1 step-up, 35 Withdrawal History). DEVELOPMENT ONLY: this module serves sample
 * data by design and must never be imported by the app. Contract and scenarios: withdrawals.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  wd_kyc: {
    endpoint: 'GET /v1/host/kyc',
    default: 'verified',
    values: {
      verified: '200, VERIFIED (34 opens the form)',
      not_started: '200, NOT_STARTED (34 KYC-Blocked)',
      in_review: '200, IN_REVIEW (34 KYC-Blocked)',
      rejected: '200, REJECTED (34 KYC-Blocked)',
      contract_error: '200 with an unknown status (34 load error)',
      slow: 'Waits 3 s, then answers like verified (34 loading)',
      drop: 'Closes the connection without a response (34 load error)',
      server_error: '500 SERVER_ERROR (34 load error)',
    },
  },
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
  wd_step_up: {
    endpoint: 'POST /v1/auth/step-up/send, POST /v1/auth/step-up/verify',
    default: 'ok',
    values: {
      ok: 'send 200 with a 6-digit challenge to +91 98765 43210 (resend after 42 s); verify accepts 482915 (34.1 OTP)',
      wrong: 'verify 400 AUTH_OTP_INVALID with attempts_left 2 (34.1 OTP-Wrong)',
      expired: 'verify 410 AUTH_OTP_EXPIRED',
      locked: 'send and verify 429 AUTH_OTP_LOCKED with retry_after 900',
      send_error: 'send 500 SERVER_ERROR (34.1 send failed)',
      slow: 'Waits 3 s on both, then answers like ok (34.1 sending, Confirming)',
      drop: 'Closes the connection without a response (34.1 network message)',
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

// ------------------------------------------------------------------ KYC and options

const KYC = { verified: 'VERIFIED', not_started: 'NOT_STARTED', in_review: 'IN_REVIEW', rejected: 'REJECTED' };

/** GET /v1/host/kyc (Bearer auth). */
async function getKyc(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wd_kyc;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return lib.json(200, { kyc_status: KYC[scenario] ?? 'PAUSED' });
}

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
  const stepUp = ctx.req.headers['x-step-up-token'];
  if (typeof stepUp !== 'string' || stepUp.trim() === '' || scenario === 'step_up_invalid') {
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

// ------------------------------------------------------------------ step-up

const CODE = '482915';
const CHALLENGE = 'SU-1';
const PURPOSES = ['WITHDRAWAL', 'ACCOUNT_DELETION'];

async function stepUpScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().wd_step_up;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const { purpose } = lib.bodyObject(ctx.body);
  if (!PURPOSES.includes(purpose)) throw lib.errors.badRequest('purpose must be WITHDRAWAL or ACCOUNT_DELETION.');
  return scenario;
}

/** POST /v1/auth/step-up/send (Bearer auth) {purpose}. */
async function sendStepUp(ctx) {
  const scenario = await stepUpScenario(ctx);
  if (scenario === 'send_error') throw lib.errors.serverError();
  if (scenario === 'locked') throw lib.errors.otpLocked(900);
  return lib.json(200, {
    challenge: { challenge_id: CHALLENGE, masked_destination: '+91 98765 43210', code_length: 6, resend_after_seconds: 42 },
  });
}

/** POST /v1/auth/step-up/verify (Bearer auth) {purpose, challenge_id, code}. */
async function verifyStepUp(ctx) {
  const scenario = await stepUpScenario(ctx);
  const { challenge_id: challenge, code } = lib.bodyObject(ctx.body);
  if (challenge !== CHALLENGE) throw new lib.ApiError(404, 'NOT_FOUND', 'No such challenge.');
  if (typeof code !== 'string' || !/^\d{6}$/.test(code)) throw lib.errors.otpFormat();
  if (scenario === 'locked') throw lib.errors.otpLocked(900);
  if (scenario === 'expired') throw lib.errors.otpExpired();
  if (scenario === 'wrong' || code !== CODE) throw lib.errors.otpWrong(2);
  return lib.json(200, { step_up_token: 'mock-step-up-withdrawal' });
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
  { method: 'GET', path: '/v1/host/kyc', keys: ['wd_kyc'], handler: getKyc },
  { method: 'GET', path: '/v1/host/withdrawals/options', keys: ['wd_options'], handler: getOptions },
  { method: 'GET', path: '/v1/host/withdrawals/quote', keys: ['wd_options'], handler: getQuote },
  { method: 'POST', path: '/v1/host/withdrawals', keys: ['wd_create'], handler: createWithdrawal },
  { method: 'GET', path: '/v1/host/withdrawals', keys: ['wd_history'], handler: listWithdrawals },
  { method: 'POST', path: '/v1/auth/step-up/send', keys: ['wd_step_up'], handler: sendStepUp },
  { method: 'POST', path: '/v1/auth/step-up/verify', keys: ['wd_step_up'], handler: verifyStepUp },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const createWith = (key, amount = 10000) => ({
    ...auth,
    body: { amount_diamonds: amount },
    headers: { 'Idempotency-Key': key, 'X-Step-Up-Token': 'mock-step-up-withdrawal' },
  });
  const verify = (code) => ({ ...auth, body: { purpose: 'WITHDRAWAL', challenge_id: CHALLENGE, code } });

  await t.check('withdrawals without a token -> 401 on every endpoint', async () => {
    await t.resetMock();
    for (const r of routes) {
      const path = r.path.endsWith('/quote') ? `${r.path}?amount_diamonds=10000` : r.path;
      t.assertError(await t.call(r.method, path, r.method === 'GET' ? {} : { body: {} }), 401, 'AUTH_UNAUTHENTICATED');
    }
  });
  await t.check('wd_kyc: VERIFIED by default, each blocked status, contract_error unknown, server_error 500', async () => {
    await t.resetMock();
    assert.equal((await t.call('GET', '/v1/host/kyc', auth)).json.kyc_status, 'VERIFIED');
    for (const [value, status] of Object.entries(KYC)) {
      await t.setState({ wd_kyc: value });
      assert.equal((await t.call('GET', '/v1/host/kyc', auth)).json.kyc_status, status);
    }
    await t.setState({ wd_kyc: 'contract_error' });
    assert.equal((await t.call('GET', '/v1/host/kyc', auth)).json.kyc_status, 'PAUSED');
    await t.setState({ wd_kyc: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/kyc', auth), 500, 'SERVER_ERROR');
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
  await t.check('wd_step_up=ok -> a 6-digit challenge; 482915 passes, another code is wrong, a bad purpose 400', async () => {
    await t.resetMock();
    const sent = await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'WITHDRAWAL' } });
    assert.equal(sent.status, 200, sent.text);
    assert.deepEqual(sent.json.challenge, {
      challenge_id: CHALLENGE,
      masked_destination: '+91 98765 43210',
      code_length: 6,
      resend_after_seconds: 42,
    });
    const ok = await t.call('POST', '/v1/auth/step-up/verify', verify(CODE));
    assert.equal(ok.json.step_up_token, 'mock-step-up-withdrawal');
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify('000000')), 400, 'AUTH_OTP_INVALID', {
      attempts_left: 2,
    });
    t.assertError(await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'X' } }), 400, 'BAD_REQUEST');
    const deletion = await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'ACCOUNT_DELETION' } });
    assert.equal(deletion.status, 200);
  });
  await t.check('wd_step_up: wrong, expired, locked, send_error, drop', async () => {
    await t.setState({ wd_step_up: 'wrong' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify(CODE)), 400, 'AUTH_OTP_INVALID', {
      attempts_left: 2,
    });
    await t.setState({ wd_step_up: 'expired' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify(CODE)), 410, 'AUTH_OTP_EXPIRED');
    await t.setState({ wd_step_up: 'locked' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'WITHDRAWAL' } }), 429, 'AUTH_OTP_LOCKED', {
      retry_after: 900,
    });
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify(CODE)), 429, 'AUTH_OTP_LOCKED', {
      retry_after: 900,
    });
    await t.setState({ wd_step_up: 'send_error' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'WITHDRAWAL' } }), 500, 'SERVER_ERROR');
    await t.setState({ wd_step_up: 'drop' });
    await t.assertDropped('POST', '/v1/auth/step-up/verify', verify(CODE));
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
