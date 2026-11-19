/**
 * Quick Match (13.1 Quick Match Picker, 15 Matching Radar). DEVELOPMENT ONLY: this module serves
 * sample data by design and must never be imported by the app. Contract and scenarios: match.md.
 */
import { startMatchedCall } from './calls.mjs';
import { HOSTS, balanceOf, presenceOf } from './hosts.mjs';

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const FEW_ONLINE_BELOW = 3; // hosts online in a mode before 13.1 says "few hosts online"
const FIND_MS = 4000; // match_result=found: SEARCHING for 4 s, then MATCHED
const NO_HOSTS_MS = 5000; // match_result=no_hosts: SEARCHING for 5 s, then NO_HOSTS
const STILL_LOOKING_MS = 12000; // match_result=still_looking: past the 10 s of 15 Still-Looking

export const scenarios = {
  match_quote: {
    endpoint: 'GET /v1/match/quote',
    default: 'ok',
    values: {
      ok: '200, lowest price among the hosts online per mode and the minutes the balance covers (13.1 Video-Selected, Voice-Selected). With the Store scenario balance_zero the minutes are 0 (13.1 Balance-Too-Low)',
      few_online: '200 with few_online true in both modes (13.1 Few-Hosts-Online)',
      contract_error: '200 without modes.video (13.1 error)',
      slow: 'Waits 3 s, then answers like ok (13.1 Loading-Prices)',
      drop: 'Closes the connection without a response (13.1 error)',
      server_error: '500 SERVER_ERROR (13.1 error)',
    },
  },
  match_result: {
    endpoint: 'POST /v1/match, GET and DELETE /v1/match/:id',
    default: 'found',
    values: {
      found: 'SEARCHING for 4 s, then MATCHED with the ID of a ringing call (15 Searching, then 17)',
      still_looking: 'SEARCHING for 12 s, then MATCHED (15 Still-Looking shows after 10 s)',
      no_hosts: 'SEARCHING for 5 s, then NO_HOSTS (15 No-Hosts-Available)',
      stuck: 'SEARCHING for good: the app gives up after 30 s (15 No-Hosts-Available)',
      start_error: 'POST answers 503 MATCH_UNAVAILABLE (15 No-Hosts-Available with the error)',
      status_error: 'GET /v1/match/:id answers 500 SERVER_ERROR (the app keeps looking)',
      slow: 'Waits 3 s on every request, then behaves like found',
      drop: 'Closes the connection without a response on every request',
    },
  },
};

// --- state of this server run (cleared by /__mock/reset) ---------------------------------------
/** match id -> { id, mode, outcome, createdAt, cancelled, callId }. */
const matches = new Map();
let nextId = 1000;
let lastMode = 'VIDEO';
let matchLanguages = true;

export function reset() {
  matches.clear();
  nextId = 1000;
  lastMode = 'VIDEO';
  matchLanguages = true;
}

function auth(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

const rateOf = (h, mode) => (mode === 'VOICE' ? h.voice : h.video);

function modeQuote(ctx, mode, { fewOnline }) {
  const online = HOSTS.filter((h) => presenceOf(ctx, h) === 'ONLINE' && rateOf(h, mode) !== null);
  const fromPrice = Math.min(...online.map((h) => rateOf(h, mode)));
  const balance = balanceOf(ctx);
  return {
    from_price: fromPrice,
    covers_minutes: Math.max(0, Math.floor(balance / fromPrice)),
    few_online: fewOnline || online.length < FEW_ONLINE_BELOW,
  };
}

/** GET /v1/match/quote (Bearer auth): what 13.1 shows. */
async function getQuote(ctx) {
  await ready();
  const scenario = ctx.app.store.get().match_quote;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const fewOnline = scenario === 'few_online';
  const body = {
    modes: { voice: modeQuote(ctx, 'VOICE', { fewOnline }), video: modeQuote(ctx, 'VIDEO', { fewOnline }) },
    last_mode: lastMode,
    match_languages: matchLanguages,
  };
  if (scenario === 'contract_error') delete body.modes.video;
  return lib.json(200, body);
}

/** POST /v1/match {mode: VOICE|VIDEO, match_languages: bool} (Bearer auth): starts looking. */
async function start(ctx) {
  await ready();
  const scenario = ctx.app.store.get().match_result;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const body = lib.bodyObject(ctx.body);
  if (body.mode !== 'VOICE' && body.mode !== 'VIDEO') throw lib.errors.badRequest('mode must be VOICE or VIDEO.');
  if (typeof body.match_languages !== 'boolean') throw lib.errors.badRequest('match_languages must be true or false.');
  if (scenario === 'start_error') throw new lib.ApiError(503, 'MATCH_UNAVAILABLE', 'Quick Match is not available right now.');
  if (Math.floor(balanceOf(ctx) / modeQuote(ctx, body.mode, { fewOnline: false }).from_price) < 1) {
    throw new lib.ApiError(402, 'MATCH_INSUFFICIENT_BALANCE', 'Not enough Diamonds for a minute in this mode.');
  }
  lastMode = body.mode;
  matchLanguages = body.match_languages;
  // The outcome is fixed when the match starts: changing the scenario later does not turn a
  // running search into another one.
  const outcome = ['no_hosts', 'still_looking', 'stuck'].includes(scenario) ? scenario : 'found';
  const match = { id: `M-${nextId++}`, mode: body.mode, outcome, createdAt: Date.now(), cancelled: false, callId: null };
  matches.set(match.id, match);
  return lib.json(201, { match_id: match.id });
}

const notFound = () => new lib.ApiError(404, 'MATCH_NOT_FOUND', 'There is no match with this ID.');

/** The status of [match] now; a match that found someone rings that host once, on first read. */
function statusOf(ctx, match) {
  if (match.cancelled) return { status: 'CANCELLED' };
  const elapsed = Date.now() - match.createdAt;
  switch (match.outcome) {
    case 'stuck':
      return { status: 'SEARCHING' };
    case 'no_hosts':
      return elapsed < NO_HOSTS_MS ? { status: 'SEARCHING' } : { status: 'NO_HOSTS' };
    default: {
      if (elapsed < (match.outcome === 'still_looking' ? STILL_LOOKING_MS : FIND_MS)) return { status: 'SEARCHING' };
      if (match.callId === null) {
        const host = HOSTS.filter((h) => presenceOf(ctx, h) === 'ONLINE' && rateOf(h, match.mode) !== null)[0];
        match.callId = startMatchedCall(host.id, match.mode.toLowerCase(), ctx.app.store.get().call_outcome);
      }
      return { status: 'MATCHED', call_id: match.callId };
    }
  }
}

/** GET /v1/match/:id (Bearer auth). */
async function getStatus(ctx) {
  await ready();
  const scenario = ctx.app.store.get().match_result;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const match = matches.get(ctx.params.id);
  if (!match) throw notFound();
  if (scenario === 'status_error') throw lib.errors.serverError();
  return lib.json(200, statusOf(ctx, match));
}

/** DELETE /v1/match/:id (Bearer auth): stops looking; idempotent. */
async function cancel(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().match_result);
  auth(ctx);
  const match = matches.get(ctx.params.id);
  if (!match) throw notFound();
  if (match.callId === null) match.cancelled = true;
  return lib.noContent();
}

// /v1/match/quote comes before /v1/match/:id: the first route that matches wins.
export const routes = [
  { method: 'GET', path: '/v1/match/quote', keys: ['match_quote', 'wallet_store'], handler: getQuote },
  { method: 'POST', path: '/v1/match', keys: ['match_result', 'wallet_store'], handler: start },
  { method: 'GET', path: '/v1/match/:id', keys: ['match_result'], handler: getStatus },
  { method: 'DELETE', path: '/v1/match/:id', keys: ['match_result'], handler: cancel },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const startMatch = (mode = 'VIDEO') => t.call('POST', '/v1/match', { ...auth, body: { mode, match_languages: true } });

  await t.check('quote, start, status and cancel without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/match/quote'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/match', { body: { mode: 'VIDEO', match_languages: true } }), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/match/M-1000'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('DELETE', '/v1/match/M-1000'), 401, 'AUTH_UNAUTHENTICATED');
  });

  await t.check('match_quote=ok -> prices from the hosts online and the minutes 1250 diamonds cover', async () => {
    const res = await t.call('GET', '/v1/match/quote', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, {
      modes: {
        voice: { from_price: 25, covers_minutes: 50, few_online: false },
        video: { from_price: 70, covers_minutes: 17, few_online: false },
      },
      last_mode: 'VIDEO',
      match_languages: true,
    });
  });

  await t.check('match_quote follows the balance; few_online, contract_error, server_error, drop', async () => {
    await t.setState({ wallet_store: 'balance_zero' });
    const zero = (await t.call('GET', '/v1/match/quote', auth)).json.modes;
    assert.deepEqual([zero.voice.covers_minutes, zero.video.covers_minutes], [0, 0]);
    await t.resetMock();
    await t.setState({ match_quote: 'few_online' });
    const few = (await t.call('GET', '/v1/match/quote', auth)).json.modes;
    assert.deepEqual([few.voice.few_online, few.video.few_online], [true, true]);
    await t.setState({ match_quote: 'contract_error' });
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/match/quote', auth)).json.modes, 'video'), false);
    await t.setState({ match_quote: 'server_error' });
    t.assertError(await t.call('GET', '/v1/match/quote', auth), 500, 'SERVER_ERROR');
    await t.setState({ match_quote: 'drop' });
    await t.assertDropped('GET', '/v1/match/quote', auth);
  });

  await t.check('POST /v1/match validates the body, refuses a balance that covers no minute, remembers the choice', async () => {
    await t.resetMock();
    t.assertError(await t.call('POST', '/v1/match', { ...auth, body: { mode: 'X', match_languages: true } }), 400, 'BAD_REQUEST');
    t.assertError(await t.call('POST', '/v1/match', { ...auth, body: { mode: 'VOICE' } }), 400, 'BAD_REQUEST');
    await t.setState({ wallet_store: 'balance_zero' });
    t.assertError(await startMatch(), 402, 'MATCH_INSUFFICIENT_BALANCE');
    await t.resetMock();
    const started = await t.call('POST', '/v1/match', { ...auth, body: { mode: 'VOICE', match_languages: false } });
    assert.equal(started.status, 201, started.text);
    assert.match(started.json.match_id, /^M-\d+$/);
    const quote = (await t.call('GET', '/v1/match/quote', auth)).json;
    assert.deepEqual([quote.last_mode, quote.match_languages], ['VOICE', false]);
    t.assertError(await t.call('GET', '/v1/match/M-9999', auth), 404, 'MATCH_NOT_FOUND');
    t.assertError(await t.call('DELETE', '/v1/match/M-9999', auth), 404, 'MATCH_NOT_FOUND');
  });

  await t.check('match_result: SEARCHING, then MATCHED with a call 17 can read; or NO_HOSTS; cancel stops a search', async () => {
    await t.resetMock();
    const found = (await startMatch('VIDEO')).json.match_id;
    await t.setState({ match_result: 'no_hosts' });
    const none = (await startMatch('VOICE')).json.match_id;
    await t.setState({ match_result: 'stuck' });
    const stuck = (await startMatch('VOICE')).json.match_id;
    const cancelled = (await startMatch('VOICE')).json.match_id;
    assert.equal((await t.call('DELETE', `/v1/match/${cancelled}`, auth)).status, 204);
    assert.equal((await t.call('DELETE', `/v1/match/${cancelled}`, auth)).status, 204, 'idempotent');
    for (const id of [found, none, stuck]) {
      assert.deepEqual((await t.call('GET', `/v1/match/${id}`, auth)).json, { status: 'SEARCHING' });
    }
    assert.deepEqual((await t.call('GET', `/v1/match/${cancelled}`, auth)).json, { status: 'CANCELLED' });
    await new Promise((resolve) => setTimeout(resolve, NO_HOSTS_MS + 200));
    const matched = (await t.call('GET', `/v1/match/${found}`, auth)).json;
    assert.deepEqual(Object.keys(matched), ['status', 'call_id']);
    assert.equal(matched.status, 'MATCHED');
    assert.equal((await t.call('GET', `/v1/match/${found}`, auth)).json.call_id, matched.call_id, 'one call per match');
    assert.deepEqual((await t.call('GET', `/v1/match/${none}`, auth)).json, { status: 'NO_HOSTS' });
    assert.deepEqual((await t.call('GET', `/v1/match/${stuck}`, auth)).json, { status: 'SEARCHING' });
    const call = await t.call('GET', `/v1/calls/${matched.call_id}`, auth);
    assert.equal(call.status, 200, call.text);
    assert.equal(call.json.call.mode, 'video');
  });

  await t.check('match_result: start_error -> 503; status_error -> 500; drop; slow', async () => {
    await t.resetMock();
    await t.setState({ match_result: 'start_error' });
    t.assertError(await startMatch(), 503, 'MATCH_UNAVAILABLE');
    await t.setState({ match_result: 'found' });
    const id = (await startMatch()).json.match_id;
    await t.setState({ match_result: 'status_error' });
    t.assertError(await t.call('GET', `/v1/match/${id}`, auth), 500, 'SERVER_ERROR');
    await t.setState({ match_result: 'drop' });
    await t.assertDropped('POST', '/v1/match', { ...auth, body: { mode: 'VIDEO', match_languages: true } });
    await t.setState({ match_result: 'slow' });
    const slow = await startMatch();
    assert.equal(slow.status, 201);
    assert.ok(slow.ms >= 2900 && slow.ms < 6000, `took ${Math.round(slow.ms)} ms`);
  });
}
