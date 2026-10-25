/**
 * Live photo (06A Live Photo). DEVELOPMENT ONLY: this module serves sample data by design and
 * must never be imported by the app. Contract and scenarios: live_photo.md.
 *
 * The photo itself goes through the uploads endpoints (uploads.mjs, purpose LIVE_PHOTO); this
 * module only attaches an upload to the account, or skips the step.
 */

// The helpers of server.mjs, loaded by `ready()` in every handler. A static import of
// '../server.mjs' deadlocks `node server.mjs` (its top-level `await main()` is still pending
// while main() imports this module).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  live_photo: {
    endpoint: 'POST /v1/users/live-photo, POST /v1/users/live-photo/skip',
    default: 'ok',
    values: {
      ok: '200 with the next session (onboarding_step PERMISSIONS): 06A goes on to 12',
      rejected: '422 LIVE_PHOTO_REJECTED on POST /v1/users/live-photo (06A Upload-Failed); skip still works',
      server_error: '500 SERVER_ERROR on both (06A Upload-Failed; Skip for now stays on the Intro)',
      slow: 'Waits 3 s, then answers like ok (06A Uploading stays full for 3 s)',
      drop: 'Closes the connection without a response (06A Upload-Failed)',
    },
  },
};

/** The session after the live photo step: the permissions primer (12) comes next. */
const nextSession = () => lib.sessionWith({ onboarding_step: 'PERMISSIONS' });

/** POST /v1/users/live-photo {"upload_id"} (Bearer auth). */
async function postLivePhoto(ctx) {
  await ready();
  const scenario = ctx.app.store.get().live_photo;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const { upload_id: uploadId } = lib.bodyObject(ctx.body);
  if (typeof uploadId !== 'string' || uploadId.trim() === '') {
    throw lib.errors.badRequest('upload_id must be the id of a LIVE_PHOTO upload.');
  }
  if (scenario === 'rejected') {
    throw new lib.ApiError(422, 'LIVE_PHOTO_REJECTED', "This photo can't be used. Take another one.");
  }
  return lib.json(200, { session: nextSession() });
}

/** POST /v1/users/live-photo/skip (Bearer auth): no live photo for now. */
async function postSkip(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().live_photo);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return lib.json(200, { session: nextSession() });
}

export const routes = [
  { method: 'POST', path: '/v1/users/live-photo', keys: ['live_photo'], handler: postLivePhoto },
  { method: 'POST', path: '/v1/users/live-photo/skip', keys: ['live_photo'], handler: postSkip },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const body = { upload_id: 'upl_0123456789abcdef' };
  const submit = (options = {}) => t.call('POST', '/v1/users/live-photo', { ...auth, body, ...options });
  const skip = () => t.call('POST', '/v1/users/live-photo/skip', auth);
  const next = {
    session: {
      status: 'ACTIVE',
      role: 'USER',
      onboarding_step: 'PERMISSIONS',
      legal_acceptance_required: false,
      strike_pending: false,
    },
  };

  await t.check('POST /v1/users/live-photo and /skip -> 200 with the next session (onboarding_step PERMISSIONS)', async () => {
    const res = await submit();
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, next);
    const skipped = await skip();
    assert.equal(skipped.status, 200, skipped.text);
    assert.deepEqual(skipped.json, next);
  });
  await t.check('POST /v1/users/live-photo needs an upload_id (400 BAD_REQUEST) and a bearer token (401)', async () => {
    t.assertError(await submit({ body: {} }), 400, 'BAD_REQUEST');
    t.assertError(await submit({ body: { upload_id: '' } }), 400, 'BAD_REQUEST');
    t.assertError(await t.call('POST', '/v1/users/live-photo', { body }), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/users/live-photo/skip'), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('live_photo=rejected -> 422 LIVE_PHOTO_REJECTED; skip still answers 200', async () => {
    await t.setState({ live_photo: 'rejected' });
    t.assertError(await submit(), 422, 'LIVE_PHOTO_REJECTED');
    assert.equal((await skip()).status, 200);
    await t.resetMock();
  });
  await t.check('live_photo=server_error -> 500, drop -> no response, slow -> 3 s then ok', async () => {
    await t.setState({ live_photo: 'server_error' });
    t.assertError(await submit(), 500, 'SERVER_ERROR');
    t.assertError(await skip(), 500, 'SERVER_ERROR');
    await t.setState({ live_photo: 'drop' });
    await t.assertDropped('POST', '/v1/users/live-photo', { ...auth, body });
    await t.setState({ live_photo: 'slow' });
    const res = await submit();
    assert.equal(res.status, 200, res.text);
    assert.ok(res.ms >= 2900, `answered after ${Math.round(res.ms)} ms`);
    await t.resetMock();
  });
}
