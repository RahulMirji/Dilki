#!/usr/bin/env node
/**
 * Frndu mock API server. DEVELOPMENT ONLY.
 *
 * This file holds sample data on purpose. The Flutter app itself contains no
 * hardcoded data; until the real NestJS backend exists the app talks to this
 * server instead (Android emulator: http://10.0.2.2:8080/v1). Never import,
 * bundle or reference this file from the app (lib/) and never deploy it.
 *
 * Run (from apps/mobile):  node tool/mock_api/server.mjs
 * Environment:
 *   PORT             listen port, default 8080 (0 picks a free port)
 *   HOST             bind address, default 0.0.0.0
 *   MOCK_STATE_FILE  where the scenario choice is persisted,
 *                    default tool/mock_api/scenario.json
 * Scenario switcher page: http://localhost:8080/__mock
 *
 * No npm dependencies: Node built-ins only (Node 22).
 *
 * Layout of this file:
 *   1. Scenario catalogue and persisted state
 *   2. HTTP plumbing (errors, body parsing, scenario helpers)
 *   3. Sample data and endpoint handlers
 *   4. Route table              (sign-in endpoints)
 *   5. Control page (/__mock)
 *   6. Server factory, request dispatcher, CLI entry point
 *   7. Modules: every other API area lives in modules/<area>.mjs  <- add endpoints there
 */

import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { closeAllSockets, handleUpgrade } from './ws.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));

const DEFAULT_PORT = 8080;
const DEFAULT_HOST = '0.0.0.0';
const DEFAULT_STATE_FILE = path.join(HERE, 'scenario.json');
const SLOW_MS = 3000; // delay applied by every `slow` scenario
const MAX_BODY_BYTES = 1024 * 1024; // larger request bodies are refused
const OTP_MAX_ATTEMPTS = 5; // the 5th wrong code locks the phone
const ACCESS_TOKEN_TTL = 900; // seconds

// ---------------------------------------------------------------------------
// 1. Scenario catalogue and persisted state
// ---------------------------------------------------------------------------

/**
 * Single source of truth for scenario keys, their allowed values (with a
 * one-line description each, shown on the control page) and their defaults.
 */
export const SCENARIOS = {
  config: {
    endpoint: 'GET /v1/config',
    default: 'ok',
    values: {
      ok: '200 with the normal config',
      maintenance: '200 with maintenance.active = true, a message, an ETA (now + 25 min) and retry_after 30',
      force_update: '200 with min_supported_version 99.0.0',
      soft_update: '200 with soft_update.recommended_version 99.0.0 (the update sheet, again after 3 days)',
      region_unavailable: '200 with region_available false',
      server_error: '500 SERVER_ERROR',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response (looks like a network failure)',
    },
  },
  session: {
    endpoint: 'GET /v1/auth/session',
    default: 'user',
    values: {
      user: '200 with the session last returned by sign-in or an onboarding save in this server run (an ACTIVE user, onboarding done, before any)',
      host: '200 ACTIVE host, onboarding done',
      onboarding_gender: '200 with onboarding_step GENDER',
      onboarding_profile: '200 with onboarding_step PROFILE',
      banned: '200 with status BANNED and its restriction (reason, reference ID, date)',
      suspended: '200 with status SUSPENDED and its restriction (7 days, 6 days 14 hours left)',
      suspended_host: '200 with status SUSPENDED, role HOST and the restriction',
      deleting: '200 with status DELETING',
      underage: '200 with status UNDERAGE_BLOCKED',
      legal_update: '200 with legal_acceptance_required true',
      strike: '200 with strike_pending true',
      expired: '401 AUTH_TOKEN_EXPIRED for every token',
      server_error: '500 SERVER_ERROR',
      slow: 'Waits 3 s, then answers like user',
      drop: 'Closes the connection without a response',
    },
  },
  otp_send: {
    endpoint: 'POST /v1/auth/otp/send',
    default: 'ok',
    values: {
      ok: '200 with resend_after 60 and expires_in 300',
      rate_limited: '429 AUTH_OTP_RATE_LIMITED, retry_after 299',
      blocked: '403 AUTH_PHONE_BLOCKED',
      failed: '503 AUTH_OTP_SEND_FAILED',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response',
    },
  },
  otp_verify: {
    endpoint: 'POST /v1/auth/otp/verify',
    default: 'auto',
    values: {
      auto: 'Magic codes decide: 111111 wrong, 222222 expired, 333333 locked, anything else signs in',
      slow: 'Waits 3 s, then behaves like auto',
      drop: 'Closes the connection without a response',
      server_error: '500 SERVER_ERROR',
    },
  },
  user_kind: {
    endpoint: 'POST /v1/auth/otp/verify (successful sign-in)',
    default: 'new',
    values: {
      new: 'New user, is_new_user true, onboarding_step GENDER',
      returning_user: 'Existing user, onboarding done',
      returning_host: 'Existing host, onboarding done',
      banned: 'Existing account with status BANNED and its restriction',
      suspended: 'Existing account with status SUSPENDED and its restriction',
      deleting: 'Existing account with status DELETING',
      underage: 'Existing account with status UNDERAGE_BLOCKED',
    },
  },
};

const isPlainObject = (value) => value !== null && typeof value === 'object' && !Array.isArray(value);

const defaultState = () =>
  Object.fromEntries(Object.entries(SCENARIOS).map(([key, scenario]) => [key, scenario.default]));

const allowedValues = () =>
  Object.fromEntries(Object.entries(SCENARIOS).map(([key, scenario]) => [key, Object.keys(scenario.values)]));

/** Returns a message describing the first problem in `patch`, or null when it is valid. */
function validateStatePatch(patch) {
  if (!isPlainObject(patch)) {
    return 'Body must be a JSON object such as {"config":"maintenance"}.';
  }
  for (const [key, value] of Object.entries(patch)) {
    if (!Object.hasOwn(SCENARIOS, key)) {
      return `Unknown scenario key "${key}". Allowed keys: ${Object.keys(SCENARIOS).join(', ')}.`;
    }
    const allowed = Object.keys(SCENARIOS[key].values);
    if (typeof value !== 'string' || !allowed.includes(value)) {
      return `Invalid value for "${key}". Allowed values: ${allowed.join(', ')}.`;
    }
  }
  return null;
}

/** Reads the persisted state; unreadable or stale entries fall back to defaults. */
function loadState(file, warn) {
  const state = defaultState();
  if (!file) return state;
  try {
    const saved = JSON.parse(fs.readFileSync(file, 'utf8'));
    if (isPlainObject(saved)) {
      for (const [key, value] of Object.entries(saved)) {
        if (validateStatePatch({ [key]: value }) === null) state[key] = value;
      }
    }
  } catch (err) {
    if (err.code !== 'ENOENT') warn(`Ignoring unreadable state file ${file}: ${err.message}`);
  }
  return state;
}

/** In-memory scenario state that is mirrored to a JSON file on every change. */
function createStateStore(file, warn) {
  let state = loadState(file, warn);
  const persist = () => {
    if (!file) return;
    try {
      fs.writeFileSync(file, `${JSON.stringify(state, null, 2)}\n`);
    } catch (err) {
      warn(`Could not write state file ${file}: ${err.message}`);
    }
  };
  return {
    get: () => ({ ...state }),
    merge(patch) {
      state = { ...state, ...patch };
      persist();
    },
    reset() {
      state = defaultState();
      persist();
    },
  };
}

// ---------------------------------------------------------------------------
// 2. HTTP plumbing
// ---------------------------------------------------------------------------

/** An error that is rendered as {"error":{"code","message",...extra}}. */
class ApiError extends Error {
  constructor(status, code, message, extra = {}, headers = {}) {
    super(message);
    this.status = status;
    this.code = code;
    this.extra = extra; // retry_after, attempts_left, ...
    this.headers = headers;
  }
}

/** Thrown by a scenario to kill the socket without sending any response. */
class DropConnection extends Error {}

const errors = {
  badRequest: (message) => new ApiError(400, 'BAD_REQUEST', message),
  unauthenticated: () => new ApiError(401, 'AUTH_UNAUTHENTICATED', 'Sign in to continue.'),
  tokenExpired: () =>
    new ApiError(401, 'AUTH_TOKEN_EXPIRED', 'Your session has expired. Please sign in again.'),
  phoneInvalid: () =>
    new ApiError(
      400,
      'AUTH_PHONE_INVALID',
      'Enter a valid phone number in international format, for example +919876543210.',
    ),
  otpFormat: () => new ApiError(400, 'AUTH_OTP_INVALID', 'Enter the 6-digit code we sent you.'),
  otpWrong: (attemptsLeft) =>
    new ApiError(400, 'AUTH_OTP_INVALID', 'That code is not correct.', { attempts_left: attemptsLeft }),
  otpExpired: () =>
    new ApiError(410, 'AUTH_OTP_EXPIRED', 'This code has expired. Request a new one.'),
  otpLocked: (retryAfter) =>
    new ApiError(429, 'AUTH_OTP_LOCKED', 'Too many wrong codes. Please try again later.', {
      retry_after: retryAfter,
    }),
  serverError: () =>
    new ApiError(500, 'SERVER_ERROR', 'Something went wrong on our side. Please try again.'),
};

// Handlers return one of these; the dispatcher turns them into HTTP responses.
const json = (status, body) => ({ status, json: body });
const noContent = () => ({ status: 204 });
const html = (body, headers = {}) => ({ status: 200, html: body, headers });

const BODY_METHODS = new Set(['POST', 'PUT', 'PATCH', 'DELETE']);

/**
 * Reads and parses a JSON request body whatever its Content-Type is.
 * Returns undefined for an empty body; malformed JSON becomes 400 BAD_REQUEST.
 */
async function readJsonBody(req) {
  const chunks = [];
  let size = 0;
  let tooLarge = false;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > MAX_BODY_BYTES) tooLarge = true; // keep draining, stop buffering
    else chunks.push(chunk);
  }
  if (tooLarge) {
    throw new ApiError(413, 'PAYLOAD_TOO_LARGE', 'Request body is too large.');
  }
  const text = Buffer.concat(chunks).toString('utf8').trim();
  if (text === '') return undefined;
  try {
    return JSON.parse(text);
  } catch {
    throw errors.badRequest('Request body is not valid JSON.');
  }
}

/** Waits `ms`, but wakes up early when the client hangs up so nothing lingers. */
function pause(res, ms) {
  return new Promise((resolve) => {
    const done = () => {
      clearTimeout(timer);
      res.off('close', done);
      resolve();
    };
    const timer = setTimeout(done, ms);
    res.once('close', done);
  });
}

/**
 * Scenario values shared by every endpoint:
 *   drop         -> kill the socket (no response at all)
 *   server_error -> 500 SERVER_ERROR
 *   slow         -> wait 3 s, then let the caller continue as in the normal case
 * Any other value is left for the endpoint to interpret.
 */
async function applyTransportScenario(ctx, value) {
  if (value === 'drop') throw new DropConnection();
  if (value === 'server_error') throw errors.serverError();
  if (value === 'slow') await pause(ctx.res, SLOW_MS);
}

/** The app languages the mock has sample text for. */
const APP_LANGUAGES = ['en', 'hi', 'kn', 'ta', 'te'];

/** The app language of a request: the first language of Accept-Language when the mock has it, else English. */
function appLanguage(req) {
  const first = String(req.headers['accept-language'] ?? '').split(',')[0].trim().split(/[-_;]/)[0].toLowerCase();
  return APP_LANGUAGES.includes(first) ? first : 'en';
}

/** Picks the text of [appLanguage] from `{ en, hi, kn, ta, te }`, falling back to English. */
const localized = (req, texts) => texts[appLanguage(req)] ?? texts.en;

/** Extracts the token from `Authorization: Bearer <token>`, or null. */
function bearerToken(req) {
  const match = /^Bearer\s+(\S+)$/i.exec((req.headers.authorization ?? '').trim());
  return match ? match[1] : null;
}

const E164 = /^\+[1-9]\d{6,14}$/;
const isE164 = (value) => typeof value === 'string' && E164.test(value);
const newToken = (kind) => `mock-${kind}-${crypto.randomBytes(12).toString('hex')}`;
const bodyObject = (body) => (isPlainObject(body) ? body : {});

// ---------------------------------------------------------------------------
// 3. Sample data and endpoint handlers
// ---------------------------------------------------------------------------

const ACTIVE_USER_SESSION = {
  status: 'ACTIVE', // ACTIVE | SUSPENDED | BANNED | DELETING | UNDERAGE_BLOCKED
  role: 'USER', // USER | HOST
  // GENDER | ROLE | PROFILE | LIVE_PHOTO | PERMISSIONS | HOST_VERIFICATION | DONE
  onboarding_step: 'DONE',
  legal_acceptance_required: false,
  strike_pending: false,
};

/**
 * The `restriction` of a SUSPENDED or BANNED session (56). Built per response: restricted
 * 9 hours 30 minutes ago, a suspension lasts 7 days (so 6 days 14 hours are left).
 */
function restriction(suspended) {
  const restrictedAt = Date.now() - 9.5 * 60 * 60 * 1000;
  return {
    reason: 'INAPPROPRIATE_CONTENT', // INAPPROPRIATE_CONTENT | HARASSMENT | FRAUD | IMPERSONATION
    reference_id: 'MOD-55120',
    restricted_at: new Date(restrictedAt).toISOString(),
    suspended_until: suspended ? new Date(restrictedAt + 7 * 24 * 60 * 60 * 1000).toISOString() : null,
  };
}

/** GET /v1/auth/session: what each `session` scenario changes (getters run per response). */
const SESSION_OVERRIDES = {
  user: {},
  host: { role: 'HOST' },
  onboarding_gender: { onboarding_step: 'GENDER' },
  onboarding_profile: { onboarding_step: 'PROFILE' },
  banned: { status: 'BANNED', get restriction() { return restriction(false); } },
  suspended: { status: 'SUSPENDED', get restriction() { return restriction(true); } },
  suspended_host: { status: 'SUSPENDED', role: 'HOST', get restriction() { return restriction(true); } },
  deleting: { status: 'DELETING' },
  underage: { status: 'UNDERAGE_BLOCKED' },
  legal_update: { legal_acceptance_required: true },
  strike: { strike_pending: true },
  slow: {}, // after the delay: same as user
};

/** POST /v1/auth/otp/verify: what each `user_kind` scenario changes. */
const USER_KINDS = {
  new: { is_new_user: true, session: { onboarding_step: 'GENDER' } },
  returning_user: { is_new_user: false, session: {} },
  returning_host: { is_new_user: false, session: { role: 'HOST' } },
  banned: { is_new_user: false, session: { status: 'BANNED', get restriction() { return restriction(false); } } },
  suspended: { is_new_user: false, session: { status: 'SUSPENDED', get restriction() { return restriction(true); } } },
  deleting: { is_new_user: false, session: { status: 'DELETING' } },
  underage: { is_new_user: false, session: { status: 'UNDERAGE_BLOCKED' } },
};

function buildConfig(scenario) {
  const config = {
    min_supported_version: '1.0.0',
    maintenance: { active: false, message: null, eta: null },
    features: { live_photo: true, nearby: true },
    otp: { length: 6 },
    // External pages the app opens (support, age verification help, the store listing).
    links: {
      support: 'https://frndu.app/support',
      age_verification: 'https://frndu.app/support/age-verification',
      store_android: 'https://play.google.com/store/apps/details?id=app.frndu.mobile',
      store_ios: 'https://apps.apple.com/app/frndu',
      // "Open in browser" on 68, per document type of GET /v1/legal/:type.
      legal_terms: 'https://frndu.app/legal/terms',
      legal_privacy: 'https://frndu.app/legal/privacy',
      legal_community_guidelines: 'https://frndu.app/legal/community-guidelines',
    },
    // 64 Soft-Update-Sheet: offered below recommended_version, again after remind_after seconds.
    soft_update: { recommended_version: '1.0.0', remind_after: 259200 },
    // 64 Region-Unavailable when false (the real API decides by the caller's country).
    region_available: true,
  };
  if (scenario === 'maintenance') {
    config.maintenance = {
      active: true,
      message: "We're making Frndu better",
      eta: new Date(Date.now() + 25 * 60 * 1000).toISOString(),
      retry_after: 30,
    };
  } else if (scenario === 'force_update') {
    config.min_supported_version = '99.0.0';
  } else if (scenario === 'soft_update') {
    config.soft_update = { ...config.soft_update, recommended_version: '99.0.0' };
  } else if (scenario === 'region_unavailable') {
    config.region_available = false;
  }
  return config;
}

/** GET /v1/config (no auth) */
async function getConfig(ctx) {
  const scenario = ctx.app.store.get().config;
  await applyTransportScenario(ctx, scenario);
  return json(200, buildConfig(scenario));
}

/**
 * GET /v1/auth/session (Bearer auth)
 * Order: drop / server_error / slow first (they model the network and the
 * server), then the bearer check, then `expired`, then the session shape.
 */
async function getSession(ctx) {
  const scenario = ctx.app.store.get().session;
  await applyTransportScenario(ctx, scenario);
  if (!bearerToken(ctx.req)) throw errors.unauthenticated();
  if (scenario === 'expired') throw errors.tokenExpired();
  // `user` (the default) answers with the session the mock last handed out (sign-in and the
  // onboarding saves), so an app restart resumes where the user stopped. The other scenarios
  // force their shape.
  if (scenario === 'user' && ctx.app.lastSession) return json(200, ctx.app.lastSession);
  return json(200, { ...ACTIVE_USER_SESSION, ...SESSION_OVERRIDES[scenario] });
}

/** POST /v1/auth/otp/send */
async function sendOtp(ctx) {
  const scenario = ctx.app.store.get().otp_send;
  await applyTransportScenario(ctx, scenario);
  if (!isE164(bodyObject(ctx.body).phone)) throw errors.phoneInvalid();
  switch (scenario) {
    case 'rate_limited':
      throw new ApiError(
        429,
        'AUTH_OTP_RATE_LIMITED',
        'Too many code requests. Please wait before trying again.',
        { retry_after: 299 },
      );
    case 'blocked':
      throw new ApiError(403, 'AUTH_PHONE_BLOCKED', 'This number cannot be used to sign in.');
    case 'failed':
      throw new ApiError(503, 'AUTH_OTP_SEND_FAILED', 'We could not send the code. Please try again.');
    default:
      return json(200, { resend_after: 60, expires_in: 300 });
  }
}

/**
 * POST /v1/auth/otp/verify
 * Magic codes: 111111 wrong (attempts_left counts down from 4, the 5th wrong
 * try locks the phone until /__mock/reset), 222222 expired, 333333 locked
 * (stateless). Any other 6-digit code signs in as `user_kind` says.
 */
async function verifyOtp(ctx) {
  const { otp_verify: scenario, user_kind: userKind } = ctx.app.store.get();
  await applyTransportScenario(ctx, scenario);

  const { phone, code } = bodyObject(ctx.body);
  if (!isE164(phone)) throw errors.phoneInvalid();
  if (typeof code !== 'string' || !/^\d{6}$/.test(code)) throw errors.otpFormat();

  const attempts = ctx.app.wrongAttempts;
  const wrong = attempts.get(phone) ?? 0;
  if (wrong >= OTP_MAX_ATTEMPTS) throw errors.otpLocked(900);

  switch (code) {
    case '111111': {
      attempts.set(phone, wrong + 1);
      if (wrong + 1 >= OTP_MAX_ATTEMPTS) throw errors.otpLocked(900);
      throw errors.otpWrong(OTP_MAX_ATTEMPTS - (wrong + 1));
    }
    case '222222':
      throw errors.otpExpired();
    case '333333':
      throw errors.otpLocked(899);
    default: {
      attempts.delete(phone); // a successful sign-in clears the counter
      const kind = USER_KINDS[userKind];
      // A new account starts clean: what an earlier account did in this run (its role, its
      // verification video, its chats) must not carry over to it.
      if (kind.is_new_user) resetAccountState(ctx.app);
      return json(200, {
        access_token: newToken('access'),
        refresh_token: newToken('refresh'),
        expires_in: ACCESS_TOKEN_TTL,
        is_new_user: kind.is_new_user,
        session: { ...ACTIVE_USER_SESSION, ...kind.session },
      });
    }
  }
}

/** POST /v1/auth/refresh: any non-empty refresh token is accepted. */
async function refreshTokens(ctx) {
  const token = bodyObject(ctx.body).refresh_token;
  if (typeof token !== 'string' || token.trim() === '') throw errors.unauthenticated();
  return json(200, {
    access_token: newToken('access'),
    refresh_token: newToken('refresh'),
    expires_in: ACCESS_TOKEN_TTL,
  });
}

/** POST /v1/auth/logout */
async function logout() {
  return noContent();
}

// --- Mock control plane (not part of the app contract) ---------------------

const stateView = (app) => ({ state: app.store.get(), allowed: allowedValues() });

async function getMockState(ctx) {
  return json(200, stateView(ctx.app));
}

async function putMockState(ctx) {
  const problem = validateStatePatch(ctx.body);
  if (problem) throw errors.badRequest(problem);
  ctx.app.store.merge(ctx.body); // validated as a whole first, so it is all-or-nothing
  return json(200, stateView(ctx.app));
}

async function resetMock(ctx) {
  ctx.app.store.reset();
  ctx.app.wrongAttempts.clear();
  closeAllSockets();
  resetAccountState(ctx.app);
  return json(200, stateView(ctx.app));
}

/** Forgets the signed-in account's data: the last session and every module's saved state. */
function resetAccountState(app) {
  app.lastSession = null;
  for (const mod of loadedModules ?? []) mod.reset?.(app);
}

async function getControlPage() {
  const nonce = crypto.randomBytes(16).toString('base64');
  return html(renderControlPage(nonce), {
    'Content-Security-Policy': [
      "default-src 'none'",
      `style-src 'nonce-${nonce}'`,
      `script-src 'nonce-${nonce}'`,
      "connect-src 'self'",
      "base-uri 'none'",
      "form-action 'none'",
    ].join('; '),
  });
}

// ---------------------------------------------------------------------------
// 4. Route table. To add an endpoint, append an entry.
//    method  HTTP method (HEAD is served by the GET entry)
//    path    exact path; ":name" segments become ctx.params.name
//    keys    scenario keys that influence the route (only used in the log line)
//    handler async (ctx) => json()/noContent()/html(), or throw ApiError.
//            ctx = { app, req, res, method, pathname, query, params, body }
// ---------------------------------------------------------------------------

export const routes = [
  { method: 'GET', path: '/v1/config', keys: ['config'], handler: getConfig },
  { method: 'GET', path: '/v1/auth/session', keys: ['session'], handler: getSession },
  { method: 'POST', path: '/v1/auth/otp/send', keys: ['otp_send'], handler: sendOtp },
  {
    method: 'POST',
    path: '/v1/auth/otp/verify',
    keys: ['otp_verify', 'user_kind'],
    handler: verifyOtp,
  },
  { method: 'POST', path: '/v1/auth/refresh', keys: [], handler: refreshTokens },
  { method: 'POST', path: '/v1/auth/logout', keys: [], handler: logout },

  { method: 'GET', path: '/__mock', keys: [], handler: getControlPage },
  { method: 'GET', path: '/__mock/state', keys: [], handler: getMockState },
  { method: 'PUT', path: '/__mock/state', keys: [], handler: putMockState },
  { method: 'POST', path: '/__mock/reset', keys: [], handler: resetMock },
];

const escapeRegExp = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

/** Turns "/v1/things/:id" into a matcher with the parameter names. */
function compileRoute(route) {
  const paramNames = [];
  const source = route.path
    .split('/')
    .map((segment) => {
      if (!segment.startsWith(':')) return escapeRegExp(segment);
      paramNames.push(segment.slice(1));
      return '([^/]+)';
    })
    .join('/');
  return { ...route, paramNames, regex: new RegExp(`^${source}$`) };
}

/** Finds the route for a request; `allowed` lists the methods of a path match with another method. */
function matchRoute(compiled, method, pathname) {
  const allowed = [];
  for (const route of compiled) {
    const match = route.regex.exec(pathname);
    if (!match) continue;
    if (route.method === method) {
      const params = {};
      route.paramNames.forEach((name, i) => {
        try {
          params[name] = decodeURIComponent(match[i + 1]);
        } catch {
          params[name] = match[i + 1];
        }
      });
      return { route, params, allowed };
    }
    allowed.push(route.method);
  }
  return { route: null, params: {}, allowed };
}

// ---------------------------------------------------------------------------
// 5. Control page: http://localhost:8080/__mock
//    Self-contained (no external assets). Builds one <select> per scenario key
//    and calls PUT /__mock/state on every change.
// ---------------------------------------------------------------------------

function renderControlPage(nonce) {
  const meta = Object.entries(SCENARIOS).map(([key, scenario]) => ({
    key,
    endpoint: scenario.endpoint,
    values: scenario.values,
  }));
  // "<" is escaped so the JSON can never close the script element early.
  const metaJson = JSON.stringify(meta).replace(/</g, '\\u003c');

  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Frndu mock API</title>
<style nonce="${nonce}">
:root{color-scheme:light dark;--bg:#f5f6f8;--card:#fff;--fg:#15181d;--muted:#5d6675;--line:#c9cfd8;--accent:#2457d6;--warn-bg:#fff4d6;--warn-fg:#6b4a00;--err:#b3261e}
@media (prefers-color-scheme:dark){:root{--bg:#101318;--card:#1a1f27;--fg:#e8ebf0;--muted:#98a2b3;--line:#3a4250;--accent:#7aa2ff;--warn-bg:#3a2f10;--warn-fg:#ffd98a;--err:#ff8a80}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.45 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
main{max-width:640px;margin:0 auto;padding:16px 16px 40px}
h1{font-size:1.4rem;margin:8px 0 4px}
.warn{background:var(--warn-bg);color:var(--warn-fg);border-radius:8px;padding:10px 12px;margin:12px 0;font-size:.9rem}
.base{color:var(--muted);font-size:.9rem;margin:0 0 16px}
code{font:.9em ui-monospace,SFMono-Regular,Menlo,Consolas,monospace}
.card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:12px;margin:0 0 12px}
label{display:flex;flex-wrap:wrap;gap:2px 8px;align-items:baseline;margin-bottom:8px}
.key{font-weight:600}
.endpoint{color:var(--muted);font-size:.85rem}
select,button{font:inherit;color:inherit;width:100%;min-height:44px;border:1px solid var(--line);border-radius:8px;background:var(--card);padding:8px 12px}
button{cursor:pointer;font-weight:600;border-color:var(--accent);color:var(--accent)}
select:focus-visible,button:focus-visible{outline:3px solid var(--accent);outline-offset:2px}
.desc{margin:8px 0 0;color:var(--muted);font-size:.9rem}
#status{min-height:1.5em;margin:12px 0 0;color:var(--muted)}
#status.error{color:var(--err)}
</style>
</head>
<body>
<main>
  <h1>Frndu mock API</h1>
  <p class="warn">Development only. This server serves sample data by design.</p>
  <p class="base">Android emulator base URL: <code id="base"></code></p>
  <div id="cards"></div>
  <button type="button" id="reset">Reset to defaults</button>
  <p id="status" role="status" aria-live="polite"></p>
</main>
<script id="meta" type="application/json">${metaJson}</script>
<script nonce="${nonce}">
(() => {
  const meta = JSON.parse(document.getElementById('meta').textContent);
  const cards = document.getElementById('cards');
  const statusEl = document.getElementById('status');
  const controls = {};

  document.getElementById('base').textContent = 'http://10.0.2.2:' + (location.port || '80') + '/v1';

  function say(text, isError) {
    statusEl.textContent = text;
    statusEl.className = isError ? 'error' : '';
  }

  async function request(method, path, body) {
    const init = { method, headers: {} };
    if (body !== undefined) {
      init.headers['Content-Type'] = 'application/json';
      init.body = JSON.stringify(body);
    }
    const res = await fetch(path, init);
    const data = await res.json();
    if (!res.ok) throw new Error((data.error && data.error.message) || 'HTTP ' + res.status);
    return data;
  }

  // One card per scenario key: label, select, and a hint for the chosen value.
  for (const item of meta) {
    const card = document.createElement('div');
    card.className = 'card';

    const label = document.createElement('label');
    label.htmlFor = 'sc-' + item.key;
    const key = document.createElement('span');
    key.className = 'key';
    key.textContent = item.key;
    const endpoint = document.createElement('span');
    endpoint.className = 'endpoint';
    endpoint.textContent = item.endpoint;
    label.append(key, endpoint);

    const select = document.createElement('select');
    select.id = 'sc-' + item.key;
    select.name = item.key;
    for (const value of Object.keys(item.values)) {
      const option = document.createElement('option');
      option.value = value;
      option.textContent = value;
      select.append(option);
    }

    const hint = document.createElement('p');
    hint.className = 'desc';
    hint.id = 'hint-' + item.key;
    select.setAttribute('aria-describedby', hint.id);

    select.addEventListener('change', () => save(item.key, select.value));
    card.append(label, select, hint);
    cards.append(card);
    controls[item.key] = { select, hint };
  }

  function render(state) {
    for (const item of meta) {
      const value = state[item.key];
      controls[item.key].select.value = value;
      controls[item.key].hint.textContent = item.values[value] || '';
    }
  }

  async function load() {
    try {
      render((await request('GET', '/__mock/state')).state);
    } catch (err) {
      say('Could not load state: ' + err.message, true);
    }
  }

  async function save(key, value) {
    say('Saving...');
    try {
      const patch = {};
      patch[key] = value;
      render((await request('PUT', '/__mock/state', patch)).state);
      say('Saved: ' + key + ' = ' + value);
    } catch (err) {
      say('Not saved: ' + err.message, true);
      load();
    }
  }

  document.getElementById('reset').addEventListener('click', async () => {
    say('Resetting...');
    try {
      render((await request('POST', '/__mock/reset')).state);
      say('Reset to defaults. OTP attempt counters cleared.');
    } catch (err) {
      say('Reset failed: ' + err.message, true);
    }
  });

  // Pick up changes made elsewhere (curl, another tab) when the tab is shown again.
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) load();
  });

  load();
})();
</script>
</body>
</html>
`;
}

// ---------------------------------------------------------------------------
// 6. Server factory, request dispatcher, CLI entry point
// ---------------------------------------------------------------------------

/** Writes a handler result (or an error) to the response. */
function send(res, result) {
  if (res.destroyed || res.writableEnded) return; // client already gone
  const headers = {
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
    ...result.headers,
  };
  if (result.status === 204) {
    res.writeHead(204, headers);
    res.end();
    return;
  }
  const isHtml = result.html !== undefined;
  const payload = isHtml ? result.html : JSON.stringify(result.json);
  headers['Content-Type'] = isHtml ? 'text/html; charset=utf-8' : 'application/json; charset=utf-8';
  headers['Content-Length'] = Buffer.byteLength(payload);
  res.writeHead(result.status, headers);
  res.end(payload);
}

const errorResult = (err) => ({
  status: err.status,
  headers: err.headers,
  json: { error: { code: err.code, message: err.message, ...err.extra } },
});

/** Splits a request target into path and query string without throwing on odd input. */
function splitTarget(target) {
  const i = target.indexOf('?');
  const rawPath = i < 0 ? target : target.slice(0, i);
  const search = i < 0 ? '' : target.slice(i + 1);
  const pathname = rawPath.length > 1 ? rawPath.replace(/\/+$/, '') || '/' : rawPath;
  return { pathname, query: new URLSearchParams(search) };
}

/** Handles one HTTP request: route, parse, run the handler, respond, log. */
async function dispatch(app, req, res) {
  const startedAt = performance.now();
  const method = req.method === 'HEAD' ? 'GET' : req.method;
  const { pathname, query } = splitTarget(req.url ?? '/');
  const { route, params, allowed } = matchRoute(app.routes, method, pathname);

  // One log line per request: time, method, path, status, duration, scenario.
  const state = app.store.get();
  const scenarioLabel = route && route.keys.length
    ? route.keys.map((key) => `${key}=${state[key]}`).join(' ')
    : '-';
  let logged = false;
  let dropped = false;
  const logOnce = (status) => {
    if (logged) return;
    logged = true;
    const ms = Math.round(performance.now() - startedAt);
    app.log(`${new Date().toISOString()} ${req.method} ${req.url} ${status} ${ms}ms ${scenarioLabel}`);
  };
  res.once('finish', () => logOnce(res.statusCode));
  // No 'finish' means the connection died: `drop` if the mock did it, else the client gave up.
  res.once('close', () => logOnce(dropped ? 'drop' : 'aborted'));

  try {
    if (!route) {
      if (allowed.length === 0) {
        throw new ApiError(404, 'NOT_FOUND', `No route for ${req.method} ${pathname}.`);
      }
      const methods = [...new Set(allowed)];
      if (methods.includes('GET')) methods.push('HEAD');
      throw new ApiError(
        405,
        'METHOD_NOT_ALLOWED',
        `${req.method} is not allowed on ${pathname}. Allowed: ${methods.join(', ')}.`,
        {},
        { Allow: methods.join(', ') },
      );
    }
    // `raw: true` routes (file uploads) read the request stream themselves.
    const body = BODY_METHODS.has(method) && !route.raw ? await readJsonBody(req) : undefined;
    const result = await route.handler({ app, req, res, method, pathname, query, params, body });
    if (result?.status === 200 && isPlainObject(result.json?.session)) app.lastSession = result.json.session;
    send(res, result);
  } catch (err) {
    if (err instanceof DropConnection) {
      dropped = true;
      req.socket.destroy();
    } else if (err instanceof ApiError) {
      send(res, errorResult(err));
    } else if (!res.destroyed) {
      app.warn(`Unexpected error while handling ${req.method} ${req.url}:\n${err.stack ?? err}`);
      send(res, errorResult(errors.serverError()));
    }
  }
}

/**
 * Creates the mock server (not listening yet).
 * @param {object}   [options]
 * @param {string|null} [options.stateFile] where to persist scenarios; null keeps them in memory only
 * @param {(line: string) => void} [options.log]  receives one line per request
 * @param {(line: string) => void} [options.warn] receives diagnostics
 */
export function createMockServer({
  stateFile = DEFAULT_STATE_FILE,
  log = console.log,
  warn = console.warn,
} = {}) {
  const app = {
    routes: routes.map(compileRoute),
    store: createStateStore(stateFile, warn),
    wrongAttempts: new Map(), // phone -> wrong OTP codes so far (cleared by /__mock/reset)
    lastSession: null, // the last `session` a 200 returned; GET /v1/auth/session (user) answers with it
    log,
    warn,
  };

  const server = http.createServer((req, res) => {
    dispatch(app, req, res).catch((err) => {
      warn(`Dispatcher failure: ${err.stack ?? err}`);
      req.socket.destroy();
    });
  });
  // The app WebSocket (`ws://<host>/ws`, see ws.mjs): chat events for 28.
  server.on('upgrade', (req, socket) => handleUpgrade(req, socket, log));

  return {
    server,
    app,
    start(port, host) {
      return new Promise((resolve, reject) => {
        server.once('error', reject);
        server.listen(port, host, () => {
          server.off('error', reject);
          resolve(server.address());
        });
      });
    },
    stop() {
      return new Promise((resolve) => {
        closeAllSockets();
        server.close(() => resolve());
        server.closeAllConnections();
      });
    },
  };
}

function parsePort(text) {
  if (text === undefined || text === '') return DEFAULT_PORT;
  const port = Number(text);
  if (!Number.isInteger(port) || port < 0 || port > 65535) {
    throw new Error(`PORT must be an integer between 0 and 65535, got "${text}".`);
  }
  return port;
}

// ---------------------------------------------------------------------------
// 7. Modules: one file per API area in tool/mock_api/modules/
// ---------------------------------------------------------------------------
/**
 * Each `modules/<area>.mjs` exports `scenarios` (merged into SCENARIOS; a key may not repeat),
 * `routes` (appended to the route table, same shape as above) and optionally
 * `smoke(t)` (checks run by smoke.mjs). Its contract and scenarios are documented in
 * `modules/<area>.md`. Modules import the helpers below from this file.
 */
export const MODULES_DIR = path.join(HERE, 'modules');
let loadedModules = null;
export async function loadModules(dir = MODULES_DIR) {
  if (loadedModules) return loadedModules;
  const files = fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => f.endsWith('.mjs')).sort() : [];
  const loaded = [];
  for (const file of files) {
    const mod = await import(pathToFileURL(path.join(dir, file)).href);
    for (const [key, scenario] of Object.entries(mod.scenarios ?? {})) {
      if (Object.hasOwn(SCENARIOS, key)) throw new Error(`modules/${file}: scenario key "${key}" is already defined`);
      SCENARIOS[key] = scenario;
    }
    routes.push(...(mod.routes ?? []));
    loaded.push({ file, scenarios: mod.scenarios ?? {}, routes: mod.routes ?? [], smoke: mod.smoke, reset: mod.reset });
  }
  loadedModules = loaded;
  return loaded;
}
/** A session object with `overrides` applied to the active user (for module responses). */
export const sessionWith = (overrides = {}) => ({ ...ACTIVE_USER_SESSION, ...overrides });
export {
  ACTIVE_USER_SESSION,
  APP_LANGUAGES,
  appLanguage,
  localized,
  ApiError,
  DropConnection,
  SLOW_MS,
  applyTransportScenario,
  bearerToken,
  bodyObject,
  errors,
  html,
  isE164,
  isPlainObject,
  json,
  newToken,
  noContent,
  pause,
};
async function main() {
  let port;
  try {
    port = parsePort(process.env.PORT);
  } catch (err) {
    console.error(err.message);
    process.exit(1);
  }
  try {
    await loadModules();
  } catch (err) {
    console.error(`Could not load the mock modules: ${err.stack ?? err.message}`);
    process.exit(1);
  }
  const host = process.env.HOST || DEFAULT_HOST;
  const stateFile = process.env.MOCK_STATE_FILE || DEFAULT_STATE_FILE;
  const mock = createMockServer({ stateFile });

  let address;
  try {
    address = await mock.start(port, host);
  } catch (err) {
    console.error(
      err.code === 'EADDRINUSE'
        ? `Port ${port} is already in use. Pick another one with PORT=<number>.`
        : `Could not start the server: ${err.message}`,
    );
    process.exit(1);
  }

  const state = mock.app.store.get();
  console.log('Frndu mock API (development only, serves sample data by design)');
  console.log(`Listening on http://${host}:${address.port}`);
  console.log(`  Base URL (this machine)  http://localhost:${address.port}/v1`);
  console.log(`  Base URL (Android emu)   http://10.0.2.2:${address.port}/v1`);
  console.log(`  Scenario switcher        http://localhost:${address.port}/__mock`);
  console.log(`  Scenario file            ${stateFile}`);
  console.log(`  Active scenarios         ${Object.entries(state).map(([k, v]) => `${k}=${v}`).join(' ')}`);
  if (host === '0.0.0.0' || host === '::') {
    console.log('  No authentication: anyone on your network can reach this server. Use HOST=127.0.0.1 to keep it local.');
  }

  const shutdown = async () => {
    await mock.stop();
    process.exit(0);
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
}

/** True when this file is run directly (node server.mjs) rather than imported. */
function isMainModule() {
  if (!process.argv[1]) return false;
  try {
    return fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url));
  } catch {
    return false;
  }
}

if (isMainModule()) {
  await main();
}
