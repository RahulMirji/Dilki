/**
 * Blocks and Safety Center resources (41 Blocked Users, 59 Safety Center). DEVELOPMENT ONLY: this
 * module serves sample data by design and must never be imported by the app. Contract and
 * scenarios: safety.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const DAY = 24 * 60 * 60 * 1000;

export const scenarios = {
  blocks_list: {
    endpoint: 'GET /v1/blocks',
    default: 'three',
    values: {
      three: '200 with three blocked people, newest first (41 Default)',
      empty: '200 with no one blocked (41 Empty)',
      contract_error: '200 with an item missing display_name (41 Error)',
      slow: 'Waits 3 s, then answers like three (41 Loading)',
      drop: 'Closes the connection without a response (41 offline error)',
      server_error: '500 SERVER_ERROR (41 Error)',
    },
  },
  blocks_delete: {
    endpoint: 'DELETE /v1/blocks/:id',
    default: 'ok',
    values: {
      ok: '204, the person leaves the list (41 Unblocked-Toast)',
      slow: 'Waits 3 s, then answers like ok (spinner in the pill)',
      drop: 'Closes the connection without a response (offline toast, the row stays)',
      server_error: '500 SERVER_ERROR (failure toast, the row stays)',
    },
  },
  safety_resources: {
    endpoint: 'GET /v1/safety',
    default: 'india',
    values: {
      india: '200, India: Emergency 112 and Cyber crime helpline 1930 with the Legal note (59 Default)',
      no_note: '200 like india without the note',
      contract_error: '200 with a helpline missing number (59 helplines error line)',
      slow: 'Waits 3 s, then answers like india (59 helplines loading)',
      drop: 'Closes the connection without a response (59 helplines offline line)',
      server_error: '500 SERVER_ERROR (59 helplines error line)',
    },
  },
};

const SEED = [
  { user_id: 'USR-2041', display_name: 'Rohan_K', days_ago: 3, avatar_url: null },
  { user_id: 'USR-2042', display_name: 'Vikram', days_ago: 17, avatar_url: null },
  { user_id: 'USR-2043', display_name: 'Kabir_07', days_ago: 34, avatar_url: null },
];

// Who is still blocked; seeded again when the list scenario changes or the mock resets.
let blocked = null;
let blockedFor = null;
const current = (scenario) => {
  if (blocked === null || blockedFor !== scenario) {
    blocked = scenario === 'empty' ? [] : SEED.map((b) => ({ ...b }));
    blockedFor = scenario;
  }
  return blocked;
};

const item = ({ days_ago: daysAgo, ...rest }) => ({ ...rest, blocked_at: new Date(Date.now() - daysAgo * DAY).toISOString() });

/** GET /v1/blocks (Bearer auth): everyone the user blocked, newest first. */
async function listBlocks(ctx) {
  await ready();
  const scenario = ctx.app.store.get().blocks_list;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const items = current(scenario).map(item);
  if (scenario === 'contract_error' && items.length) delete items[0].display_name;
  // One page: the mock's lists are short. A real server pages with `cursor` (§7.1).
  return lib.json(200, { items, next_cursor: null });
}

/** POST /v1/blocks {user_id} (Bearer auth), from 28 and 39: the person joins the top of the list. */
async function createBlock(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().blocks_delete);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const userId = lib.bodyObject(ctx.body).user_id;
  if (typeof userId !== 'string' || userId.length === 0) throw lib.errors.badRequest('user_id is required.');
  const list = current(ctx.app.store.get().blocks_list);
  if (!list.some((b) => b.user_id === userId)) list.unshift({ user_id: userId, display_name: userId, days_ago: 0, avatar_url: null });
  return lib.json(201, { block: { user_id: userId } });
}

/** DELETE /v1/blocks/:id (Bearer auth): lifts the block; 404 when the id is not blocked. */
async function deleteBlock(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().blocks_delete);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const list = current(ctx.app.store.get().blocks_list);
  const at = list.findIndex((b) => b.user_id === ctx.params.id);
  if (at < 0) throw new lib.ApiError(404, 'BLOCK_NOT_FOUND', lib.localized(ctx.req, NOT_BLOCKED));
  list.splice(at, 1);
  return lib.noContent();
}

const NOT_BLOCKED = {
  en: 'This person is not blocked.',
  hi: 'यह व्यक्ति ब्लॉक नहीं है।',
  kn: 'ಈ ವ್ಯಕ್ತಿಯನ್ನು ಬ್ಲಾಕ್ ಮಾಡಿಲ್ಲ.',
  ta: 'இந்த நபர் பிளாக் செய்யப்படவில்லை.',
  te: 'ఈ వ్యక్తి బ్లాక్ చేయబడలేదు.',
};

// The texts of INDIA in the other app languages (English stays in INDIA itself).
const INDIA_TEXT = {
  region: { hi: 'भारत', kn: 'ಭಾರತ', ta: 'இந்தியா', te: 'భారతదేశం' },
  labels: [
    { hi: 'आपातकालीन', kn: 'ತುರ್ತು ಸಹಾಯ', ta: 'அவசர உதவி', te: 'అత్యవసర సహాయం' },
    { hi: 'साइबर क्राइम हेल्पलाइन', kn: 'ಸೈಬರ್ ಕ್ರೈಮ್ ಸಹಾಯವಾಣಿ', ta: 'சைபர் குற்ற உதவி எண்', te: 'సైబర్ క్రైమ్ హెల్ప్‌లైన్' },
  ],
  note: {
    hi: 'लॉन्च से पहले लीगल टीम इन नंबरों की पुष्टि करेगी।',
    kn: 'ಲಾಂಚ್‌ಗೆ ಮೊದಲು ಲೀಗಲ್ ತಂಡ ಈ ಸಂಖ್ಯೆಗಳನ್ನು ಖಚಿತಪಡಿಸಬೇಕು.',
    ta: 'அறிமுகத்துக்கு முன் இந்த எண்களை சட்டக் குழு உறுதிசெய்ய வேண்டும்.',
    te: 'లాంచ్‌కు ముందు లీగల్ టీమ్ ఈ నంబర్లను నిర్ధారించాలి.',
  },
};

/** INDIA in the language of the request (Accept-Language), English otherwise. */
const indiaFor = (req) => {
  const body = structuredClone(INDIA);
  body.region = lib.localized(req, { en: INDIA.region, ...INDIA_TEXT.region });
  body.helplines.forEach((h, i) => (h.label = lib.localized(req, { en: h.label, ...INDIA_TEXT.labels[i] })));
  body.note = lib.localized(req, { en: INDIA.note, ...INDIA_TEXT.note });
  return body;
};

const INDIA = {
  region: 'India',
  helplines: [
    { kind: 'EMERGENCY', label: 'Emergency', number: '112' },
    { kind: 'HELPLINE', label: 'Cyber crime helpline', number: '1930' },
  ],
  note: 'Numbers to be confirmed by Legal before launch.',
};

/** GET /v1/safety (Bearer auth): the emergency resources of the account country. */
async function getSafety(ctx) {
  await ready();
  const scenario = ctx.app.store.get().safety_resources;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const body = indiaFor(ctx.req);
  if (scenario === 'no_note') delete body.note;
  if (scenario === 'contract_error') delete body.helplines[1].number;
  return lib.json(200, body);
}

export const routes = [
  { method: 'GET', path: '/v1/blocks', keys: ['blocks_list'], handler: listBlocks },
  { method: 'POST', path: '/v1/blocks', keys: ['blocks_list', 'blocks_delete'], handler: createBlock },
  { method: 'DELETE', path: '/v1/blocks/:id', keys: ['blocks_delete'], handler: deleteBlock },
  { method: 'GET', path: '/v1/safety', keys: ['safety_resources'], handler: getSafety },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const isoUtc = (v) => typeof v === 'string' && v.endsWith('Z') && !Number.isNaN(Date.parse(v));

  await t.check('GET /v1/blocks, DELETE /v1/blocks/:id and GET /v1/safety without a bearer token -> 401', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/blocks'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('DELETE', '/v1/blocks/USR-2041'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/safety'), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('blocks_list=three -> 200 with three people, newest first', async () => {
    await t.resetMock();
    // A request under another value reseeds the list, so earlier unblocks do not leak in.
    await t.setState({ blocks_list: 'empty' });
    await t.call('GET', '/v1/blocks', auth);
    await t.setState({ blocks_list: 'three' });
    const res = await t.call('GET', '/v1/blocks', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json.items.map((b) => b.display_name), ['Rohan_K', 'Vikram', 'Kabir_07']);
    for (const b of res.json.items) {
      assert.deepEqual(Object.keys(b).sort(), ['avatar_url', 'blocked_at', 'display_name', 'user_id']);
      assert.ok(isoUtc(b.blocked_at), b.blocked_at);
    }
    const times = res.json.items.map((b) => Date.parse(b.blocked_at));
    assert.ok(times[0] > times[1] && times[1] > times[2], 'newest first');
  });
  await t.check('blocks_delete=ok -> 204, the person leaves the list; again -> 404 BLOCK_NOT_FOUND', async () => {
    const res = await t.call('DELETE', '/v1/blocks/USR-2041', auth);
    assert.equal(res.status, 204, res.text);
    const list = await t.call('GET', '/v1/blocks', auth);
    assert.deepEqual(list.json.items.map((b) => b.user_id), ['USR-2042', 'USR-2043']);
    t.assertError(await t.call('DELETE', '/v1/blocks/USR-2041', auth), 404, 'BLOCK_NOT_FOUND');
  });
  await t.check('blocks_list=empty -> 200 {"items":[]}', async () => {
    await t.setState({ blocks_list: 'empty' });
    const res = await t.call('GET', '/v1/blocks', auth);
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, { items: [], next_cursor: null });
  });
  await t.check('blocks_list=contract_error -> 200 with the first item missing display_name', async () => {
    await t.setState({ blocks_list: 'contract_error' });
    const res = await t.call('GET', '/v1/blocks', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json.items[0], 'display_name'), false);
  });
  await t.check('blocks_list=server_error and blocks_delete=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ blocks_list: 'server_error', blocks_delete: 'server_error' });
    t.assertError(await t.call('GET', '/v1/blocks', auth), 500, 'SERVER_ERROR');
    t.assertError(await t.call('DELETE', '/v1/blocks/USR-2042', auth), 500, 'SERVER_ERROR');
  });
  await t.check('blocks_list=drop and blocks_delete=drop -> connection destroyed', async () => {
    await t.setState({ blocks_list: 'drop', blocks_delete: 'drop' });
    await t.assertDropped('GET', '/v1/blocks', auth);
    await t.assertDropped('DELETE', '/v1/blocks/USR-2042', auth);
  });

  const expectedIndia = structuredClone(INDIA);
  await t.check('safety_resources=india -> 200 with region, helplines and note', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/safety', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, expectedIndia);
  });
  await t.check('safety_resources=india with Accept-Language: kn -> region, labels and note in Kannada', async () => {
    const res = await t.call('GET', '/v1/safety', { ...auth, headers: { 'Accept-Language': 'kn-IN,kn;q=0.9' } });
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.region, 'ಭಾರತ');
    assert.deepEqual(res.json.helplines.map((h) => h.label), ['ತುರ್ತು ಸಹಾಯ', 'ಸೈಬರ್ ಕ್ರೈಮ್ ಸಹಾಯವಾಣಿ']);
    assert.deepEqual(res.json.helplines.map((h) => h.number), ['112', '1930']);
  });
  await t.check('safety_resources=no_note -> 200 without note', async () => {
    await t.setState({ safety_resources: 'no_note' });
    const res = await t.call('GET', '/v1/safety', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json, 'note'), false);
    assert.deepEqual(res.json.helplines, expectedIndia.helplines);
  });
  await t.check('safety_resources=contract_error -> 200 with a helpline missing number', async () => {
    await t.setState({ safety_resources: 'contract_error' });
    const res = await t.call('GET', '/v1/safety', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json.helplines[1], 'number'), false);
  });
  await t.check('safety_resources=server_error -> 500; drop -> connection destroyed', async () => {
    await t.setState({ safety_resources: 'server_error' });
    t.assertError(await t.call('GET', '/v1/safety', auth), 500, 'SERVER_ERROR');
    await t.setState({ safety_resources: 'drop' });
    await t.assertDropped('GET', '/v1/safety', auth);
  });
  await t.check('blocks_list=slow, blocks_delete=slow and safety_resources=slow -> 3 s, then the normal answer', async () => {
    await t.resetMock();
    await t.setState({ blocks_list: 'empty' });
    await t.call('GET', '/v1/blocks', auth);
    await t.setState({ blocks_list: 'slow', blocks_delete: 'slow', safety_resources: 'slow' });
    const [list, del, safety] = await Promise.all([
      t.call('GET', '/v1/blocks', auth),
      t.call('DELETE', '/v1/blocks/USR-2043', auth),
      t.call('GET', '/v1/safety', auth),
    ]);
    for (const res of [list, del, safety]) assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
    assert.equal(list.status, 200, list.text);
    assert.equal(del.status, 204, del.text);
    assert.deepEqual(safety.json, expectedIndia);
  });
}
