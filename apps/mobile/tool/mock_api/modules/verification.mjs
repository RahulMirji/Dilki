/**
 * Host verification (07 Verification Method, 08 Video Verification, 09A Host Languages, 10 and 11
 * the decision). DEVELOPMENT ONLY: this module serves sample data by design and must never be imported
 * by the app. Contract and scenarios: verification.md.
 */
import crypto from 'node:crypto';

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const ATTEMPTS_PER_DAY = 3;
const CLIP_SECONDS = 15;
const MAX_LANGUAGES = 5;
const MAX_CLIP_BYTES = 100 * 1024 * 1024;
const APPROVES_AFTER_MS = 20 * 1000; // verif_status=approves_soon
// The scripts a host reads aloud on 08, per language. A challenge picks 3 sentences in a new order.
const SCRIPT_LANGUAGES = [
  { code: 'hi', name: 'Hindi', native_name: 'हिन्दी' },
  { code: 'en', name: 'English', native_name: 'English' },
  { code: 'kn', name: 'Kannada', native_name: 'ಕನ್ನಡ' },
  { code: 'ta', name: 'Tamil', native_name: 'தமிழ்' },
  { code: 'te', name: 'Telugu', native_name: 'తెలుగు' },
];
const SENTENCES = {
  hi: [
    'नमस्ते, मेरा नाम मेरी प्रोफ़ाइल पर लिखा है।',
    'मैं फ़्रेंडू पर होस्ट बनना चाहती हूँ।',
    'आज का दिन मेरे लिए बहुत अच्छा है।',
    'मुझे नए लोगों से बात करना पसंद है।',
    'मैं यह वीडियो अपनी मर्ज़ी से बना रही हूँ।',
    'मेरी पसंदीदा जगह मेरा घर है।',
  ],
  en: [
    'Hello, the name on my profile is my own.',
    'I would like to become a host on Dilki.',
    'Today is a good day to start something new.',
    'I enjoy talking with new people.',
    'I am recording this video by my own choice.',
    'My favourite place is my home.',
  ],
  kn: [
    'ನಮಸ್ಕಾರ, ನನ್ನ ಪ್ರೊಫೈಲ್‌ನಲ್ಲಿರುವ ಹೆಸರು ನನ್ನದೇ.',
    'ನಾನು ಫ್ರೆಂಡೂನಲ್ಲಿ ಹೋಸ್ಟ್ ಆಗಲು ಬಯಸುತ್ತೇನೆ.',
    'ಇಂದು ಹೊಸದನ್ನು ಪ್ರಾರಂಭಿಸಲು ಉತ್ತಮ ದಿನ.',
    'ನನಗೆ ಹೊಸ ಜನರೊಂದಿಗೆ ಮಾತನಾಡಲು ಇಷ್ಟ.',
    'ನಾನು ನನ್ನ ಸ್ವಂತ ಇಷ್ಟದಿಂದ ಈ ವೀಡಿಯೊ ರೆಕಾರ್ಡ್ ಮಾಡುತ್ತಿದ್ದೇನೆ.',
    'ನನ್ನ ಮೆಚ್ಚಿನ ಸ್ಥಳ ನನ್ನ ಮನೆ.',
  ],
  ta: [
    'வணக்கம், என் சுயவிவரத்தில் உள்ள பெயர் என்னுடையது.',
    'நான் பிரெண்டுவில் ஹோஸ்ட்டாக விரும்புகிறேன்.',
    'இன்று புதிதாக தொடங்க ஒரு நல்ல நாள்.',
    'எனக்கு புதியவர்களுடன் பேச பிடிக்கும்.',
    'நான் என் சொந்த விருப்பப்படி இந்த வீடியோவை பதிவு செய்கிறேன்.',
    'எனக்கு மிகவும் பிடித்த இடம் என் வீடு.',
  ],
  te: [
    'నమస్కారం, నా ప్రొఫైల్‌లో ఉన్న పేరు నాదే.',
    'నేను ఫ్రెండూలో హోస్ట్‌గా మారాలనుకుంటున్నాను.',
    'ఈ రోజు కొత్తగా ఏదైనా ప్రారంభించడానికి మంచి రోజు.',
    'నాకు కొత్త వ్యక్తులతో మాట్లాడటం ఇష్టం.',
    'నేను నా స్వంత ఇష్టంతో ఈ వీడియోను రికಾರ್డ్ చేస్తున్నాను.',
    'నాకు అత్యంత ఇష్టమైన ప్రదేశం నా ఇల్లు.',
  ],
};
const SCRIPT_CODES = new Set(SCRIPT_LANGUAGES.map((l) => l.code));
const SENTENCES_PER_SCRIPT = 3;
const REASONS = [
  'POOR_LIGHTING',
  'SCRIPT_MISMATCH',
  'LIVENESS_FAILED',
  'FACE_NOT_VISIBLE',
  'SUSPECTED_MINOR',
  'DUPLICATE_ACCOUNT',
];
const LANGUAGE_OPTIONS = [
  ['hi', 'Hindi'], ['en', 'English'], ['kn', 'Kannada'], ['ta', 'Tamil'], ['te', 'Telugu'], ['mr', 'Marathi'],
  ['bn', 'Bengali'], ['gu', 'Gujarati'], ['pa', 'Punjabi'], ['ml', 'Malayalam'], ['or', 'Odia'], ['ur', 'Urdu'],
].map(([code, name]) => ({ code, name }));
const LANGUAGE_CODES = new Set(LANGUAGE_OPTIONS.map((l) => l.code));
// The language names in the app language (Accept-Language), by language code; English is LANGUAGE_OPTIONS.
const LANGUAGE_NAMES = {
  hi: {
    hi: 'हिंदी', en: 'अंग्रेज़ी', kn: 'कन्नड़', ta: 'तमिल', te: 'तेलुगु', mr: 'मराठी',
    bn: 'बंगाली', gu: 'गुजराती', pa: 'पंजाबी', ml: 'मलयालम', or: 'ओड़िया', ur: 'उर्दू',
  },
  kn: {
    hi: 'ಹಿಂದಿ', en: 'ಇಂಗ್ಲಿಷ್', kn: 'ಕನ್ನಡ', ta: 'ತಮಿಳು', te: 'ತೆಲುಗು', mr: 'ಮರಾಠಿ',
    bn: 'ಬಂಗಾಳಿ', gu: 'ಗುಜರಾತಿ', pa: 'ಪಂಜಾಬಿ', ml: 'ಮಲಯಾಳಂ', or: 'ಒಡಿಯಾ', ur: 'ಉರ್ದು',
  },
  ta: {
    hi: 'இந்தி', en: 'ஆங்கிலம்', kn: 'கன்னடம்', ta: 'தமிழ்', te: 'தெலுங்கு', mr: 'மராத்தி',
    bn: 'வங்காளம்', gu: 'குஜராத்தி', pa: 'பஞ்சாபி', ml: 'மலையாளம்', or: 'ஒடியா', ur: 'உருது',
  },
  te: {
    hi: 'హిందీ', en: 'ఇంగ్లీష్', kn: 'కన్నడ', ta: 'తమిళం', te: 'తెలుగు', mr: 'మరాఠీ',
    bn: 'బెంగాలీ', gu: 'గుజరాతీ', pa: 'పంజాబీ', ml: 'మలయాళం', or: 'ఒడియా', ur: 'ఉర్దూ',
  },
};
/** [item] ({code, name, ...}) with `name` in the language of [req]; native_name stays as is. */
const named = (req, item) => ({ ...item, name: LANGUAGE_NAMES[lib.appLanguage(req)]?.[item.code] ?? item.name });
const DAILY_LIMIT_MESSAGE = {
  en: 'You have used all of today\'s tries. Try again tomorrow.',
  hi: 'आज की सारी कोशिशें हो चुकी हैं। कल फिर कोशिश करें।',
  kn: 'ಇಂದಿನ ಎಲ್ಲಾ ಪ್ರಯತ್ನಗಳನ್ನು ಬಳಸಿದ್ದೀರಿ. ನಾಳೆ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
  ta: 'இன்றைய எல்லா முயற்சிகளையும் பயன்படுத்திவிட்டீர்கள். நாளை மீண்டும் முயலவும்.',
  te: 'ఈ రోజు ప్రయత్నాలన్నీ అయిపోయాయి. రేపు మళ్ళీ ప్రయత్నించండి.',
};

const transport = {
  slow: 'Waits 3 s, then answers like ok',
  drop: 'Closes the connection without a response',
  server_error: '500 SERVER_ERROR',
};

export const scenarios = {
  verif_application: {
    endpoint: 'GET /v1/verification/application',
    default: 'none',
    values: {
      none: '200 NONE: no application yet, 07 offers the video method (07 Unselected)',
      pending: '200 PENDING: 07 goes straight to 10',
      approved: '200 APPROVED: 07 goes straight to 24',
      rejected: '200 REJECTED: 07 offers the method again',
      contract_error: '200 with an unknown status (07 error)',
      slow: '3 s, then like none (07 Loading)',
      drop: transport.drop,
      server_error: transport.server_error,
    },
  },
  verif_languages: {
    endpoint: 'GET and PUT /v1/verification/languages',
    default: 'ok',
    values: {
      ok: '200, 12 languages, at most 5, Hindi and English already chosen (09A Prefilled)',
      none_selected: '200 with selected [] (09A None-Selected)',
      contract_error: '200 without max_selected (09A Load-Failed)',
      slow: '3 s, then like ok (09A Loading)',
      drop: transport.drop,
      server_error: `${transport.server_error} (09A Load-Failed; a save fails too)`,
    },
  },
  verif_script_languages: {
    endpoint: 'GET /v1/verification/script-languages',
    default: 'ok',
    values: {
      ok: '200, Hindi, English, Kannada, Tamil and Telugu, default hi (08 Language sheet)',
      single: '200 with English only: 08 skips the sheet',
      contract_error: '200 with options [] (08 error)',
      ...transport,
    },
  },
  verif_challenge: {
    endpoint: 'GET /v1/verification/video/challenge?language=',
    default: 'ok',
    values: {
      ok: '200, 3 sentences of the chosen language in a new order, 15 s, the tries left of today (3 minus the clips sent)',
      daily_limit: '200 with attempts_left 0 (08 Daily-Limit)',
      contract_error: '200 with no sentences (08 error)',
      slow: '3 s, then like ok',
      drop: transport.drop,
      server_error: transport.server_error,
    },
  },
  verif_submit: {
    endpoint: 'POST /v1/verification/video/upload-url, PUT /mock-storage/verification/:id, POST /v1/verification/video',
    default: 'ok',
    values: {
      ok: 'Signs, stores the clip and accepts it: the application becomes PENDING and one try is used (08 Uploading)',
      daily_limit: 'The submit answers 409 VERIFICATION_DAILY_LIMIT (08 Daily-Limit)',
      slow: 'Waits 3 s on each request, then like ok',
      drop: transport.drop,
      server_error: `${transport.server_error} (08 Upload-Failed)`,
    },
  },
  verif_status: {
    endpoint: 'GET /v1/host/verification/status',
    default: 'pending',
    values: {
      pending: '200 PENDING, not taking longer (10 Waiting)',
      taking_longer: '200 PENDING with taking_longer true (10 Taking-Longer)',
      approves_soon: 'PENDING for 20 s after the first read, then APPROVED with the tutorial still to do (10 then 11 then 11A)',
      approved: '200 APPROVED, tutorial not done: 11 opens 11A before 24',
      approved_done: '200 APPROVED, tutorial done: 11 opens 24',
      rejected_poor_lighting: '200 REJECTED POOR_LIGHTING (11 Rejected)',
      rejected_script_mismatch: '200 REJECTED SCRIPT_MISMATCH',
      rejected_liveness_failed: '200 REJECTED LIVENESS_FAILED',
      rejected_face_not_visible: '200 REJECTED FACE_NOT_VISIBLE',
      rejected_suspected_minor: '200 REJECTED SUSPECTED_MINOR',
      rejected_duplicate_account: '200 REJECTED DUPLICATE_ACCOUNT',
      rejected_permanent: '200 REJECTED with permanent true (11 Rejected-Permanently)',
      contract_error: '200 with an unknown status (10 keeps its last answer)',
      slow: '3 s, then like pending',
      drop: transport.drop,
      server_error: transport.server_error,
    },
  },
};

// --- state of this server run (cleared by /__mock/reset) ---------------------------------------
let submitted = 0; // clips accepted today
let firstStatusRead = null; // when verif_status=approves_soon was first read
let selectedLanguages = null; // null: the profile languages
let nextChallenge = 1;
const challenges = new Set();
/** upload id -> { contentType, size, received }. */
const clips = new Map();

export function reset() {
  submitted = 0;
  firstStatusRead = null;
  selectedLanguages = null;
  nextChallenge = 1;
  challenges.clear();
  clips.clear();
}

function auth(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

const attemptsLeft = () => Math.max(0, ATTEMPTS_PER_DAY - submitted);

// --- 07 ----------------------------------------------------------------------------------------
/** GET /v1/verification/application (Bearer auth). */
async function getApplication(ctx) {
  await ready();
  const scenario = ctx.app.store.get().verif_application;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  if (scenario === 'contract_error') return lib.json(200, { status: 'MAYBE' });
  // A clip sent in this run opens an application, whatever the scenario says about none or rejected.
  const open = submitted > 0 && (scenario === 'none' || scenario === 'rejected' || scenario === 'slow');
  const status = open ? 'PENDING' : { pending: 'PENDING', approved: 'APPROVED', rejected: 'REJECTED' }[scenario] ?? 'NONE';
  return lib.json(200, { status });
}

// --- 09A ---------------------------------------------------------------------------------------
/** GET /v1/verification/languages (Bearer auth). */
async function getLanguages(ctx) {
  await ready();
  const scenario = ctx.app.store.get().verif_languages;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const body = {
    options: LANGUAGE_OPTIONS.map((l) => named(ctx.req, l)),
    max_selected: MAX_LANGUAGES,
    selected: scenario === 'none_selected' ? [] : (selectedLanguages ?? ['hi', 'en']),
  };
  if (scenario === 'contract_error') delete body.max_selected;
  return lib.json(200, body);
}

/** PUT /v1/verification/languages {"codes": [...]} (Bearer auth). */
async function putLanguages(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().verif_languages);
  auth(ctx);
  const { codes } = lib.bodyObject(ctx.body);
  if (!Array.isArray(codes) || codes.length === 0 || codes.length > MAX_LANGUAGES || new Set(codes).size !== codes.length) {
    throw lib.errors.badRequest(`codes must be 1 to ${MAX_LANGUAGES} different language codes.`);
  }
  if (!codes.every((c) => LANGUAGE_CODES.has(c))) throw lib.errors.badRequest('codes must be language codes from the list.');
  selectedLanguages = codes;
  return lib.noContent();
}

// --- 08 ----------------------------------------------------------------------------------------
function shuffled(list) {
  const out = [...list];
  for (let i = out.length - 1; i > 0; i--) {
    const j = crypto.randomInt(i + 1);
    [out[i], out[j]] = [out[j], out[i]];
  }
  return out;
}

/** GET /v1/verification/script-languages (Bearer auth): the languages a script can be read in. */
async function getScriptLanguages(ctx) {
  await ready();
  const scenario = ctx.app.store.get().verif_script_languages;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  if (scenario === 'contract_error') return lib.json(200, { options: [], default: 'hi' });
  if (scenario === 'single') return lib.json(200, { options: [named(ctx.req, SCRIPT_LANGUAGES[1])], default: 'en' });
  return lib.json(200, { options: SCRIPT_LANGUAGES.map((l) => named(ctx.req, l)), default: 'hi' });
}

/**
 * GET /v1/verification/video/challenge?language=hi (Bearer auth): the script of this attempt, 3
 * sentences picked and ordered anew each time (anti-replay).
 */
async function getChallenge(ctx) {
  await ready();
  const scenario = ctx.app.store.get().verif_challenge;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const language = ctx.query.get('language');
  if (!SCRIPT_CODES.has(language)) {
    throw lib.errors.badRequest(`language must be one of ${[...SCRIPT_CODES].join(', ')}.`);
  }
  const id = `CH-${nextChallenge++}`;
  challenges.add(id);
  const body = {
    challenge_id: id,
    language,
    sentences: shuffled(SENTENCES[language]).slice(0, SENTENCES_PER_SCRIPT),
    duration_seconds: CLIP_SECONDS,
    attempts_left: scenario === 'daily_limit' ? 0 : attemptsLeft(),
  };
  if (scenario === 'contract_error') body.sentences = [];
  return lib.json(200, body);
}

/** POST /v1/verification/video/upload-url {content_type, size} (Bearer auth): the signed URL for the clip. */
async function signClip(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().verif_submit);
  auth(ctx);
  const { content_type: contentType, size } = lib.bodyObject(ctx.body);
  if (typeof contentType !== 'string' || !/^video\/[a-z0-9.+-]+$/i.test(contentType)) {
    throw lib.errors.badRequest('content_type must be a video type, for example video/mp4.');
  }
  if (!Number.isInteger(size) || size <= 0 || size > MAX_CLIP_BYTES) {
    throw lib.errors.badRequest(`size must be between 1 and ${MAX_CLIP_BYTES} bytes.`);
  }
  const id = `vid_${crypto.randomBytes(8).toString('hex')}`;
  clips.set(id, { contentType: contentType.toLowerCase(), size, received: false });
  const signature = crypto.randomBytes(12).toString('hex');
  const expires = Math.floor(Date.now() / 1000) + 600;
  return lib.json(200, {
    upload_id: id,
    url: `http://${ctx.req.headers.host}/mock-storage/verification/${id}?expires=${expires}&signature=${signature}`,
    method: 'PUT',
    headers: { 'Content-Type': contentType },
    expires_in: 600,
  });
}

/** PUT /mock-storage/verification/:id (the signed URL): the raw clip, no API token. Only its size is kept. */
async function putClip(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().verif_submit);
  let size = 0;
  for await (const chunk of ctx.req) size += chunk.length; // drained, not kept: the mock stores no video
  const clip = clips.get(ctx.params.id);
  if (!clip) throw new lib.ApiError(404, 'UPLOAD_NOT_FOUND', 'There is no upload with this ID.');
  const type = (ctx.req.headers['content-type'] ?? '').split(';')[0].trim().toLowerCase();
  if (type !== clip.contentType) {
    throw new lib.ApiError(400, 'UPLOAD_TYPE_MISMATCH', `Content-Type must be ${clip.contentType}, as signed.`);
  }
  if (size !== clip.size) {
    throw new lib.ApiError(400, 'UPLOAD_SIZE_MISMATCH', `The body has ${size} bytes; ${clip.size} were signed.`);
  }
  clip.received = true;
  return lib.noContent();
}

/** POST /v1/verification/video {challenge_id, upload_id} (Bearer auth): submits the clip for review. */
async function submitClip(ctx) {
  await ready();
  const scenario = ctx.app.store.get().verif_submit;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const body = lib.bodyObject(ctx.body);
  if (typeof body.challenge_id !== 'string' || !challenges.has(body.challenge_id)) {
    throw new lib.ApiError(404, 'CHALLENGE_NOT_FOUND', 'There is no challenge with this ID.');
  }
  const clip = typeof body.upload_id === 'string' ? clips.get(body.upload_id) : undefined;
  if (!clip) throw new lib.ApiError(404, 'UPLOAD_NOT_FOUND', 'There is no upload with this ID.');
  if (!clip.received) throw new lib.ApiError(409, 'UPLOAD_NOT_READY', 'The clip has not been uploaded yet.');
  if (scenario === 'daily_limit' || attemptsLeft() === 0) {
    throw new lib.ApiError(409, 'VERIFICATION_DAILY_LIMIT', lib.localized(ctx.req, DAILY_LIMIT_MESSAGE));
  }
  challenges.delete(body.challenge_id);
  clips.delete(body.upload_id);
  submitted += 1;
  return lib.json(202, { status: 'PENDING' });
}

// --- 10 and 11 ---------------------------------------------------------------------------------
/** GET /v1/host/verification/status (Bearer auth). */
async function getStatus(ctx) {
  await ready();
  const scenario = ctx.app.store.get().verif_status;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  if (scenario === 'contract_error') return lib.json(200, { status: 'MAYBE' });
  if (scenario === 'taking_longer') return lib.json(200, { status: 'PENDING', taking_longer: true });
  if (scenario === 'approves_soon') {
    firstStatusRead ??= Date.now();
    if (Date.now() - firstStatusRead < APPROVES_AFTER_MS) return lib.json(200, { status: 'PENDING', taking_longer: false });
    return lib.json(200, { status: 'APPROVED', tutorial_done: false });
  }
  if (scenario === 'approved') return lib.json(200, { status: 'APPROVED', tutorial_done: false });
  if (scenario === 'approved_done') return lib.json(200, { status: 'APPROVED', tutorial_done: true });
  if (scenario === 'rejected_permanent') return lib.json(200, { status: 'REJECTED', permanent: true });
  if (scenario.startsWith('rejected_')) {
    return lib.json(200, { status: 'REJECTED', permanent: false, reason: scenario.slice('rejected_'.length).toUpperCase() });
  }
  return lib.json(200, { status: 'PENDING', taking_longer: false });
}

export const routes = [
  { method: 'GET', path: '/v1/verification/application', keys: ['verif_application'], handler: getApplication },
  { method: 'GET', path: '/v1/verification/languages', keys: ['verif_languages'], handler: getLanguages },
  { method: 'PUT', path: '/v1/verification/languages', keys: ['verif_languages'], handler: putLanguages },
  { method: 'GET', path: '/v1/verification/script-languages', keys: ['verif_script_languages'], handler: getScriptLanguages },
  { method: 'GET', path: '/v1/verification/video/challenge', keys: ['verif_challenge'], handler: getChallenge },
  { method: 'POST', path: '/v1/verification/video/upload-url', keys: ['verif_submit'], handler: signClip },
  { method: 'PUT', path: '/mock-storage/verification/:id', keys: ['verif_submit'], raw: true, handler: putClip },
  { method: 'POST', path: '/v1/verification/video', keys: ['verif_submit'], handler: submitClip },
  { method: 'GET', path: '/v1/host/verification/status', keys: ['verif_status'], handler: getStatus },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const CLIP = Buffer.from('not really a video, the mock only counts bytes');
  const pathOf = (url) => new URL(url).pathname + new URL(url).search;
  const CHALLENGE = '/v1/verification/video/challenge?language=en';

  /** Fetches a challenge, signs, uploads and submits one clip. Returns the submit response. */
  async function sendClip() {
    const challenge = (await t.call('GET', CHALLENGE, auth)).json;
    const signed = await t.call('POST', '/v1/verification/video/upload-url', {
      ...auth,
      body: { content_type: 'video/mp4', size: CLIP.length },
    });
    assert.equal(signed.status, 200, signed.text);
    const put = await t.call('PUT', pathOf(signed.json.url), { rawBody: CLIP, headers: { 'Content-Type': 'video/mp4' } });
    assert.equal(put.status, 204, put.text);
    return t.call('POST', '/v1/verification/video', {
      ...auth,
      body: { challenge_id: challenge.challenge_id, upload_id: signed.json.upload_id },
    });
  }

  await t.check('every verification endpoint without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    for (const [method, route] of [
      ['GET', '/v1/verification/application'],
      ['GET', '/v1/verification/languages'],
      ['PUT', '/v1/verification/languages'],
      ['GET', '/v1/verification/script-languages'],
      ['GET', CHALLENGE],
      ['POST', '/v1/verification/video/upload-url'],
      ['POST', '/v1/verification/video'],
      ['GET', '/v1/host/verification/status'],
    ]) {
      t.assertError(await t.call(method, route), 401, 'AUTH_UNAUTHENTICATED');
    }
  });

  await t.check('verif_application: NONE by default; pending, approved, rejected; an unknown status; errors', async () => {
    const status = async (value) => {
      await t.setState({ verif_application: value });
      return (await t.call('GET', '/v1/verification/application', auth)).json?.status;
    };
    assert.equal(await status('none'), 'NONE');
    assert.equal(await status('pending'), 'PENDING');
    assert.equal(await status('approved'), 'APPROVED');
    assert.equal(await status('rejected'), 'REJECTED');
    assert.equal(await status('contract_error'), 'MAYBE');
    await t.setState({ verif_application: 'server_error' });
    t.assertError(await t.call('GET', '/v1/verification/application', auth), 500, 'SERVER_ERROR');
    await t.setState({ verif_application: 'drop' });
    await t.assertDropped('GET', '/v1/verification/application', auth);
  });

  await t.check('verif_languages: 12 options, up to 5, Hindi and English chosen; PUT saves and validates', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/verification/languages', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(Object.keys(res.json), ['options', 'max_selected', 'selected']);
    assert.equal(res.json.options.length, 12);
    assert.deepEqual(res.json.options[0], { code: 'hi', name: 'Hindi' });
    assert.deepEqual([res.json.max_selected, res.json.selected], [5, ['hi', 'en']]);
    assert.equal((await t.call('PUT', '/v1/verification/languages', { ...auth, body: { codes: ['ta', 'te'] } })).status, 204);
    assert.deepEqual((await t.call('GET', '/v1/verification/languages', auth)).json.selected, ['ta', 'te']);
    for (const codes of [[], ['hi', 'hi'], ['xx'], ['hi', 'en', 'kn', 'ta', 'te', 'mr'], 'hi']) {
      t.assertError(await t.call('PUT', '/v1/verification/languages', { ...auth, body: { codes } }), 400, 'BAD_REQUEST');
    }
    await t.setState({ verif_languages: 'none_selected' });
    assert.deepEqual((await t.call('GET', '/v1/verification/languages', auth)).json.selected, []);
    await t.setState({ verif_languages: 'contract_error' });
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/verification/languages', auth)).json, 'max_selected'), false);
    await t.setState({ verif_languages: 'server_error' });
    t.assertError(await t.call('PUT', '/v1/verification/languages', { ...auth, body: { codes: ['hi'] } }), 500, 'SERVER_ERROR');
  });

  await t.check('GET /v1/verification/script-languages: Hindi and English, default hi; single; contract_error', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/verification/script-languages', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, { options: SCRIPT_LANGUAGES, default: 'hi' });
    await t.setState({ verif_script_languages: 'single' });
    assert.deepEqual((await t.call('GET', '/v1/verification/script-languages', auth)).json.options.map((o) => o.code), ['en']);
    await t.setState({ verif_script_languages: 'contract_error' });
    assert.deepEqual((await t.call('GET', '/v1/verification/script-languages', auth)).json.options, []);
    await t.setState({ verif_script_languages: 'server_error' });
    t.assertError(await t.call('GET', '/v1/verification/script-languages', auth), 500, 'SERVER_ERROR');
  });

  await t.check('GET /v1/verification/video/challenge: 3 sentences of the language, 15 s, 3 tries; daily_limit and contract_error', async () => {
    await t.resetMock();
    const res = await t.call('GET', CHALLENGE, auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(Object.keys(res.json), ['challenge_id', 'language', 'sentences', 'duration_seconds', 'attempts_left']);
    assert.equal(res.json.language, 'en');
    assert.equal(res.json.sentences.length, 3);
    assert.ok(res.json.sentences.every((x) => SENTENCES.en.includes(x)));
    assert.deepEqual([res.json.duration_seconds, res.json.attempts_left], [15, 3]);
    const hi = (await t.call('GET', '/v1/verification/video/challenge?language=hi', auth)).json;
    assert.ok(hi.sentences.every((x) => SENTENCES.hi.includes(x)));
    assert.notEqual(hi.challenge_id, res.json.challenge_id);
    for (const q of ['', '?language=xx']) {
      t.assertError(await t.call('GET', `/v1/verification/video/challenge${q}`, auth), 400, 'BAD_REQUEST');
    }
    await t.setState({ verif_challenge: 'daily_limit' });
    assert.equal((await t.call('GET', CHALLENGE, auth)).json.attempts_left, 0);
    await t.setState({ verif_challenge: 'contract_error' });
    assert.deepEqual((await t.call('GET', CHALLENGE, auth)).json.sentences, []);
  });

  await t.check('a clip: sign, PUT, submit -> 202; the application is PENDING and a try is used; three tries a day', async () => {
    await t.resetMock();
    const sent = await sendClip();
    assert.equal(sent.status, 202, sent.text);
    assert.deepEqual(sent.json, { status: 'PENDING' });
    assert.equal((await t.call('GET', '/v1/verification/application', auth)).json.status, 'PENDING');
    assert.equal((await t.call('GET', CHALLENGE, auth)).json.attempts_left, 2);
    assert.equal((await sendClip()).status, 202);
    assert.equal((await sendClip()).status, 202);
    t.assertError(await sendClip(), 409, 'VERIFICATION_DAILY_LIMIT');
    await t.resetMock();
    assert.equal((await t.call('GET', '/v1/verification/application', auth)).json.status, 'NONE');
  });

  await t.check('the clip upload validates the signature request, the bytes and the order', async () => {
    await t.resetMock();
    for (const body of [{ content_type: 'image/jpeg', size: 10 }, { content_type: 'video/mp4', size: 0 }, { content_type: 'video/mp4' }]) {
      t.assertError(await t.call('POST', '/v1/verification/video/upload-url', { ...auth, body }), 400, 'BAD_REQUEST');
    }
    const signed = (await t.call('POST', '/v1/verification/video/upload-url', { ...auth, body: { content_type: 'video/mp4', size: CLIP.length } })).json;
    const challenge = (await t.call('GET', CHALLENGE, auth)).json;
    const submit = () =>
      t.call('POST', '/v1/verification/video', { ...auth, body: { challenge_id: challenge.challenge_id, upload_id: signed.upload_id } });
    t.assertError(await submit(), 409, 'UPLOAD_NOT_READY');
    t.assertError(
      await t.call('PUT', pathOf(signed.url), { rawBody: CLIP, headers: { 'Content-Type': 'image/jpeg' } }),
      400,
      'UPLOAD_TYPE_MISMATCH',
    );
    t.assertError(
      await t.call('PUT', pathOf(signed.url), { rawBody: CLIP.subarray(1), headers: { 'Content-Type': 'video/mp4' } }),
      400,
      'UPLOAD_SIZE_MISMATCH',
    );
    t.assertError(await t.call('PUT', '/mock-storage/verification/vid_0000', { rawBody: CLIP, headers: { 'Content-Type': 'video/mp4' } }), 404, 'UPLOAD_NOT_FOUND');
    t.assertError(
      await t.call('POST', '/v1/verification/video', { ...auth, body: { challenge_id: 'CH-999', upload_id: signed.upload_id } }),
      404,
      'CHALLENGE_NOT_FOUND',
    );
    t.assertError(
      await t.call('POST', '/v1/verification/video', { ...auth, body: { challenge_id: challenge.challenge_id, upload_id: 'vid_0000' } }),
      404,
      'UPLOAD_NOT_FOUND',
    );
  });

  await t.check('verif_submit: daily_limit -> 409; server_error -> 500; drop; slow', async () => {
    await t.resetMock();
    await t.setState({ verif_submit: 'daily_limit' });
    t.assertError(await sendClip(), 409, 'VERIFICATION_DAILY_LIMIT');
    await t.setState({ verif_submit: 'server_error' });
    t.assertError(await t.call('POST', '/v1/verification/video/upload-url', { ...auth, body: { content_type: 'video/mp4', size: 5 } }), 500, 'SERVER_ERROR');
    await t.setState({ verif_submit: 'drop' });
    await t.assertDropped('POST', '/v1/verification/video/upload-url', { ...auth, body: { content_type: 'video/mp4', size: 5 } });
    await t.setState({ verif_submit: 'slow' });
    const slow = await t.call('POST', '/v1/verification/video/upload-url', { ...auth, body: { content_type: 'video/mp4', size: 5 } });
    assert.equal(slow.status, 200);
    assert.ok(slow.ms >= 2900 && slow.ms < 6000, `took ${Math.round(slow.ms)} ms`);
  });

  await t.check('verif_status: pending, taking_longer, approved, approved_done, every rejection, permanent', async () => {
    await t.resetMock();
    const read = async (value) => {
      await t.setState({ verif_status: value });
      return (await t.call('GET', '/v1/host/verification/status', auth)).json;
    };
    assert.deepEqual(await read('pending'), { status: 'PENDING', taking_longer: false });
    assert.deepEqual(await read('taking_longer'), { status: 'PENDING', taking_longer: true });
    assert.deepEqual(await read('approved'), { status: 'APPROVED', tutorial_done: false });
    assert.deepEqual(await read('approved_done'), { status: 'APPROVED', tutorial_done: true });
    for (const reason of REASONS) {
      assert.deepEqual(await read(`rejected_${reason.toLowerCase()}`), { status: 'REJECTED', permanent: false, reason });
    }
    assert.deepEqual(await read('rejected_permanent'), { status: 'REJECTED', permanent: true });
    assert.equal((await read('contract_error')).status, 'MAYBE');
    await t.setState({ verif_status: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/verification/status', auth), 500, 'SERVER_ERROR');
    await t.setState({ verif_status: 'drop' });
    await t.assertDropped('GET', '/v1/host/verification/status', auth);
  });

  await t.check('Accept-Language kn -> language names and the daily-limit message in Kannada; native_name stays', async () => {
    await t.resetMock();
    const kn = { ...auth, headers: { 'Accept-Language': 'kn-IN,kn;q=0.9' } };
    assert.deepEqual((await t.call('GET', '/v1/verification/languages', kn)).json.options[0], { code: 'hi', name: 'ಹಿಂದಿ' });
    assert.deepEqual((await t.call('GET', '/v1/verification/script-languages', kn)).json.options[1], {
      code: 'en',
      name: 'ಇಂಗ್ಲಿಷ್',
      native_name: 'English',
    });
    await t.setState({ verif_submit: 'daily_limit' });
    const challenge = (await t.call('GET', CHALLENGE, auth)).json;
    const signed = (await t.call('POST', '/v1/verification/video/upload-url', { ...auth, body: { content_type: 'video/mp4', size: CLIP.length } })).json;
    await t.call('PUT', pathOf(signed.url), { rawBody: CLIP, headers: { 'Content-Type': 'video/mp4' } });
    const res = await t.call('POST', '/v1/verification/video', { ...kn, body: { challenge_id: challenge.challenge_id, upload_id: signed.upload_id } });
    t.assertError(res, 409, 'VERIFICATION_DAILY_LIMIT');
    assert.equal(res.json.error.message, DAILY_LIMIT_MESSAGE.kn);
  });

  await t.check('verif_status=approves_soon starts PENDING', async () => {
    await t.resetMock();
    await t.setState({ verif_status: 'approves_soon' });
    assert.deepEqual((await t.call('GET', '/v1/host/verification/status', auth)).json, { status: 'PENDING', taking_longer: false });
  });
}
