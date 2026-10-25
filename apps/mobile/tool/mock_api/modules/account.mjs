/**
 * Account deletion grace period (03A Account Restore). DEVELOPMENT ONLY: this module serves
 * sample data by design and must never be imported by the app. Contract and scenarios: account.md.
 */

// The helpers of server.mjs, loaded by `ready()` in every handler. A static import of
// '../server.mjs' deadlocks `node server.mjs` (its top-level `await main()` is still pending
// while main() imports this module).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const DAY = 24 * 60 * 60 * 1000;
const RESTORE_LIMIT_MESSAGE = 'This account has used all its restores for now. Contact support.';

export const scenarios = {
  account_deletion: {
    endpoint: 'GET /v1/account/deletion',
    default: 'ok',
    values: {
      ok: '200: 12 days left, 1,250 diamonds, not a host, nothing pending, restore allowed (03A Default)',
      host: '200: an approved host with a pending withdrawal (03A Host-Account)',
      last_day: '200 with days_left 1 (03A Last-Day)',
      limit_reached: '200 with can_restore false (03A Restore-Limit-Reached)',
      contract_error: '200 without days_left (03A Error, no details)',
      server_error: '500 SERVER_ERROR (03A Error, no details)',
      slow: 'Waits 3 s, then answers like ok (03A loading)',
      drop: 'Closes the connection without a response (03A Error, no details)',
    },
  },
  account_restore: {
    endpoint: 'POST /v1/account/restore',
    default: 'ok',
    values: {
      ok: '200 with the next session, ACTIVE (role HOST when account_deletion=host): 13, or 24 for a host',
      limit_reached: '403 ACCOUNT_RESTORE_LIMIT (03A Restore-Limit-Reached)',
      server_error: '500 SERVER_ERROR (03A Error)',
      slow: 'Waits 3 s, then answers like ok (03A Restoring)',
      drop: 'Closes the connection without a response (03A Error)',
    },
  },
};

/** The deletion details of each `account_deletion` value. */
function deletionDetails(kind) {
  const daysLeft = kind === 'last_day' ? 1 : 12;
  // Midday UTC of the deletion day, so every time zone shows the same date.
  const deleteAt = new Date(Date.now() + daysLeft * DAY);
  deleteAt.setUTCHours(12, 0, 0, 0);
  const host = kind === 'host';
  const details = {
    delete_at: deleteAt.toISOString(),
    days_left: daysLeft,
    diamond_balance: 1250,
    approved_host: host,
    pending_withdrawals: host ? { amount: 1400, currency: 'INR', display: '₹ 1,400' } : null,
    can_restore: kind !== 'limit_reached',
  };
  if (kind === 'contract_error') delete details.days_left;
  return details;
}

/** GET /v1/account/deletion (Bearer auth). */
async function getDeletion(ctx) {
  await ready();
  const scenario = ctx.app.store.get().account_deletion;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return lib.json(200, deletionDetails(scenario));
}

/** POST /v1/account/restore (Bearer auth): the account is ACTIVE again, the next session comes back. */
async function postRestore(ctx) {
  await ready();
  const state = ctx.app.store.get();
  await lib.applyTransportScenario(ctx, state.account_restore);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (state.account_restore === 'limit_reached' || state.account_deletion === 'limit_reached') {
    throw new lib.ApiError(403, 'ACCOUNT_RESTORE_LIMIT', RESTORE_LIMIT_MESSAGE);
  }
  const session = lib.sessionWith(state.account_deletion === 'host' ? { role: 'HOST' } : {});
  return lib.json(200, { session });
}

export const routes = [
  { method: 'GET', path: '/v1/account/deletion', keys: ['account_deletion'], handler: getDeletion },
  { method: 'POST', path: '/v1/account/restore', keys: ['account_deletion', 'account_restore'], handler: postRestore },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const isoUtc = (v) => typeof v === 'string' && v.endsWith('Z') && !Number.isNaN(Date.parse(v));
  const get = () => t.call('GET', '/v1/account/deletion', auth);
  const restore = () => t.call('POST', '/v1/account/restore', auth);
  const session = (role) => ({
    status: 'ACTIVE',
    role,
    onboarding_step: 'DONE',
    legal_acceptance_required: false,
    strike_pending: false,
  });

  await t.check('GET /v1/account/deletion -> 200 with the deletion details (account_deletion=ok)', async () => {
    const res = await get();
    assert.equal(res.status, 200, res.text);
    const { delete_at: deleteAt, ...rest } = res.json;
    assert.deepEqual(rest, { days_left: 12, diamond_balance: 1250, approved_host: false, pending_withdrawals: null, can_restore: true });
    assert.ok(isoUtc(deleteAt), `delete_at must be ISO 8601 UTC: ${deleteAt}`);
    assert.ok(Date.parse(deleteAt) > Date.now(), 'the deletion lies ahead');
  });
  await t.check('account_deletion=host, last_day, limit_reached, contract_error -> the matching details', async () => {
    await t.setState({ account_deletion: 'host' });
    const host = (await get()).json;
    assert.equal(host.approved_host, true);
    assert.deepEqual(host.pending_withdrawals, { amount: 1400, currency: 'INR', display: '₹ 1,400' });
    await t.setState({ account_deletion: 'last_day' });
    assert.equal((await get()).json.days_left, 1);
    await t.setState({ account_deletion: 'limit_reached' });
    assert.equal((await get()).json.can_restore, false);
    await t.setState({ account_deletion: 'contract_error' });
    assert.equal(Object.hasOwn((await get()).json, 'days_left'), false);
    await t.resetMock();
  });
  await t.check('GET /v1/account/deletion and POST /v1/account/restore without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    t.assertError(await t.call('GET', '/v1/account/deletion'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/account/restore'), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('POST /v1/account/restore -> 200 with the next session; HOST for account_deletion=host', async () => {
    const res = await restore();
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, { session: session('USER') });
    await t.setState({ account_deletion: 'host' });
    assert.deepEqual((await restore()).json, { session: session('HOST') });
    await t.resetMock();
  });
  await t.check('account_restore=limit_reached (or account_deletion=limit_reached) -> 403 ACCOUNT_RESTORE_LIMIT', async () => {
    await t.setState({ account_restore: 'limit_reached' });
    t.assertError(await restore(), 403, 'ACCOUNT_RESTORE_LIMIT');
    await t.setState({ account_restore: 'ok', account_deletion: 'limit_reached' });
    t.assertError(await restore(), 403, 'ACCOUNT_RESTORE_LIMIT');
    await t.resetMock();
  });
  await t.check('server_error -> 500 and drop -> no response, for both keys', async () => {
    await t.setState({ account_deletion: 'server_error', account_restore: 'server_error' });
    t.assertError(await get(), 500, 'SERVER_ERROR');
    t.assertError(await restore(), 500, 'SERVER_ERROR');
    await t.setState({ account_deletion: 'drop', account_restore: 'drop' });
    await t.assertDropped('GET', '/v1/account/deletion', auth);
    await t.assertDropped('POST', '/v1/account/restore', auth);
    await t.resetMock();
  });
  await t.check('slow -> 3 s, then the normal answer, for both keys', async () => {
    await t.setState({ account_deletion: 'slow', account_restore: 'slow' });
    const [details, restored] = await Promise.all([get(), restore()]);
    for (const res of [details, restored]) {
      assert.equal(res.status, 200, res.text);
      assert.ok(res.ms >= 2900, `answered after ${Math.round(res.ms)} ms`);
    }
    assert.equal(details.json.days_left, 12);
    await t.resetMock();
  });
}
