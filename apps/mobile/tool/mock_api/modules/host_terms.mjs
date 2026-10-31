/**
 * Host tutorial and terms (11A Host Tutorial & Terms). DEVELOPMENT ONLY: this module serves sample
 * data by design and must never be imported by the app. Contract and scenarios: host_terms.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const VERSION = '2.1';
const PLACEHOLDER =
  'Placeholder, content from Client. A short explanation of this topic for new hosts, written in a warm and simple way.';

export const scenarios = {
  terms_tutorial: {
    endpoint: 'GET /v1/host/tutorial',
    default: 'static',
    values: {
      static: '200, four guideline cards, no video (11A Static-*)',
      video: '200 with a tutorial video that unlocks at 90% (11A Video-*; hidden until the app has a player)',
      updated: '200, terms.updated true: the host accepted an older version (11A Terms-Updated)',
      contract_error: '200 without the required terms.version (11A load error)',
      slow: 'Waits 3 s, then answers like static (11A loading)',
      drop: 'Closes the connection without a response (11A load error)',
      server_error: '500 SERVER_ERROR (11A load error)',
    },
  },
  terms_accept: {
    endpoint: 'POST /v1/host/terms/accept',
    default: 'ok',
    values: {
      ok: '204: acceptance recorded; the session becomes a HOST at DONE (GET /v1/auth/session), the app opens 24',
      slow: 'Waits 3 s, then answers like ok (11A Saving)',
      drop: 'Closes the connection without a response (11A Error)',
      server_error: '500 SERVER_ERROR (11A Error)',
    },
  },
};

const SECTIONS = [
  { id: 'host_guidelines', topic: 'HOST_GUIDELINES', title: 'Host guidelines', body: PLACEHOLDER },
  { id: 'payout', topic: 'PAYOUT', title: 'Payout structure', body: PLACEHOLDER },
  { id: 'conduct', topic: 'CONDUCT', title: 'Code of conduct', body: PLACEHOLDER },
  { id: 'call_handling', topic: 'CALL_HANDLING', title: 'Call handling', body: PLACEHOLDER },
];

function tutorialBody(kind) {
  const body = {
    sections: SECTIONS,
    terms: { type: 'terms', version: VERSION, updated: kind === 'updated' },
    video: kind === 'video' ? { url: 'https://cdn.example.com/host-tutorial.mp4', unlock_at: 0.9 } : null,
  };
  if (kind === 'contract_error') delete body.terms.version;
  return body;
}

/** GET /v1/host/tutorial (Bearer auth). */
async function getTutorial(ctx) {
  await ready();
  const scenario = ctx.app.store.get().terms_tutorial;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return lib.json(200, tutorialBody(scenario));
}

/** POST /v1/host/terms/accept {"version"} (Bearer auth). */
async function accept(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().terms_accept);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const { version } = lib.bodyObject(ctx.body);
  if (typeof version !== 'string' || version === '') throw lib.errors.badRequest('version is required.');
  if (version !== VERSION) {
    throw new lib.ApiError(409, 'TERMS_VERSION_OUTDATED', 'The Host Terms have changed. Read the new version.');
  }
  // Approved and the terms accepted: host onboarding is over, so GET /v1/auth/session (`user`)
  // now answers with a host at DONE and the app opens the host app (24).
  ctx.app.lastSession = lib.sessionWith({ role: 'HOST', onboarding_step: 'DONE' });
  return lib.noContent();
}

export const routes = [
  { method: 'GET', path: '/v1/host/tutorial', keys: ['terms_tutorial'], handler: getTutorial },
  { method: 'POST', path: '/v1/host/terms/accept', keys: ['terms_accept'], handler: accept },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };

  for (const value of ['static', 'video', 'updated']) {
    await t.check(`terms_tutorial=${value} -> 200 with four sections`, async () => {
      await t.setState({ terms_tutorial: value });
      const res = await t.call('GET', '/v1/host/tutorial', auth);
      assert.equal(res.status, 200, res.text);
      assert.deepEqual(res.json.sections.map((s) => s.topic), ['HOST_GUIDELINES', 'PAYOUT', 'CONDUCT', 'CALL_HANDLING']);
      assert.deepEqual(res.json.terms, { type: 'terms', version: VERSION, updated: value === 'updated' });
      assert.equal(res.json.video === null, value !== 'video');
    });
  }
  await t.check('terms_tutorial=contract_error -> 200 without terms.version', async () => {
    await t.setState({ terms_tutorial: 'contract_error' });
    const res = await t.call('GET', '/v1/host/tutorial', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json.terms, 'version'), false);
  });
  await t.check('terms_tutorial=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ terms_tutorial: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/tutorial', auth), 500, 'SERVER_ERROR');
  });
  await t.check('terms_tutorial=drop -> connection destroyed with no response', async () => {
    await t.setState({ terms_tutorial: 'drop' });
    await t.assertDropped('GET', '/v1/host/tutorial', auth);
  });
  await t.check('host tutorial and terms without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/host/tutorial'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/host/terms/accept', { body: { version: VERSION } }), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('terms_accept=ok -> 204; no version 400; old version 409', async () => {
    await t.resetMock();
    const ok = await t.call('POST', '/v1/host/terms/accept', { ...auth, body: { version: VERSION } });
    assert.equal(ok.status, 204, ok.text);
    t.assertError(await t.call('POST', '/v1/host/terms/accept', { ...auth, body: {} }), 400, 'BAD_REQUEST');
    t.assertError(
      await t.call('POST', '/v1/host/terms/accept', { ...auth, body: { version: '1.0' } }),
      409,
      'TERMS_VERSION_OUTDATED',
    );
  });
  await t.check('terms_accept=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ terms_accept: 'server_error' });
    t.assertError(await t.call('POST', '/v1/host/terms/accept', { ...auth, body: { version: VERSION } }), 500, 'SERVER_ERROR');
  });
  await t.check('terms_accept=slow -> 3 s, then 204', async () => {
    await t.setState({ terms_accept: 'slow' });
    const res = await t.call('POST', '/v1/host/terms/accept', { ...auth, body: { version: VERSION } });
    assert.equal(res.status, 204);
    assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
  });
}
