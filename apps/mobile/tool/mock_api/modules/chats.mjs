/**
 * Conversations, message requests and system notices (27 Chat List). DEVELOPMENT ONLY: this module
 * serves sample data by design and must never be imported by the app. Contract and scenarios: chats.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler. A static import
// deadlocks `node server.mjs` (its top-level `await main()` is pending while main() imports this).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const MINUTE = 60 * 1000;
const HOUR = 60 * MINUTE;
const DAY = 24 * HOUR;
const PAGE = 6;
const CURSOR = 'chats-page-2';
const NOTICE_CURSOR = 'notices-page-2';
const EXPIRY_DAYS = 7;

export const scenarios = {
  chat_list: {
    endpoint: 'GET /v1/chats',
    default: 'list',
    values: {
      list: '200, eight conversations with hosts in two pages (27 Chats)',
      host: '200, four conversations with users, one page (27 Host-Chats)',
      empty: '200 with no conversations (27 Chats-Empty; with q: Search-No-Results)',
      contract_error: '200 with a conversation without peer (27 error state)',
      slow: 'Waits 3 s, then answers like list (27 Loading)',
      drop: 'Closes the connection without a response (27 Offline with the saved copy, else the error state)',
      server_error: '500 SERVER_ERROR (27 error state)',
    },
  },
  chat_update: {
    endpoint: 'PATCH /v1/chats/:id, DELETE /v1/chats/:id',
    default: 'ok',
    values: {
      ok: '204: muted, unmuted or deleted',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response (the row goes back, toast)',
      server_error: '500 SERVER_ERROR (the row goes back, toast)',
    },
  },
  chat_requests: {
    endpoint: 'GET /v1/host/chat-requests',
    default: 'list',
    values: {
      list: '200, three requests (27 Host-Requests)',
      empty: '200 with no requests (27 Requests-Empty)',
      contract_error: '200 without expiry_days (Requests error state)',
      slow: 'Waits 3 s, then answers like list (Requests loading)',
      drop: 'Closes the connection without a response (Requests error state)',
      server_error: '500 SERVER_ERROR (Requests error state)',
    },
  },
  chat_request_action: {
    endpoint: 'POST /v1/host/chat-requests/:id/accept, POST /v1/host/chat-requests/:id/decline',
    default: 'ok',
    values: {
      ok: 'accept: 200 {"chat_id"}; decline: 204',
      gone: '404 CHAT_REQUEST_NOT_FOUND: the request expired or was withdrawn (toast)',
      slow: 'Waits 3 s, then answers like ok (the card buttons stay disabled)',
      drop: 'Closes the connection without a response (toast)',
      server_error: '500 SERVER_ERROR (toast)',
    },
  },
  chat_notices: {
    endpoint: 'GET /v1/notices',
    default: 'list',
    values: {
      list: '200, three notices in two pages (27 System-Notices)',
      empty: '200 with no notices (27 Notices-Empty)',
      contract_error: '200 with a notice of an unknown kind (Notices error state)',
      slow: 'Waits 3 s, then answers like list (Notices loading)',
      drop: 'Closes the connection without a response (Notices error state)',
      server_error: '500 SERVER_ERROR (Notices error state)',
    },
  },
};

const iso = (msAgo) => new Date(Date.now() - msAgo).toISOString();

function chat(id, name, verified, msAgo, text, { unread = 0, typing = false, muted = false } = {}) {
  return {
    id,
    peer: { id: `p_${id}`, name, photo_url: null, verified },
    last_message: { text, at: iso(msAgo) },
    unread_count: unread,
    typing,
    muted,
  };
}

function userChats() {
  return [
    chat('chat_1', 'Priya', true, 2 * MINUTE, 'See you tonight at 9?', { unread: 2 }),
    chat('chat_2', 'Ananya', true, 90 * MINUTE, 'That was such a fun call, thanks!'),
    chat('chat_3', 'Meera', true, DAY, 'Hi', { typing: true }),
    chat('chat_4', 'Sana', true, 2 * DAY, 'Haha yes, Kannada movies are the best', { unread: 1 }),
    chat('chat_5', 'Kavya', true, 2 * DAY + 6 * HOUR, 'Good night'),
    chat('chat_6', 'Riya', true, 3 * DAY, 'Okay, talk soon'),
    chat('chat_7', 'Divya', false, 9 * DAY, 'Thank you!', { muted: true }),
    { ...chat('chat_8', 'Nisha', true, 0, ''), last_message: null },
  ];
}

function hostChats() {
  return [
    chat('chat_h1', 'Rohan_K', false, 5 * MINUTE, 'Thanks for the call! Talk tomorrow?', { unread: 1 }),
    chat('chat_h2', 'Vikram', false, 45 * MINUTE, 'Haha, that was fun'),
    chat('chat_h3', 'Arjun.S', false, DAY, 'Good night'),
    chat('chat_h4', 'Kabir_07', false, 2 * DAY, 'See you soon'),
  ];
}

function requests() {
  const user = (id, name) => ({ id, name, photo_url: null, verified: false });
  return [
    { id: 'req_1', user: user('u_1', 'Rohan_K'), recharged_tier: 5000, new_user: false, preview: 'Hi Priya, can we talk about XXXXXXXX…', created_at: iso(10 * MINUTE) },
    { id: 'req_2', user: user('u_2', 'Vikram'), recharged_tier: 1000, new_user: false, preview: 'Hello! Loved your intro audio.', created_at: iso(HOUR) },
    { id: 'req_3', user: user('u_3', 'Arjun.S'), recharged_tier: null, new_user: true, preview: 'Hey, are you free for a call?', created_at: iso(DAY) },
  ];
}

function notices() {
  return [
    { id: 'ntc_1', kind: 'RECHARGE', title: 'Recharge successful', body: '+550 diamonds were added to your wallet, including a 50 bonus.', created_at: iso(HOUR) },
    { id: 'ntc_2', kind: 'SAFETY', title: 'Safety reminder', body: 'Never share your phone number, OTPs or money with anyone on Frndu.', created_at: iso(2 * DAY) },
    { id: 'ntc_3', kind: 'ANNOUNCEMENT', title: 'Video calls are here', body: 'You can now video call verified hosts.', created_at: iso(12 * DAY) },
  ];
}

const KNOWN_REQUESTS = new Set(['req_1', 'req_2', 'req_3']);
const knownChats = () => new Set([...userChats(), ...hostChats()].map((c) => c.id));

async function guard(ctx, key) {
  await ready();
  const scenario = ctx.app.store.get()[key];
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return scenario;
}

/** GET /v1/chats?q=&cursor= (Bearer auth): newest first; q matches the name or the last message. */
async function listChats(ctx) {
  const scenario = await guard(ctx, 'chat_list');
  const q = (ctx.query.get('q') ?? '').trim().toLowerCase();
  const cursor = ctx.query.get('cursor');
  if (cursor !== null && cursor !== CURSOR) throw lib.errors.badRequest('Unknown cursor.');
  if (scenario === 'empty') return lib.json(200, { items: [], next_cursor: null });
  if (scenario === 'contract_error') {
    const { peer: _missing, ...broken } = userChats()[0];
    return lib.json(200, { items: [broken], next_cursor: null });
  }
  const all = (scenario === 'host' ? hostChats() : userChats()).filter(
    (c) => q === '' || c.peer.name.toLowerCase().includes(q) || (c.last_message?.text ?? '').toLowerCase().includes(q),
  );
  const start = cursor === null ? 0 : PAGE;
  return lib.json(200, { items: all.slice(start, start + PAGE), next_cursor: all.length > start + PAGE ? CURSOR : null });
}

/** PATCH /v1/chats/:id {"muted": bool} (Bearer auth). */
async function updateChat(ctx) {
  await guard(ctx, 'chat_update');
  const body = lib.bodyObject(ctx.body);
  if (typeof body.muted !== 'boolean') throw lib.errors.badRequest('muted must be true or false.');
  if (!knownChats().has(ctx.params.id)) throw new lib.ApiError(404, 'CHAT_NOT_FOUND', 'There is no conversation with this ID.');
  return lib.noContent();
}

/** DELETE /v1/chats/:id (Bearer auth): removes the conversation from this account's list. */
async function deleteChat(ctx) {
  await guard(ctx, 'chat_update');
  if (!knownChats().has(ctx.params.id)) throw new lib.ApiError(404, 'CHAT_NOT_FOUND', 'There is no conversation with this ID.');
  return lib.noContent();
}

/** GET /v1/host/chat-requests (Bearer auth). */
async function listRequests(ctx) {
  const scenario = await guard(ctx, 'chat_requests');
  if (scenario === 'empty') return lib.json(200, { items: [], expiry_days: EXPIRY_DAYS });
  if (scenario === 'contract_error') return lib.json(200, { items: requests() });
  return lib.json(200, { items: requests(), expiry_days: EXPIRY_DAYS });
}

async function requestAction(ctx) {
  const scenario = await guard(ctx, 'chat_request_action');
  if (scenario === 'gone' || !KNOWN_REQUESTS.has(ctx.params.id)) {
    throw new lib.ApiError(404, 'CHAT_REQUEST_NOT_FOUND', 'This request has expired or was withdrawn.');
  }
}

/** POST /v1/host/chat-requests/:id/accept (Bearer auth): opens the conversation. */
async function acceptRequest(ctx) {
  await requestAction(ctx);
  return lib.json(200, { chat_id: `chat_from_${ctx.params.id}` });
}

/** POST /v1/host/chat-requests/:id/decline (Bearer auth): the sender is not told. */
async function declineRequest(ctx) {
  await requestAction(ctx);
  return lib.noContent();
}

/** GET /v1/notices?cursor= (Bearer auth): newest first, two per page. */
async function listNotices(ctx) {
  const scenario = await guard(ctx, 'chat_notices');
  const cursor = ctx.query.get('cursor');
  if (cursor !== null && cursor !== NOTICE_CURSOR) throw lib.errors.badRequest('Unknown cursor.');
  if (scenario === 'empty') return lib.json(200, { items: [], next_cursor: null });
  if (scenario === 'contract_error') return lib.json(200, { items: [{ ...notices()[0], kind: 'PROMO' }], next_cursor: null });
  const all = notices();
  return cursor === null
    ? lib.json(200, { items: all.slice(0, 2), next_cursor: NOTICE_CURSOR })
    : lib.json(200, { items: all.slice(2), next_cursor: null });
}

export const routes = [
  { method: 'GET', path: '/v1/chats', keys: ['chat_list'], handler: listChats },
  { method: 'PATCH', path: '/v1/chats/:id', keys: ['chat_update'], handler: updateChat },
  { method: 'DELETE', path: '/v1/chats/:id', keys: ['chat_update'], handler: deleteChat },
  { method: 'GET', path: '/v1/host/chat-requests', keys: ['chat_requests'], handler: listRequests },
  { method: 'POST', path: '/v1/host/chat-requests/:id/accept', keys: ['chat_request_action'], handler: acceptRequest },
  { method: 'POST', path: '/v1/host/chat-requests/:id/decline', keys: ['chat_request_action'], handler: declineRequest },
  { method: 'GET', path: '/v1/notices', keys: ['chat_notices'], handler: listNotices },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const isoUtc = (v) => typeof v === 'string' && v.endsWith('Z') && !Number.isNaN(Date.parse(v));

  await t.check('chats endpoints without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/chats'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('PATCH', '/v1/chats/chat_1', { body: { muted: true } }), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('DELETE', '/v1/chats/chat_1'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/host/chat-requests'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/host/chat-requests/req_1/accept'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/host/chat-requests/req_1/decline'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/notices'), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('chat_list=list -> six conversations and a cursor, then the last two', async () => {
    await t.resetMock();
    const first = await t.call('GET', '/v1/chats', auth);
    assert.equal(first.status, 200, first.text);
    assert.equal(first.json.items.length, 6);
    assert.equal(first.json.next_cursor, CURSOR);
    const row = first.json.items[0];
    assert.deepEqual(Object.keys(row), ['id', 'peer', 'last_message', 'unread_count', 'typing', 'muted']);
    assert.deepEqual(row.peer, { id: 'p_chat_1', name: 'Priya', photo_url: null, verified: true });
    assert.ok(isoUtc(row.last_message.at));
    const second = await t.call('GET', `/v1/chats?cursor=${CURSOR}`, auth);
    assert.equal(second.json.items.length, 2);
    assert.equal(second.json.next_cursor, null);
    assert.equal(second.json.items[1].last_message, null);
  });
  await t.check('chat_list q filters by name or message text', async () => {
    const byName = await t.call('GET', '/v1/chats?q=pri', auth);
    assert.deepEqual(byName.json.items.map((c) => c.id), ['chat_1']);
    const byText = await t.call('GET', '/v1/chats?q=kannada', auth);
    assert.deepEqual(byText.json.items.map((c) => c.id), ['chat_4']);
    const none = await t.call('GET', '/v1/chats?q=zxq', auth);
    assert.deepEqual(none.json, { items: [], next_cursor: null });
  });
  await t.check('GET /v1/chats with an unknown cursor -> 400 BAD_REQUEST', async () => {
    t.assertError(await t.call('GET', '/v1/chats?cursor=nope', auth), 400, 'BAD_REQUEST');
  });
  await t.check('chat_list=host -> four conversations with users', async () => {
    await t.setState({ chat_list: 'host' });
    const res = await t.call('GET', '/v1/chats', auth);
    assert.equal(res.json.items.length, 4);
    assert.equal(res.json.next_cursor, null);
    assert.ok(res.json.items.every((c) => c.peer.verified === false));
  });
  await t.check('chat_list=empty and contract_error', async () => {
    await t.setState({ chat_list: 'empty' });
    assert.deepEqual((await t.call('GET', '/v1/chats', auth)).json, { items: [], next_cursor: null });
    await t.setState({ chat_list: 'contract_error' });
    const broken = await t.call('GET', '/v1/chats', auth);
    assert.equal(broken.status, 200);
    assert.equal(Object.hasOwn(broken.json.items[0], 'peer'), false);
  });
  await t.check('chat_update=ok -> PATCH and DELETE 204; unknown id 404; bad body 400', async () => {
    await t.resetMock();
    assert.equal((await t.call('PATCH', '/v1/chats/chat_1', { ...auth, body: { muted: true } })).status, 204);
    assert.equal((await t.call('DELETE', '/v1/chats/chat_2', auth)).status, 204);
    t.assertError(await t.call('PATCH', '/v1/chats/chat_1', { ...auth, body: { muted: 'yes' } }), 400, 'BAD_REQUEST');
    t.assertError(await t.call('PATCH', '/v1/chats/nope', { ...auth, body: { muted: true } }), 404, 'CHAT_NOT_FOUND');
    t.assertError(await t.call('DELETE', '/v1/chats/nope', auth), 404, 'CHAT_NOT_FOUND');
  });
  await t.check('chat_requests=list -> three requests and expiry_days 7; empty; contract_error', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/host/chat-requests', auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.expiry_days, EXPIRY_DAYS);
    assert.deepEqual(res.json.items.map((r) => [r.id, r.recharged_tier, r.new_user]), [
      ['req_1', 5000, false],
      ['req_2', 1000, false],
      ['req_3', null, true],
    ]);
    assert.ok(res.json.items.every((r) => isoUtc(r.created_at)));
    await t.setState({ chat_requests: 'empty' });
    assert.deepEqual((await t.call('GET', '/v1/host/chat-requests', auth)).json, { items: [], expiry_days: EXPIRY_DAYS });
    await t.setState({ chat_requests: 'contract_error' });
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/host/chat-requests', auth)).json, 'expiry_days'), false);
  });
  await t.check('chat_request_action=ok -> accept 200 {chat_id}, decline 204; unknown id 404', async () => {
    await t.resetMock();
    const accept = await t.call('POST', '/v1/host/chat-requests/req_1/accept', auth);
    assert.equal(accept.status, 200, accept.text);
    assert.deepEqual(accept.json, { chat_id: 'chat_from_req_1' });
    assert.equal((await t.call('POST', '/v1/host/chat-requests/req_2/decline', auth)).status, 204);
    t.assertError(await t.call('POST', '/v1/host/chat-requests/nope/accept', auth), 404, 'CHAT_REQUEST_NOT_FOUND');
  });
  await t.check('chat_request_action=gone -> 404 CHAT_REQUEST_NOT_FOUND', async () => {
    await t.setState({ chat_request_action: 'gone' });
    t.assertError(await t.call('POST', '/v1/host/chat-requests/req_1/accept', auth), 404, 'CHAT_REQUEST_NOT_FOUND');
    t.assertError(await t.call('POST', '/v1/host/chat-requests/req_1/decline', auth), 404, 'CHAT_REQUEST_NOT_FOUND');
  });
  await t.check('chat_notices=list -> two notices and a cursor, then one; empty; contract_error', async () => {
    await t.resetMock();
    const first = await t.call('GET', '/v1/notices', auth);
    assert.equal(first.status, 200, first.text);
    assert.deepEqual(first.json.items.map((n) => n.kind), ['RECHARGE', 'SAFETY']);
    assert.equal(first.json.next_cursor, NOTICE_CURSOR);
    const second = await t.call('GET', `/v1/notices?cursor=${NOTICE_CURSOR}`, auth);
    assert.deepEqual(second.json.items.map((n) => n.id), ['ntc_3']);
    assert.equal(second.json.next_cursor, null);
    await t.setState({ chat_notices: 'empty' });
    assert.deepEqual((await t.call('GET', '/v1/notices', auth)).json, { items: [], next_cursor: null });
    await t.setState({ chat_notices: 'contract_error' });
    assert.equal((await t.call('GET', '/v1/notices', auth)).json.items[0].kind, 'PROMO');
  });
  await t.check('chats scenarios server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ chat_list: 'server_error', chat_update: 'server_error', chat_requests: 'server_error', chat_request_action: 'server_error', chat_notices: 'server_error' });
    t.assertError(await t.call('GET', '/v1/chats', auth), 500, 'SERVER_ERROR');
    t.assertError(await t.call('DELETE', '/v1/chats/chat_1', auth), 500, 'SERVER_ERROR');
    t.assertError(await t.call('GET', '/v1/host/chat-requests', auth), 500, 'SERVER_ERROR');
    t.assertError(await t.call('POST', '/v1/host/chat-requests/req_1/accept', auth), 500, 'SERVER_ERROR');
    t.assertError(await t.call('GET', '/v1/notices', auth), 500, 'SERVER_ERROR');
  });
  await t.check('chats scenarios drop -> connection destroyed with no response', async () => {
    await t.setState({ chat_list: 'drop', chat_update: 'drop', chat_requests: 'drop', chat_request_action: 'drop', chat_notices: 'drop' });
    await t.assertDropped('GET', '/v1/chats', auth);
    await t.assertDropped('PATCH', '/v1/chats/chat_1', { ...auth, body: { muted: true } });
    await t.assertDropped('GET', '/v1/host/chat-requests', auth);
    await t.assertDropped('POST', '/v1/host/chat-requests/req_1/decline', auth);
    await t.assertDropped('GET', '/v1/notices', auth);
  });
  await t.check('chats scenarios slow -> 3 s, then the normal answer', async () => {
    await t.setState({ chat_list: 'slow', chat_update: 'slow', chat_requests: 'slow', chat_request_action: 'slow', chat_notices: 'slow' });
    const all = await Promise.all([
      t.call('GET', '/v1/chats', auth),
      t.call('DELETE', '/v1/chats/chat_1', auth),
      t.call('GET', '/v1/host/chat-requests', auth),
      t.call('POST', '/v1/host/chat-requests/req_1/accept', auth),
      t.call('GET', '/v1/notices', auth),
    ]);
    assert.deepEqual(all.map((r) => r.status), [200, 204, 200, 200, 200]);
    for (const res of all) assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
    assert.equal(all[0].json.items.length, 6);
  });
}
