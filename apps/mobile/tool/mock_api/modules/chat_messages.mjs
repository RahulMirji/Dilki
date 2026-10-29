/**
 * Chat messages (28 Chat Conversation). DEVELOPMENT ONLY: this module serves sample data by design and must never be
 * imported by the app. Contract and scenarios: chat_messages.md.
 */

let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  msg_thread: {
    endpoint: 'GET /v1/chats/:id/messages, PATCH /v1/chats/:id',
    default: 'default',
    values: {
      default: '200, Priya online, five messages today, 3 of 10 free messages used, balance 120 (28 Default)',
      empty: '200, no messages yet, 0 of 10 used (28 Empty-Thread)',
      masked: '200, the third message has a phone number redacted to XXXXXXXX (28 Contact-Masked)',
      long: '200, three long messages that wrap (28 Long-Message)',
      hindi: '200, three Hindi messages (28 Hindi)',
      quota_used: '200 like default with 10 of 10 used, 3 diamonds per message (28 Quota-Used-Up)',
      balance_low: '200 like quota_used with balance 2 (28 Balance-Too-Low)',
      request_pending: '200, one sent message and state REQUEST_PENDING (28 Request-Pending)',
      host_not_accepting: '200 like default with state HOST_NOT_ACCEPTING (28 Host-Not-Accepting)',
      blocked: '200 like default with state BLOCKED and a block id (28 Blocked-User)',
      host_view: '200, the host side: peer Rohan_K, viewer_role HOST, no quota (28 Host-View)',
      paged: '200, two pages: the newest five, then two older from yesterday',
      contract_error: '200 with a message without created_at (28 load error)',
      slow: 'Waits 3 s, then answers like default (28 loading)',
      drop: 'Closes the connection without a response (28 load error)',
      server_error: '500 SERVER_ERROR (28 load error)',
    },
  },
  msg_send: {
    endpoint: 'POST /v1/chats/:id/messages',
    default: 'ok',
    values: {
      ok: '201, the message as SENT; the same client_msg_id answers the stored message again',
      masked: '201, digits in the text come back redacted to XXXXXXXX with masked true',
      insufficient_balance: '402 CHAT_INSUFFICIENT_BALANCE (28 Failed)',
      host_not_accepting: '409 CHAT_HOST_NOT_ACCEPTING',
      blocked: '403 CHAT_BLOCKED',
      slow: 'Waits 3 s, then answers like ok (28 Sending)',
      drop: 'Closes the connection without a response (28 Failed, or queued while offline)',
      server_error: '500 SERVER_ERROR (28 Failed)',
    },
  },
  msg_blocks: {
    endpoint: 'POST /v1/blocks, DELETE /v1/blocks/:id',
    default: 'ok',
    values: {
      ok: '201 with the block id; DELETE 204',
      server_error: '500 SERVER_ERROR (28 toast)',
    },
  },
};

const TODAY = '2026-10-20';
const at = (day, hh, mm) => `${day}T${String(hh).padStart(2, '0')}:${String(mm).padStart(2, '0')}:00Z`;
const msg = (id, fromMe, text, minute, status = 'READ', day = TODAY, extra = {}) => ({
  id,
  client_msg_id: fromMe ? `c-${id}` : null,
  from_me: fromMe,
  text,
  created_at: at(day, 9, minute),
  status,
  masked: false,
  ...extra,
});

const DEFAULT = [
  msg('M-1', false, 'Hi! Thanks for following me', 1),
  msg('M-2', true, 'Hey Priya, how are you?', 2),
  msg('M-3', false, 'I am good! Just finished a long day.', 3),
  msg('M-4', false, 'What about you?', 4),
  msg('M-5', true, 'Pretty relaxed. Want to call later tonight?', 5, 'DELIVERED'),
];
const OLDER = [
  msg('M-0a', false, 'Hello!', 1, 'READ', '2026-10-19'),
  msg('M-0b', true, 'Hi there', 2, 'READ', '2026-10-19'),
];
const THREADS = {
  empty: [],
  masked: [DEFAULT[0], DEFAULT[1], msg('M-3', false, 'My number is XXXXXXXX, message me there', 3, 'READ', TODAY, { masked: true })],
  long: [
    msg('M-1', false, 'Long words and links wrap inside the bubble: frndu.app/help/calls-and-billing', 1),
    msg('M-2', true, 'And then a long message about my whole day, from the morning walk to the late dinner with my cousins.', 2),
    msg('M-3', false, 'Wow, that is a long one!', 3),
  ],
  hindi: [
    msg('M-1', false, 'नमस्ते! आप कैसे हैं?', 1),
    msg('M-2', true, 'मैं ठीक हूँ, धन्यवाद!', 2),
    msg('M-3', false, 'आज रात बात करें?', 3),
  ],
  request_pending: [msg('M-1', true, 'Hi Priya! Loved your intro.', 1, 'SENT')],
  host_view: [msg('M-1', false, 'Thanks for the call! Talk tomorrow?', 1), msg('M-2', true, 'Sure, see you at 9!', 2)],
};
const USED = { empty: 0, request_pending: 1, quota_used: 10, balance_low: 10 };
const STATE = { request_pending: 'REQUEST_PENDING', host_not_accepting: 'HOST_NOT_ACCEPTING', blocked: 'BLOCKED' };
const PAGE_CURSOR = 'msg-page-2';

// Per mock run: messages sent, mutes and clears, keyed by thread. Reset when msg_thread changes.
let sent = new Map();
let muted = new Set();
let cleared = new Set();
let stateFor = null;

function freshFor(scenario) {
  if (stateFor !== scenario) {
    sent = new Map();
    muted = new Set();
    cleared = new Set();
    stateFor = scenario;
  }
}

function chatBody(id, scenario) {
  const host = scenario === 'host_view';
  const own = sent.get(id) ?? [];
  const chat = {
    id,
    peer: host
      ? { id: 'U-7', name: 'Rohan_K', online: true, photo_url: null }
      : { id: 'H-1', name: 'Priya', online: true, photo_url: null },
    viewer_role: host ? 'HOST' : 'USER',
    state: STATE[scenario] ?? (own.length > 0 && scenario === 'empty' ? 'REQUEST_PENDING' : 'OPEN'),
    muted: muted.has(id),
  };
  if (chat.state === 'BLOCKED') chat.block_id = 'B-1';
  if (!host) {
    chat.quota = { free_limit: 10, free_used: Math.min(10, (USED[scenario] ?? 3) + own.length), price_per_message: 3 };
    chat.balance = scenario === 'balance_low' ? 2 : 120;
  }
  return chat;
}

async function threadScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().msg_thread;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (!/^[A-Za-z0-9-]{1,40}$/.test(ctx.params.id)) throw new lib.ApiError(404, 'NOT_FOUND', 'No such chat.');
  freshFor(scenario);
  return scenario;
}

/** GET /v1/chats/:id/messages?cursor= (Bearer auth): the newest page, oldest first. */
async function listMessages(ctx) {
  const scenario = await threadScenario(ctx);
  const id = ctx.params.id;
  const cursor = ctx.query.get('cursor');
  if (cursor !== null && (scenario !== 'paged' || cursor !== PAGE_CURSOR)) throw lib.errors.badRequest('Unknown cursor.');
  if (cursor === PAGE_CURSOR) return lib.json(200, { chat: chatBody(id, scenario), items: OLDER, next_cursor: null });
  const base = cleared.has(id) ? [] : structuredClone(THREADS[scenario] ?? DEFAULT);
  const items = [...base, ...(sent.get(id) ?? [])];
  if (scenario === 'contract_error' && items.length > 0) delete items[0].created_at;
  return lib.json(200, {
    chat: chatBody(id, scenario),
    items,
    next_cursor: scenario === 'paged' ? PAGE_CURSOR : null,
  });
}

/** POST /v1/chats/:id/messages {client_msg_id, text} (Bearer auth). Dedupes on client_msg_id. */
async function sendMessage(ctx) {
  await ready();
  const scenario = ctx.app.store.get().msg_send;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const thread = ctx.app.store.get().msg_thread;
  freshFor(thread);
  const { client_msg_id: key, text } = lib.bodyObject(ctx.body);
  if (typeof key !== 'string' || key.length === 0 || key.length > 64) throw lib.errors.badRequest('client_msg_id is required.');
  if (typeof text !== 'string' || text.trim().length === 0 || text.length > 1000) {
    throw lib.errors.badRequest('text must be 1 to 1000 characters.');
  }
  if (scenario === 'insufficient_balance') throw new lib.ApiError(402, 'CHAT_INSUFFICIENT_BALANCE', 'Not enough diamonds.');
  if (scenario === 'host_not_accepting') throw new lib.ApiError(409, 'CHAT_HOST_NOT_ACCEPTING', 'This host is not accepting messages.');
  if (scenario === 'blocked') throw new lib.ApiError(403, 'CHAT_BLOCKED', 'You cannot message this person.');
  const id = ctx.params.id;
  const own = sent.get(id) ?? [];
  let message = own.find((m) => m.client_msg_id === key);
  if (!message) {
    const masked = scenario === 'masked' && /\d{6,}/.test(text.replace(/[\s-]/g, ''));
    message = {
      id: `M-S${own.length + 1}`,
      client_msg_id: key,
      from_me: true,
      text: masked ? text.replace(/\+?\d[\d\s-]{5,}\d/g, 'XXXXXXXX') : text.trim(),
      created_at: at(TODAY, 10, own.length),
      status: 'SENT',
      masked,
    };
    sent.set(id, [...own, message]);
  }
  return lib.json(201, { message, chat: chatBody(id, thread) });
}

/** PATCH /v1/chats/:id {mute} or {clear: true} (Bearer auth). */
async function patchChat(ctx) {
  const scenario = await threadScenario(ctx);
  const id = ctx.params.id;
  const body = lib.bodyObject(ctx.body);
  if (body.clear === true) {
    cleared.add(id);
    sent.delete(id);
    return lib.json(200, { chat: chatBody(id, scenario) });
  }
  if (!['1h', '8h', '1w', 'always', 'off'].includes(body.mute)) {
    throw lib.errors.badRequest('Send mute (1h, 8h, 1w, always or off) or clear: true.');
  }
  if (body.mute === 'off') muted.delete(id);
  else muted.add(id);
  return lib.json(200, { chat: chatBody(id, scenario) });
}

async function blocksScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().msg_blocks;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

/** POST /v1/blocks {user_id} (Bearer auth). */
async function createBlock(ctx) {
  await blocksScenario(ctx);
  const userId = lib.bodyObject(ctx.body).user_id;
  if (typeof userId !== 'string' || userId.length === 0) throw lib.errors.badRequest('user_id is required.');
  return lib.json(201, { block: { id: `B-${userId}`, user_id: userId } });
}

/** DELETE /v1/blocks/:id (Bearer auth). */
async function deleteBlock(ctx) {
  await blocksScenario(ctx);
  return lib.noContent();
}

export const routes = [
  { method: 'GET', path: '/v1/chats/:id/messages', keys: ['msg_thread'], handler: listMessages },
  { method: 'POST', path: '/v1/chats/:id/messages', keys: ['msg_send', 'msg_thread'], handler: sendMessage },
  { method: 'PATCH', path: '/v1/chats/:id', keys: ['msg_thread'], handler: patchChat },
  { method: 'POST', path: '/v1/blocks', keys: ['msg_blocks'], handler: createBlock },
  { method: 'DELETE', path: '/v1/blocks/:id', keys: ['msg_blocks'], handler: deleteBlock },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const path = '/v1/chats/C-1/messages';

  await t.check('msg_thread=default -> Priya, five messages, 3 of 10 used, balance 120', async () => {
    await t.resetMock();
    const res = await t.call('GET', path, auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.chat.peer.name, 'Priya');
    assert.equal(res.json.chat.state, 'OPEN');
    assert.deepEqual(res.json.chat.quota, { free_limit: 10, free_used: 3, price_per_message: 3 });
    assert.equal(res.json.chat.balance, 120);
    assert.equal(res.json.items.length, 5);
    assert.equal(res.json.items[4].status, 'DELIVERED');
    assert.equal(res.json.next_cursor, null);
  });
  await t.check('msg_thread states: pending, not accepting, blocked with a block id, host view without quota', async () => {
    for (const [value, state] of Object.entries(STATE)) {
      await t.setState({ msg_thread: value });
      assert.equal((await t.call('GET', path, auth)).json.chat.state, state);
    }
    await t.setState({ msg_thread: 'blocked' });
    assert.equal((await t.call('GET', path, auth)).json.chat.block_id, 'B-1');
    await t.setState({ msg_thread: 'host_view' });
    const host = (await t.call('GET', path, auth)).json.chat;
    assert.equal(host.viewer_role, 'HOST');
    assert.equal(host.quota, undefined);
  });
  await t.check('msg_thread quota_used / balance_low / masked', async () => {
    await t.setState({ msg_thread: 'quota_used' });
    assert.equal((await t.call('GET', path, auth)).json.chat.quota.free_used, 10);
    await t.setState({ msg_thread: 'balance_low' });
    assert.equal((await t.call('GET', path, auth)).json.chat.balance, 2);
    await t.setState({ msg_thread: 'masked' });
    const m = (await t.call('GET', path, auth)).json.items[2];
    assert.equal(m.masked, true);
    assert.ok(m.text.includes('XXXXXXXX'));
  });
  await t.check('msg_thread=paged -> a cursor, then two older messages; an unknown cursor -> 400', async () => {
    await t.setState({ msg_thread: 'paged' });
    const first = await t.call('GET', path, auth);
    assert.equal(first.json.next_cursor, 'msg-page-2');
    const older = await t.call('GET', `${path}?cursor=msg-page-2`, auth);
    assert.deepEqual(older.json.items.map((m) => m.id), ['M-0a', 'M-0b']);
    t.assertError(await t.call('GET', `${path}?cursor=x`, auth), 400, 'BAD_REQUEST');
  });
  await t.check('msg_thread=contract_error -> a message without created_at; server_error -> 500; drop', async () => {
    await t.setState({ msg_thread: 'contract_error' });
    assert.equal((await t.call('GET', path, auth)).json.items[0].created_at, undefined);
    await t.setState({ msg_thread: 'server_error' });
    t.assertError(await t.call('GET', path, auth), 500, 'SERVER_ERROR');
    await t.setState({ msg_thread: 'drop' });
    await t.assertDropped('GET', path, auth);
  });
  await t.check('msg_send=ok -> 201 SENT, quota counts it; the same client_msg_id is deduped', async () => {
    await t.resetMock();
    const body = { client_msg_id: 'k-1', text: 'Sounds great, 9 pm?' };
    const first = await t.call('POST', path, { ...auth, body });
    assert.equal(first.status, 201, first.text);
    assert.equal(first.json.message.status, 'SENT');
    assert.equal(first.json.chat.quota.free_used, 4);
    const again = await t.call('POST', path, { ...auth, body });
    assert.equal(again.json.message.id, first.json.message.id);
    assert.equal((await t.call('GET', path, auth)).json.items.length, 6);
  });
  await t.check('msg_send validation: no client_msg_id or blank text -> 400', async () => {
    await t.resetMock();
    t.assertError(await t.call('POST', path, { ...auth, body: { text: 'hi' } }), 400, 'BAD_REQUEST');
    t.assertError(await t.call('POST', path, { ...auth, body: { client_msg_id: 'k', text: '  ' } }), 400, 'BAD_REQUEST');
  });
  await t.check('msg_send=masked -> digits redacted to XXXXXXXX', async () => {
    await t.setState({ msg_send: 'masked' });
    const res = await t.call('POST', path, { ...auth, body: { client_msg_id: 'k-2', text: 'Call me on 98765 43210' } });
    assert.equal(res.json.message.masked, true);
    assert.equal(res.json.message.text, 'Call me on XXXXXXXX');
  });
  await t.check('msg_send errors: 402, 409, 403, 500, drop', async () => {
    const body = { client_msg_id: 'k-3', text: 'hi' };
    await t.setState({ msg_send: 'insufficient_balance' });
    t.assertError(await t.call('POST', path, { ...auth, body }), 402, 'CHAT_INSUFFICIENT_BALANCE');
    await t.setState({ msg_send: 'host_not_accepting' });
    t.assertError(await t.call('POST', path, { ...auth, body }), 409, 'CHAT_HOST_NOT_ACCEPTING');
    await t.setState({ msg_send: 'blocked' });
    t.assertError(await t.call('POST', path, { ...auth, body }), 403, 'CHAT_BLOCKED');
    await t.setState({ msg_send: 'server_error' });
    t.assertError(await t.call('POST', path, { ...auth, body }), 500, 'SERVER_ERROR');
    await t.setState({ msg_send: 'drop' });
    await t.assertDropped('POST', path, { ...auth, body });
  });
  await t.check('PATCH /v1/chats/:id mute, then clear empties the thread; a bad body -> 400', async () => {
    await t.resetMock();
    const mute = await t.call('PATCH', '/v1/chats/C-1', { ...auth, body: { mute: '8h' } });
    assert.equal(mute.status, 200, mute.text);
    assert.equal(mute.json.chat.muted, true);
    assert.equal((await t.call('PATCH', '/v1/chats/C-1', { ...auth, body: { clear: true } })).status, 200);
    assert.deepEqual((await t.call('GET', path, auth)).json.items, []);
    t.assertError(await t.call('PATCH', '/v1/chats/C-1', { ...auth, body: { mute: 'year' } }), 400, 'BAD_REQUEST');
  });
  await t.check('msg_blocks=ok -> POST 201 with an id, DELETE 204; server_error -> 500', async () => {
    await t.resetMock();
    const res = await t.call('POST', '/v1/blocks', { ...auth, body: { user_id: 'H-1' } });
    assert.equal(res.status, 201, res.text);
    assert.equal(res.json.block.id, 'B-H-1');
    assert.equal((await t.call('DELETE', '/v1/blocks/B-H-1', auth)).status, 204);
    t.assertError(await t.call('POST', '/v1/blocks', { ...auth, body: {} }), 400, 'BAD_REQUEST');
    await t.setState({ msg_blocks: 'server_error' });
    t.assertError(await t.call('POST', '/v1/blocks', { ...auth, body: { user_id: 'H-1' } }), 500, 'SERVER_ERROR');
  });
  await t.check('chat messages without a token -> 401', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', path), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/blocks', { body: { user_id: 'H-1' } }), 401, 'AUTH_UNAUTHENTICATED');
  });
}
