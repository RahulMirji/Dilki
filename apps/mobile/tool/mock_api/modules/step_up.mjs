/**
 * Step-up re-authentication (34.1 for a withdrawal, 42 for account deletion): one contract for every
 * protected action. DEVELOPMENT ONLY: this module serves sample data by design and must never be
 * imported by the app. Contract and scenarios: step_up.md.
 *
 * A passed check answers a token scoped to its purpose; the protected endpoint takes it as the
 * `X-Step-Up-Token` header (withdrawals.mjs, settings.mjs) and checks it with `isStepUpToken`.
 */

let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  step_up: {
    endpoint: 'POST /v1/auth/step-up/send, POST /v1/auth/step-up/verify',
    default: 'ok',
    values: {
      ok: 'send 200 with a 6-digit challenge to +91 ••••• 43210 (resend after 42 s); verify accepts 482915 (34.1 OTP, 42 OTP-Reauth)',
      wrong: 'verify 400 AUTH_OTP_INVALID with attempts_left 2 (34.1 OTP-Wrong)',
      expired: 'verify 410 AUTH_OTP_EXPIRED',
      locked: 'send and verify 429 AUTH_OTP_LOCKED with retry_after 900',
      send_error: 'send 500 SERVER_ERROR (34.1 send failed, 42 send toast)',
      slow: 'Waits 3 s on both, then answers like ok (34.1 sending, Confirming)',
      drop: 'Closes the connection without a response (34.1 network message)',
    },
  },
};

export const CODE = '482915';
export const CHALLENGE = 'SU-1';
const PURPOSES = ['WITHDRAWAL', 'ACCOUNT_DELETION'];

/** The token a passed step-up answers for [purpose]. */
export const stepUpTokenFor = (purpose) => `mock-step-up-${purpose.toLowerCase()}`;

/** True when the `X-Step-Up-Token` header of [req] is a passed step-up for [purpose]. */
export function isStepUpToken(req, purpose) {
  return req.headers['x-step-up-token'] === stepUpTokenFor(purpose);
}

async function stepUpScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().step_up;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const { purpose } = lib.bodyObject(ctx.body);
  if (!PURPOSES.includes(purpose)) throw lib.errors.badRequest('purpose must be WITHDRAWAL or ACCOUNT_DELETION.');
  return { scenario, purpose };
}

/** POST /v1/auth/step-up/send (Bearer auth) {purpose}. */
async function sendStepUp(ctx) {
  const { scenario } = await stepUpScenario(ctx);
  if (scenario === 'send_error') throw lib.errors.serverError();
  if (scenario === 'locked') throw lib.errors.otpLocked(900);
  return lib.json(200, {
    challenge: { challenge_id: CHALLENGE, masked_destination: '+91 ••••• 43210', code_length: 6, resend_after_seconds: 42 },
  });
}

/** POST /v1/auth/step-up/verify (Bearer auth) {purpose, challenge_id, code}. */
async function verifyStepUp(ctx) {
  const { scenario, purpose } = await stepUpScenario(ctx);
  const { challenge_id: challenge, code } = lib.bodyObject(ctx.body);
  if (challenge !== CHALLENGE) throw new lib.ApiError(404, 'NOT_FOUND', 'No such challenge.');
  if (typeof code !== 'string' || !/^\d{6}$/.test(code)) throw lib.errors.otpFormat();
  if (scenario === 'locked') throw lib.errors.otpLocked(900);
  if (scenario === 'expired') throw lib.errors.otpExpired();
  if (scenario === 'wrong' || code !== CODE) throw lib.errors.otpWrong(2);
  return lib.json(200, { step_up_token: stepUpTokenFor(purpose) });
}

export const routes = [
  { method: 'POST', path: '/v1/auth/step-up/send', keys: ['step_up'], handler: sendStepUp },
  { method: 'POST', path: '/v1/auth/step-up/verify', keys: ['step_up'], handler: verifyStepUp },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const verify = (code, purpose = 'WITHDRAWAL') => ({ ...auth, body: { purpose, challenge_id: CHALLENGE, code } });

  await t.check('step-up without a token -> 401', async () => {
    await t.resetMock();
    for (const r of routes) t.assertError(await t.call(r.method, r.path, { body: {} }), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('step_up=ok -> a 6-digit challenge; 482915 passes with a token for its purpose; a bad purpose 400', async () => {
    await t.resetMock();
    const sent = await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'WITHDRAWAL' } });
    assert.equal(sent.status, 200, sent.text);
    assert.deepEqual(sent.json.challenge, {
      challenge_id: CHALLENGE,
      masked_destination: '+91 ••••• 43210',
      code_length: 6,
      resend_after_seconds: 42,
    });
    assert.equal((await t.call('POST', '/v1/auth/step-up/verify', verify(CODE))).json.step_up_token, 'mock-step-up-withdrawal');
    const deletion = await t.call('POST', '/v1/auth/step-up/verify', verify(CODE, 'ACCOUNT_DELETION'));
    assert.equal(deletion.json.step_up_token, 'mock-step-up-account_deletion');
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify('000000')), 400, 'AUTH_OTP_INVALID', {
      attempts_left: 2,
    });
    t.assertError(await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'X' } }), 400, 'BAD_REQUEST');
  });
  await t.check('step_up: wrong, expired, locked, send_error, drop', async () => {
    await t.setState({ step_up: 'wrong' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify(CODE)), 400, 'AUTH_OTP_INVALID', {
      attempts_left: 2,
    });
    await t.setState({ step_up: 'expired' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify(CODE)), 410, 'AUTH_OTP_EXPIRED');
    await t.setState({ step_up: 'locked' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'WITHDRAWAL' } }), 429, 'AUTH_OTP_LOCKED', {
      retry_after: 900,
    });
    t.assertError(await t.call('POST', '/v1/auth/step-up/verify', verify(CODE)), 429, 'AUTH_OTP_LOCKED', {
      retry_after: 900,
    });
    await t.setState({ step_up: 'send_error' });
    t.assertError(await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'WITHDRAWAL' } }), 500, 'SERVER_ERROR');
    await t.setState({ step_up: 'slow' });
    const started = Date.now();
    assert.equal((await t.call('POST', '/v1/auth/step-up/send', { ...auth, body: { purpose: 'WITHDRAWAL' } })).status, 200);
    assert.ok(Date.now() - started >= 2900, 'slow waits about 3 s');
    await t.setState({ step_up: 'drop' });
    await t.assertDropped('POST', '/v1/auth/step-up/verify', verify(CODE));
  });
}
