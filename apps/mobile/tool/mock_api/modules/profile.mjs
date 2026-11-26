/**
 * Basic profile (screen 06): the form's reference data and limits, the nickname check and the save.
 * DEVELOPMENT ONLY: sample data by design, never shipped. Contract and scenarios in profile.md.
 *
 * `GET /v1/profile/options` is a proposal (docs/planning/ui_implementation_phases.md Appendix B items 1 and 2:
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

// Sample reference data; the names follow Accept-Language (en, hi, kn, ta, te; else English), as the real API does.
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
// The names in the other app languages, in the order of LANGUAGES and STATES (one string, '|'-separated).
// Language names as each app language writes them.
const LANGUAGE_NAMES = {
  hi: 'हिंदी|अंग्रेज़ी|कन्नड़|तमिल|तेलुगु|मराठी|बंगाली|मलयालम|गुजराती|पंजाबी|उर्दू|ओड़िया',
  kn: 'ಹಿಂದಿ|ಇಂಗ್ಲಿಷ್|ಕನ್ನಡ|ತಮಿಳು|ತೆಲುಗು|ಮರಾಠಿ|ಬಂಗಾಳಿ|ಮಲಯಾಳಂ|ಗುಜರಾತಿ|ಪಂಜಾಬಿ|ಉರ್ದು|ಒಡಿಯಾ',
  ta: 'இந்தி|ஆங்கிலம்|கன்னடம்|தமிழ்|தெலுங்கு|மராத்தி|வங்காளம்|மலையாளம்|குஜராத்தி|பஞ்சாபி|உருது|ஒடியா',
  te: 'హిందీ|ఇంగ్లీష్|కన్నడ|తమిళం|తెలుగు|మరాఠీ|బెంగాలీ|మలయాళం|గుజరాతీ|పంజాబీ|ఉర్దూ|ఒడియా',
};
// State and union territory names as each app language writes them.
const STATE_NAMES = {
  hi: 'अंडमान और निकोबार द्वीप समूह|आंध्र प्रदेश|अरुणाचल प्रदेश|असम|बिहार|चंडीगढ़|छत्तीसगढ़|दादरा और नगर हवेली और दमन और दीव|दिल्ली|गोवा|गुजरात|हरियाणा|हिमाचल प्रदेश|जम्मू और कश्मीर|झारखंड|कर्नाटक|केरल|लद्दाख|लक्षद्वीप|मध्य प्रदेश|महाराष्ट्र|मणिपुर|मेघालय|मिज़ोरम|नागालैंड|ओडिशा|पुडुचेरी|पंजाब|राजस्थान|सिक्किम|तमिलनाडु|तेलंगाना|त्रिपुरा|उत्तर प्रदेश|उत्तराखंड|पश्चिम बंगाल',
  kn: 'ಅಂಡಮಾನ್ ಮತ್ತು ನಿಕೋಬಾರ್ ದ್ವೀಪಗಳು|ಆಂಧ್ರ ಪ್ರದೇಶ|ಅರುಣಾಚಲ ಪ್ರದೇಶ|ಅಸ್ಸಾಂ|ಬಿಹಾರ|ಚಂಡೀಗಢ|ಛತ್ತೀಸ್‌ಗಢ|ದಾದ್ರಾ ಮತ್ತು ನಗರ್ ಹವೇಲಿ ಹಾಗೂ ದಮನ್ ಮತ್ತು ದಿಯು|ದೆಹಲಿ|ಗೋವಾ|ಗುಜರಾತ್|ಹರಿಯಾಣ|ಹಿಮಾಚಲ ಪ್ರದೇಶ|ಜಮ್ಮು ಮತ್ತು ಕಾಶ್ಮೀರ|ಜಾರ್ಖಂಡ್|ಕರ್ನಾಟಕ|ಕೇರಳ|ಲಡಾಖ್|ಲಕ್ಷದ್ವೀಪ|ಮಧ್ಯ ಪ್ರದೇಶ|ಮಹಾರಾಷ್ಟ್ರ|ಮಣಿಪುರ|ಮೇಘಾಲಯ|ಮಿಜೋರಾಂ|ನಾಗಾಲ್ಯಾಂಡ್|ಒಡಿಶಾ|ಪುದುಚೇರಿ|ಪಂಜಾಬ್|ರಾಜಸ್ಥಾನ|ಸಿಕ್ಕಿಂ|ತಮಿಳುನಾಡು|ತೆಲಂಗಾಣ|ತ್ರಿಪುರಾ|ಉತ್ತರ ಪ್ರದೇಶ|ಉತ್ತರಾಖಂಡ|ಪಶ್ಚಿಮ ಬಂಗಾಳ',
  ta: 'அந்தமான் நிக்கோபார் தீவுகள்|ஆந்திரப் பிரதேசம்|அருணாச்சலப் பிரதேசம்|அசாம்|பீகார்|சண்டிகர்|சத்தீஸ்கர்|தாத்ரா நகர் ஹவேலி மற்றும் டாமன் டையூ|டெல்லி|கோவா|குஜராத்|ஹரியானா|இமாச்சலப் பிரதேசம்|ஜம்மு காஷ்மீர்|ஜார்க்கண்ட்|கர்நாடகா|கேரளா|லடாக்|லட்சத்தீவு|மத்தியப் பிரதேசம்|மகாராஷ்டிரா|மணிப்பூர்|மேகாலயா|மிசோரம்|நாகாலாந்து|ஒடிசா|புதுச்சேரி|பஞ்சாப்|ராஜஸ்தான்|சிக்கிம்|தமிழ்நாடு|தெலங்கானா|திரிபுரா|உத்தரப் பிரதேசம்|உத்தராகண்ட்|மேற்கு வங்கம்',
  te: 'అండమాన్ నికోబార్ దీవులు|ఆంధ్రప్రదేశ్|అరుణాచల్ ప్రదేశ్|అస్సాం|బీహార్|చండీగఢ్|ఛత్తీస్‌గఢ్|దాద్రా నగర్ హవేలీ మరియు డామన్ డయ్యూ|ఢిల్లీ|గోవా|గుజరాత్|హర్యానా|హిమాచల్ ప్రదేశ్|జమ్మూ కశ్మీర్|జార్ఖండ్|కర్ణాటక|కేరళ|లడఖ్|లక్షద్వీప్|మధ్యప్రదేశ్|మహారాష్ట్ర|మణిపూర్|మేఘాలయ|మిజోరం|నాగాలాండ్|ఒడిశా|పుదుచ్చేరి|పంజాబ్|రాజస్థాన్|సిక్కిం|తమిళనాడు|తెలంగాణ|త్రిపుర|ఉత్తరప్రదేశ్|ఉత్తరాఖండ్|పశ్చిమ బెంగాల్',
};
const namesIn = (table, lang, english) => (table[lang]?.split('|') ?? english);

const LIMITS = {
  nickname: { max_length: 20 },
  date_of_birth: { min_age: 18, max_age: 100 },
  languages: { min: 1, max: 5 },
  referral: { min_length: 6, max_length: 10 },
  avatar: { max_dimension: 1080, max_bytes: 500 * 1024 },
};
// Sample filter: a phone-number-like run of digits or a word from this list is refused.
const BLOCKED_WORDS = ['badword', 'scam'];

/** The options with the names in [lang] (an app language code; English when absent or unknown). */
export function buildOptions(lang = 'en') {
  const languageNames = namesIn(LANGUAGE_NAMES, lang, LANGUAGES.map(([, name]) => name));
  const stateNames = namesIn(STATE_NAMES, lang, STATES.map(([, name]) => name));
  return {
    nickname: LIMITS.nickname,
    date_of_birth: LIMITS.date_of_birth,
    languages: { ...LIMITS.languages, options: LANGUAGES.map(([code], i) => ({ code, name: languageNames[i] })) },
    states: STATES.map(([code], i) => ({ code, name: stateNames[i] })),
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
      auto: 'Validates; under 18 -> session UNDERAGE_BLOCKED; else the role 05 saved: HOST at onboarding_step HOST_VERIFICATION (07), USER at PERMISSIONS (12)',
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
  const options = buildOptions(lib.appLanguage(ctx.req));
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
 * instance: 06 then sends a HOST on to 07 and a USER to 12. Cleared by POST /__mock/reset.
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
  if (langs !== undefined && (!Array.isArray(langs) || langs.length < 1 || langs.length > 5 || !langs.every((l) => known.has(l)) || new Set(langs).size !== langs.length)) {
    throw new lib.ApiError(400, 'PROFILE_LANGUAGES_INVALID', 'Choose valid languages from GET /v1/profile/options.');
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
    : lib.sessionWith({ onboarding_step: 'PERMISSIONS' });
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
  await t.check('GET /v1/profile/options with Accept-Language kn/ta -> the names in that language, same codes', async () => {
    const kn = await t.call('GET', '/v1/profile/options', { token: TOKEN, headers: { 'Accept-Language': 'kn' } });
    t.assert.equal(kn.status, 200, kn.text);
    t.assert.deepEqual(kn.json.languages.options.slice(0, 3), [
      { code: 'hi', name: 'ಹಿಂದಿ' }, { code: 'en', name: 'ಇಂಗ್ಲಿಷ್' }, { code: 'kn', name: 'ಕನ್ನಡ' },
    ]);
    t.assert.deepEqual(kn.json.states[15], { code: 'KA', name: 'ಕರ್ನಾಟಕ' });
    const ta = await t.call('GET', '/v1/profile/options', { token: TOKEN, headers: { 'Accept-Language': 'ta-IN,ta;q=0.9' } });
    t.assert.deepEqual(ta.json.states[30], { code: 'TN', name: 'தமிழ்நாடு' });
    t.assert.equal(ta.json.states.length, 36);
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
  await t.check('POST /v1/users/profile -> 200 with the next session (12 for a user, 07 for a host)', async () => {
    await t.resetMock();
    const res = await save(profile);
    t.assert.equal(res.status, 200, res.text);
    t.assert.deepEqual(res.json, { session: lib.sessionWith({ onboarding_step: 'PERMISSIONS' }) });
    await withState({ profile_save: 'host' }, async () => {
      const host = await save({ ...profile, referral_code: 'FRN123' });
      t.assert.deepEqual(host.json, { session: lib.sessionWith({ role: 'HOST', onboarding_step: 'HOST_VERIFICATION' }) });
    });
  });
  await t.check('05 HOST then 06 -> HOST_VERIFICATION (07); 05 USER then 06 -> PERMISSIONS; reset forgets the role', async () => {
    await t.resetMock();
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    t.assert.deepEqual((await save(profile)).json, {
      session: lib.sessionWith({ role: 'HOST', onboarding_step: 'HOST_VERIFICATION' }),
    });
    await t.call('POST', '/v1/users/role', { body: { role: 'USER' }, token: TOKEN });
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'PERMISSIONS' }) });
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    await t.resetMock();
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'PERMISSIONS' }) });
  });
  await t.check('a new account signing in forgets the last one: a host, then a new user, 06 -> PERMISSIONS (not 07)', async () => {
    await t.resetMock();
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    await t.setState({ user_kind: 'new' });
    const signIn = await t.call('POST', '/v1/auth/otp/verify', { body: { phone: '+919876543210', code: '123456' } });
    t.assert.equal(signIn.status, 200, signIn.text);
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'PERMISSIONS' }) });
    await t.call('POST', '/v1/users/role', { body: { role: 'HOST' }, token: TOKEN });
    await t.call('POST', '/v1/users/gender', { body: { gender: 'MALE' }, token: TOKEN });
    t.assert.deepEqual((await save(profile)).json, { session: lib.sessionWith({ onboarding_step: 'PERMISSIONS' }) });
    await t.resetMock();
  });
  await t.check('POST /v1/users/profile: under 18 -> session UNDERAGE_BLOCKED (06.1)', async () => {
    const now = new Date();
    const dob = `${now.getUTCFullYear() - 16}-03-12`;
    const res = await save({ ...profile, date_of_birth: dob });
    t.assert.deepEqual(res.json, { session: lib.sessionWith({ status: 'UNDERAGE_BLOCKED' }) });
  });
  await t.check('POST /v1/users/profile accepts setup without languages', async () => {
    const { languages: _laterScreen, ...setup } = profile;
    t.assert.equal((await save(setup)).status, 200);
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
