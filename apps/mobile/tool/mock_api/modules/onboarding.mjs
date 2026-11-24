/**
 * Onboarding choices (screens 04 Gender, 05 Role Select, 12 Permissions Primer): save the gender
 * and read it back, save the role, report the permissions. Every save answers with the next session.
 * DEVELOPMENT ONLY: sample data by design, never shipped. Contract and scenarios in onboarding.md.
 *
 * `POST /v1/users/role` and `POST /v1/users/permissions` are proposals: the REST map
 * (docs/architecture/architecture.md §7.3) has `POST /users/gender` and `GET /users/me` but no call for the 05
 * choice (stored as `intended_role`, §21) or for closing the PERMISSIONS step.
 */
// The helpers of server.mjs, loaded by `ready()` at the start of every handler. A static import
// of '../server.mjs' deadlocks `node server.mjs` (its top-level `await main()` is still pending
// while main() imports this module).
import { rememberRole } from './profile.mjs';
import { profileFor } from './settings.mjs';

let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const GENDERS = ['FEMALE', 'MALE'];
const ROLES = ['USER', 'HOST'];
const PERMISSIONS = ['camera', 'microphone', 'notifications'];

/**
 * The gender saved with POST /v1/users/gender, per server instance. The mock has one user, so a
 * later POST replaces it; [reset] (POST /__mock/reset, a new account signing in) clears it.
 */
let savedGender = new WeakMap();

export function reset() {
  savedGender = new WeakMap();
}

const transport = {
  slow: 'Waits 3 s, then answers like ok',
  drop: 'Closes the connection without a response',
  server_error: '500 SERVER_ERROR',
};

export const scenarios = {
  gender_save: {
    endpoint: 'POST /v1/users/gender',
    default: 'ok',
    values: { ok: '200 with the next session: onboarding_step ROLE (05) for FEMALE, PROFILE (06) for MALE', ...transport },
  },
  users_me: {
    endpoint: 'GET /v1/users/me',
    default: 'ok',
    values: {
      ok: '200 with the gender saved by POST /v1/users/gender in this server run (null before)',
      female: '200 with gender FEMALE, whatever was saved',
      male: '200 with gender MALE, whatever was saved',
      ...transport,
    },
  },
  role_save: {
    endpoint: 'POST /v1/users/role',
    default: 'ok',
    values: { ok: '200 with the next session: onboarding_step PROFILE (06), role HOST for HOST', ...transport },
  },
  permissions_save: {
    endpoint: 'POST /v1/users/permissions',
    default: 'ok',
    values: { ok: '200 with the next session: onboarding_step DONE (13)', ...transport },
  },
};

function requireBearer(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

/** POST /v1/users/gender {"gender": "FEMALE" | "MALE"} */
async function postGender(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().gender_save);
  requireBearer(ctx);
  const { gender } = lib.bodyObject(ctx.body);
  if (!GENDERS.includes(gender)) throw lib.errors.badRequest('gender must be FEMALE or MALE.');
  savedGender.set(ctx.app, gender);
  // Only women can host (05 is skipped for men), so a man is always a user.
  if (gender === 'MALE') rememberRole(ctx.app, 'USER');
  const next = gender === 'FEMALE' ? 'ROLE' : 'PROFILE';
  return lib.json(200, { session: lib.sessionWith({ onboarding_step: next }) });
}

/** GET /v1/users/me */
async function getMe(ctx) {
  await ready();
  const scenario = ctx.app.store.get().users_me;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  // The profile fields (40, 40.1) come from settings.mjs; gender stays this module's.
  return lib.json(200, { ...profileFor(ctx), gender: genderOf(ctx) });
}

/** The gender `GET /v1/users/me` reports (also used by `PATCH /v1/users/me` in settings.mjs). */
export function genderOf(ctx) {
  const forced = { female: 'FEMALE', male: 'MALE' }[ctx.app.store.get().users_me];
  return forced ?? savedGender.get(ctx.app) ?? null;
}

/** POST /v1/users/role {"role": "USER" | "HOST"} */
async function postRole(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().role_save);
  requireBearer(ctx);
  const { role } = lib.bodyObject(ctx.body);
  if (!ROLES.includes(role)) throw lib.errors.badRequest('role must be USER or HOST.');
  rememberRole(ctx.app, role);
  return lib.json(200, { session: lib.sessionWith({ role, onboarding_step: 'PROFILE' }) });
}

/** POST /v1/users/permissions {"camera": bool, "microphone": bool, "notifications": bool} */
async function postPermissions(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().permissions_save);
  requireBearer(ctx);
  const body = lib.bodyObject(ctx.body);
  if (!PERMISSIONS.every((p) => typeof body[p] === 'boolean')) {
    throw lib.errors.badRequest('camera, microphone and notifications must be booleans.');
  }
  return lib.json(200, { session: lib.sessionWith({ onboarding_step: 'DONE' }) });
}

export const routes = [
  { method: 'POST', path: '/v1/users/gender', keys: ['gender_save'], handler: postGender },
  { method: 'GET', path: '/v1/users/me', keys: ['users_me', 'settings_profile'], handler: getMe },
  { method: 'POST', path: '/v1/users/role', keys: ['role_save'], handler: postRole },
  { method: 'POST', path: '/v1/users/permissions', keys: ['permissions_save'], handler: postPermissions },
];

// ---------------------------------------------------------------- smoke checks (smoke.mjs)
const TOKEN = 'smoke-token';
const ALL_GRANTED = { camera: true, microphone: true, notifications: true };

export async function smoke(t) {
  await ready();
  const post = (path, body, token = TOKEN) => t.call('POST', path, { body, token });
  const me = () => t.call('GET', '/v1/users/me', { token: TOKEN });
  const withState = async (patch, run) => {
    await t.setState(patch);
    try {
      await run();
    } finally {
      await t.resetMock();
    }
  };

  await t.check('GET /v1/users/me -> gender null before 04 saves one', async () => {
    const res = await me();
    t.assert.equal(res.status, 200, res.text);
    t.assert.equal(res.json.gender, null);
  });
  await t.check('POST /v1/users/gender -> the next session (FEMALE: ROLE, MALE: PROFILE); /users/me returns it', async () => {
    const female = await post('/v1/users/gender', { gender: 'FEMALE' });
    t.assert.equal(female.status, 200, female.text);
    t.assert.deepEqual(female.json, { session: lib.sessionWith({ onboarding_step: 'ROLE' }) });
    t.assert.equal((await me()).json.gender, 'FEMALE');
    const male = await post('/v1/users/gender', { gender: 'MALE' });
    t.assert.deepEqual(male.json, { session: lib.sessionWith({ onboarding_step: 'PROFILE' }) });
    t.assert.equal((await me()).json.gender, 'MALE');
  });
  await t.check('users_me=female / male force the gender', async () => {
    await withState({ users_me: 'female' }, async () => t.assert.equal((await me()).json.gender, 'FEMALE'));
    await withState({ users_me: 'male' }, async () => t.assert.equal((await me()).json.gender, 'MALE'));
  });
  await t.check('POST /v1/users/role -> PROFILE, role HOST for HOST', async () => {
    const user = await post('/v1/users/role', { role: 'USER' });
    t.assert.equal(user.status, 200, user.text);
    t.assert.deepEqual(user.json, { session: lib.sessionWith({ role: 'USER', onboarding_step: 'PROFILE' }) });
    const host = await post('/v1/users/role', { role: 'HOST' });
    t.assert.deepEqual(host.json, { session: lib.sessionWith({ role: 'HOST', onboarding_step: 'PROFILE' }) });
  });
  await t.check('POST /v1/users/permissions -> onboarding DONE', async () => {
    const res = await post('/v1/users/permissions', { camera: true, microphone: false, notifications: true });
    t.assert.equal(res.status, 200, res.text);
    t.assert.deepEqual(res.json, { session: lib.sessionWith({ onboarding_step: 'DONE' }) });
  });
  await t.check('bodies are validated (400 BAD_REQUEST) and every route needs the bearer token', async () => {
    t.assertError(await post('/v1/users/gender', { gender: 'OTHER' }), 400, 'BAD_REQUEST');
    t.assertError(await post('/v1/users/role', { role: 'ADMIN' }), 400, 'BAD_REQUEST');
    t.assertError(await post('/v1/users/permissions', { camera: true }), 400, 'BAD_REQUEST');
    t.assertError(await post('/v1/users/gender', { gender: 'MALE' }, null), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/users/me'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await post('/v1/users/role', { role: 'USER' }, null), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await post('/v1/users/permissions', ALL_GRANTED, null), 401, 'AUTH_UNAUTHENTICATED');
  });
  const calls = [
    ['gender_save', () => post('/v1/users/gender', { gender: 'FEMALE' }), ['POST', '/v1/users/gender', { body: { gender: 'FEMALE' }, token: TOKEN }]],
    ['users_me', me, ['GET', '/v1/users/me', { token: TOKEN }]],
    ['role_save', () => post('/v1/users/role', { role: 'USER' }), ['POST', '/v1/users/role', { body: { role: 'USER' }, token: TOKEN }]],
    ['permissions_save', () => post('/v1/users/permissions', ALL_GRANTED), ['POST', '/v1/users/permissions', { body: ALL_GRANTED, token: TOKEN }]],
  ];
  await t.check('server_error -> 500 SERVER_ERROR and drop -> no response, on every route', async () => {
    for (const [key, run, request] of calls) {
      await withState({ [key]: 'server_error' }, async () => t.assertError(await run(), 500, 'SERVER_ERROR'));
      await withState({ [key]: 'drop' }, async () => t.assertDropped(...request));
    }
  });
  await t.check('slow -> about 3 s, then like ok, on every route', async () => {
    await withState(Object.fromEntries(calls.map(([key]) => [key, 'slow'])), async () => {
      const results = await Promise.all(calls.map(([, run]) => run()));
      for (const res of results) {
        t.assert.equal(res.status, 200, res.text);
        t.assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
      }
    });
  });
}
