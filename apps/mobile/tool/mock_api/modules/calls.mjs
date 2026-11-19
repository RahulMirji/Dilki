/**
 * Calls (17 Outbound Ringing, 18 Incoming Call, 19/20 In Call, 23 Call Ended). DEVELOPMENT ONLY: this module
 * serves sample data by design and must never be imported by the app. Contract and scenarios:
 * calls.md.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { publish } from '../ws.mjs';

// Loaded by `ready()` inside every handler: a static import of ../server.mjs deadlocks
// `node server.mjs` (see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const HERE = path.dirname(fileURLToPath(import.meta.url));
const FIXTURES = path.join(HERE, '..', '..', '..', 'test', 'fixtures', 'calls');
const PHOTO_PATH = '/__mock/calls/photo/:name';
const PHOTOS = { priya: 'priya.jpg', rohan: 'rohan.jpg' };

/** The incoming call 18 opens with (`/18?call=CALL-IN-1` in development). */
const INCOMING_ID = 'CALL-IN-1';
const RING_TIMEOUT_S = 30;
const RINGING_MS = 4000; // call_outcome=answer: RINGING for 4 s, CONNECTING for 2 s, then ACTIVE
const CONNECTING_MS = 2000;
const DROP_AFTER_MS = 3000; // call_outcome=dropped
const RATES = { video: 80, voice: 40 };
const HOST_SHARE = 0.7; // the host's estimated net per minute of video: 70% of the rate (30% commission)

// Requests to switch a voice call to video (20.1 on the user's side, 18.1 on the host's).
const UPGRADE_RING_S = 15;
const UPGRADE_MAX = 3; // requests per call
const UPGRADE_COOLDOWN_S = 60; // after a decline or a timeout
const UPGRADE_ANSWER_MS = { accept: 4000, decline: 3000, timeout: UPGRADE_RING_S * 1000 };
const UPGRADE_FINAL = { accept: 'ACCEPTED', decline: 'DECLINED', timeout: 'TIMEOUT', video_off: 'DECLINED' };
const INCOMING_UPGRADE_AFTER_MS = 4000; // call_upgrade_incoming: the caller asks 4 s after the first GET
const INCOMING_CANCEL_AFTER_MS = 5000; // call_upgrade_incoming=request_cancel: and gives up 5 s later

export const scenarios = {
  call_start: {
    endpoint: 'POST /v1/calls',
    default: 'ok',
    values: {
      ok: '200 with the call in RINGING (how it goes on is call_outcome)',
      insufficient_balance: '402 CALL_INSUFFICIENT_BALANCE',
      contract_error: '200 without the required peer field (17 error)',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response (17 Connection-Dropped)',
      server_error: '500 SERVER_ERROR (17 Connection-Dropped)',
    },
  },
  call_outcome: {
    endpoint: 'GET /v1/calls/:id (outbound calls)',
    default: 'answer',
    values: {
      answer: 'RINGING for 4 s, CONNECTING for 2 s, then ACTIVE (17 Ringing, Connecting, then 19/20)',
      ringing: `RINGING until ${RING_TIMEOUT_S} s, then ENDED NO_ANSWER (17 Host-Unavailable)`,
      busy: 'ENDED BUSY at once (17 Host-Busy)',
      unavailable: 'ENDED UNAVAILABLE at once (17 Host-Unavailable)',
      dropped: 'RINGING for 3 s, then ENDED DROPPED (17 Connection-Dropped)',
    },
  },
  call_incoming: {
    endpoint: `GET /v1/calls/${INCOMING_ID}`,
    default: 'video',
    values: {
      video: '200, Rohan_K calls in video (18 Video-30s)',
      voice: '200, Rohan_K calls in voice (18 Voice-30s)',
      ended: '200, the caller gave up: ENDED CANCELLED (18 closes)',
    },
  },
  call_action: {
    endpoint: 'POST /v1/calls/:id/accept, /decline, /end',
    default: 'ok',
    values: {
      ok: '200 (accept: CONNECTING, end: ENDED, decline: 204)',
      already_ended: '409 CALL_ALREADY_ENDED',
      slow: 'Waits 3 s, then answers like ok (18 Accepting)',
      drop: 'Closes the connection without a response',
      server_error: '500 SERVER_ERROR',
    },
  },
  call_upgrade: {
    endpoint: 'POST /v1/calls/:id/upgrade-video (the user asks the host of a voice call for video)',
    default: 'accept',
    values: {
      accept: `200 PENDING; the host accepts after ${UPGRADE_ANSWER_MS.accept / 1000} s and the call turns to video (20.1, then 19)`,
      decline: `200 PENDING; the host declines after ${UPGRADE_ANSWER_MS.decline / 1000} s (toast, ${UPGRADE_COOLDOWN_S} s cooldown)`,
      timeout: `200 PENDING; nobody answers for ${UPGRADE_RING_S} s, then TIMEOUT`,
      video_off: "200 DECLINED at once: the host's Video Mode is off (18.1 never shows)",
      insufficient_balance: '402 CALL_INSUFFICIENT_BALANCE: under a minute of video (22 opens)',
      cooldown: `429 CALL_UPGRADE_COOLDOWN, retry_after ${UPGRADE_COOLDOWN_S}`,
      limit: `409 CALL_UPGRADE_LIMIT (${UPGRADE_MAX} requests per call)`,
      slow: 'Waits 3 s, then answers like accept',
      drop: 'Closes the connection without a response',
      server_error: '500 SERVER_ERROR',
    },
  },
  call_upgrade_incoming: {
    endpoint: `GET /v1/calls/${INCOMING_ID} (the host's side of a voice call)`,
    default: 'none',
    values: {
      none: 'The caller never asks for video',
      request: `The caller asks for video ${INCOMING_UPGRADE_AFTER_MS / 1000} s into the call (18.1); unanswered for ${UPGRADE_RING_S} s it times out`,
      request_cancel: `The caller asks, then cancels ${INCOMING_CANCEL_AFTER_MS / 1000} s later (18.1 closes)`,
    },
  },
  call_ended_summary: {
    endpoint: 'GET /v1/calls/:id/summary',
    default: 'user',
    values: {
      user: '200, role USER, Priya, duration 12:40, spent 480 diamonds, rateable',
      user_short: '200, role USER, Priya, duration 0:24, spent 40 diamonds, not rateable (< 30s)',
      host: '200, role HOST, Rohan_K, gross 1016, comm 30% (305), net 711',
      server_error: '500 SERVER_ERROR',
    },
  },
  call_rating: {
    endpoint: 'POST /v1/calls/:id/rating',
    default: 'ok',
    values: {
      ok: '204 Rating accepted',
      server_error: '500 SERVER_ERROR',
      drop: 'Closes connection without response',
    },
  },
};

/** Outbound calls of this process: id -> { id, mode, hostId, outcome, createdAt, ended?, upgrades: [] }. */
const calls = new Map();
let nextId = 1000;
let nextUpgradeId = 1;

/** The host's side of CALL-IN-1: { upgrade?, video } since the last accept of the call. */
let incoming = { upgrade: null, video: false };

// Socket events still to come (cancelled when the mock resets).
const pending = new Set();
const later = (ms, fn) => {
  const timer = setTimeout(() => {
    pending.delete(timer);
    fn();
  }, ms).unref();
  pending.add(timer);
};

/** Called by POST /__mock/reset: forgets the video requests and cancels pending socket events. */
export function reset() {
  for (const timer of pending) clearTimeout(timer);
  pending.clear();
  for (const call of calls.values()) {
    call.upgrades = [];
    if (call.upgradedFrom) call.mode = call.upgradedFrom;
    delete call.upgradedFrom;
  }
  incoming = { upgrade: null, video: false };
}

/**
 * Settles an outbound call's latest request at `now` (the host's answer comes on a timer): the status, and
 * on ACCEPTED the call's mode. Returns the request or null.
 */
function settleUpgrade(call, now) {
  const u = call.upgrades?.at(-1);
  if (!u || u.status !== 'PENDING') return u ?? null;
  const after = UPGRADE_ANSWER_MS[u.outcome];
  if (after === undefined || now - u.createdAt >= after) {
    u.status = UPGRADE_FINAL[u.outcome];
    u.decidedAt = u.createdAt + (after ?? 0);
    if (u.status === 'ACCEPTED') {
      call.upgradedFrom = call.mode;
      call.mode = 'video';
    }
  }
  return u;
}

function upgradeJson(u, now, { host = false } = {}) {
  const json = { id: u.id, status: u.status, video_rate_per_minute: RATES.video };
  if (u.status === 'PENDING') {
    json.expires_in_s = Math.max(0, Math.ceil((u.createdAt + UPGRADE_RING_S * 1000 - now) / 1000));
  }
  if (host) json.host_net_per_minute = Math.round(RATES.video * HOST_SHARE);
  if (u.requestsLeft !== undefined) json.requests_left = u.requestsLeft;
  return json;
}

/** The host's side: the caller's request of CALL-IN-1 as the call_upgrade_incoming scenario plays it. */
function incomingUpgrade(scenario, now) {
  if (scenario !== 'request' && scenario !== 'request_cancel') return null;
  incoming.upgrade ??= { id: `UPG-${nextUpgradeId++}`, status: 'PENDING', createdAt: now + INCOMING_UPGRADE_AFTER_MS, scenario };
  const u = incoming.upgrade;
  if (now < u.createdAt) return null;
  if (u.status === 'PENDING') {
    if (u.scenario === 'request_cancel' && now - u.createdAt >= INCOMING_CANCEL_AFTER_MS) u.status = 'CANCELLED';
    else if (now - u.createdAt >= UPGRADE_RING_S * 1000) u.status = 'TIMEOUT';
  }
  return u;
}

/**
 * Starts a call that was not made with POST /v1/calls: a Quick Match found a host (match.mjs). `mode` is
 * `video` or `voice` and `outcome` a `call_outcome` value. Returns the call ID, which 17 then polls with
 * GET /v1/calls/:id like any outbound call.
 */
export function startMatchedCall(hostId, mode, outcome) {
  const call = { id: `CALL-${nextId++}`, mode, hostId, outcome, createdAt: Date.now(), upgrades: [] };
  calls.set(call.id, call);
  return call.id;
}

const photoUrl = (ctx, name) => `http://${ctx.req.headers.host}${PHOTO_PATH.replace(':name', name)}`;

function hostPeer(ctx, hostId) {
  return {
    id: hostId,
    name: 'Priya',
    photo_url: photoUrl(ctx, 'priya'),
    verified: true,
    rating: 4.8,
    review_count: 120,
    languages: languageNames(ctx, ['Hindi', 'English']),
  };
}

function callerPeer(ctx) {
  return { id: 'USR-2001', name: 'Rohan_K', photo_url: photoUrl(ctx, 'rohan'), verified: false, recharged_badge: 5000 };
}

/** The status of an outbound call at `now`. */
function outboundStatus(call, now) {
  if (call.ended) return { status: 'ENDED', end_reason: call.ended };
  const elapsed = now - call.createdAt;
  switch (call.outcome) {
    case 'busy':
      return { status: 'ENDED', end_reason: 'BUSY' };
    case 'unavailable':
      return { status: 'ENDED', end_reason: 'UNAVAILABLE' };
    case 'dropped':
      return elapsed < DROP_AFTER_MS ? { status: 'RINGING' } : { status: 'ENDED', end_reason: 'DROPPED' };
    case 'ringing':
      return elapsed < RING_TIMEOUT_S * 1000 ? { status: 'RINGING' } : { status: 'ENDED', end_reason: 'NO_ANSWER' };
    default: // answer
      if (elapsed < RINGING_MS) return { status: 'RINGING' };
      if (elapsed < RINGING_MS + CONNECTING_MS) return { status: 'CONNECTING' };
      return { status: 'ACTIVE', started_at: new Date(call.createdAt + RINGING_MS + CONNECTING_MS).toISOString() };
  }
}

function outboundJson(ctx, call) {
  const now = Date.now();
  const upgrade = settleUpgrade(call, now);
  const json = {
    id: call.id,
    mode: call.mode,
    ...outboundStatus(call, now),
    peer: hostPeer(ctx, call.hostId),
    rate_per_minute: RATES[call.mode],
    ring_timeout_s: RING_TIMEOUT_S,
  };
  // The caller of a voice call may ask for video (20 Request Video).
  if (call.mode === 'voice' || call.upgradedFrom) json.video_rate_per_minute = RATES.video;
  if (upgrade) json.upgrade = upgradeJson(upgrade, now);
  return json;
}

function incomingJson(ctx, overrides = {}) {
  const state = ctx.app.store.get();
  const scenario = state.call_incoming;
  const mode = incoming.video ? 'video' : scenario === 'voice' ? 'voice' : 'video';
  const now = Date.now();
  const upgrade = mode === 'voice' || incoming.video ? incomingUpgrade(state.call_upgrade_incoming, now) : null;
  return {
    id: INCOMING_ID,
    mode,
    ...(scenario === 'ended' ? { status: 'ENDED', end_reason: 'CANCELLED' } : { status: 'RINGING' }),
    peer: callerPeer(ctx),
    ring_timeout_s: RING_TIMEOUT_S,
    ...(upgrade ? { upgrade: upgradeJson(upgrade, now, { host: true }) } : {}),
    ...overrides,
  };
}

function auth(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

// The texts the app shows as they are, in the app language of the request (Accept-Language).
const LANGUAGE_NAMES = {
  Hindi: { en: 'Hindi', hi: 'हिंदी', kn: 'ಹಿಂದಿ', ta: 'இந்தி', te: 'హిందీ' },
  English: { en: 'English', hi: 'अंग्रेज़ी', kn: 'ಇಂಗ್ಲಿಷ್', ta: 'ஆங்கிலம்', te: 'ఇంగ్లీష్' },
};
const languageNames = (ctx, names) => names.map((n) => (LANGUAGE_NAMES[n] ? lib.localized(ctx.req, LANGUAGE_NAMES[n]) : n));

const MESSAGES = {
  CALL_NOT_FOUND: {
    en: 'There is no call with this ID.',
    hi: 'इस ID वाली कोई कॉल नहीं है।',
    kn: 'ಈ ID ಯೊಂದಿಗೆ ಯಾವುದೇ ಕರೆ ಇಲ್ಲ.',
    ta: 'இந்த ID-யில் எந்த அழைப்பும் இல்லை.',
    te: 'ఈ ID తో ఎలాంటి కాల్ లేదు.',
  },
  CALL_INSUFFICIENT_BALANCE: {
    en: 'Not enough Diamonds for this call.',
    hi: 'इस कॉल के लिए डायमंड कम हैं।',
    kn: 'ಈ ಕರೆಗೆ ಸಾಕಷ್ಟು ಡೈಮಂಡ್‌ಗಳಿಲ್ಲ.',
    ta: 'இந்த அழைப்புக்கு போதுமான டைமண்ட் இல்லை.',
    te: 'ఈ కాల్‌కు సరిపడా డైమండ్‌లు లేవు.',
  },
  CALL_ALREADY_ENDED: {
    en: 'This call has already ended.',
    hi: 'यह कॉल पहले ही खत्म हो चुकी है।',
    kn: 'ಈ ಕರೆ ಈಗಾಗಲೇ ಮುಗಿದಿದೆ.',
    ta: 'இந்த அழைப்பு ஏற்கனவே முடிந்துவிட்டது.',
    te: 'ఈ కాల్ ఇప్పటికే ముగిసింది.',
  },
  CALL_NOT_INCOMING: {
    en: 'Only the callee can accept a call.',
    hi: 'कॉल सिर्फ़ वही उठा सकता है जिसे कॉल आई है।',
    kn: 'ಕರೆ ಬಂದವರು ಮಾತ್ರ ಅದನ್ನು ಸ್ವೀಕರಿಸಬಹುದು.',
    ta: 'அழைப்பு வந்தவர் மட்டுமே அதை ஏற்க முடியும்.',
    te: 'కాల్ వచ్చిన వారు మాత్రమే దాన్ని స్వీకరించగలరు.',
  },
  CALL_NO_DOWNGRADE: {
    en: 'A call is answered in its own mode; video never switches to voice.',
    hi: 'कॉल उसी मोड में उठाई जाती है; वीडियो कॉल कभी वॉइस में नहीं बदलती।',
    kn: 'ಕರೆಯನ್ನು ಅದರದೇ ಮೋಡ್‌ನಲ್ಲಿ ಸ್ವೀಕರಿಸಲಾಗುತ್ತದೆ; ವೀಡಿಯೊ ಕರೆ ಎಂದಿಗೂ ವಾಯ್ಸ್‌ಗೆ ಬದಲಾಗುವುದಿಲ್ಲ.',
    ta: 'அழைப்பு அதன் சொந்த முறையிலேயே ஏற்கப்படும்; வீடியோ அழைப்பு ஒருபோதும் வாய்ஸாக மாறாது.',
    te: 'కాల్‌ను దాని సొంత మోడ్‌లోనే స్వీకరిస్తారు; వీడియో కాల్ ఎప్పుడూ వాయిస్‌గా మారదు.',
  },
  CALL_NOT_CALLER: {
    en: 'Only the caller can ask for video.',
    hi: 'वीडियो की रिक्वेस्ट सिर्फ़ कॉल करने वाला भेज सकता है।',
    kn: 'ಕರೆ ಮಾಡಿದವರು ಮಾತ್ರ ವೀಡಿಯೊ ಕೇಳಬಹುದು.',
    ta: 'அழைத்தவர் மட்டுமே வீடியோவைக் கேட்க முடியும்.',
    te: 'కాల్ చేసిన వారు మాత్రమే వీడియో అడగగలరు.',
  },
  CALL_NOT_VOICE: {
    en: 'This call is already a video call.',
    hi: 'यह पहले से ही वीडियो कॉल है।',
    kn: 'ಇದು ಈಗಾಗಲೇ ವೀಡಿಯೊ ಕರೆ.',
    ta: 'இது ஏற்கனவே வீடியோ அழைப்பு.',
    te: 'ఇది ఇప్పటికే వీడియో కాల్.',
  },
  CALL_UPGRADE_NO_BALANCE: {
    en: 'Add Diamonds to switch to video.',
    hi: 'वीडियो पर जाने के लिए डायमंड जोड़ें।',
    kn: 'ವೀಡಿಯೊಗೆ ಬದಲಾಯಿಸಲು ಡೈಮಂಡ್‌ಗಳನ್ನು ಸೇರಿಸಿ.',
    ta: 'வீடியோவுக்கு மாற டைமண்ட் சேர்க்கவும்.',
    te: 'వీడియోకు మారడానికి డైమండ్‌లు జోడించండి.',
  },
  CALL_UPGRADE_COOLDOWN: {
    en: 'Wait a minute before asking again.',
    hi: 'दोबारा पूछने से पहले एक मिनट रुकें।',
    kn: 'ಮತ್ತೆ ಕೇಳುವ ಮೊದಲು ಒಂದು ನಿಮಿಷ ಕಾಯಿರಿ.',
    ta: 'மீண்டும் கேட்கும் முன் ஒரு நிமிடம் காத்திருக்கவும்.',
    te: 'మళ్లీ అడగడానికి ముందు ఒక నిమిషం ఆగండి.',
  },
  CALL_UPGRADE_LIMIT: {
    en: 'You can ask for video 3 times per call.',
    hi: 'एक कॉल में आप 3 बार वीडियो के लिए पूछ सकते हैं।',
    kn: 'ಒಂದು ಕರೆಯಲ್ಲಿ ನೀವು 3 ಬಾರಿ ವೀಡಿಯೊ ಕೇಳಬಹುದು.',
    ta: 'ஒரு அழைப்பில் 3 முறை வீடியோ கேட்கலாம்.',
    te: 'ఒక కాల్‌లో మీరు 3 సార్లు వీడియో అడగవచ్చు.',
  },
  CALL_HOST_ONLY: {
    en: 'Only the host answers a video request.',
    hi: 'वीडियो रिक्वेस्ट का जवाब सिर्फ़ होस्ट देता है।',
    kn: 'ವೀಡಿಯೊ ವಿನಂತಿಗೆ ಹೋಸ್ಟ್ ಮಾತ್ರ ಉತ್ತರಿಸುತ್ತಾರೆ.',
    ta: 'வீடியோ கோரிக்கைக்கு ஹோஸ்ட் மட்டுமே பதிலளிப்பார்.',
    te: 'వీడియో అభ్యర్థనకు హోస్ట్ మాత్రమే సమాధానం ఇస్తారు.',
  },
  CALL_UPGRADE_GONE: {
    en: 'The request was cancelled or has expired.',
    hi: 'रिक्वेस्ट रद्द हो गई या उसका समय खत्म हो गया।',
    kn: 'ವಿನಂತಿಯನ್ನು ರದ್ದುಮಾಡಲಾಗಿದೆ ಅಥವಾ ಅವಧಿ ಮುಗಿದಿದೆ.',
    ta: 'கோரிக்கை ரத்து செய்யப்பட்டது அல்லது காலாவதியானது.',
    te: 'అభ్యర్థన రద్దయింది లేదా గడువు ముగిసింది.',
  },
  SUMMARY_FAILED: {
    en: 'Failed to retrieve summary.',
    hi: 'कॉल का सारांश नहीं मिल सका।',
    kn: 'ಸಾರಾಂಶವನ್ನು ಪಡೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ.',
    ta: 'சுருக்கத்தைப் பெற முடியவில்லை.',
    te: 'సారాంశాన్ని పొందడం విఫలమైంది.',
  },
  RATING_FAILED: {
    en: 'Failed to save rating.',
    hi: 'रेटिंग सेव नहीं हो सकी।',
    kn: 'ರೇಟಿಂಗ್ ಉಳಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ.',
    ta: 'மதிப்பீட்டைச் சேமிக்க முடியவில்லை.',
    te: 'రేటింగ్ సేవ్ చేయడం విఫలమైంది.',
  },
};
const msg = (ctx, key) => lib.localized(ctx.req, MESSAGES[key]);

const notFound = (ctx) => new lib.ApiError(404, 'CALL_NOT_FOUND', msg(ctx, 'CALL_NOT_FOUND'));

/** POST /v1/calls {host_id, mode}: rings the host. */
async function startCall(ctx) {
  await ready();
  const state = ctx.app.store.get();
  await lib.applyTransportScenario(ctx, state.call_start);
  auth(ctx);
  const body = lib.bodyObject(ctx.body);
  if (typeof body.host_id !== 'string' || body.host_id.length === 0) {
    throw new lib.ApiError(400, 'VALIDATION_FAILED', 'host_id is required.');
  }
  if (body.mode !== 'video' && body.mode !== 'voice') {
    throw new lib.ApiError(400, 'VALIDATION_FAILED', 'mode must be "video" or "voice".');
  }
  if (state.call_start === 'insufficient_balance') {
    throw new lib.ApiError(402, 'CALL_INSUFFICIENT_BALANCE', msg(ctx, 'CALL_INSUFFICIENT_BALANCE'));
  }
  const call = { id: `CALL-${nextId++}`, mode: body.mode, hostId: body.host_id, outcome: state.call_outcome, createdAt: Date.now(), upgrades: [] };
  calls.set(call.id, call);
  const json = outboundJson(ctx, call);
  if (state.call_start === 'contract_error') delete json.peer;
  return lib.json(200, { call: json });
}

/** GET /v1/calls/:id */
async function getCall(ctx) {
  await ready();
  auth(ctx);
  if (ctx.params.id === INCOMING_ID) return lib.json(200, { call: incomingJson(ctx) });
  const call = calls.get(ctx.params.id);
  if (!call) throw notFound(ctx);
  return lib.json(200, { call: outboundJson(ctx, call) });
}

async function action(ctx) {
  await ready();
  const scenario = ctx.app.store.get().call_action;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const id = ctx.params.id;
  if (id !== INCOMING_ID && !calls.has(id)) throw notFound(ctx);
  if (scenario === 'already_ended') throw new lib.ApiError(409, 'CALL_ALREADY_ENDED', msg(ctx, 'CALL_ALREADY_ENDED'));
  return { id, body: lib.bodyObject(ctx.body) };
}

/** POST /v1/calls/:id/accept: the callee picks up in the call's own mode. A video call never
 * becomes voice: a `mode` other than the call's is `409 CALL_NO_DOWNGRADE`. */
async function acceptCall(ctx) {
  const { id, body } = await action(ctx);
  if (id !== INCOMING_ID) throw new lib.ApiError(409, 'CALL_NOT_INCOMING', msg(ctx, 'CALL_NOT_INCOMING'));
  const mode = incomingJson(ctx).mode;
  if (body.mode !== undefined && body.mode !== mode) {
    throw new lib.ApiError(409, 'CALL_NO_DOWNGRADE', msg(ctx, 'CALL_NO_DOWNGRADE'));
  }
  incoming = { upgrade: null, video: false }; // a new call: no video request yet
  return lib.json(200, { call: incomingJson(ctx, { mode, status: 'CONNECTING' }) });
}

/** POST /v1/calls/:id/decline {reason}: 204. */
async function declineCall(ctx) {
  await action(ctx);
  return lib.noContent();
}

/** POST /v1/calls/:id/end {reason}: the call ended with `reason` (HUNG_UP by default). */
async function endCall(ctx) {
  const { id, body } = await action(ctx);
  const reason = typeof body.reason === 'string' && body.reason ? body.reason : 'HUNG_UP';
  if (id === INCOMING_ID) return lib.json(200, { call: incomingJson(ctx, { status: 'ENDED', end_reason: reason }) });
  const call = calls.get(id);
  call.ended ??= reason;
  return lib.json(200, { call: outboundJson(ctx, call) });
}

const callOf = (ctx, id) => {
  const call = calls.get(id);
  if (!call) throw notFound(ctx);
  return call;
};

/** POST /v1/calls/:id/upgrade-video: the caller of a voice call asks the host for video (20 -> 20.1). */
async function requestVideo(ctx) {
  await ready();
  const scenario = ctx.app.store.get().call_upgrade;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const id = ctx.params.id;
  if (id === INCOMING_ID) throw new lib.ApiError(409, 'CALL_NOT_CALLER', msg(ctx, 'CALL_NOT_CALLER'));
  const call = callOf(ctx, id);
  const now = Date.now();
  if (outboundStatus(call, now).status === 'ENDED') throw new lib.ApiError(409, 'CALL_ALREADY_ENDED', msg(ctx, 'CALL_ALREADY_ENDED'));
  const last = settleUpgrade(call, now);
  if (call.mode !== 'voice') throw new lib.ApiError(409, 'CALL_NOT_VOICE', msg(ctx, 'CALL_NOT_VOICE'));
  if (last?.status === 'PENDING') return lib.json(200, { upgrade: upgradeJson(last, now) }); // asked already
  if (scenario === 'insufficient_balance') {
    throw new lib.ApiError(402, 'CALL_INSUFFICIENT_BALANCE', msg(ctx, 'CALL_UPGRADE_NO_BALANCE'));
  }
  const cooldownEnds = ['DECLINED', 'TIMEOUT'].includes(last?.status) ? last.decidedAt + UPGRADE_COOLDOWN_S * 1000 : 0;
  if (scenario === 'cooldown' || cooldownEnds > now) {
    const retry = scenario === 'cooldown' ? UPGRADE_COOLDOWN_S : Math.ceil((cooldownEnds - now) / 1000);
    throw new lib.ApiError(429, 'CALL_UPGRADE_COOLDOWN', msg(ctx, 'CALL_UPGRADE_COOLDOWN'), { retry_after: retry });
  }
  if (scenario === 'limit' || call.upgrades.length >= UPGRADE_MAX) {
    throw new lib.ApiError(409, 'CALL_UPGRADE_LIMIT', msg(ctx, 'CALL_UPGRADE_LIMIT'));
  }
  const outcome = Object.hasOwn(UPGRADE_FINAL, scenario) ? scenario : 'accept';
  const u = { id: `UPG-${nextUpgradeId++}`, status: 'PENDING', outcome, createdAt: now };
  call.upgrades.push(u);
  u.requestsLeft = UPGRADE_MAX - call.upgrades.length;
  settleUpgrade(call, now); // video_off answers at once
  if (u.status === 'PENDING') {
    // To the host (18.1), then the answer to the caller.
    publish('call.upgrade_request', { call_id: id, upgrade: upgradeJson(u, now, { host: true }) });
    later(UPGRADE_ANSWER_MS[outcome], () => {
      settleUpgrade(call, Date.now());
      if (u.status !== 'CANCELLED') publish('call.upgrade_answered', { call_id: id, upgrade: upgradeJson(u, Date.now()) });
    });
  }
  return lib.json(200, { upgrade: upgradeJson(u, now) });
}

/** POST /v1/calls/:id/upgrade-video/cancel: the caller withdraws the request (20.1 Cancel request). 204. */
async function cancelVideo(ctx) {
  await ready();
  auth(ctx);
  const call = callOf(ctx, ctx.params.id);
  const u = settleUpgrade(call, Date.now());
  if (u?.status === 'PENDING') {
    u.status = 'CANCELLED';
    u.decidedAt = Date.now();
    publish('call.upgrade_request', { call_id: call.id, upgrade: upgradeJson(u, Date.now(), { host: true }) });
  }
  return lib.noContent();
}

function pendingIncoming(ctx) {
  if (ctx.params.id !== INCOMING_ID) throw new lib.ApiError(409, 'CALL_NOT_INCOMING', msg(ctx, 'CALL_HOST_ONLY'));
  const u = incomingUpgrade(ctx.app.store.get().call_upgrade_incoming, Date.now());
  return u?.status === 'PENDING' ? u : null;
}

/** POST /v1/calls/:id/upgrade-video/accept: the host switches to video (18.1 Accept). 200 with the call. */
async function acceptVideo(ctx) {
  await action(ctx);
  const u = pendingIncoming(ctx);
  if (!u) throw new lib.ApiError(409, 'CALL_UPGRADE_GONE', msg(ctx, 'CALL_UPGRADE_GONE'));
  u.status = 'ACCEPTED';
  incoming.video = true;
  return lib.json(200, { call: incomingJson(ctx, { status: 'ACTIVE' }) });
}

/** POST /v1/calls/:id/upgrade-video/decline {reason: DECLINED|TIMEOUT}: the host stays on voice. 204. */
async function declineVideo(ctx) {
  const { body } = await action(ctx);
  const u = pendingIncoming(ctx);
  if (u) u.status = body.reason === 'TIMEOUT' ? 'TIMEOUT' : 'DECLINED';
  return lib.noContent();
}

/** GET /v1/calls/:id/summary */
async function getSummary(ctx) {
  await ready();
  auth(ctx);
  const scenario = ctx.app.store.get().call_ended_summary;
  if (scenario === 'server_error') throw new lib.ApiError(500, 'SERVER_ERROR', msg(ctx, 'SUMMARY_FAILED'));

  const id = ctx.params.id;
  if (scenario === 'host') {
    return lib.json(200, {
      summary: {
        call_id: id,
        role: 'HOST',
        counterpart: { name: 'Rohan_K', photo_url: photoUrl(ctx, 'rohan') },
        duration_seconds: 760, // 12:40
        rateable: false,
        gross_diamonds: 1016,
        commission_percent: 30,
        commission_diamonds: 305,
        net_diamonds: 711,
      },
    });
  }

  const short = scenario === 'user_short';
  return lib.json(200, {
    summary: {
      call_id: id,
      role: 'USER',
      counterpart: { name: 'Priya', photo_url: photoUrl(ctx, 'priya') },
      duration_seconds: short ? 24 : 760,
      diamonds_spent: short ? 40 : 480,
      rateable: !short,
    },
  });
}

/** POST /v1/calls/:id/rating */
async function rateCall(ctx) {
  await ready();
  auth(ctx);
  const scenario = ctx.app.store.get().call_rating;
  await lib.applyTransportScenario(ctx, scenario);
  if (scenario === 'server_error') throw new lib.ApiError(500, 'SERVER_ERROR', msg(ctx, 'RATING_FAILED'));
  const body = lib.bodyObject(ctx.body);
  if (typeof body.stars !== 'number' || body.stars < 1 || body.stars > 5) {
    throw new lib.ApiError(400, 'VALIDATION_FAILED', 'stars must be between 1 and 5.');
  }
  return lib.noContent();
}

/**
 * POST /__mock/calls/:id/advance {ms} (mock only, no auth): moves a call's clock `ms` forward (its start, its
 * video requests and their answers), so the smoke checks and a developer need not wait for the host. 204.
 */
async function advanceCall(ctx) {
  await ready();
  const ms = lib.bodyObject(ctx.body).ms;
  if (typeof ms !== 'number' || ms < 0) throw new lib.ApiError(400, 'VALIDATION_FAILED', 'ms must be a number >= 0.');
  if (ctx.params.id === INCOMING_ID) {
    if (incoming.upgrade) incoming.upgrade.createdAt -= ms;
    return lib.noContent();
  }
  const call = callOf(ctx, ctx.params.id);
  call.createdAt -= ms;
  for (const u of call.upgrades) {
    u.createdAt -= ms;
    if (u.decidedAt !== undefined) u.decidedAt -= ms;
  }
  return lib.noContent();
}

/** GET /__mock/calls/photo/:name (mock only, no auth): the peer photos. */
async function getPhoto(ctx) {
  await ready();
  const file = PHOTOS[ctx.params.name];
  if (!file) throw new lib.ApiError(404, 'NOT_FOUND', 'Unknown photo.');
  let jpg;
  try {
    jpg = fs.readFileSync(path.join(FIXTURES, file));
  } catch {
    throw new lib.ApiError(404, 'NOT_FOUND', `The fixture test/fixtures/calls/${file} is missing.`);
  }
  ctx.res.writeHead(200, {
    'Content-Type': 'image/jpeg',
    'Content-Length': jpg.length,
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
  });
  ctx.res.end(jpg);
  return { status: 200 };
}

export const routes = [
  { method: 'POST', path: '/v1/calls', keys: ['call_start', 'call_outcome'], handler: startCall },
  { method: 'GET', path: '/v1/calls/:id', keys: ['call_outcome', 'call_incoming'], handler: getCall },
  { method: 'POST', path: '/v1/calls/:id/accept', keys: ['call_action', 'call_incoming'], handler: acceptCall },
  { method: 'POST', path: '/v1/calls/:id/decline', keys: ['call_action'], handler: declineCall },
  { method: 'POST', path: '/v1/calls/:id/end', keys: ['call_action'], handler: endCall },
  { method: 'POST', path: '/v1/calls/:id/upgrade-video', keys: ['call_upgrade'], handler: requestVideo },
  { method: 'POST', path: '/v1/calls/:id/upgrade-video/cancel', keys: [], handler: cancelVideo },
  { method: 'POST', path: '/v1/calls/:id/upgrade-video/accept', keys: ['call_action', 'call_upgrade_incoming'], handler: acceptVideo },
  { method: 'POST', path: '/v1/calls/:id/upgrade-video/decline', keys: ['call_action', 'call_upgrade_incoming'], handler: declineVideo },
  { method: 'GET', path: '/v1/calls/:id/summary', keys: ['call_ended_summary'], handler: getSummary },
  { method: 'POST', path: '/v1/calls/:id/rating', keys: ['call_rating'], handler: rateCall },
  { method: 'GET', path: PHOTO_PATH, keys: [], handler: getPhoto },
  { method: 'POST', path: '/__mock/calls/:id/advance', keys: [], handler: advanceCall },
];

export async function smoke(t) {
  const { assert } = t;
  const token = 'mock-access-smoke';
  const start = (mode = 'video') => t.call('POST', '/v1/calls', { body: { host_id: 'HST-1', mode }, token });
  const get = (id) => t.call('GET', `/v1/calls/${id}`, { token });

  await t.check('POST /v1/calls without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('POST', '/v1/calls', { body: { host_id: 'HST-1', mode: 'video' } }), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', `/v1/calls/${INCOMING_ID}`), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('Accept-Language: kn -> peer languages and error messages in Kannada', async () => {
    await t.resetMock();
    const headers = { 'Accept-Language': 'kn' };
    const res = await t.call('POST', '/v1/calls', { body: { host_id: 'HST-1', mode: 'voice' }, token, headers });
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json.call.peer.languages, ['ಹಿಂದಿ', 'ಇಂಗ್ಲಿಷ್']);
    const missing = await t.call('GET', '/v1/calls/CALL-NOPE', { token, headers });
    t.assertError(missing, 404, 'CALL_NOT_FOUND');
    assert.equal(missing.json.error.message, 'ಈ ID ಯೊಂದಿಗೆ ಯಾವುದೇ ಕರೆ ಇಲ್ಲ.');
  });
  await t.check('POST /v1/calls with a bad mode -> 400 VALIDATION_FAILED', async () => {
    t.assertError(await t.call('POST', '/v1/calls', { body: { host_id: 'HST-1', mode: 'x' }, token }), 400, 'VALIDATION_FAILED');
  });
  await t.check('call_start=ok -> 200 RINGING with the peer, rate and timeout', async () => {
    await t.resetMock();
    for (const mode of ['video', 'voice']) {
      const res = await start(mode);
      assert.equal(res.status, 200, res.text);
      const { call } = res.json;
      assert.match(call.id, /^CALL-\d+$/);
      assert.equal(call.mode, mode);
      assert.equal(call.status, 'RINGING');
      assert.equal(call.rate_per_minute, RATES[mode]);
      assert.equal(call.ring_timeout_s, RING_TIMEOUT_S);
      assert.equal(call.peer.id, 'HST-1');
      assert.equal(call.peer.name, 'Priya');
      assert.deepEqual(call.peer.languages, ['Hindi', 'English']);
      const again = await get(call.id);
      assert.equal(again.status, 200);
      assert.equal(again.json.call.status, 'RINGING');
    }
  });
  for (const [outcome, reason] of [['busy', 'BUSY'], ['unavailable', 'UNAVAILABLE']]) {
    await t.check(`call_outcome=${outcome} -> ENDED ${reason}`, async () => {
      await t.setState({ call_outcome: outcome });
      const res = await start();
      assert.equal(res.json.call.status, 'ENDED');
      assert.equal(res.json.call.end_reason, reason);
    });
  }
  await t.check('call_start=insufficient_balance -> 402 CALL_INSUFFICIENT_BALANCE', async () => {
    await t.setState({ call_start: 'insufficient_balance' });
    t.assertError(await start(), 402, 'CALL_INSUFFICIENT_BALANCE');
  });
  await t.check('call_start=contract_error -> 200 without peer', async () => {
    await t.setState({ call_start: 'contract_error' });
    const res = await start();
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json.call, 'peer'), false);
  });
  await t.check('call_start=server_error -> 500, drop -> no response', async () => {
    await t.setState({ call_start: 'server_error' });
    t.assertError(await start(), 500, 'SERVER_ERROR');
    await t.setState({ call_start: 'drop' });
    await t.assertDropped('POST', '/v1/calls', { body: { host_id: 'HST-1', mode: 'video' }, token });
  });
  await t.check('POST /v1/calls/:id/end {CANCELLED} -> ENDED CANCELLED', async () => {
    await t.resetMock();
    const { call } = (await start()).json;
    const res = await t.call('POST', `/v1/calls/${call.id}/end`, { body: { reason: 'CANCELLED' }, token });
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.call.status, 'ENDED');
    assert.equal(res.json.call.end_reason, 'CANCELLED');
    assert.equal((await get(call.id)).json.call.end_reason, 'CANCELLED');
  });
  await t.check('GET /v1/calls/unknown -> 404 CALL_NOT_FOUND', async () => {
    t.assertError(await get('CALL-0'), 404, 'CALL_NOT_FOUND');
  });
  for (const mode of ['video', 'voice']) {
    await t.check(`call_incoming=${mode} -> ${INCOMING_ID} RINGING from Rohan_K`, async () => {
      await t.setState({ call_incoming: mode });
      const res = await get(INCOMING_ID);
      assert.equal(res.status, 200);
      assert.equal(res.json.call.mode, mode);
      assert.equal(res.json.call.status, 'RINGING');
      assert.equal(res.json.call.peer.name, 'Rohan_K');
      assert.equal(res.json.call.peer.recharged_badge, 5000);
    });
  }
  await t.check('accept -> CONNECTING in the call\'s mode; a video call with {mode: voice} -> 409 CALL_NO_DOWNGRADE', async () => {
    await t.resetMock();
    t.assertError(
      await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { body: { mode: 'voice' }, token }),
      409,
      'CALL_NO_DOWNGRADE',
    );
    const res = await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { token });
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.call.status, 'CONNECTING');
    assert.equal(res.json.call.mode, 'video');
  });
  await t.check('decline -> 204; call_action=already_ended -> 409', async () => {
    const res = await t.call('POST', `/v1/calls/${INCOMING_ID}/decline`, { body: { reason: 'NO_ANSWER' }, token });
    assert.equal(res.status, 204);
    await t.setState({ call_action: 'already_ended' });
    t.assertError(await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { token }), 409, 'CALL_ALREADY_ENDED');
  });
  await t.check('GET /v1/calls/:id/summary -> 200 with summary object', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/calls/CALL-1000/summary', { token });
    assert.equal(res.status, 200);
    assert.equal(res.json.summary.role, 'USER');
    assert.equal(res.json.summary.counterpart.name, 'Priya');
  });
  await t.check('POST /v1/calls/:id/rating -> 204', async () => {
    const res = await t.call('POST', '/v1/calls/CALL-1000/rating', {
      body: { stars: 5, tags: ['FRIENDLY'], add_friend: true, add_favorite: false },
      token,
    });
    assert.equal(res.status, 204);
  });
  // Switching a voice call to video. The host's answer comes on a timer; the checks move the call's
  // clock with POST /__mock/calls/:id/advance instead of waiting for it.
  const age = async (id, ms) => assert.equal((await t.call('POST', `/__mock/calls/${id}/advance`, { body: { ms } })).status, 204);
  const voiceCall = async () => {
    await t.setState({ call_outcome: 'answer' });
    const { call } = (await start('voice')).json;
    await age(call.id, RINGING_MS + CONNECTING_MS); // ACTIVE now
    return call.id;
  };
  const ask = (id) => t.call('POST', `/v1/calls/${id}/upgrade-video`, { token });

  await t.check('a voice call offers video: video_rate_per_minute 80, no upgrade yet', async () => {
    await t.resetMock();
    const id = await voiceCall();
    const { call } = (await get(id)).json;
    assert.equal(call.status, 'ACTIVE');
    assert.equal(call.video_rate_per_minute, RATES.video);
    assert.equal(Object.hasOwn(call, 'upgrade'), false);
  });
  await t.check('call_upgrade=accept -> 200 PENDING, 15 s; after 4 s the call is video at 80/min', async () => {
    await t.resetMock();
    const id = await voiceCall();
    const res = await ask(id);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.upgrade.status, 'PENDING');
    assert.equal(res.json.upgrade.expires_in_s, UPGRADE_RING_S);
    assert.equal(res.json.upgrade.video_rate_per_minute, RATES.video);
    assert.equal(res.json.upgrade.requests_left, UPGRADE_MAX - 1);
    assert.equal((await ask(id)).json.upgrade.id, res.json.upgrade.id, 'asking again while pending is the same request');
    await age(id, UPGRADE_ANSWER_MS.accept);
    const { call } = (await get(id)).json;
    assert.equal(call.mode, 'video');
    assert.equal(call.rate_per_minute, RATES.video);
    assert.equal(call.upgrade.status, 'ACCEPTED');
    t.assertError(await ask(id), 409, 'CALL_NOT_VOICE');
  });
  await t.check('call_upgrade=decline -> DECLINED after 3 s, then 429 CALL_UPGRADE_COOLDOWN for 60 s', async () => {
    await t.setState({ call_upgrade: 'decline' });
    const id = await voiceCall();
    await ask(id);
    await age(id, UPGRADE_ANSWER_MS.decline);
    const { call } = (await get(id)).json;
    assert.equal(call.mode, 'voice');
    assert.equal(call.upgrade.status, 'DECLINED');
    t.assertError(await ask(id), 429, 'CALL_UPGRADE_COOLDOWN', { retry_after: UPGRADE_COOLDOWN_S });
    await age(id, UPGRADE_COOLDOWN_S * 1000);
    assert.equal((await ask(id)).json.upgrade.status, 'PENDING', 'the cooldown is over');
  });
  await t.check('call_upgrade=timeout -> TIMEOUT after 15 s; video_off -> DECLINED at once', async () => {
    await t.setState({ call_upgrade: 'timeout' });
    let id = await voiceCall();
    await ask(id);
    await age(id, UPGRADE_RING_S * 1000);
    assert.equal((await get(id)).json.call.upgrade.status, 'TIMEOUT');
    await t.setState({ call_upgrade: 'video_off' });
    id = await voiceCall();
    assert.equal((await ask(id)).json.upgrade.status, 'DECLINED');
  });
  await t.check('a cancelled request -> CANCELLED, and the next one may go at once', async () => {
    await t.setState({ call_upgrade: 'timeout' });
    const id = await voiceCall();
    await ask(id);
    const res = await t.call('POST', `/v1/calls/${id}/upgrade-video/cancel`, { token });
    assert.equal(res.status, 204);
    assert.equal((await get(id)).json.call.upgrade.status, 'CANCELLED');
    assert.equal((await ask(id)).json.upgrade.status, 'PENDING');
  });
  await t.check(`at most ${UPGRADE_MAX} requests per call -> 409 CALL_UPGRADE_LIMIT`, async () => {
    await t.setState({ call_upgrade: 'timeout' });
    const id = await voiceCall();
    for (let i = 0; i < UPGRADE_MAX; i++) {
      assert.equal((await ask(id)).status, 200);
      await t.call('POST', `/v1/calls/${id}/upgrade-video/cancel`, { token });
    }
    t.assertError(await ask(id), 409, 'CALL_UPGRADE_LIMIT');
  });
  await t.check('call_upgrade=insufficient_balance -> 402, cooldown -> 429, limit -> 409, server_error -> 500', async () => {
    for (const [value, status, code, extra] of [
      ['insufficient_balance', 402, 'CALL_INSUFFICIENT_BALANCE'],
      ['cooldown', 429, 'CALL_UPGRADE_COOLDOWN', { retry_after: UPGRADE_COOLDOWN_S }],
      ['limit', 409, 'CALL_UPGRADE_LIMIT'],
      ['server_error', 500, 'SERVER_ERROR'],
    ]) {
      await t.setState({ call_upgrade: value });
      const id = await voiceCall(); // set call_outcome before asking: server_error would fail the start too
      t.assertError(await ask(id), status, code, extra);
    }
    await t.setState({ call_upgrade: 'accept' });
    t.assertError(await ask(INCOMING_ID), 409, 'CALL_NOT_CALLER');
  });
  await t.check('call_upgrade_incoming=request -> the host sees PENDING with the net per minute; accept -> video', async () => {
    await t.resetMock();
    await t.setState({ call_incoming: 'voice', call_upgrade_incoming: 'request' });
    await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { token });
    assert.equal(Object.hasOwn((await get(INCOMING_ID)).json.call, 'upgrade'), false, 'not yet: 4 s into the call');
    await age(INCOMING_ID, INCOMING_UPGRADE_AFTER_MS);
    const { call } = (await get(INCOMING_ID)).json;
    assert.equal(call.upgrade.status, 'PENDING');
    assert.equal(call.upgrade.video_rate_per_minute, RATES.video);
    assert.equal(call.upgrade.host_net_per_minute, Math.round(RATES.video * HOST_SHARE));
    const res = await t.call('POST', `/v1/calls/${INCOMING_ID}/upgrade-video/accept`, { token });
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.call.mode, 'video');
    t.assertError(await t.call('POST', `/v1/calls/${INCOMING_ID}/upgrade-video/accept`, { token }), 409, 'CALL_UPGRADE_GONE');
  });
  await t.check('call_upgrade_incoming: decline -> 204 and stays voice; request_cancel -> CANCELLED after 5 s', async () => {
    await t.resetMock();
    await t.setState({ call_incoming: 'voice', call_upgrade_incoming: 'request' });
    await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { token });
    await get(INCOMING_ID);
    await age(INCOMING_ID, INCOMING_UPGRADE_AFTER_MS);
    const res = await t.call('POST', `/v1/calls/${INCOMING_ID}/upgrade-video/decline`, { body: { reason: 'DECLINED' }, token });
    assert.equal(res.status, 204);
    const { call } = (await get(INCOMING_ID)).json;
    assert.equal(call.mode, 'voice');
    assert.equal(call.upgrade.status, 'DECLINED');
    await t.setState({ call_upgrade_incoming: 'request_cancel' });
    await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { token });
    await get(INCOMING_ID);
    await age(INCOMING_ID, INCOMING_UPGRADE_AFTER_MS + INCOMING_CANCEL_AFTER_MS);
    assert.equal((await get(INCOMING_ID)).json.call.upgrade.status, 'CANCELLED');
  });
  await t.check('GET /__mock/calls/photo/priya -> 200 image/jpeg', async () => {
    const res = await fetch(`${t.server.base}/__mock/calls/photo/priya`);
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('content-type'), 'image/jpeg');
    await res.arrayBuffer();
  });
}
