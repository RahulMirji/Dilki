/**
 * Host operations (24 Host Dashboard, 25 Host Call History). DEVELOPMENT ONLY: this module serves
 * sample data by design and must never be imported by the app. Contract and scenarios: host_ops.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  hostops_availability: {
    endpoint: 'GET and POST /v1/host/availability',
    default: 'offline',
    values: {
      offline: '200, offline, Voice and Video on, Chat off, everything needed to go online is in place (24 Offline-Master-Off)',
      online: '200, online (24 Online-Master-On)',
      on_call: '200, online and in a call (24 On-A-Call)',
      no_channels: '200, offline with Voice and Video off (24 Voice-Video-Off)',
      not_ready: '200 with no language chosen and the terms not accepted; going online answers 409 HOST_NOT_READY (24 Before-Online-Sheet)',
      auto_offline: '200 offline with auto_offline {missed_calls: 3} on the first read only (24 Auto-Offline-Notice)',
      contract_error: '200 without the required requirements object (24 Error)',
      slow: 'Waits 3 s, then answers like offline (24 Loading)',
      drop: 'Closes the connection without a response (24 Error)',
      server_error: '500 SERVER_ERROR (24 Error; a POST shows the save error banner)',
    },
  },
  hostops_stats: {
    endpoint: 'GET /v1/host/stats',
    default: 'ok',
    values: {
      ok: "200, today's numbers: 480 diamonds, 12 calls, 4800 s talk time, 1 missed call",
      contract_error: '200 without today.diamonds (24 Error)',
      slow: 'Waits 3 s, then answers like ok (24 Loading)',
      drop: 'Closes the connection without a response (24 Error)',
      server_error: '500 SERVER_ERROR (24 Error)',
    },
  },
  hostops_profile: {
    endpoint: 'GET and PATCH /v1/host/profile',
    default: 'view',
    values: {
      view: '200, saved profile with a photo, intro audio, the greeting, Hindi, English and Kannada, voice 40/min (30-80) and video 90/min (60-150), no rate lock (26 View)',
      empty: '200 with no cover, no intro audio and no greeting (26 Cover-Empty, Audio-Empty)',
      under_review: '200 with the cover and intro audio UNDER_REVIEW (26 Cover-Under-Review, Audio-Under-Review)',
      rate_locked: '200 with rates.locked_until in 42 min; a PATCH of a rate answers 409 RATE_LOCKED (26 Rate-Locked)',
      contract_error: '200 without rates.voice (26 Error)',
      slow: 'Waits 3 s, then answers like view (26 Loading)',
      drop: 'Closes the connection without a response (26 Error)',
      server_error: '500 SERVER_ERROR (26 Error; a PATCH shows the save error banner)',
    },
  },
  hostops_calls: {
    endpoint: 'GET /v1/host/calls',
    default: 'list',
    values: {
      list: '200, 7 calls over today and yesterday, a next_cursor (25 Default, Filter-*, Loading-More)',
      empty: '200, no calls (25 Empty; with a filter, 25 Empty-Filtered)',
      contract_error: '200 with a call that has no started_at (25 Error)',
      page_error: 'The first page answers like list, the page after the cursor answers 500 SERVER_ERROR (25 failed page)',
      slow: 'Waits 3 s, then answers like list (25 Loading, Loading-More)',
      drop: 'Closes the connection without a response (25 Error, or Offline-Cached with a saved copy)',
      server_error: '500 SERVER_ERROR (25 Error)',
    },
  },
};

// ------------------------------------------------------------------ availability

const READY = { languages: ['Hindi', 'English', 'Kannada'], terms_accepted: true };
const NOT_READY = { languages: [], terms_accepted: false };

const seed = (scenario) => ({
  online: scenario === 'online' || scenario === 'on_call',
  on_call: scenario === 'on_call',
  channels: { voice: scenario !== 'no_channels', video: scenario !== 'no_channels', chat: false },
  requirements: scenario === 'not_ready' ? NOT_READY : READY,
  auto_offline: scenario === 'auto_offline' ? { missed_calls: 3 } : null,
});

// What a POST changed. Seeded again when the scenario value changes, so a new value starts clean.
let live = null;
let liveFor = null;
const current = (scenario) => {
  if (live === null || liveFor !== scenario) {
    live = seed(scenario);
    liveFor = scenario;
  }
  return live;
};

function availabilityBody(scenario) {
  const body = structuredClone(current(scenario));
  if (scenario === 'contract_error') delete body.requirements;
  // The server tells the host once.
  if (live.auto_offline !== null) live.auto_offline = null;
  return body;
}

/** GET /v1/host/availability (Bearer auth). */
async function getAvailability(ctx) {
  await ready();
  const scenario = ctx.app.store.get().hostops_availability;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return lib.json(200, availabilityBody(scenario));
}

/** POST /v1/host/availability {"online"?, "channels"?: {"voice"?, "video"?, "chat"?}} (Bearer auth). */
async function setAvailability(ctx) {
  await ready();
  const scenario = ctx.app.store.get().hostops_availability;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const body = lib.bodyObject(ctx.body);
  const state = current(scenario);
  if (body.online !== undefined && typeof body.online !== 'boolean') throw lib.errors.badRequest('online must be true or false.');
  const channels = body.channels ?? {};
  if (typeof channels !== 'object' || channels === null || Array.isArray(channels)) {
    throw lib.errors.badRequest('channels must be an object.');
  }
  for (const [name, on] of Object.entries(channels)) {
    if (!Object.hasOwn(state.channels, name) || typeof on !== 'boolean') {
      throw lib.errors.badRequest(`channels.${name} must be voice, video or chat set to true or false.`);
    }
  }
  if (body.online === undefined && Object.keys(channels).length === 0) {
    throw lib.errors.badRequest('Send online or channels.');
  }
  const next = { ...state.channels, ...channels };
  if (body.online === true && !state.online) {
    if (state.on_call) throw new lib.ApiError(409, 'HOST_ON_CALL', 'You are in a call.');
    if (state.requirements.languages.length === 0 || !state.requirements.terms_accepted) {
      throw new lib.ApiError(409, 'HOST_NOT_READY', 'Finish the steps before you go online.');
    }
    if (!next.voice && !next.video) throw lib.errors.badRequest('Turn on Voice or Video to go online.');
  }
  if ((body.online ?? state.online) && !next.voice && !next.video) {
    throw lib.errors.badRequest('Turn on Voice or Video to stay online.');
  }
  state.channels = next;
  if (body.online !== undefined) {
    state.online = body.online;
    state.auto_offline = null;
  }
  return lib.json(200, availabilityBody(scenario));
}

// ------------------------------------------------------------------ stats

/** GET /v1/host/stats (Bearer auth). */
async function getStats(ctx) {
  await ready();
  const scenario = ctx.app.store.get().hostops_stats;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const today = { diamonds: 480, calls_completed: 12, talk_seconds: 4800, missed_calls: 1 };
  if (scenario === 'contract_error') delete today.diamonds;
  return lib.json(200, { today });
}

// ------------------------------------------------------------------ call history

const PAGE_SIZE = 7;
const COMMISSION = 30;

/** A call at [daysAgo] days before today, at the given local time. */
function at(daysAgo, hour, minute) {
  const d = new Date();
  d.setHours(hour, minute, 0, 0);
  d.setDate(d.getDate() - daysAgo);
  return d.toISOString();
}

function answered(id, name, photo, daysAgo, hour, minute, kind, seconds, earned) {
  const commission = Math.round((earned * COMMISSION) / 100);
  return {
    id,
    caller: { name, photo_url: photo },
    started_at: at(daysAgo, hour, minute),
    kind,
    status: 'ANSWERED',
    duration_seconds: seconds,
    earned,
    gross: earned,
    commission_percent: COMMISSION,
    commission,
    net: earned - commission,
  };
}

const unanswered = (id, name, daysAgo, hour, minute, kind, status) => ({
  id,
  caller: { name, photo_url: null },
  started_at: at(daysAgo, hour, minute),
  kind,
  status,
});

const PHOTO = 'https://frndu-prototype.vercel.app/img/rohan.jpg';

const firstPage = () => [
  answered('call_01', 'Rohan_K', PHOTO, 0, 10, 42, 'VIDEO', 750, 360),
  answered('call_02', 'Vikram', null, 0, 9, 15, 'VOICE', 365, 240),
  unanswered('call_03', 'Arjun.S', 0, 8, 2, 'VOICE', 'MISSED'),
  answered('call_04', 'Sameer', null, 1, 23, 48, 'VIDEO', 1330, 1320),
  unanswered('call_05', 'Kabir_07', 1, 21, 30, 'VOICE', 'REJECTED'),
  answered('call_06', 'Dev', null, 1, 19, 12, 'VOICE', 220, 160),
  answered('call_07', 'Nikhil R', null, 1, 18, 5, 'VIDEO', 480, 480),
];

const secondPage = () => [
  answered('call_08', 'Imran', null, 3, 20, 10, 'VOICE', 600, 400),
  unanswered('call_09', 'Tarun', 3, 11, 0, 'VIDEO', 'MISSED'),
  answered('call_10', 'Jay', null, 5, 17, 45, 'VIDEO', 3900, 2600),
];

const CURSOR = 'cur_2';

/** A calendar day `YYYY-MM-DD` as local midnight, or null when it is not one. */
function parseDay(value) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return null;
  const [y, m, d] = value.split('-').map(Number);
  const date = new Date(y, m - 1, d);
  return date.getFullYear() === y && date.getMonth() === m - 1 && date.getDate() === d ? date : null;
}

/** GET /v1/host/calls?status=&from=&to=&cursor= (Bearer auth). */
async function getCalls(ctx) {
  await ready();
  const scenario = ctx.app.store.get().hostops_calls;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const status = ctx.query.get('status');
  const from = ctx.query.get('from');
  const to = ctx.query.get('to');
  const cursor = ctx.query.get('cursor');
  if (status !== null && !['ANSWERED', 'MISSED', 'REJECTED'].includes(status)) {
    throw lib.errors.badRequest('status must be ANSWERED, MISSED or REJECTED.');
  }
  const fromDay = from === null ? null : parseDay(from);
  const toDay = to === null ? null : parseDay(to);
  if ((from !== null && fromDay === null) || (to !== null && toDay === null)) {
    throw lib.errors.badRequest('from and to must be dates as YYYY-MM-DD.');
  }
  if (fromDay !== null && toDay !== null && fromDay > toDay) throw lib.errors.badRequest('from must not be after to.');
  if (cursor !== null && cursor !== CURSOR) throw lib.errors.badRequest('Unknown cursor.');
  if (cursor !== null && scenario === 'page_error') throw new lib.ApiError(500, 'SERVER_ERROR', 'Something went wrong.');

  if (scenario === 'empty') return lib.json(200, { items: [], next_cursor: null });

  const all = [...firstPage(), ...secondPage()];
  const dayAfterTo = toDay === null ? null : new Date(toDay.getFullYear(), toDay.getMonth(), toDay.getDate() + 1);
  const matching = all.filter((c) => {
    const when = new Date(c.started_at);
    return (
      (status === null || c.status === status) && (fromDay === null || when >= fromDay) && (dayAfterTo === null || when < dayAfterTo)
    );
  });
  const start = cursor === null ? 0 : PAGE_SIZE;
  const items = matching.slice(start, start + PAGE_SIZE);
  if (scenario === 'contract_error' && items.length > 0) delete items[0].started_at;
  const next = matching.length > start + PAGE_SIZE ? CURSOR : null;
  return lib.json(200, { items, next_cursor: next });
}

// ------------------------------------------------------------------ profile (26)

const PROFILE_SEED = {
  cover: { url: 'https://frndu-prototype.vercel.app/img/priya_full.jpg', status: 'APPROVED' },
  intro_audio: { url: 'https://frndu-prototype.vercel.app/img/intro.m4a', duration_seconds: 12, status: 'APPROVED' },
  greeting: 'Hi! I love talking about music, movies and life. Say hello anytime.',
  languages: ['Hindi', 'English', 'Kannada'],
  rates: {
    voice: { per_minute: 40, min: 30, max: 80 },
    video: { per_minute: 90, min: 60, max: 150 },
    locked_until: null,
  },
};

// What a PATCH changed. Seeded again when the scenario value changes, like the availability state.
let profile = null;
let profileFor = null;
const currentProfile = (scenario) => {
  if (profile === null || profileFor !== scenario) {
    profile = structuredClone(PROFILE_SEED);
    profileFor = scenario;
    if (scenario === 'empty') {
      profile.cover = { url: null, status: 'NONE' };
      profile.intro_audio = { url: null, duration_seconds: null, status: 'NONE' };
      profile.greeting = null;
    }
    if (scenario === 'under_review') {
      profile.cover.status = 'UNDER_REVIEW';
      profile.intro_audio.status = 'UNDER_REVIEW';
    }
    if (scenario === 'rate_locked') {
      profile.rates.locked_until = new Date(Date.now() + 42 * 60 * 1000).toISOString();
    }
  }
  return profile;
};

function profileBody(scenario) {
  const body = structuredClone(currentProfile(scenario));
  if (scenario === 'contract_error') delete body.rates.voice;
  return body;
}

/** GET /v1/host/profile (Bearer auth). */
async function getProfile(ctx) {
  await ready();
  const scenario = ctx.app.store.get().hostops_profile;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (scenario === 'server_error') throw new lib.ApiError(500, 'SERVER_ERROR', 'Something went wrong.');
  return lib.json(200, profileBody(scenario));
}

/** PATCH /v1/host/profile {"greeting"?: string (max 120), "rates"?: {"voice"?: int, "video"?: int}} (Bearer auth). */
async function patchProfile(ctx) {
  await ready();
  const scenario = ctx.app.store.get().hostops_profile;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (scenario === 'server_error') throw new lib.ApiError(500, 'SERVER_ERROR', 'Something went wrong.');
  const body = lib.bodyObject(ctx.body);
  const state = currentProfile(scenario);
  if (body.greeting !== undefined && (typeof body.greeting !== 'string' || body.greeting.length > 120)) {
    throw lib.errors.badRequest('greeting must be text of at most 120 characters.');
  }
  const rates = body.rates ?? {};
  if (typeof rates !== 'object' || rates === null || Array.isArray(rates)) {
    throw lib.errors.badRequest('rates must be an object.');
  }
  for (const [name, value] of Object.entries(rates)) {
    if (!['voice', 'video'].includes(name) || !Number.isInteger(value)) {
      throw lib.errors.badRequest(`rates.${name} must be voice or video set to a whole number.`);
    }
  }
  if (body.greeting === undefined && Object.keys(rates).length === 0) {
    throw lib.errors.badRequest('Send greeting or rates.');
  }
  if (Object.keys(rates).length > 0 && state.rates.locked_until !== null && Date.parse(state.rates.locked_until) > Date.now()) {
    throw new lib.ApiError(409, 'RATE_LOCKED', 'You can change your rate later.');
  }
  for (const [name, value] of Object.entries(rates)) {
    const range = state.rates[name];
    if (value < range.min || value > range.max) {
      throw lib.errors.badRequest(`rates.${name} must be between ${range.min} and ${range.max}.`);
    }
  }
  if (body.greeting !== undefined) state.greeting = body.greeting;
  for (const [name, value] of Object.entries(rates)) {
    state.rates[name].per_minute = value;
  }
  if (Object.keys(rates).length > 0) {
    state.rates.locked_until = new Date(Date.now() + 60 * 60 * 1000).toISOString();
  }
  return lib.json(200, profileBody(scenario));
}

export const routes = [
  { method: 'GET', path: '/v1/host/availability', keys: ['hostops_availability'], handler: getAvailability },
  { method: 'POST', path: '/v1/host/availability', keys: ['hostops_availability'], handler: setAvailability },
  { method: 'GET', path: '/v1/host/stats', keys: ['hostops_stats'], handler: getStats },
  { method: 'GET', path: '/v1/host/calls', keys: ['hostops_calls'], handler: getCalls },
  { method: 'GET', path: '/v1/host/profile', keys: ['hostops_profile'], handler: getProfile },
  { method: 'PATCH', path: '/v1/host/profile', keys: ['hostops_profile'], handler: patchProfile },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };

  await t.check('hostops_profile=view -> 200 with cover, audio, greeting and rates', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/host/profile', auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.cover.status, 'APPROVED');
    assert.equal(res.json.rates.voice.per_minute, 40);
    assert.equal(res.json.rates.locked_until, null);
  });
  await t.check('PATCH /v1/host/profile greeting -> 200 and kept; too long -> 400', async () => {
    await t.resetMock();
    const res = await t.call('PATCH', '/v1/host/profile', { ...auth, body: { greeting: 'Hello!' } });
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.greeting, 'Hello!');
    t.assertError(await t.call('PATCH', '/v1/host/profile', { ...auth, body: { greeting: 'x'.repeat(121) } }), 400, 'BAD_REQUEST');
  });
  await t.check('hostops_profile=rate_locked -> a rate PATCH is 409 RATE_LOCKED', async () => {
    await t.setState({ hostops_profile: 'rate_locked' });
    t.assertError(await t.call('PATCH', '/v1/host/profile', { ...auth, body: { rates: { voice: 50 } } }), 409, 'RATE_LOCKED');
  });
  await t.check('hostops_profile=server_error -> 500; no token -> 401', async () => {
    await t.setState({ hostops_profile: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/profile', auth), 500, 'SERVER_ERROR');
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/host/profile'), 401, 'AUTH_UNAUTHENTICATED');
  });

  await t.check('hostops_availability=offline -> 200 offline with Voice and Video on', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/host/availability', auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.online, false);
    assert.equal(res.json.on_call, false);
    assert.deepEqual(res.json.channels, { voice: true, video: true, chat: false });
    assert.deepEqual(res.json.requirements, READY);
    assert.equal(res.json.auto_offline, null);
  });
  await t.check('POST online -> 200 and the next GET agrees; a channel change sticks', async () => {
    await t.resetMock();
    const on = await t.call('POST', '/v1/host/availability', { ...auth, body: { online: true } });
    assert.equal(on.status, 200, on.text);
    assert.equal(on.json.online, true);
    const chat = await t.call('POST', '/v1/host/availability', { ...auth, body: { channels: { chat: true } } });
    assert.equal(chat.json.channels.chat, true);
    const get = await t.call('GET', '/v1/host/availability', auth);
    assert.equal(get.json.online, true);
    assert.equal(get.json.channels.chat, true);
    await t.setState({ hostops_availability: 'online' }); // a new value starts clean for the next checks
  });
  await t.check('POST with Voice and Video off, then online -> 400 BAD_REQUEST', async () => {
    await t.setState({ hostops_availability: 'no_channels' });
    t.assertError(await t.call('POST', '/v1/host/availability', { ...auth, body: { online: true } }), 400, 'BAD_REQUEST');
  });
  await t.check('hostops_availability=not_ready -> POST online is 409 HOST_NOT_READY', async () => {
    await t.setState({ hostops_availability: 'not_ready' });
    const get = await t.call('GET', '/v1/host/availability', auth);
    assert.deepEqual(get.json.requirements, NOT_READY);
    t.assertError(await t.call('POST', '/v1/host/availability', { ...auth, body: { online: true } }), 409, 'HOST_NOT_READY');
  });
  await t.check('hostops_availability=on_call -> online and on_call', async () => {
    await t.setState({ hostops_availability: 'on_call' });
    const get = await t.call('GET', '/v1/host/availability', auth);
    assert.equal(get.json.on_call, true);
    assert.equal(get.json.online, true);
  });
  await t.check('hostops_availability=auto_offline -> the notice comes once', async () => {
    await t.setState({ hostops_availability: 'auto_offline' });
    const first = await t.call('GET', '/v1/host/availability', auth);
    assert.deepEqual(first.json.auto_offline, { missed_calls: 3 });
    const second = await t.call('GET', '/v1/host/availability', auth);
    assert.equal(second.json.auto_offline, null);
  });
  await t.check('POST availability with a bad body -> 400 BAD_REQUEST', async () => {
    await t.setState({ hostops_availability: 'offline' });
    t.assertError(await t.call('POST', '/v1/host/availability', { ...auth, body: {} }), 400, 'BAD_REQUEST');
    t.assertError(await t.call('POST', '/v1/host/availability', { ...auth, body: { online: 'yes' } }), 400, 'BAD_REQUEST');
    t.assertError(
      await t.call('POST', '/v1/host/availability', { ...auth, body: { channels: { phone: true } } }),
      400,
      'BAD_REQUEST',
    );
  });
  await t.check('hostops_availability=contract_error -> 200 without requirements', async () => {
    await t.setState({ hostops_availability: 'contract_error' });
    const res = await t.call('GET', '/v1/host/availability', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json, 'requirements'), false);
  });
  await t.check('hostops_availability=server_error -> 500; drop -> connection destroyed', async () => {
    await t.setState({ hostops_availability: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/availability', auth), 500, 'SERVER_ERROR');
    await t.setState({ hostops_availability: 'drop' });
    await t.assertDropped('GET', '/v1/host/availability', auth);
  });
  await t.check('host availability, stats and calls without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    for (const path of ['/v1/host/availability', '/v1/host/stats', '/v1/host/calls']) {
      t.assertError(await t.call('GET', path), 401, 'AUTH_UNAUTHENTICATED');
    }
    t.assertError(await t.call('POST', '/v1/host/availability', { body: { online: true } }), 401, 'AUTH_UNAUTHENTICATED');
  });

  await t.check('hostops_stats=ok -> 200 with the numbers of today', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/host/stats', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, { today: { diamonds: 480, calls_completed: 12, talk_seconds: 4800, missed_calls: 1 } });
  });
  await t.check('hostops_stats=contract_error -> 200 without diamonds; server_error -> 500', async () => {
    await t.setState({ hostops_stats: 'contract_error' });
    const res = await t.call('GET', '/v1/host/stats', auth);
    assert.equal(Object.hasOwn(res.json.today, 'diamonds'), false);
    await t.setState({ hostops_stats: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/stats', auth), 500, 'SERVER_ERROR');
  });

  await t.check('hostops_calls=list -> first page of 7 with a cursor, then the rest', async () => {
    await t.resetMock();
    const first = await t.call('GET', '/v1/host/calls', auth);
    assert.equal(first.status, 200, first.text);
    assert.equal(first.json.items.length, 7);
    assert.equal(first.json.next_cursor, CURSOR);
    const [rohan] = first.json.items;
    assert.equal(rohan.status, 'ANSWERED');
    assert.equal(rohan.commission_percent, 30);
    assert.equal(rohan.net, rohan.gross - rohan.commission);
    const missed = first.json.items.find((c) => c.status === 'MISSED');
    assert.equal(Object.hasOwn(missed, 'earned'), false);
    const second = await t.call('GET', `/v1/host/calls?cursor=${CURSOR}`, auth);
    assert.equal(second.json.items.length, 3);
    assert.equal(second.json.next_cursor, null);
  });
  await t.check('hostops_calls filters: status, from and to', async () => {
    const missed = await t.call('GET', '/v1/host/calls?status=MISSED', auth);
    assert.deepEqual(missed.json.items.map((c) => c.status), ['MISSED', 'MISSED']);
    const today = new Date();
    const day = `${today.getFullYear()}-${String(today.getMonth() + 1).padStart(2, '0')}-${String(today.getDate()).padStart(2, '0')}`;
    const onlyToday = await t.call('GET', `/v1/host/calls?from=${day}&to=${day}`, auth);
    assert.equal(onlyToday.json.items.length, 3);
    assert.equal(onlyToday.json.next_cursor, null);
  });
  await t.check('hostops_calls with a bad status, date or cursor -> 400 BAD_REQUEST', async () => {
    t.assertError(await t.call('GET', '/v1/host/calls?status=LOST', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/host/calls?from=yesterday', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/host/calls?from=2026-10-09&to=2026-10-01', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/host/calls?cursor=zzz', auth), 400, 'BAD_REQUEST');
  });
  await t.check('hostops_calls=empty -> 200 with no items', async () => {
    await t.setState({ hostops_calls: 'empty' });
    const res = await t.call('GET', '/v1/host/calls', auth);
    assert.deepEqual(res.json, { items: [], next_cursor: null });
  });
  await t.check('hostops_calls=page_error -> first page 200, the next page 500', async () => {
    await t.setState({ hostops_calls: 'page_error' });
    assert.equal((await t.call('GET', '/v1/host/calls', auth)).status, 200);
    t.assertError(await t.call('GET', `/v1/host/calls?cursor=${CURSOR}`, auth), 500, 'SERVER_ERROR');
  });
  await t.check('hostops_calls=contract_error -> a call without started_at; server_error -> 500; drop -> destroyed', async () => {
    await t.setState({ hostops_calls: 'contract_error' });
    const res = await t.call('GET', '/v1/host/calls', auth);
    assert.equal(Object.hasOwn(res.json.items[0], 'started_at'), false);
    await t.setState({ hostops_calls: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/calls', auth), 500, 'SERVER_ERROR');
    await t.setState({ hostops_calls: 'drop' });
    await t.assertDropped('GET', '/v1/host/calls', auth);
  });
  await t.check('hostops_calls=slow -> 3 s, then 200', async () => {
    await t.setState({ hostops_calls: 'slow' });
    const res = await t.call('GET', '/v1/host/calls', auth);
    assert.equal(res.status, 200);
    assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
    await t.resetMock();
  });
}
