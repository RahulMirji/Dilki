/**
 * Basic profile (screen 06): the form's reference data and limits, the nickname check and the save.
 * DEVELOPMENT ONLY: sample data by design, never shipped. Contract and scenarios in profile.md.
 *
 * `GET /v1/profile/options` is a proposal (docs/ui_implementation_phases.md Appendix B items 1 and 2:
 * the state list and the language list are not in the REST map), and so is
 * `POST /v1/users/nickname/check` (the 06 Nickname-Error frame shows the filter result before the
 * form is complete, so the check runs when the field is left).
 */
import { findUpload } from './uploads.mjs';

// The helpers of server.mjs (`lib.json`, `lib.ApiError`, ...), loaded by `ready()` at the start of
// every handler. A static `import ... from '../server.mjs'` deadlocks `node server.mjs`: its
// top-level `await main()` is still pending while main() imports this module, and the module would
// wait for server.mjs to finish evaluating (exit code 13, "unsettled top-level await").
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

// Sample reference data (the real API localizes the names with Accept-Language).
const LANGUAGES = [
  ['hi', 'Hindi'], ['en', 'English'], ['kn', 'Kannada'], ['ta', 'Tamil'], ['te', 'Telugu'], ['mr', 'Marathi'],
  ['bn', 'Bengali'], ['ml', 'Malayalam'], ['gu', 'Gujarati'], ['pa', 'Punjabi'], ['ur', 'Urdu'], ['or', 'Odia'],
];
// States and union territories of India, ISO 3166-2:IN codes.
const STATES = [
  ['AN', 'Andaman & Nicobar Islands'], ['AP', 'Andhra Pradesh'], ['AR', 'Arunachal Pradesh'], ['AS', 'Assam'],
  ['BR', 'Bihar'], ['CH', 'Chandigarh'], ['CG', 'Chhattisgarh'], ['DH', 'Dadra & Nagar Haveli and Daman & Diu'],
  ['DL', 'Delhi'], ['GA', 'Goa'], ['GJ', 'Gujarat'], ['HR', 'Haryana'], ['HP', 'Himachal Pradesh'],
  ['JK', 'Jammu & Kashmir'], ['JH', 'Jharkhand'], ['KA', 'Karnataka'], ['KL', 'Kerala'], ['LA', 'Ladakh'],
  ['LD', 'Lakshadweep'], ['MP', 'Madhya Pradesh'], ['MH', 'Maharashtra'], ['MN', 'Manipur'], ['ML', 'Meghalaya'],
  ['MZ', 'Mizoram'], ['NL', 'Nagaland'], ['OD', 'Odisha'], ['PY', 'Puducherry'], ['PB', 'Punjab'], ['RJ', 'Rajasthan'],
  ['SK', 'Sikkim'], ['TN', 'Tamil Nadu'], ['TG', 'Telangana'], ['TR', 'Tripura'], ['UP', 'Uttar Pradesh'],
  ['UK', 'Uttarakhand'], ['WB', 'West Bengal'],
];
const LIMITS = {
  nickname: { max_length: 20 },
  date_of_birth: { min_age: 18, max_age: 100 },
  languages: { min: 1, max: 5 },
  referral: { min_length: 6, max_length: 10 },
  avatar: { max_dimension: 1080, max_bytes: 500 * 1024 },
};
// Sample filter: a phone-number-like run of digits or a word from this list is refused.
const BLOCKED_WORDS = ['badword', 'scam'];

export function buildOptions() {
  return {
    nickname: LIMITS.nickname,
    date_of_birth: LIMITS.date_of_birth,
    languages: { ...LIMITS.languages, options: LANGUAGES.map(([code, name]) => ({ code, name })) },
    states: STATES.map(([code, name]) => ({ code, name })),
    referral: LIMITS.referral,
    avatar: LIMITS.avatar,
  };
}

export const scenarios = {
  profile_options: {
    endpoint: 'GET /v1/profile/options',
    default: 'ok',
    values: {
      ok: '200 with the limits, 12 languages and 36 states',
      incomplete: '200 without the languages block (the app treats it as a contract error)',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response',
      server_error: '500 SERVER_ERROR',
    },
  },
  nickname_check: {
    endpoint: 'POST /v1/users/nickname/check',
    default: 'auto',
    values: {
      auto: 'Applies the sample rules: 5 digits in a row or a blocked word -> 400 PROFILE_NICKNAME_REJECTED',
      rejected: 'Every nickname -> 400 PROFILE_NICKNAME_REJECTED',
      slow: 'Waits 3 s, then answers like auto',
      drop: 'Closes the connection without a response',
      server_error: '500 SERVER_ERROR',
    },
  },
  profile_save: {
    endpoint: 'POST /v1/users/profile',
    default: 'auto',
    values: {
      auto: 'Validates; under 18 -> session UNDERAGE_BLOCKED; else the role 05 saved: HOST at onboarding_step HOST_VERIFICATION (07), USER at LIVE_PHOTO (06A)',
      host: 'Like auto, but always a HOST at onboarding_step HOST_VERIFICATION (07), whatever 05 saved',
      nickname_rejected: '400 PROFILE_NICKNAME_REJECTED',
      referral_invalid: '400 PROFILE_REFERRAL_INVALID when a referral_code is sent, else like auto',
      slow: 'Waits 3 s, then answers like auto',
      drop: 'Closes the connection without a response',
      server_error: '500 SERVER_ERROR',
    },
  },
};

const NICKNAME_CHARS = /^[\p{L}\p{M}\p{N}_ ]+$/u;

/** The nickname rules: length and characters (INVALID), then the content filter (REJECTED). */
function checkNickname(nickname, scenario) {
  if (typeof nickname !== 'string' || nickname.trim() === '' || [...nickname].length > LIMITS.nickname.max_length || !NICKNAME_CHARS.test(nickname)) {
    throw new lib.ApiError(400, 'PROFILE_NICKNAME_INVALID', 'Use letters, numbers, spaces and underscore, up to 20 characters.');
  }
  const lower = nickname.toLowerCase();
  if (scenario === 'rejected' || /\d{5,}/.test(nickname.replace(/\s/g, '')) || BLOCKED_WORDS.some((w) => lower.includes(w))) {
    throw new lib.ApiError(400, 'PROFILE_NICKNAME_REJECTED', 'Please keep phone numbers and bad words out of your nickname.');
  }
}

/** Age in whole years on today's UTC date. */
function ageOn(dob, now = new Date()) {
  const [y, m, d] = dob.split('-').map(Number);
  let age = now.getUTCFullYear() - y;
  if (now.getUTCMonth() + 1 < m || (now.getUTCMonth() + 1 === m && now.getUTCDate() < d)) age -= 1;
  return age;
}

function isPastDate(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) && date.toISOString().startsWith(value) && date.getTime() <= Date.now();
}

function requireBearer(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

/** GET /v1/profile/options */
async function getOptions(ctx) {
  await ready();
  const scenario = ctx.app.store.get().profile_options;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  const options = buildOptions();
  if (scenario === 'incomplete') delete options.languages;
  return lib.json(200, options);
}

/** POST /v1/users/nickname/check {"nickname"} */
async function postNicknameCheck(ctx) {
  await ready();
  const scenario = ctx.app.store.get().nickname_check;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  checkNickname(lib.bodyObject(ctx.body).nickname, scenario);
  return lib.noContent();
}

/**
 * The role 05 saved (`POST /v1/users/role` in onboarding.mjs calls [rememberRole]), per server
 * instance: 06 then sends a HOST on to 07 and a USER to 06A. Cleared by POST /__mock/reset.
 */
let savedRole = new WeakMap();

export function rememberRole(app, role) {
  savedRole.set(app, role);
}

export function reset() {
  savedRole = new WeakMap();
}

/** POST /v1/users/profile */
async function postProfile(ctx) {
  await ready();
  const scenario = ctx.app.store.get().profile_save;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  const body = lib.bodyObject(ctx.body);
  if (scenario === 'nickname_rejected') checkNickname(body.nickname, 'rejected');
  checkNickname(body.nickname, 'auto');
  if (!isPastDate(body.date_of_birth)) {
    throw new lib.ApiError(400, 'PROFILE_DOB_INVALID', 'date_of_birth must be a past date, YYYY-MM-DD.');
  }
  if (!STATES.some(([code]) => code === body.state)) {
    throw new lib.ApiError(400, 'PROFILE_STATE_INVALID', 'state must be one of the codes from GET /v1/profile/options.');
  }
  const langs = body.languages;
  const known = new Set(LANGUAGES.map(([code]) => code));
  if (!Array.isArray(langs) || langs.length < LIMITS.languages.min || langs.length > LIMITS.languages.max
      || new Set(langs).size !== langs.length || !langs.every((l) => known.has(l))) {
    throw new lib.ApiError(400, 'PROFILE_LANGUAGES_INVALID', 'Choose 1 to 5 languages from GET /v1/profile/options.');
  }
  if (body.avatar_upload_id !== undefined) {
    const upload = findUpload(body.avatar_upload_id);
    if (!upload || upload.purpose !== 'AVATAR' || upload.status !== 'READY') {
      throw new lib.ApiError(400, 'PROFILE_AVATAR_INVALID', 'avatar_upload_id must be a READY AVATAR upload.');
    }
  }
  if (body.referral_code !== undefined) {
    if (typeof body.referral_code !== 'string') throw lib.errors.badRequest('referral_code must be a string.');
    if (scenario === 'referral_invalid') {
      throw new lib.ApiError(400, 'PROFILE_REFERRAL_INVALID', "That code doesn't look right.");
    }
  }
  if (ageOn(body.date_of_birth) < LIMITS.date_of_birth.min_age) {
    return lib.json(200, { session: lib.sessionWith({ status: 'UNDERAGE_BLOCKED' }) });
  }
  const host = scenario === 'host' || savedRole.get(ctx.app) === 'HOST';
  const session = host
    ? lib.sessionWith({ role: 'HOST', onboarding_step: 'HOST_VERIFICATION' })
    : lib.sessionWith({ onboarding_step: 'LIVE_PHOTO' });
  return lib.json(200, { session });
}

export const routes = [
  { method: 'GET', path: '/v1/profile/options', keys: ['profile_options'], handler: getOptions },
  { method: 'POST', path: '/v1/users/nickname/check', keys: ['nickname_check'], handler: postNicknameCheck },
  { method: 'POST', path: '/v1/users/profile', keys: ['profile_save'], handler: postProfile },
];

// ---------------------------------------------------------------- smoke checks (smoke.mjs)

const TOKEN = 'smoke-token';

export async function smoke(t) {
  await ready();
  const profile = {
    nickname: 'Aarav_22',
    date_of_birth: '1998-03-12',
    state: 'KA',
    languages: ['hi', 'en'],
  };
  const save = (body, token = TOKEN) => t.call('POST', '/v1/users/profile', { body, token });
  const check = (nickname) => t.call('POST', '/v1/users/nickname/check', { body: { nickname }, token: TOKEN });
  const withState = async (patch, run) => {
    await t.setState(patch);
    try {
      await run();
    } finally {
      await t.resetMock();
    }
  };

  await t.check('GET /v1/profile/options -> 200 with every limit, the languages and the states', async () => {
    const res = await t.call('GET', '/v1/profile/options', { token: TOKEN });
    t.assert.equal(res.status, 200, res.text);
    t.assert.deepEqual(Object.keys(res.json), ['nickname', 'date_of_birth', 'languages', 'states', 'referral', 'avatar']);
    t.assert.deepEqual(res.json.nickname, { max_length: 20 });
    t.assert.deepEqual(res.json.date_of_birth, { min_age: 18, max_age: 100 });
    t.assert.equal(res.json.languages.max, 5);
    t.assert.equal(res.json.languages.options.length, 12);
    t.assert.deepEqual(res.json.languages.options[0], { code: 'hi', name: 'Hindi' });
    t.assert.equal(res.json.states.length, 36);
    t.assert.deepEqual(res.json.states[15], { code: 'KA', name: 'Karnataka' });
    t.assert.deepEqual(res.json.referral, { min_length: 6, max_length: 10 });
    t.assert.deepEqual(res.json.avatar, { max_dimension: 1080, max_bytes: 512000 });
  });
  await t.check('GET /v1/profile/options needs the bearer token', async () => {
    t.assertError(await t.call('GET', '/v1/profile/options'), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('profile_options=incomplete -> 200 without languages; server_error -> 500; drop -> no response', async () => {
    await withState({ profile_options: 'incomplete' }, async () => {
      const res = await t.call('GET', '/v1/profile/options', { token: TOKEN });
      t.assert.equal(res.status, 200);
      t.assert.equal(res.json.languages, undefined);
    });
    await withState({ profile_options: 'server_error' }, async () => {
      t.assertError(await t.call('GET', '/v1/profile/options', { token: TOKEN }), 500, 'SERVER_ERROR');
    });
    await withState({ profile_options: 'drop' }, async () => {
      await t.assertDropped('GET', '/v1/profile/options', { token: TOKEN });
    });
  });
  await t.check('POST /v1/users/nickname/check: 204 for a good nickname, REJECTED for digits or blocked words, INVALID for characters', async () => {
    t.assert.equal((await check('Aarav_22')).status, 204);
    t.assert.equal((await check('आरव 22')).status, 204);
    t.assertError(await check('Aarav 98765'), 400, 'PROFILE_NICKNAME_REJECTED');
    t.assertError(await check('the scam guy'), 400, 'PROFILE_NICKNAME_REJECTED');
    t.assertError(await check('Aarav!'), 400, 'PROFILE_NICKNAME_INVALID');
    t.assertError(await check('Aarav_the_storyteller'), 400, 'PROFILE_NICKNAME_INVALID');
    await withState({ nickname_check: 'rejected' }, async () => {
      t.assertError(await check('Aarav_22'), 400, 'PROFILE_NICKNAME_REJECTED');
    });
    await withState({ nickname_check: 'drop' }, async () => {
      await t.assertDropped('POST', '/v1/users/nickname/check', { body: { nickname: 'Aarav' }, token: TOKEN });
    });
  });
  await t.check('POST /v1/users/profile -> 200 with the next session (06A for a user, 07 for a host)', async () => {
    await t.resetMock();
    const res = await save(profile);
    t.assert.equal(res.status, 200, res.text);
    t.assert.deepEqual(res.json, { session: lib.sessionWith({ onboarding_step: 'LIVE_PHOTO' }) });
    await withState({ profile_save: 'host' }, async () => {
      const host = await save({ ...profile, referral_code: 'FRN123' });
      t.assert.deepEqual(host.json, { session: lib.sessionWith({ role: 'HOST', onboarding_step: 'HOST_VERIFICATION' }) });
    });
  });
  await t.check('05 HOST then 06 -> HOST_VERIFICATION (07); 05 USER then 06 -> LIVE_PHOTO; reset forgets the role', async () => {
    await t.resetMock();
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    t.assert.deepEqual((await save(profile)).json, {
      session: lib.sessionWith({ role: 'HOST', onboarding_step: 'HOST_VERIFICATION' }),
    });
    await t.call('POST', '/v1/users/role', { body: { role: 'USER' }, token: TOKEN });
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'LIVE_PHOTO' }) });
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    await t.resetMock();
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'LIVE_PHOTO' }) });
  });
  await t.check('a new account signing in forgets the last one: a host, then a new user, 06 -> LIVE_PHOTO (not 07)', async () => {
    await t.resetMock();
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    await t.setState({ user_kind: 'new' });
    const signIn = await t.call('POST', '/v1/auth/otp/verify', { body: { phone: '+919876543210', code: '123456' } });
    t.assert.equal(signIn.status, 200, signIn.text);
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'LIVE_PHOTO' }) });
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    await t.call('POST', '/v1/users/gender', { body: { gender: 'MALE' }, token: TOKEN });
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'LIVE_PHOTO' }) });
    await t.resetMock();
  });
  await t.check('POST /v1/users/profile: under 18 -> session UNDERAGE_BLOCKED (06.1)', async () => {
    const now = new Date();
    const dob = `${now.getUTCFullYear() - 16}-03-12`;
    const res = await save({ ...profile, date_of_birth: dob });
    t.assert.deepEqual(res.json, { session: lib.sessionWith({ status: 'UNDERAGE_BLOCKED' }) });
  });
  await t.check('POST /v1/users/profile validates every field and the bearer token', async () => {
    t.assertError(await save({ ...profile, nickname: 'Aarav 98765' }), 400, 'PROFILE_NICKNAME_REJECTED');
    t.assertError(await save({ ...profile, date_of_birth: '2999-01-01' }), 400, 'PROFILE_DOB_INVALID');
    t.assertError(await save({ ...profile, state: 'XX' }), 400, 'PROFILE_STATE_INVALID');
    t.assertError(await save({ ...profile, languages: [] }), 400, 'PROFILE_LANGUAGES_INVALID');
    t.assertError(await save({ ...profile, languages: ['hi', 'en', 'kn', 'ta', 'te', 'mr'] }), 400, 'PROFILE_LANGUAGES_INVALID');
    t.assertError(await save({ ...profile, avatar_upload_id: 'upl_0000' }), 400, 'PROFILE_AVATAR_INVALID');
    t.assertError(await save(profile, null), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('profile_save=nickname_rejected / referral_invalid map to the 06 field errors', async () => {
    await withState({ profile_save: 'nickname_rejected' }, async () => {
      t.assertError(await save(profile), 400, 'PROFILE_NICKNAME_REJECTED');
    });
    await withState({ profile_save: 'referral_invalid' }, async () => {
      t.assertError(await save({ ...profile, referral_code: 'FRN12345' }), 400, 'PROFILE_REFERRAL_INVALID');
      t.assert.equal((await save(profile)).status, 200, 'without a code the save goes through');
    });
  });
  await t.check('profile_save=server_error -> 500, drop -> no response', async () => {
    await withState({ profile_save: 'server_error' }, async () => {
      t.assertError(await save(profile), 500, 'SERVER_ERROR');
    });
    await withState({ profile_save: 'drop' }, async () => {
      await t.assertDropped('POST', '/v1/users/profile', { body: profile, token: TOKEN });
    });
  });
}
