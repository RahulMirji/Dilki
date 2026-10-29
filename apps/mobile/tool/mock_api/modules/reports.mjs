/**
 * Reports (39 Report Sheet). DEVELOPMENT ONLY: this module serves sample data by design and must
 * never be imported by the app. Contract and scenarios: reports.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler. A static import
// deadlocks `node server.mjs` (its top-level `await main()` is pending while main() imports this).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const CONTEXTS = new Set(['PROFILE', 'CALL', 'CHAT']);
const REASONS = new Set(['NUDITY', 'HARASSMENT', 'UNDERAGE', 'FRAUD', 'IMPERSONATION']);
const COMMENT_MAX = 500;
const EVIDENCE_MAX = 3;
const KEEP_KEYS = 50; // older idempotency keys are forgotten so the mock never grows without bound

/** Idempotency-Key -> the first answer. */
const answered = new Map();
let nextCase = 20481;

export const scenarios = {
  report_target: {
    endpoint: 'GET /v1/reports/target',
    default: 'ok',
    values: {
      ok: '200 with the person behind the profile, call or chat (Priya)',
      not_found: '404 REPORT_TARGET_NOT_FOUND (load error banner on 39)',
      contract_error: '200 without target.name (load error banner on 39)',
      slow: 'Waits 3 s, then answers like ok (title skeleton)',
      drop: 'Closes the connection without a response (load error banner)',
      server_error: '500 SERVER_ERROR (load error banner)',
    },
  },
  report_submit: {
    endpoint: 'POST /v1/reports',
    default: 'ok',
    values: {
      ok: '201 {"case_id"}: the report is filed and the person blocked (39 Success)',
      slow: 'Waits 3 s, then answers like ok (39 Submitting)',
      drop: 'Closes the connection without a response (39 Error)',
      server_error: '500 SERVER_ERROR (39 Error)',
    },
  },
};

/** GET /v1/reports/target?context=PROFILE|CALL|CHAT&id= (Bearer auth). */
async function getTarget(ctx) {
  await ready();
  const scenario = ctx.app.store.get().report_target;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const context = ctx.query.get('context');
  const id = (ctx.query.get('id') ?? '').trim();
  if (!CONTEXTS.has(context)) throw lib.errors.badRequest('context must be PROFILE, CALL or CHAT.');
  if (id === '') throw lib.errors.badRequest('id is required.');
  if (scenario === 'not_found') throw new lib.ApiError(404, 'REPORT_TARGET_NOT_FOUND', 'There is no one to report here.');
  if (scenario === 'contract_error') return lib.json(200, { target: { id: 'h_priya' } });
  return lib.json(200, { target: { id: 'h_priya', name: 'Priya' } });
}

function validate(body) {
  if (typeof body.target_id !== 'string' || body.target_id.trim() === '') throw lib.errors.badRequest('target_id is required.');
  if (!REASONS.has(body.reason)) throw lib.errors.badRequest(`reason must be one of ${[...REASONS].join(', ')}.`);
  const evidence = body.evidence_asset_ids;
  if (!Array.isArray(evidence) || evidence.length > EVIDENCE_MAX || !evidence.every((e) => typeof e === 'string' && e !== '')) {
    throw lib.errors.badRequest(`evidence_asset_ids must be a list of at most ${EVIDENCE_MAX} upload IDs.`);
  }
  if (body.comment !== null && (typeof body.comment !== 'string' || [...body.comment].length > COMMENT_MAX)) {
    throw lib.errors.badRequest(`comment must be null or a string of at most ${COMMENT_MAX} characters.`);
  }
  const context = body.context;
  if (!lib.isPlainObject(context) || !CONTEXTS.has(context.kind) || typeof context.id !== 'string' || context.id === '') {
    throw lib.errors.badRequest('context must be {"kind": PROFILE|CALL|CHAT, "id": string}.');
  }
}

/** POST /v1/reports (Bearer auth, Idempotency-Key): files the report and blocks the target. */
async function submit(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().report_submit);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const body = lib.bodyObject(ctx.body);
  validate(body);
  const key = ctx.req.headers['idempotency-key'];
  if (typeof key === 'string' && answered.has(key)) return lib.json(201, answered.get(key));
  const answer = { case_id: `RPT-${nextCase++}` };
  if (typeof key === 'string') {
    answered.set(key, answer);
    if (answered.size > KEEP_KEYS) answered.delete(answered.keys().next().value);
  }
  return lib.json(201, answer);
}

export const routes = [
  { method: 'GET', path: '/v1/reports/target', keys: ['report_target'], handler: getTarget },
  { method: 'POST', path: '/v1/reports', keys: ['report_submit'], handler: submit },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const draft = {
    target_id: 'h_priya',
    reason: 'HARASSMENT',
    evidence_asset_ids: [],
    comment: null,
    context: { kind: 'PROFILE', id: 'h_priya' },
  };
  const post = (body, headers = {}) => t.call('POST', '/v1/reports', { ...auth, body, headers });

  await t.check('reports endpoints without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/reports/target?context=PROFILE&id=h_priya'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/reports', { body: draft }), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('report_target=ok -> 200 with the target; bad context or id -> 400', async () => {
    for (const kind of CONTEXTS) {
      const res = await t.call('GET', `/v1/reports/target?context=${kind}&id=x1`, auth);
      assert.equal(res.status, 200, res.text);
      assert.deepEqual(res.json, { target: { id: 'h_priya', name: 'Priya' } });
    }
    t.assertError(await t.call('GET', '/v1/reports/target?context=POST&id=x1', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/reports/target?context=CALL', auth), 400, 'BAD_REQUEST');
  });
  await t.check('report_target=not_found and contract_error', async () => {
    await t.setState({ report_target: 'not_found' });
    t.assertError(await t.call('GET', '/v1/reports/target?context=CALL&id=c1', auth), 404, 'REPORT_TARGET_NOT_FOUND');
    await t.setState({ report_target: 'contract_error' });
    const res = await t.call('GET', '/v1/reports/target?context=CALL&id=c1', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json.target, 'name'), false);
  });
  await t.check('report_submit=ok -> 201 with a case ID; the same Idempotency-Key answers the same case', async () => {
    await t.resetMock();
    const first = await post({ ...draft, evidence_asset_ids: ['upl_1'], comment: 'Rude on the call' }, { 'Idempotency-Key': 'k-1' });
    assert.equal(first.status, 201, first.text);
    assert.match(first.json.case_id, /^RPT-\d+$/);
    const again = await post({ ...draft, evidence_asset_ids: ['upl_1'], comment: 'Rude on the call' }, { 'Idempotency-Key': 'k-1' });
    assert.deepEqual(again.json, first.json);
    const other = await post(draft, { 'Idempotency-Key': 'k-2' });
    assert.notEqual(other.json.case_id, first.json.case_id);
  });
  await t.check('POST /v1/reports validates every field -> 400 BAD_REQUEST', async () => {
    for (const bad of [
      { ...draft, target_id: '' },
      { ...draft, reason: 'SPAM' },
      { ...draft, evidence_asset_ids: 'upl_1' },
      { ...draft, evidence_asset_ids: ['a', 'b', 'c', 'd'] },
      { ...draft, comment: 'x'.repeat(COMMENT_MAX + 1) },
      { ...draft, context: { kind: 'PROFILE' } },
      { ...draft, context: { kind: 'FEED', id: 'x' } },
    ]) {
      t.assertError(await post(bad), 400, 'BAD_REQUEST');
    }
  });
  await t.check('reports scenarios server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ report_target: 'server_error', report_submit: 'server_error' });
    t.assertError(await t.call('GET', '/v1/reports/target?context=CALL&id=c1', auth), 500, 'SERVER_ERROR');
    t.assertError(await post(draft), 500, 'SERVER_ERROR');
  });
  await t.check('reports scenarios drop -> connection destroyed with no response', async () => {
    await t.setState({ report_target: 'drop', report_submit: 'drop' });
    await t.assertDropped('GET', '/v1/reports/target?context=CALL&id=c1', auth);
    await t.assertDropped('POST', '/v1/reports', { ...auth, body: draft });
  });
  await t.check('reports scenarios slow -> 3 s, then the normal answer', async () => {
    await t.setState({ report_target: 'slow', report_submit: 'slow' });
    const [target, filed] = await Promise.all([t.call('GET', '/v1/reports/target?context=CALL&id=c1', auth), post(draft)]);
    assert.deepEqual([target.status, filed.status], [200, 201]);
    for (const res of [target, filed]) assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
  });
}
