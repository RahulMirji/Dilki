#!/usr/bin/env node
/**
 * Smoke test for the Frndu mock API. DEVELOPMENT ONLY.
 *
 * Starts server.mjs as a child process on a random free port (PORT=0) with a
 * temporary scenario file, so a developer's own scenario.json is never touched.
 * Exercises every endpoint and every scenario value with fetch, prints PASS or
 * FAIL per check and exits non-zero when any check fails.
 *
 * The expected values below are written out on purpose (not read from
 * server.mjs) so this file is an independent statement of the contract.
 *
 * Run (from apps/mobile):  node tool/mock_api/smoke.mjs
 * Takes about 6 seconds: the `slow` scenarios really wait 3 s, in parallel.
 */

import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';
import { appCallsWithoutRoute } from './coverage.mjs';
import { loadModules } from './server.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SERVER = path.join(HERE, 'server.mjs');

// ---------------------------------------------------------------------------
// Contract expectations
// ---------------------------------------------------------------------------

const DEFAULTS = { config: 'ok', session: 'user', otp_send: 'ok', otp_verify: 'auto', user_kind: 'new' };

const ALLOWED = {
  config: ['ok', 'maintenance', 'force_update', 'soft_update', 'region_unavailable', 'server_error', 'slow', 'drop'],
  session: [
    'user', 'host', 'onboarding_gender', 'onboarding_profile', 'banned', 'suspended', 'suspended_host', 'deleting',
    'underage', 'legal_update', 'strike', 'expired', 'server_error', 'slow', 'drop',
  ],
  otp_send: ['ok', 'rate_limited', 'blocked', 'failed', 'slow', 'drop'],
  otp_verify: ['auto', 'slow', 'drop', 'server_error'],
  user_kind: ['new', 'returning_user', 'returning_host', 'banned', 'suspended', 'deleting', 'underage'],
};

// Scenario keys of tool/mock_api/modules/*.mjs come after the sign-in keys above.
const MODULES = await loadModules();
for (const mod of MODULES) {
  for (const [key, scenario] of Object.entries(mod.scenarios)) {
    DEFAULTS[key] = scenario.default;
    ALLOWED[key] = Object.keys(scenario.values);
  }
}
const STATUSES = ['ACTIVE', 'SUSPENDED', 'BANNED', 'DELETING', 'UNDERAGE_BLOCKED'];
const STEPS = ['GENDER', 'ROLE', 'PROFILE', 'LIVE_PHOTO', 'PERMISSIONS', 'HOST_VERIFICATION', 'DONE'];

const OK_CONFIG = {
  min_supported_version: '1.0.0',
  maintenance: { active: false, message: null, eta: null },
  features: { live_photo: true, nearby: true },
  otp: { length: 6 },
  links: {
    support: 'https://frndu.app/support',
    age_verification: 'https://frndu.app/support/age-verification',
    store_android: 'https://play.google.com/store/apps/details?id=app.frndu.mobile',
    store_ios: 'https://apps.apple.com/app/frndu',
    legal_terms: 'https://frndu.app/legal/terms',
    legal_privacy: 'https://frndu.app/legal/privacy',
    legal_community_guidelines: 'https://frndu.app/legal/community-guidelines',
  },
  soft_update: { recommended_version: '1.0.0', remind_after: 259200 },
  region_available: true,
};

const session = (overrides = {}) => ({
  status: 'ACTIVE',
  role: 'USER',
  onboarding_step: 'DONE',
  legal_acceptance_required: false,
  strike_pending: false,
  ...overrides,
});

// 56: SUSPENDED and BANNED sessions carry `restriction`. Its dates follow the clock, so
// assertSession checks them (ISO 8601 UTC, a 7-day suspension that is running now) and then
// compares them as ISO_DATE.
const ISO_DATE = '<ISO 8601 date>';
const restriction = (suspended) => ({
  reason: 'INAPPROPRIATE_CONTENT',
  reference_id: 'MOD-55120',
  restricted_at: ISO_DATE,
  suspended_until: suspended ? ISO_DATE : null,
});

function assertSession(actual, expected) {
  const r = actual?.restriction;
  if (r && typeof r === 'object') {
    const iso = (v) => typeof v === 'string' && v.endsWith('Z') && !Number.isNaN(Date.parse(v));
    assert.ok(iso(r.restricted_at), `restricted_at: ${r.restricted_at}`);
    if (r.suspended_until !== null) {
      assert.ok(iso(r.suspended_until), `suspended_until: ${r.suspended_until}`);
      assert.equal(Date.parse(r.suspended_until) - Date.parse(r.restricted_at), 7 * 24 * 60 * 60 * 1000);
      assert.ok(Date.parse(r.restricted_at) < Date.now() && Date.now() < Date.parse(r.suspended_until), 'the suspension runs now');
    }
    const asIso = (v) => (iso(v) ? ISO_DATE : v);
    actual = { ...actual, restriction: { ...r, restricted_at: asIso(r.restricted_at), suspended_until: asIso(r.suspended_until) } };
  }
  assert.deepEqual(actual, expected);
}

const SESSION_CASES = {
  user: session(),
  host: session({ role: 'HOST' }),
  onboarding_gender: session({ onboarding_step: 'GENDER' }),
  onboarding_profile: session({ onboarding_step: 'PROFILE' }),
  banned: session({ status: 'BANNED', restriction: restriction(false) }),
  suspended: session({ status: 'SUSPENDED', restriction: restriction(true) }),
  suspended_host: session({ status: 'SUSPENDED', role: 'HOST', restriction: restriction(true) }),
  deleting: session({ status: 'DELETING' }),
  underage: session({ status: 'UNDERAGE_BLOCKED' }),
  legal_update: session({ legal_acceptance_required: true }),
  strike: session({ strike_pending: true }),
};

const USER_KIND_CASES = {
  new: { isNew: true, session: session({ onboarding_step: 'GENDER' }) },
  returning_user: { isNew: false, session: session() },
  returning_host: { isNew: false, session: session({ role: 'HOST' }) },
  banned: { isNew: false, session: session({ status: 'BANNED', restriction: restriction(false) }) },
  suspended: { isNew: false, session: session({ status: 'SUSPENDED', restriction: restriction(true) }) },
  deleting: { isNew: false, session: session({ status: 'DELETING' }) },
  underage: { isNew: false, session: session({ status: 'UNDERAGE_BLOCKED' }) },
};

const PHONE = '+919876543210';
const phoneN = (n) => `+91987654${String(3200 + n)}`; // distinct phone per test: +919876543201, ...
const SLOW_MIN_MS = 2900; // the contract says 3 s; allow a little timer slack
const SLOW_MAX_MS = 6000;

// ---------------------------------------------------------------------------
// Tiny test runner
// ---------------------------------------------------------------------------

const results = [];

async function run(name, fn) {
  try {
    await fn();
    return { name, ok: true };
  } catch (err) {
    return { name, ok: false, err };
  }
}

function report(result) {
  results.push(result);
  if (result.ok) {
    console.log(`PASS  ${result.name}`);
  } else {
    const detail = String(result.err?.message ?? result.err).split('\n').join('\n        ');
    console.log(`FAIL  ${result.name}\n        ${detail}`);
  }
}

const check = async (name, fn) => report(await run(name, fn));

/** Runs checks concurrently (used for the 3 s `slow` scenarios) and reports them in order. */
async function checkAll(list) {
  (await Promise.all(list.map(([name, fn]) => run(name, fn)))).forEach(report);
}

const section = (title) => console.log(`\n# ${title}`);
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function waitFor(predicate, timeoutMs = 2000, what = 'condition') {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    if (predicate()) return;
    await sleep(25);
  }
  throw new Error(`Timed out after ${timeoutMs} ms waiting for ${what}`);
}

// ---------------------------------------------------------------------------
// Server process helpers
// ---------------------------------------------------------------------------

const children = new Set();
process.on('exit', () => {
  for (const child of children) child.kill('SIGKILL');
});

function spawnServer({ stateFile, env = {} }) {
  const childEnv = { ...process.env, PORT: '0', HOST: '127.0.0.1', MOCK_STATE_FILE: stateFile };
  for (const [key, value] of Object.entries(env)) {
    if (value === undefined) delete childEnv[key];
    else childEnv[key] = value;
  }
  const child = spawn(process.execPath, [SERVER], { env: childEnv, stdio: ['ignore', 'pipe', 'pipe'] });
  children.add(child);

  const server = { child, lines: [], stderr: '', port: null, host: null, base: null };
  server.exited = new Promise((resolve) => {
    child.once('exit', (code, signal) => {
      children.delete(child);
      resolve({ code, signal });
    });
  });

  let pending = '';
  child.stdout.setEncoding('utf8');
  child.stdout.on('data', (chunk) => {
    pending += chunk;
    let newline;
    while ((newline = pending.indexOf('\n')) >= 0) {
      const line = pending.slice(0, newline);
      pending = pending.slice(newline + 1);
      server.lines.push(line);
      const match = /^Listening on http:\/\/([^:\s]+):(\d+)/.exec(line);
      if (match) {
        server.host = match[1];
        server.port = Number(match[2]);
        server.base = `http://127.0.0.1:${server.port}`;
      }
    }
  });
  child.stderr.setEncoding('utf8');
  child.stderr.on('data', (chunk) => {
    server.stderr += chunk;
  });

  server.stop = async () => {
    child.kill('SIGTERM');
    const timeout = sleep(3000).then(() => child.kill('SIGKILL'));
    const exit = await server.exited;
    void timeout;
    return exit;
  };
  return server;
}

async function startServer(options) {
  const server = spawnServer(options);
  await Promise.race([
    waitFor(() => server.port !== null, 8000, 'the "Listening on" line'),
    server.exited.then((exit) => {
      throw new Error(`server exited early (${JSON.stringify(exit)}): ${server.stderr}`);
    }),
  ]);
  return server;
}

/** Starts a server that is expected to exit by itself; returns its exit info and output. */
async function runToExit(options) {
  const server = spawnServer(options);
  const exit = await Promise.race([server.exited, sleep(8000).then(() => ({ code: 'timeout' }))]);
  if (exit.code === 'timeout') await server.stop();
  return { ...exit, stdout: server.lines.join('\n'), stderr: server.stderr };
}

// ---------------------------------------------------------------------------
// HTTP helpers
// ---------------------------------------------------------------------------

/** Calls the server and returns { status, headers, text, json, ms }. */
async function call(server, method, route, { body, rawBody, headers = {}, token } = {}) {
  const init = { method, headers: { ...headers } };
  if (token) init.headers.Authorization = `Bearer ${token}`;
  if (rawBody !== undefined || body !== undefined) {
    init.body = rawBody !== undefined ? rawBody : JSON.stringify(body);
    init.headers['Content-Type'] ??= 'application/json';
  }
  const started = performance.now();
  const res = await fetch(server.base + route, init);
  const text = await res.text();
  const ms = performance.now() - started;
  let parsed;
  try {
    parsed = text ? JSON.parse(text) : undefined;
  } catch {
    parsed = undefined;
  }
  return { status: res.status, headers: res.headers, text, json: parsed, ms };
}

const setState = (server, patch) => call(server, 'PUT', '/__mock/state', { body: patch });
const resetMock = (server) => call(server, 'POST', '/__mock/reset');

/** Asserts the {"error":{"code","message",...extra}} envelope; `extra` is exactly retry_after/attempts_left. */
function assertError(res, status, code, extra = {}) {
  assert.equal(res.status, status, `status (body: ${res.text})`);
  assert.match(res.headers.get('content-type') ?? '', /^application\/json/);
  assert.deepEqual(Object.keys(res.json ?? {}), ['error'], `body: ${res.text}`);
  const { code: gotCode, message, ...rest } = res.json.error;
  assert.equal(gotCode, code);
  assert.equal(typeof message, 'string');
  assert.ok(message.length > 0, 'message must not be empty');
  assert.deepEqual(rest, extra);
}

async function assertDropped(server, method, route, options) {
  const started = performance.now();
  await assert.rejects(call(server, method, route, options), TypeError);
  assert.ok(performance.now() - started < 1500, 'drop must fail fast, not wait');
}

function assertSignIn(res, { isNew, session: expectedSession }) {
  assert.equal(res.status, 200, res.text);
  assert.deepEqual(Object.keys(res.json), ['access_token', 'refresh_token', 'expires_in', 'is_new_user', 'session']);
  assert.match(res.json.access_token, /^mock-access-[0-9a-f]+$/);
  assert.match(res.json.refresh_token, /^mock-refresh-[0-9a-f]+$/);
  assert.equal(res.json.expires_in, 900);
  assert.equal(res.json.is_new_user, isNew);
  assertSession(res.json.session, expectedSession);
}

const verify = (server, phone, code) => call(server, 'POST', '/v1/auth/otp/verify', { body: { phone, code } });

// ---------------------------------------------------------------------------
// The checks
// ---------------------------------------------------------------------------

const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'frndu-mock-smoke-'));
const stateFile = path.join(tmpDir, 'scenario.json');
let main;

try {
  console.log(`Frndu mock API smoke test (server: ${SERVER})`);
  main = await startServer({ stateFile });

  // ---------------------------------------------------------------- startup
  section('Startup');
  await check('prints the listening URL, the base URLs and the emulator address', () => {
    const out = main.lines.join('\n');
    assert.match(out, /^Listening on http:\/\/127\.0\.0\.1:\d+$/m);
    assert.match(out, /http:\/\/localhost:\d+\/v1/);
    assert.match(out, /http:\/\/10\.0\.2\.2:\d+\/v1/);
    assert.match(out, /http:\/\/localhost:\d+\/__mock/);
  });

  // ------------------------------------------------------------ http basics
  section('HTTP basics');
  await check('unknown request headers are accepted and ignored', async () => {
    const res = await call(main, 'GET', '/v1/config', {
      headers: {
        'X-Device-Id': 'device-123',
        'X-App-Version': '1.0.0',
        'Accept-Language': 'hi-IN',
        'Idempotency-Key': '6f1c1a52-0000-4000-8000-000000000000',
        'X-Something-Unknown': 'whatever',
      },
      token: 'abc',
    });
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, OK_CONFIG);
  });
  await check('responses are JSON with a UTF-8 content type', async () => {
    const res = await call(main, 'GET', '/v1/config');
    assert.equal(res.headers.get('content-type'), 'application/json; charset=utf-8');
  });
  await check('a trailing slash is tolerated (/v1/config/)', async () => {
    assert.equal((await call(main, 'GET', '/v1/config/')).status, 200);
  });
  await check('HEAD /v1/config works like GET without a body', async () => {
    const res = await call(main, 'HEAD', '/v1/config');
    assert.equal(res.status, 200);
    assert.equal(res.text, '');
  });
  for (const [method, route] of [['GET', '/v1/nope'], ['GET', '/'], ['POST', '/v1/auth/otp'], ['GET', '/__mock/nope']]) {
    await check(`unknown route ${method} ${route} -> 404 NOT_FOUND`, async () => {
      assertError(await call(main, method, route), 404, 'NOT_FOUND');
    });
  }
  // [wrong method, route, a method the Allow header must list]
  const wrongMethods = [
    ['POST', '/v1/config', 'GET'],
    ['POST', '/v1/auth/session', 'GET'],
    ['GET', '/v1/auth/otp/send', 'POST'],
    ['GET', '/v1/auth/otp/verify', 'POST'],
    ['GET', '/v1/auth/refresh', 'POST'],
    ['GET', '/v1/auth/logout', 'POST'],
    ['DELETE', '/v1/config', 'GET'],
    ['POST', '/__mock/state', 'GET'],
  ];
  for (const [method, route, allow] of wrongMethods) {
    await check(`wrong method ${method} ${route} -> 405 METHOD_NOT_ALLOWED`, async () => {
      const res = await call(main, method, route);
      assertError(res, 405, 'METHOD_NOT_ALLOWED');
      assert.ok((res.headers.get('allow') ?? '').split(/,\s*/).includes(allow), `Allow header: ${res.headers.get('allow')}`);
    });
  }
  for (const [method, route] of [
    ['POST', '/v1/auth/otp/send'],
    ['POST', '/v1/auth/otp/verify'],
    ['POST', '/v1/auth/refresh'],
    ['POST', '/v1/auth/logout'],
    ['PUT', '/__mock/state'],
  ]) {
    await check(`malformed JSON to ${method} ${route} -> 400 BAD_REQUEST`, async () => {
      assertError(await call(main, method, route, { rawBody: '{"phone":' }), 400, 'BAD_REQUEST');
    });
  }
  await check('a JSON body is parsed whatever its Content-Type is', async () => {
    const res = await call(main, 'POST', '/v1/auth/otp/send', {
      rawBody: JSON.stringify({ phone: PHONE }),
      headers: { 'Content-Type': 'text/plain' },
    });
    assert.equal(res.status, 200);
  });
  await check('a body over 1 MiB -> 413 PAYLOAD_TOO_LARGE', async () => {
    const huge = `{"phone":"${'1'.repeat(1.2 * 1024 * 1024)}"}`;
    assertError(await call(main, 'POST', '/v1/auth/otp/send', { rawBody: huge }), 413, 'PAYLOAD_TOO_LARGE');
  });

  // ---------------------------------------------------------- control plane
  section('Scenario control (/__mock)');
  await check('GET /__mock/state returns defaults and the allowed values per key', async () => {
    await resetMock(main);
    const res = await call(main, 'GET', '/__mock/state');
    assert.equal(res.status, 200);
    assert.deepEqual(res.json.state, DEFAULTS);
    assert.deepEqual(res.json.allowed, ALLOWED);
  });
  await check('PUT /__mock/state merges a partial update and keeps other keys', async () => {
    await resetMock(main);
    const res = await setState(main, { config: 'maintenance', user_kind: 'banned' });
    assert.equal(res.status, 200);
    assert.deepEqual(res.json.state, { ...DEFAULTS, config: 'maintenance', user_kind: 'banned' });
    const again = await setState(main, { session: 'host' });
    assert.deepEqual(again.json.state, { ...DEFAULTS, config: 'maintenance', user_kind: 'banned', session: 'host' });
    assert.deepEqual((await call(main, 'GET', '/__mock/state')).json.state, again.json.state);
  });
  await check('PUT /__mock/state accepts every allowed value of every key', async () => {
    for (const [key, values] of Object.entries(ALLOWED)) {
      for (const value of values) {
        const res = await setState(main, { [key]: value });
        assert.equal(res.status, 200, `${key}=${value}: ${res.text}`);
        assert.equal(res.json.state[key], value);
      }
    }
    await resetMock(main);
  });
  await check('PUT /__mock/state with a bad value -> 400 BAD_REQUEST and nothing is applied', async () => {
    await resetMock(main);
    assertError(await setState(main, { config: 'maintenance', session: 'bogus' }), 400, 'BAD_REQUEST');
    assert.deepEqual((await call(main, 'GET', '/__mock/state')).json.state, DEFAULTS);
  });
  for (const [label, payload] of [
    ['an unknown key', { confg: 'ok' }],
    ['a non-string value', { config: 1 }],
    ['a prototype key', JSON.parse('{"__proto__":"ok"}')],
  ]) {
    await check(`PUT /__mock/state with ${label} -> 400 BAD_REQUEST`, async () => {
      assertError(await call(main, 'PUT', '/__mock/state', { rawBody: JSON.stringify(payload) }), 400, 'BAD_REQUEST');
    });
  }
  for (const [label, rawBody] of [['an array', '[]'], ['a string', '"ok"'], ['null', 'null'], ['an empty body', undefined]]) {
    await check(`PUT /__mock/state with ${label} -> 400 BAD_REQUEST`, async () => {
      assertError(await call(main, 'PUT', '/__mock/state', { rawBody }), 400, 'BAD_REQUEST');
    });
  }
  await check('POST /__mock/reset restores the defaults', async () => {
    await setState(main, { config: 'drop', session: 'expired', otp_send: 'blocked', otp_verify: 'drop', user_kind: 'underage' });
    const res = await resetMock(main);
    assert.equal(res.status, 200);
    assert.deepEqual(res.json.state, DEFAULTS);
    assert.equal((await call(main, 'GET', '/v1/config')).status, 200);
  });

  let pageHtml;
  await check('GET /__mock serves a self-contained HTML page with one select per key and a Reset button', async () => {
    const res = await fetch(`${main.base}/__mock`);
    pageHtml = await res.text();
    assert.equal(res.status, 200);
    assert.match(res.headers.get('content-type') ?? '', /^text\/html/);
    assert.match(pageHtml, /<meta name="viewport" content="width=device-width, initial-scale=1">/);
    assert.match(pageHtml, /<button[^>]*id="reset"[^>]*>Reset to defaults<\/button>/);
    // The selects are built from the scenario list embedded in the page.
    const meta = JSON.parse(/<script id="meta" type="application\/json">(.*?)<\/script>/s.exec(pageHtml)[1]);
    assert.deepEqual(meta.map((item) => item.key), Object.keys(ALLOWED));
    for (const item of meta) assert.deepEqual(Object.keys(item.values), ALLOWED[item.key]);
    assert.match(pageHtml, /createElement\('select'\)/);
    assert.match(pageHtml, /'PUT', '\/__mock\/state'/);
    assert.match(pageHtml, /'POST', '\/__mock\/reset'/);
  });
  await check('the page loads no external assets and its script compiles', () => {
    assert.ok(pageHtml, 'page was not fetched');
    assert.doesNotMatch(pageHtml, /(?:src|href)\s*=\s*["']?(?:https?:)?\/\//i);
    assert.doesNotMatch(pageHtml, /url\(\s*["']?(?:https?:)?\/\//i);
    assert.doesNotMatch(pageHtml, /@import/i);
    const scripts = [...pageHtml.matchAll(/<script nonce="[^"]+">([\s\S]*?)<\/script>/g)];
    assert.equal(scripts.length, 1);
    new vm.Script(scripts[0][1]); // throws on a syntax error
  });
  await check('the page is protected by a nonce-based Content-Security-Policy', async () => {
    const res = await fetch(`${main.base}/__mock`);
    const csp = res.headers.get('content-security-policy') ?? '';
    const body = await res.text();
    const nonce = /script-src 'nonce-([^']+)'/.exec(csp)?.[1];
    assert.ok(nonce, `CSP: ${csp}`);
    assert.ok(body.includes(`nonce="${nonce}"`));
    assert.match(csp, /default-src 'none'/);
  });

  // ------------------------------------------------------------ persistence
  section('Persistence (scenario.json)');
  await check('every change is written to the scenario file and reset writes the defaults', async () => {
    await resetMock(main);
    await setState(main, { config: 'maintenance', otp_send: 'blocked' });
    assert.deepEqual(JSON.parse(fs.readFileSync(stateFile, 'utf8')), { ...DEFAULTS, config: 'maintenance', otp_send: 'blocked' });
    await resetMock(main);
    assert.deepEqual(JSON.parse(fs.readFileSync(stateFile, 'utf8')), DEFAULTS);
  });
  await check('a restarted server keeps the previous choice', async () => {
    const file = path.join(tmpDir, 'restart.json');
    const first = await startServer({ stateFile: file });
    await setState(first, { config: 'force_update', session: 'strike', user_kind: 'returning_host' });
    await first.stop();
    const second = await startServer({ stateFile: file });
    try {
      const state = (await call(second, 'GET', '/__mock/state')).json.state;
      assert.deepEqual(state, { ...DEFAULTS, config: 'force_update', session: 'strike', user_kind: 'returning_host' });
      assert.equal((await call(second, 'GET', '/v1/config')).json.min_supported_version, '99.0.0');
    } finally {
      await second.stop();
    }
  });
  await check('a corrupt scenario file falls back to defaults and stale entries are ignored', async () => {
    const corrupt = path.join(tmpDir, 'corrupt.json');
    fs.writeFileSync(corrupt, '{not json');
    const a = await startServer({ stateFile: corrupt });
    try {
      assert.deepEqual((await call(a, 'GET', '/__mock/state')).json.state, DEFAULTS);
      assert.match(a.stderr, /Ignoring unreadable state file/);
    } finally {
      await a.stop();
    }
    const stale = path.join(tmpDir, 'stale.json');
    fs.writeFileSync(stale, JSON.stringify({ config: 'no_longer_exists', session: 'host', removed_key: 'x' }));
    const b = await startServer({ stateFile: stale });
    try {
      assert.deepEqual((await call(b, 'GET', '/__mock/state')).json.state, { ...DEFAULTS, session: 'host' });
    } finally {
      await b.stop();
    }
  });

  // ----------------------------------------------------------------- config
  section('GET /v1/config');
  await check('config=ok -> 200 with the contract body', async () => {
    await resetMock(main);
    const res = await call(main, 'GET', '/v1/config');
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, OK_CONFIG);
    assert.deepEqual(Object.keys(res.json), Object.keys(OK_CONFIG));
  });
  await check('config=maintenance -> maintenance.active, message, retry_after 30, ETA about 25 minutes ahead (UTC ISO)', async () => {
    await setState(main, { config: 'maintenance' });
    const res = await call(main, 'GET', '/v1/config');
    assert.equal(res.status, 200);
    const { eta, ...maintenance } = res.json.maintenance;
    assert.deepEqual(maintenance, { active: true, message: "We're making Frndu better", retry_after: 30 });
    assert.match(eta, /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$/);
    const minutesAhead = (Date.parse(eta) - Date.now()) / 60000;
    assert.ok(minutesAhead > 24 && minutesAhead < 26, `ETA is ${minutesAhead.toFixed(2)} min ahead`);
    assert.deepEqual({ ...res.json, maintenance: OK_CONFIG.maintenance }, OK_CONFIG);
  });
  await check('config=force_update -> min_supported_version 99.0.0, rest unchanged', async () => {
    await setState(main, { config: 'force_update' });
    const res = await call(main, 'GET', '/v1/config');
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, { ...OK_CONFIG, min_supported_version: '99.0.0' });
  });
  await check('config=soft_update -> soft_update.recommended_version 99.0.0, remind_after kept, rest unchanged', async () => {
    await setState(main, { config: 'soft_update' });
    const res = await call(main, 'GET', '/v1/config');
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, { ...OK_CONFIG, soft_update: { recommended_version: '99.0.0', remind_after: 259200 } });
  });
  await check('config=region_unavailable -> region_available false, rest unchanged', async () => {
    await setState(main, { config: 'region_unavailable' });
    const res = await call(main, 'GET', '/v1/config');
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, { ...OK_CONFIG, region_available: false });
  });
  await check('config=server_error -> 500 SERVER_ERROR', async () => {
    await setState(main, { config: 'server_error' });
    assertError(await call(main, 'GET', '/v1/config'), 500, 'SERVER_ERROR');
  });
  await check('config=drop -> connection destroyed with no response', async () => {
    await setState(main, { config: 'drop' });
    await assertDropped(main, 'GET', '/v1/config');
  });
  await resetMock(main);

  // ---------------------------------------------------------------- session
  section('GET /v1/auth/session');
  await check('no Authorization header -> 401 AUTH_UNAUTHENTICATED', async () => {
    await resetMock(main);
    assertError(await call(main, 'GET', '/v1/auth/session'), 401, 'AUTH_UNAUTHENTICATED');
  });
  await check('a non-Bearer or empty Authorization header -> 401 AUTH_UNAUTHENTICATED', async () => {
    assertError(await call(main, 'GET', '/v1/auth/session', { headers: { Authorization: 'Basic dXNlcjpwdw==' } }), 401, 'AUTH_UNAUTHENTICATED');
    assertError(await call(main, 'GET', '/v1/auth/session', { headers: { Authorization: 'Bearer' } }), 401, 'AUTH_UNAUTHENTICATED');
  });
  for (const [scenario, expected] of Object.entries(SESSION_CASES)) {
    await check(`session=${scenario} -> 200 ${JSON.stringify(expected)}`, async () => {
      await setState(main, { session: scenario });
      const res = await call(main, 'GET', '/v1/auth/session', { token: 'any-token-at-all' });
      assert.equal(res.status, 200);
      assertSession(res.json, expected);
      assert.deepEqual(Object.keys(res.json), Object.keys(expected));
      assert.ok(STATUSES.includes(res.json.status), `status ${res.json.status}`);
      assert.ok(STEPS.includes(res.json.onboarding_step), `step ${res.json.onboarding_step}`);
      assert.ok(['USER', 'HOST'].includes(res.json.role));
    });
  }
  await check('session=expired -> always 401 AUTH_TOKEN_EXPIRED, whichever token is sent', async () => {
    await setState(main, { session: 'expired' });
    assertError(await call(main, 'GET', '/v1/auth/session', { token: 'mock-access-aaa' }), 401, 'AUTH_TOKEN_EXPIRED');
    assertError(await call(main, 'GET', '/v1/auth/session', { token: 'something-else' }), 401, 'AUTH_TOKEN_EXPIRED');
  });
  await check('session=server_error -> 500 SERVER_ERROR', async () => {
    await setState(main, { session: 'server_error' });
    assertError(await call(main, 'GET', '/v1/auth/session', { token: 't' }), 500, 'SERVER_ERROR');
  });
  await check('session=drop -> connection destroyed with no response', async () => {
    await setState(main, { session: 'drop' });
    await assertDropped(main, 'GET', '/v1/auth/session', { token: 't' });
  });
  await check('session=user after a sign-in -> the session it returned (a restart resumes onboarding); reset forgets it', async () => {
    await resetMock(main);
    await setState(main, { user_kind: 'new' });
    const signIn = await call(main, 'POST', '/v1/auth/otp/verify', { body: { phone: PHONE, code: '123456' } });
    assert.equal(signIn.status, 200, signIn.text);
    const resumed = await call(main, 'GET', '/v1/auth/session', { token: 't' });
    assert.deepEqual(resumed.json, signIn.json.session);
    assert.equal(resumed.json.onboarding_step, 'GENDER');
    await resetMock(main);
    assert.deepEqual((await call(main, 'GET', '/v1/auth/session', { token: 't' })).json, session());
  });
  await resetMock(main);

  // --------------------------------------------------------------- otp send
  section('POST /v1/auth/otp/send');
  await check('otp_send=ok -> 200 {resend_after:60, expires_in:300}', async () => {
    await resetMock(main);
    const res = await call(main, 'POST', '/v1/auth/otp/send', { body: { phone: PHONE } });
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, { resend_after: 60, expires_in: 300 });
  });
  for (const phone of ['+1234567', '+123456789012345', '+919876543210', '+14155550123']) {
    await check(`valid E.164 ${phone} is accepted`, async () => {
      assert.equal((await call(main, 'POST', '/v1/auth/otp/send', { body: { phone } })).status, 200);
    });
  }
  const badPhones = [
    ['missing phone', {}],
    ['empty string', { phone: '' }],
    ['no plus sign', { phone: '919876543210' }],
    ['leading zero after plus', { phone: '+0123456789' }],
    ['too short (6 digits)', { phone: '+123456' }],
    ['too long (16 digits)', { phone: '+1234567890123456' }],
    ['spaces', { phone: '+91 98765 43210' }],
    ['dashes', { phone: '+91-9876543210' }],
    ['letters', { phone: '+91987654321a' }],
    ['trailing newline', { phone: '+919876543210\n' }],
    ['number instead of string', { phone: 919876543210 }],
    ['null', { phone: null }],
    ['body is an array', [PHONE]],
  ];
  for (const [label, body] of badPhones) {
    await check(`invalid phone (${label}) -> 400 AUTH_PHONE_INVALID`, async () => {
      assertError(await call(main, 'POST', '/v1/auth/otp/send', { body }), 400, 'AUTH_PHONE_INVALID');
    });
  }
  await check('an empty request body -> 400 AUTH_PHONE_INVALID', async () => {
    assertError(await call(main, 'POST', '/v1/auth/otp/send'), 400, 'AUTH_PHONE_INVALID');
  });
  await check('otp_send=rate_limited -> 429 AUTH_OTP_RATE_LIMITED with retry_after 299', async () => {
    await setState(main, { otp_send: 'rate_limited' });
    assertError(await call(main, 'POST', '/v1/auth/otp/send', { body: { phone: PHONE } }), 429, 'AUTH_OTP_RATE_LIMITED', { retry_after: 299 });
  });
  await check('otp_send=blocked -> 403 AUTH_PHONE_BLOCKED (no retry_after)', async () => {
    await setState(main, { otp_send: 'blocked' });
    assertError(await call(main, 'POST', '/v1/auth/otp/send', { body: { phone: PHONE } }), 403, 'AUTH_PHONE_BLOCKED');
  });
  await check('otp_send=failed -> 503 AUTH_OTP_SEND_FAILED', async () => {
    await setState(main, { otp_send: 'failed' });
    assertError(await call(main, 'POST', '/v1/auth/otp/send', { body: { phone: PHONE } }), 503, 'AUTH_OTP_SEND_FAILED');
  });
  await check('input validation comes before the scenario outcome (blocked + bad phone -> AUTH_PHONE_INVALID)', async () => {
    await setState(main, { otp_send: 'blocked' });
    assertError(await call(main, 'POST', '/v1/auth/otp/send', { body: { phone: '12345' } }), 400, 'AUTH_PHONE_INVALID');
  });
  await check('otp_send=drop -> connection destroyed with no response', async () => {
    await setState(main, { otp_send: 'drop' });
    await assertDropped(main, 'POST', '/v1/auth/otp/send', { body: { phone: PHONE } });
  });
  await resetMock(main);

  // ------------------------------------------------------------- otp verify
  section('POST /v1/auth/otp/verify');
  for (const [kind, expected] of Object.entries(USER_KIND_CASES)) {
    await check(`user_kind=${kind} + any 6-digit code -> 200 sign-in (is_new_user ${expected.isNew}, status ${expected.session.status}, role ${expected.session.role}, step ${expected.session.onboarding_step})`, async () => {
      await setState(main, { user_kind: kind });
      assertSignIn(await verify(main, PHONE, '482913'), expected);
    });
  }
  await check('each sign-in issues different random tokens', async () => {
    await resetMock(main);
    const a = await verify(main, PHONE, '482913');
    const b = await verify(main, PHONE, '482913');
    assert.notEqual(a.json.access_token, b.json.access_token);
    assert.notEqual(a.json.refresh_token, b.json.refresh_token);
  });
  for (const [label, code] of [['5 digits', '12345'], ['7 digits', '1234567'], ['letters', 'abcdef'], ['spaces', '123 456'], ['empty', ''], ['a number', 482913], ['missing', undefined]]) {
    await check(`code with ${label} -> 400 AUTH_OTP_INVALID without attempts_left`, async () => {
      assertError(await verify(main, PHONE, code), 400, 'AUTH_OTP_INVALID');
    });
  }
  await check('a malformed code does not use up an attempt', async () => {
    const phone = phoneN(1);
    assertError(await verify(main, phone, '12345'), 400, 'AUTH_OTP_INVALID');
    assertError(await verify(main, phone, '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
  });
  for (const [label, phone] of [['missing', undefined], ['not E.164', '9876543210']]) {
    await check(`phone ${label} -> 400 AUTH_PHONE_INVALID`, async () => {
      assertError(await verify(main, phone, '482913'), 400, 'AUTH_PHONE_INVALID');
    });
  }
  await check('111111 -> 400 AUTH_OTP_INVALID with attempts_left 4, 3, 2, 1, then 429 AUTH_OTP_LOCKED (retry_after 900)', async () => {
    const phone = phoneN(2);
    for (const left of [4, 3, 2, 1]) {
      assertError(await verify(main, phone, '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: left });
    }
    assertError(await verify(main, phone, '111111'), 429, 'AUTH_OTP_LOCKED', { retry_after: 900 });
  });
  await check('a locked phone stays locked, even for a code that would succeed', async () => {
    const phone = phoneN(2);
    assertError(await verify(main, phone, '482913'), 429, 'AUTH_OTP_LOCKED', { retry_after: 900 });
    assertError(await verify(main, phone, '111111'), 429, 'AUTH_OTP_LOCKED', { retry_after: 900 });
    assertError(await verify(main, phone, '222222'), 429, 'AUTH_OTP_LOCKED', { retry_after: 900 });
  });
  await check('attempt counters are per phone', async () => {
    assertError(await verify(main, phoneN(3), '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
    assertSignIn(await verify(main, phoneN(4), '482913'), USER_KIND_CASES.new);
  });
  await check('a successful sign-in resets the wrong-attempt counter', async () => {
    const phone = phoneN(5);
    assertError(await verify(main, phone, '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
    assertError(await verify(main, phone, '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 3 });
    assertSignIn(await verify(main, phone, '482913'), USER_KIND_CASES.new);
    assertError(await verify(main, phone, '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
  });
  await check('222222 -> 410 AUTH_OTP_EXPIRED and does not use up an attempt', async () => {
    const phone = phoneN(6);
    assertError(await verify(main, phone, '222222'), 410, 'AUTH_OTP_EXPIRED');
    assertError(await verify(main, phone, '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
  });
  await check('333333 -> 429 AUTH_OTP_LOCKED with retry_after 899, without locking the phone', async () => {
    const phone = phoneN(7);
    assertError(await verify(main, phone, '333333'), 429, 'AUTH_OTP_LOCKED', { retry_after: 899 });
    assertSignIn(await verify(main, phone, '482913'), USER_KIND_CASES.new);
  });
  await check('POST /__mock/reset clears the per-phone counters and lockouts', async () => {
    const locked = phoneN(2);
    assertError(await verify(main, locked, '482913'), 429, 'AUTH_OTP_LOCKED', { retry_after: 900 });
    await resetMock(main);
    assertSignIn(await verify(main, locked, '482913'), USER_KIND_CASES.new);
    assertError(await verify(main, locked, '111111'), 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
  });
  await check('otp_verify=server_error -> 500 SERVER_ERROR', async () => {
    await setState(main, { otp_verify: 'server_error' });
    assertError(await verify(main, PHONE, '482913'), 500, 'SERVER_ERROR');
  });
  await check('otp_verify=drop -> connection destroyed with no response', async () => {
    await setState(main, { otp_verify: 'drop' });
    await assertDropped(main, 'POST', '/v1/auth/otp/verify', { body: { phone: PHONE, code: '482913' } });
  });
  await resetMock(main);

  // ---------------------------------------------------------- refresh/logout
  section('POST /v1/auth/refresh and POST /v1/auth/logout');
  await check('refresh with a token -> 200 {access_token, refresh_token, expires_in:900}', async () => {
    const res = await call(main, 'POST', '/v1/auth/refresh', { body: { refresh_token: 'mock-refresh-abc' } });
    assert.equal(res.status, 200);
    assert.deepEqual(Object.keys(res.json), ['access_token', 'refresh_token', 'expires_in']);
    assert.match(res.json.access_token, /^mock-access-[0-9a-f]+$/);
    assert.match(res.json.refresh_token, /^mock-refresh-[0-9a-f]+$/);
    assert.equal(res.json.expires_in, 900);
    const again = await call(main, 'POST', '/v1/auth/refresh', { body: { refresh_token: res.json.refresh_token } });
    assert.notEqual(again.json.refresh_token, res.json.refresh_token);
  });
  for (const [label, body] of [['no body', undefined], ['no refresh_token', {}], ['empty refresh_token', { refresh_token: '' }], ['blank refresh_token', { refresh_token: '  ' }], ['non-string refresh_token', { refresh_token: 123 }]]) {
    await check(`refresh with ${label} -> 401 AUTH_UNAUTHENTICATED`, async () => {
      assertError(await call(main, 'POST', '/v1/auth/refresh', { body }), 401, 'AUTH_UNAUTHENTICATED');
    });
  }
  await check('logout -> 204 with no body (with and without a token)', async () => {
    for (const options of [{}, { token: 'mock-access-abc' }, { body: { refresh_token: 'x' } }]) {
      const res = await call(main, 'POST', '/v1/auth/logout', options);
      assert.equal(res.status, 204);
      assert.equal(res.text, '');
    }
  });

  // ------------------------------------------------------- slow scenarios
  section('Slow scenarios (run in parallel, about 3 s)');
  await setState(main, { config: 'slow', session: 'slow', otp_send: 'slow', otp_verify: 'slow' });
  const timed = (res) => {
    assert.ok(res.ms >= SLOW_MIN_MS, `answered after ${Math.round(res.ms)} ms, expected about 3000 ms`);
    assert.ok(res.ms < SLOW_MAX_MS, `answered after ${Math.round(res.ms)} ms, expected about 3000 ms`);
  };
  await checkAll([
    ['config=slow -> waits 3 s, then 200 like ok', async () => {
      const res = await call(main, 'GET', '/v1/config');
      timed(res);
      assert.equal(res.status, 200);
      assert.deepEqual(res.json, OK_CONFIG);
    }],
    ['session=slow -> waits 3 s, then 200 like user', async () => {
      const res = await call(main, 'GET', '/v1/auth/session', { token: 't' });
      timed(res);
      assert.equal(res.status, 200);
      assert.deepEqual(res.json, session());
    }],
    ['otp_send=slow -> waits 3 s, then 200 like ok', async () => {
      const res = await call(main, 'POST', '/v1/auth/otp/send', { body: { phone: PHONE } });
      timed(res);
      assert.equal(res.status, 200);
      assert.deepEqual(res.json, { resend_after: 60, expires_in: 300 });
    }],
    ['otp_verify=slow -> waits 3 s, then signs in like auto', async () => {
      const res = await verify(main, phoneN(8), '482913');
      timed(res);
      assertSignIn(res, USER_KIND_CASES.new);
    }],
    ['otp_verify=slow -> after the wait, magic code 111111 still gives 400 with attempts_left', async () => {
      const res = await verify(main, phoneN(9), '111111');
      timed(res);
      assertError(res, 400, 'AUTH_OTP_INVALID', { attempts_left: 4 });
    }],
  ]);
  await resetMock(main);

  // ------------------------------------------------------- request logging
  section('Request log');
  const LOG_LINE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z (GET|POST|PUT|HEAD|DELETE) (\S+) (\d{3}|drop|aborted) (\d+)ms (-|\S+=\S+(?: \S+=\S+)*)$/;
  const requestLines = () => main.lines.filter((line) => /^\d{4}-\d{2}-\d{2}T/.test(line));
  await check('every request writes exactly one line: method, path, status, ms, active scenario', async () => {
    await sleep(200); // let the previous request's line be printed before counting
    const before = requestLines().length;
    await setState(main, { config: 'maintenance' });
    await call(main, 'GET', '/v1/config');
    await call(main, 'GET', '/v1/missing?x=1');
    await call(main, 'POST', '/v1/auth/otp/verify', { body: { phone: phoneN(10), code: '482913' } });
    await waitFor(() => requestLines().length >= before + 4, 2000, 'four new log lines');
    await sleep(100); // a fifth line would show up here
    const added = requestLines().slice(before);
    assert.equal(added.length, 4, added.join('\n'));
    for (const line of added) assert.match(line, LOG_LINE);
    assert.match(added[0], / PUT \/__mock\/state 200 \d+ms -$/);
    assert.match(added[1], / GET \/v1\/config 200 \d+ms config=maintenance$/);
    assert.match(added[2], / GET \/v1\/missing\?x=1 404 \d+ms -$/);
    assert.match(added[3], / POST \/v1\/auth\/otp\/verify 200 \d+ms otp_verify=auto user_kind=new$/);
    await resetMock(main);
  });
  await check('a dropped connection is logged with status "drop"', async () => {
    await setState(main, { config: 'drop' });
    await assertDropped(main, 'GET', '/v1/config');
    await waitFor(() => main.lines.some((line) => / GET \/v1\/config drop \d+ms config=drop$/.test(line)), 2000, 'the drop log line');
    await resetMock(main);
  });
  await check('a client that gives up during a slow response is logged as "aborted" and the server stays healthy', async () => {
    await setState(main, { config: 'slow' });
    const controller = new AbortController();
    const pending = fetch(`${main.base}/v1/config`, { signal: controller.signal });
    await sleep(200);
    controller.abort();
    await assert.rejects(pending);
    await waitFor(() => main.lines.some((line) => / GET \/v1\/config aborted \d+ms config=slow$/.test(line)), 2000, 'the aborted log line');
    await resetMock(main);
    assert.equal((await call(main, 'GET', '/v1/config')).status, 200);
  });
  await check('every printed request line follows the documented format', () => {
    const lines = requestLines();
    assert.ok(lines.length > 50, `only ${lines.length} request lines`);
    for (const line of lines) assert.match(line, LOG_LINE);
  });

  // ---------------------------------------------------------------- modules
  for (const mod of MODULES) {
    if (!mod.smoke) continue;
    section(`Module ${mod.file}`);
    await resetMock(main);
    await mod.smoke({
      assert,
      check,
      sleep,
      server: main,
      call: (method, route, options) => call(main, method, route, options),
      setState: (patch) => setState(main, patch),
      resetMock: () => resetMock(main),
      assertError,
      assertDropped: (method, route, options) => assertDropped(main, method, route, options),
    });
    await resetMock(main);
  }
  // --------------------------------------------------------- process / CLI
  section('Process and configuration');
  await check('PORT that is not a number -> exits 1 with a message', async () => {
    const out = await runToExit({ stateFile: path.join(tmpDir, 'p1.json'), env: { PORT: 'abc' } });
    assert.equal(out.code, 1);
    assert.match(out.stderr, /PORT must be an integer/);
  });
  await check('a port that is already in use -> exits 1 with a clear message', async () => {
    const out = await runToExit({ stateFile: path.join(tmpDir, 'p2.json'), env: { PORT: String(main.port) } });
    assert.equal(out.code, 1);
    assert.match(out.stderr, new RegExp(`Port ${main.port} is already in use`));
  });
  await check('binds 0.0.0.0 by default, is reachable beyond loopback, and warns that there is no authentication', async () => {
    const server = await startServer({ stateFile: path.join(tmpDir, 'p3.json'), env: { HOST: undefined } });
    try {
      assert.equal(server.host, '0.0.0.0');
      assert.match(server.lines.join('\n'), /No authentication/);
      const lan = Object.values(os.networkInterfaces()).flat().find((i) => i && i.family === 'IPv4' && !i.internal);
      if (lan) {
        const res = await fetch(`http://${lan.address}:${server.port}/v1/config`);
        assert.equal(res.status, 200, `via ${lan.address}`);
      }
    } finally {
      await server.stop();
    }
  });
  await check('PORT defaults to 8080 when unset (it either listens on 8080 or reports 8080 as busy)', async () => {
    const server = spawnServer({ stateFile: path.join(tmpDir, 'p5.json'), env: { PORT: undefined } });
    try {
      await Promise.race([waitFor(() => server.port !== null, 8000, 'startup'), server.exited]);
      if (server.port !== null) assert.equal(server.port, 8080);
      else assert.match(server.stderr, /Port 8080 is already in use/);
    } finally {
      await server.stop();
    }
  });
  await check('SIGTERM shuts the server down cleanly (exit code 0)', async () => {
    const server = await startServer({ stateFile: path.join(tmpDir, 'p4.json') });
    const exit = await server.stop();
    assert.equal(exit.code, 0, JSON.stringify(exit));
  });

  // ------------------------------------------------------------ repo files
  section('Deliverable files');
  await check('every API call the app makes (lib/) has a route on the mock', async () => {
    const missing = await appCallsWithoutRoute();
    assert.deepEqual(
      missing.map((c) => `${c.method} ${c.path} (${c.file})`),
      [],
      'add the route to a module in modules/, with its contract in modules/<area>.md',
    );
  });
  await check('.gitignore lists scenario.json', () => {
    const lines = fs.readFileSync(path.join(HERE, '.gitignore'), 'utf8').split(/\r?\n/).map((l) => l.trim());
    assert.ok(lines.includes('scenario.json'));
  });
  await check('README documents every endpoint, scenario key, scenario value, error code and magic code', () => {
    const readme = fs.readFileSync(path.join(HERE, 'README.md'), 'utf8');
    const top = readme.split('\n').slice(0, 12).join('\n');
    assert.match(top, /sample data by design/i);
    assert.match(top, /development[- ]only/i);
    assert.match(top, /never be imported by the app/i);
    const missing = [];
    const need = (token) => {
      if (!readme.includes(token)) missing.push(token);
    };
    ['/v1/config', '/v1/auth/session', '/v1/auth/otp/send', '/v1/auth/otp/verify', '/v1/auth/refresh', '/v1/auth/logout', '/__mock/state', '/__mock/reset', '/__mock'].forEach(need);
    for (const [key, values] of Object.entries(ALLOWED)) {
      if (MODULES.some((mod) => Object.hasOwn(mod.scenarios, key))) continue; // documented in modules/<area>.md
      need(`\`${key}\``);
      values.forEach((value) => need(`\`${value}\``));
    }
    ['AUTH_UNAUTHENTICATED', 'AUTH_TOKEN_EXPIRED', 'AUTH_PHONE_INVALID', 'AUTH_OTP_RATE_LIMITED', 'AUTH_PHONE_BLOCKED', 'AUTH_OTP_SEND_FAILED', 'AUTH_OTP_INVALID', 'AUTH_OTP_EXPIRED', 'AUTH_OTP_LOCKED', 'SERVER_ERROR', 'NOT_FOUND', 'METHOD_NOT_ALLOWED', 'BAD_REQUEST', 'attempts_left', 'retry_after'].forEach(need);
    ['111111', '222222', '333333'].forEach(need);
    ['01 Splash', '02 Phone', '03 SMS OTP', 'Rate-Limited', 'Send-Failed', 'Blocked-Number', 'Sending', 'Offline', 'Verifying', 'Wrong-Code', 'Lockout', 'Code-Expired', 'Resend', 'Loading', 'Ready'].forEach(need);
    assert.deepEqual(missing, [], `README is missing: ${missing.join(', ')}`);
  });
  for (const mod of MODULES) {
    await check(`modules/${mod.file.replace(/\.mjs$/, '.md')} documents every endpoint, scenario key and value of the module`, () => {
      const docFile = path.join(HERE, 'modules', mod.file.replace(/\.mjs$/, '.md'));
      assert.ok(fs.existsSync(docFile), `${docFile} is missing`);
      const doc = fs.readFileSync(docFile, 'utf8');
      const missing = [];
      const need = (token) => {
        if (!doc.includes(token)) missing.push(token);
      };
      for (const route of mod.routes) need(route.path);
      for (const [key, scenario] of Object.entries(mod.scenarios)) {
        need(`\`${key}\``);
        Object.keys(scenario.values).forEach((value) => need(`\`${value}\``));
      }
      assert.deepEqual(missing, [], `${mod.file.replace(/\.mjs$/, '.md')} is missing: ${missing.join(', ')}`);
    });
  }
} finally {
  if (main) await main.stop();
  fs.rmSync(tmpDir, { recursive: true, force: true });
}

const failed = results.filter((r) => !r.ok);
console.log(`\n${results.length - failed.length} passed, ${failed.length} failed (${results.length} checks)`);
if (failed.length) {
  console.log('Failed checks:');
  for (const r of failed) console.log(`  - ${r.name}`);
}
process.exit(failed.length ? 1 : 0);
