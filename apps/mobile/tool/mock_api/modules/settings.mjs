/**
 * Settings (40 Profile & Settings, 40.1 Edit Profile, 42 Account Deletion): the account's profile
 * as `GET /v1/users/me` returns it, `PATCH /v1/users/me`, and the deletion step-up
 * (`POST /v1/account/delete/otp`, `POST /v1/account/delete`).
 * DEVELOPMENT ONLY: sample data by design, never shipped. Contract and scenarios in settings.md.
 *
 * `GET /v1/users/me` is routed by onboarding.mjs (04 reads `gender` from it); its handler merges
 * `profileFor()` of this module into the answer, so both screens share one endpoint.
 */
import { genderOf } from './onboarding.mjs';
import { buildOptions } from './profile.mjs';
import { findUpload } from './uploads.mjs';

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see profile.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const transport = {
  slow: 'Waits 3 s, then answers like ok',
  drop: 'Closes the connection without a response',
  server_error: '500 SERVER_ERROR',
};

export const scenarios = {
  settings_profile: {
    endpoint: 'GET /v1/users/me',
    default: 'ok',
    values: {
      ok: 'The profile fields of the sample user Aarav (40 Default, 40.1 Default), plus any PATCH of this server run',
      host: 'The sample host Priya with a photo (40 Host-Account)',
      contract_error: 'Answers without "nickname" (40 card error, 40.1 Error)',
    },
  },
  settings_profile_update: {
    endpoint: 'PATCH /v1/users/me',
    default: 'ok',
    values: {
      ok: '200 with the profile as saved (40.1 Saved-Toast)',
      nickname_rejected: '400 PROFILE_NICKNAME_REJECTED (40.1 Nickname-Error)',
      ...transport,
    },
  },
  settings_delete_otp: {
    endpoint: 'POST /v1/account/delete/otp',
    default: 'ok',
    values: {
      ok: '200 {"phone_display","resend_after":42,"length":6} (42 OTP-Reauth)',
      rate_limited: '429 AUTH_OTP_RATE_LIMITED with retry_after 299',
      failed: '503 AUTH_OTP_SEND_FAILED',
      ...transport,
    },
  },
  settings_delete: {
    endpoint: 'POST /v1/account/delete',
    default: 'ok',
    values: {
      ok: '200 {"delete_at"} 14 days ahead; codes 111111 / 222222 / 333333 give the OTP errors (42 Deleted)',
      payout_pending: '409 ACCOUNT_PAYOUT_PENDING (42 Pending-Payout)',
      ...transport,
    },
  },
};

const DAY = 24 * 60 * 60 * 1000;
const GRACE_DAYS = 14;

const SAMPLE_USER = {
  nickname: 'Aarav',
  public_id: '4821930',
  avatar_url: null,
  date_of_birth: '1998-03-12',
  state: 'KA',
  languages: ['hi', 'en'],
};
const SAMPLE_HOST = {
  nickname: 'Priya',
  public_id: '5930214',
  avatar_url: null, // set per request: the mock photo URL on this host
  date_of_birth: '2002-08-04',
  state: 'MH',
  languages: ['hi', 'en'],
};

/** The PATCHed fields of this server run, per server instance (cleared by a restart). */
const saved = new WeakMap();

/**
 * The profile fields of `GET /v1/users/me` (everything but `gender`, which onboarding.mjs owns).
 * Called by onboarding.mjs's handler.
 */
export function profileFor(ctx) {
  const scenario = ctx.app.store.get().settings_profile;
  if (scenario === 'host') {
    return { ...SAMPLE_HOST, avatar_url: `http://${ctx.req.headers.host}/__mock/calls/photo/priya` };
  }
  const profile = { ...SAMPLE_USER, ...(saved.get(ctx.app) ?? {}) };
  if (scenario === 'contract_error') delete profile.nickname;
  return profile;
}

const NICKNAME_CHARS = /^[\p{L}\p{M}\p{N}_ ]+$/u;
// The same lists as GET /v1/profile/options (profile.mjs).
const OPTIONS = buildOptions();
const STATE_CODES = new Set(OPTIONS.states.map((s) => s.code));
const LANGUAGE_CODES = new Set(OPTIONS.languages.options.map((l) => l.code));

function requireBearer(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

/** PATCH /v1/users/me {"nickname"?, "state"?, "languages"?, "avatar_upload_id"?: string | null} */
async function patchMe(ctx) {
  await ready();
  const scenario = ctx.app.store.get().settings_profile_update;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  const body = lib.bodyObject(ctx.body);
  const known = ['nickname', 'state', 'languages', 'avatar_upload_id'];
  const unknown = Object.keys(body).filter((k) => !known.includes(k));
  if (unknown.length) throw lib.errors.badRequest(`Unknown or read-only fields: ${unknown.join(', ')}.`);
  if (Object.keys(body).length === 0) throw lib.errors.badRequest('Send at least one field to change.');
  const change = {};
  if (body.nickname !== undefined) {
    const n = body.nickname;
    if (typeof n !== 'string' || n.trim().length < 3 || [...n].length > 20 || !NICKNAME_CHARS.test(n)) {
      throw new lib.ApiError(400, 'PROFILE_NICKNAME_INVALID', 'Use 3 to 20 letters, numbers or underscores.');
    }
    if (scenario === 'nickname_rejected' || /\d{5}/.test(n)) {
      throw new lib.ApiError(400, 'PROFILE_NICKNAME_REJECTED', 'Please keep phone numbers and bad words out of your nickname.');
    }
    change.nickname = n;
  }
  if (body.state !== undefined) {
    if (!STATE_CODES.has(body.state)) {
      throw new lib.ApiError(400, 'PROFILE_STATE_INVALID', 'state must be one of the codes from GET /v1/profile/options.');
    }
    change.state = body.state;
  }
  if (body.languages !== undefined) {
    const langs = body.languages;
    if (!Array.isArray(langs) || langs.length < 1 || langs.length > 5 || new Set(langs).size !== langs.length
      || !langs.every((c) => LANGUAGE_CODES.has(c))) {
      throw new lib.ApiError(400, 'PROFILE_LANGUAGES_INVALID', 'Choose 1 to 5 languages from GET /v1/profile/options.');
    }
    change.languages = langs;
  }
  if (body.avatar_upload_id !== undefined) {
    if (body.avatar_upload_id === null) {
      change.avatar_url = null;
    } else {
      const upload = findUpload(body.avatar_upload_id);
      if (!upload || upload.purpose !== 'AVATAR' || upload.status !== 'READY') {
        throw new lib.ApiError(400, 'PROFILE_AVATAR_INVALID', 'avatar_upload_id must be a READY AVATAR upload, or null.');
      }
      change.avatar_url = `http://${ctx.req.headers.host}/mock-storage/uploads/${body.avatar_upload_id}`;
    }
  }
  saved.set(ctx.app, { ...(saved.get(ctx.app) ?? {}), ...change });
  return lib.json(200, { ...profileFor(ctx), gender: genderOf(ctx) });
}

/** POST /v1/account/delete/otp: sends a step-up code to the account's phone. */
async function postDeleteOtp(ctx) {
  await ready();
  const scenario = ctx.app.store.get().settings_delete_otp;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  if (scenario === 'rate_limited') {
    throw new lib.ApiError(429, 'AUTH_OTP_RATE_LIMITED', 'Too many code requests. Please wait before trying again.', { retry_after: 299 });
  }
  if (scenario === 'failed') throw new lib.ApiError(503, 'AUTH_OTP_SEND_FAILED', 'We could not send the code. Please try again.');
  return lib.json(200, { phone_display: '+91 98765 43210', resend_after: 42, length: 6 });
}

/** POST /v1/account/delete {"code": "123456"}: schedules the deletion (status DELETING). */
async function postDelete(ctx) {
  await ready();
  const scenario = ctx.app.store.get().settings_delete;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  const { code } = lib.bodyObject(ctx.body);
  if (typeof code !== 'string' || !/^\d{6}$/.test(code)) {
    throw new lib.ApiError(400, 'AUTH_OTP_INVALID', 'Enter the 6-digit code.', { attempts_left: 4 });
  }
  if (code === '111111') throw new lib.ApiError(400, 'AUTH_OTP_INVALID', "That code isn't right.", { attempts_left: 4 });
  if (code === '222222') throw new lib.ApiError(410, 'AUTH_OTP_EXPIRED', 'This code has expired. Request a new one.');
  if (code === '333333') throw new lib.ApiError(429, 'AUTH_OTP_LOCKED', 'Too many wrong codes. Try again later.', { retry_after: 899 });
  if (scenario === 'payout_pending') {
    throw new lib.ApiError(409, 'ACCOUNT_PAYOUT_PENDING', 'Wait for your pending withdrawal to finish before deleting.');
  }
  const deleteAt = new Date(Date.now() + GRACE_DAYS * DAY);
  deleteAt.setUTCHours(12, 0, 0, 0);
  return lib.json(200, { delete_at: deleteAt.toISOString() });
}

export const routes = [
  { method: 'PATCH', path: '/v1/users/me', keys: ['settings_profile_update'], handler: patchMe },
  { method: 'POST', path: '/v1/account/delete/otp', keys: ['settings_delete_otp'], handler: postDeleteOtp },
  { method: 'POST', path: '/v1/account/delete', keys: ['settings_delete'], handler: postDelete },
];

// ---------------------------------------------------------------- smoke checks (smoke.mjs)
const TOKEN = 'smoke-token';

export async function smoke(t) {
  await ready();
  const me = () => t.call('GET', '/v1/users/me', { token: TOKEN });
  const patch = (body, token = TOKEN) => t.call('PATCH', '/v1/users/me', { body, token });
  const sendCode = (token = TOKEN) => t.call('POST', '/v1/account/delete/otp', { token });
  const del = (code, token = TOKEN) => t.call('POST', '/v1/account/delete', { body: { code }, token });
  const withState = async (patchState, run) => {
    await t.setState(patchState);
    try {
      await run();
    } finally {
      await t.resetMock();
    }
  };
  const PROFILE_KEYS = ['nickname', 'public_id', 'avatar_url', 'date_of_birth', 'state', 'languages', 'gender'];

  await t.check('GET /v1/users/me -> the profile fields of 40 and 40.1 next to gender', async () => {
    const res = await me();
    t.assert.equal(res.status, 200, res.text);
    t.assert.deepEqual(Object.keys(res.json).sort(), [...PROFILE_KEYS].sort());
    t.assert.equal(res.json.nickname, 'Aarav');
    t.assert.equal(res.json.public_id, '4821930');
    t.assert.equal(res.json.date_of_birth, '1998-03-12');
    t.assert.deepEqual(res.json.languages, ['hi', 'en']);
  });
  await t.check('settings_profile=host -> Priya with a photo URL; contract_error -> no nickname', async () => {
    await withState({ settings_profile: 'host' }, async () => {
      const res = await me();
      t.assert.equal(res.json.nickname, 'Priya');
      t.assert.match(res.json.avatar_url, /^http:\/\/.+\/__mock\/calls\/photo\/priya$/);
    });
    await withState({ settings_profile: 'contract_error' }, async () => {
      t.assert.equal(Object.hasOwn((await me()).json, 'nickname'), false);
    });
  });
  await t.check('PATCH /v1/users/me -> 200 with the saved profile; GET returns the change', async () => {
    const res = await patch({ nickname: 'Aarav_K', state: 'MH', languages: ['hi', 'en', 'mr'] });
    t.assert.equal(res.status, 200, res.text);
    t.assert.equal(res.json.nickname, 'Aarav_K');
    t.assert.equal(res.json.state, 'MH');
    const after = (await me()).json;
    t.assert.equal(after.nickname, 'Aarav_K');
    t.assert.deepEqual(after.languages, ['hi', 'en', 'mr']);
    const removed = await patch({ avatar_upload_id: null });
    t.assert.equal(removed.json.avatar_url, null);
    await patch({ nickname: 'Aarav', state: 'KA', languages: ['hi', 'en'] });
  });
  await t.check('PATCH /v1/users/me validates every field and refuses read-only ones (400)', async () => {
    t.assertError(await patch({ nickname: 'Aa' }), 400, 'PROFILE_NICKNAME_INVALID');
    t.assertError(await patch({ nickname: 'Aarav!' }), 400, 'PROFILE_NICKNAME_INVALID');
    t.assertError(await patch({ nickname: 'Aarav 98765' }), 400, 'PROFILE_NICKNAME_REJECTED');
    t.assertError(await patch({ state: 'XX' }), 400, 'PROFILE_STATE_INVALID');
    t.assertError(await patch({ languages: [] }), 400, 'PROFILE_LANGUAGES_INVALID');
    t.assertError(await patch({ avatar_upload_id: 'upl_0000' }), 400, 'PROFILE_AVATAR_INVALID');
    t.assertError(await patch({ date_of_birth: '2000-01-01' }), 400, 'BAD_REQUEST');
    t.assertError(await patch({ gender: 'FEMALE' }), 400, 'BAD_REQUEST');
    t.assertError(await patch({}), 400, 'BAD_REQUEST');
  });
  await t.check('settings_profile_update=nickname_rejected -> 400 PROFILE_NICKNAME_REJECTED', async () => {
    await withState({ settings_profile_update: 'nickname_rejected' }, async () => {
      t.assertError(await patch({ nickname: 'Aarav_K' }), 400, 'PROFILE_NICKNAME_REJECTED');
    });
  });
  await t.check('POST /v1/account/delete/otp -> 200 with the phone, resend_after and length', async () => {
    const res = await sendCode();
    t.assert.equal(res.status, 200, res.text);
    t.assert.deepEqual(res.json, { phone_display: '+91 98765 43210', resend_after: 42, length: 6 });
  });
  await t.check('settings_delete_otp=rate_limited / failed -> 429 / 503', async () => {
    await withState({ settings_delete_otp: 'rate_limited' }, async () => {
      t.assertError(await sendCode(), 429, 'AUTH_OTP_RATE_LIMITED', { retry_after: 299 });
    });
    await withState({ settings_delete_otp: 'failed' }, async () => {
      t.assertError(await sendCode(), 503, 'AUTH_OTP_SEND_FAILED');
    });
  });
  await t.check('POST /v1/account/delete -> 200 with delete_at 14 days ahead', async () => {
    const res = await del('482913');
    t.assert.equal(res.status, 200, res.text);
    t.assert.deepEqual(Object.keys(res.json), ['delete_at']);
    const days = (Date.parse(res.json.delete_at) - Date.now()) / DAY;
    t.assert.ok(days > 13 && days <= 14.5, `delete_at is ${days} days ahead`);
  });
  await t.check('POST /v1/account/delete: magic codes give the OTP errors; payout_pending -> 409', async () => {
    t.assertError(await del('12'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
    t.assertError(await del('111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
    t.assertError(await del('222222'), 410, 'AUTH_OTP_EXPIRED');
    t.assertError(await del('333333'), 429, 'AUTH_OTP_LOCKED', { retry_after: 899 });
    await withState({ settings_delete: 'payout_pending' }, async () => {
      t.assertError(await del('482913'), 409, 'ACCOUNT_PAYOUT_PENDING');
    });
  });
  await t.check('PATCH /v1/users/me and the deletion routes need the bearer token', async () => {
    t.assertError(await patch({ nickname: 'Aarav' }, null), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await sendCode(null), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await del('482913', null), 401, 'AUTH_UNAUTHENTICATED');
  });
  const calls = [
    ['settings_profile_update', () => patch({ state: 'KA' }), ['PATCH', '/v1/users/me', { body: { state: 'KA' }, token: TOKEN }]],
    ['settings_delete_otp', () => sendCode(), ['POST', '/v1/account/delete/otp', { token: TOKEN }]],
    ['settings_delete', () => del('482913'), ['POST', '/v1/account/delete', { body: { code: '482913' }, token: TOKEN }]],
  ];
  await t.check('server_error -> 500 and drop -> no response, on every settings route', async () => {
    for (const [key, run, request] of calls) {
      await withState({ [key]: 'server_error' }, async () => t.assertError(await run(), 500, 'SERVER_ERROR'));
      await withState({ [key]: 'drop' }, async () => t.assertDropped(...request));
    }
  });
  await t.check('slow -> about 3 s, then like ok, on every settings route', async () => {
    await withState(Object.fromEntries(calls.map(([key]) => [key, 'slow'])), async () => {
      const results = await Promise.all(calls.map(([, run]) => run()));
      for (const res of results) {
        t.assert.equal(res.status, 200, res.text);
        t.assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
      }
    });
  });
}
