/**
 * Calls (17 Outbound Ringing, 18 Incoming Call, 19/20 In Call, 23 Call Ended). DEVELOPMENT ONLY: this module
 * serves sample data by design and must never be imported by the app. Contract and scenarios:
 * calls.md.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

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

/** Outbound calls of this process: id -> { id, mode, hostId, outcome, createdAt, ended? }. */
const calls = new Map();
let nextId = 1000;

/**
 * Starts a call that was not made with POST /v1/calls: a Quick Match found a host (match.mjs). `mode` is
 * `video` or `voice` and `outcome` a `call_outcome` value. Returns the call ID, which 17 then polls with
 * GET /v1/calls/:id like any outbound call.
 */
export function startMatchedCall(hostId, mode, outcome) {
  const call = { id: `CALL-${nextId++}`, mode, hostId, outcome, createdAt: Date.now() };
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
    languages: ['Hindi', 'English'],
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
  return {
    id: call.id,
    mode: call.mode,
    ...outboundStatus(call, Date.now()),
    peer: hostPeer(ctx, call.hostId),
    rate_per_minute: RATES[call.mode],
    ring_timeout_s: RING_TIMEOUT_S,
  };
}

function incomingJson(ctx, overrides = {}) {
  const scenario = ctx.app.store.get().call_incoming;
  return {
    id: INCOMING_ID,
    mode: scenario === 'voice' ? 'voice' : 'video',
    ...(scenario === 'ended' ? { status: 'ENDED', end_reason: 'CANCELLED' } : { status: 'RINGING' }),
    peer: callerPeer(ctx),
    ring_timeout_s: RING_TIMEOUT_S,
    ...overrides,
  };
}

function auth(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

const notFound = () => new lib.ApiError(404, 'CALL_NOT_FOUND', 'There is no call with this ID.');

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
    throw new lib.ApiError(402, 'CALL_INSUFFICIENT_BALANCE', 'Not enough Diamonds for this call.');
  }
  const call = { id: `CALL-${nextId++}`, mode: body.mode, hostId: body.host_id, outcome: state.call_outcome, createdAt: Date.now() };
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
  if (!call) throw notFound();
  return lib.json(200, { call: outboundJson(ctx, call) });
}

async function action(ctx) {
  await ready();
  const scenario = ctx.app.store.get().call_action;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const id = ctx.params.id;
  if (id !== INCOMING_ID && !calls.has(id)) throw notFound();
  if (scenario === 'already_ended') throw new lib.ApiError(409, 'CALL_ALREADY_ENDED', 'This call has already ended.');
  return { id, body: lib.bodyObject(ctx.body) };
}

/** POST /v1/calls/:id/accept {mode?}: the callee picks up; voice answers a video call audio only. */
async function acceptCall(ctx) {
  const { id, body } = await action(ctx);
  if (id !== INCOMING_ID) throw new lib.ApiError(409, 'CALL_NOT_INCOMING', 'Only the callee can accept a call.');
  const mode = body.mode === 'voice' ? 'voice' : incomingJson(ctx).mode;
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

/** GET /v1/calls/:id/summary */
async function getSummary(ctx) {
  await ready();
  auth(ctx);
  const scenario = ctx.app.store.get().call_ended_summary;
  if (scenario === 'server_error') throw new lib.ApiError(500, 'SERVER_ERROR', 'Failed to retrieve summary.');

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
  if (scenario === 'server_error') throw new lib.ApiError(500, 'SERVER_ERROR', 'Failed to save rating.');
  const body = lib.bodyObject(ctx.body);
  if (typeof body.stars !== 'number' || body.stars < 1 || body.stars > 5) {
    throw new lib.ApiError(400, 'VALIDATION_FAILED', 'stars must be between 1 and 5.');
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
  { method: 'GET', path: '/v1/calls/:id/summary', keys: ['call_ended_summary'], handler: getSummary },
  { method: 'POST', path: '/v1/calls/:id/rating', keys: ['call_rating'], handler: rateCall },
  { method: 'GET', path: PHOTO_PATH, keys: [], handler: getPhoto },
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
  await t.check('accept -> CONNECTING; accept {mode: voice} answers audio only', async () => {
    await t.resetMock();
    const res = await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { token });
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.call.status, 'CONNECTING');
    assert.equal(res.json.call.mode, 'video');
    const voice = await t.call('POST', `/v1/calls/${INCOMING_ID}/accept`, { body: { mode: 'voice' }, token });
    assert.equal(voice.json.call.mode, 'voice');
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
  await t.check('GET /__mock/calls/photo/priya -> 200 image/jpeg', async () => {
    const res = await fetch(`${t.server.base}/__mock/calls/photo/priya`);
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('content-type'), 'image/jpeg');
    await res.arrayBuffer();
  });
}
