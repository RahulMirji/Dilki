/**
 * The app shell (00 bottom bar, 00.1 side drawer). DEVELOPMENT ONLY: this module serves sample data
 * by design and must never be imported by the app. Contract and scenarios: shell.md.
 */
import { balanceOf } from './hosts.mjs';

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

// The same accounts as settings.mjs, so the drawer, 40 and 24 agree.
const USER = { nickname: 'Aarav', public_id: '4821930', unread_chats: 2 }; // two chats with unread messages (chats.mjs)
const HOST = { nickname: 'Priya', public_id: '5930214', unread_chats: 1 };
const HOST_EARNINGS = 12400; // diamonds, as GET /v1/host/withdrawals/options says
const HOST_SESSIONS = new Set(['host', 'suspended_host']);

export const scenarios = {
  shell_summary: {
    endpoint: 'GET /v1/shell/summary',
    default: 'ok',
    values: {
      ok: '200 for the account the Session scenario names: a user (Aarav, 2 unread chats) or a host (Priya, 12,400 earnings)',
      approved_host_user: '200, a user who is also an approved host: is_approved_host true (00.1 Approved-Host-User-Drawer)',
      long_nickname: '200 with a 20-character nickname (00.1 Long-Nickname)',
      no_unread: '200 with unread_chats 0 (no badge on Messages)',
      many_unread: '200 with unread_chats 120 (the Messages badge overflows)',
      contract_error: '200 without public_id (the drawer shows no account)',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response',
      server_error: '500 SERVER_ERROR',
    },
  },
};

/** GET /v1/shell/summary (Bearer auth): what the bottom bar and the drawer show about the account. */
async function getSummary(ctx) {
  await ready();
  const state = ctx.app.store.get();
  const scenario = state.shell_summary;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const host = HOST_SESSIONS.has(state.session) || state.settings_profile === 'host';
  const who = host ? HOST : USER;
  const body = {
    nickname: who.nickname,
    public_id: who.public_id,
    avatar_url: host ? `http://${ctx.req.headers.host}/__mock/calls/photo/priya` : null,
    diamond_balance: balanceOf(ctx),
    available_earnings: host || scenario === 'approved_host_user' ? HOST_EARNINGS : null,
    is_approved_host: host || scenario === 'approved_host_user',
    unread_chats: who.unread_chats,
  };
  if (scenario === 'long_nickname') body.nickname = 'Aarav_Krishnamurthy2'; // 20 characters, the nickname limit
  if (scenario === 'no_unread') body.unread_chats = 0;
  if (scenario === 'many_unread') body.unread_chats = 120;
  if (scenario === 'contract_error') delete body.public_id;
  return lib.json(200, body);
}

export const routes = [
  { method: 'GET', path: '/v1/shell/summary', keys: ['shell_summary', 'session', 'wallet_store'], handler: getSummary },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const KEYS = ['nickname', 'public_id', 'avatar_url', 'diamond_balance', 'available_earnings', 'is_approved_host', 'unread_chats'];

  await t.check('GET /v1/shell/summary without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/shell/summary'), 401, 'AUTH_UNAUTHENTICATED');
  });

  await t.check('shell_summary=ok -> a user: Aarav, 1250 diamonds, no earnings, 2 unread chats', async () => {
    const res = await t.call('GET', '/v1/shell/summary', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(Object.keys(res.json), KEYS);
    assert.deepEqual(res.json, {
      nickname: 'Aarav',
      public_id: '4821930',
      avatar_url: null,
      diamond_balance: 1250,
      available_earnings: null,
      is_approved_host: false,
      unread_chats: 2,
    });
  });

  await t.check('session=host -> Priya, with her photo, 12,400 earnings and 1 unread chat', async () => {
    await t.setState({ session: 'host' });
    const res = await t.call('GET', '/v1/shell/summary', auth);
    assert.equal(res.json.nickname, 'Priya');
    assert.equal(res.json.public_id, '5930214');
    assert.match(res.json.avatar_url, /\/__mock\/calls\/photo\/priya$/);
    assert.deepEqual([res.json.available_earnings, res.json.is_approved_host, res.json.unread_chats], [12400, true, 1]);
  });

  await t.check('shell_summary variants', async () => {
    await t.resetMock();
    await t.setState({ shell_summary: 'approved_host_user' });
    const approved = (await t.call('GET', '/v1/shell/summary', auth)).json;
    assert.deepEqual([approved.nickname, approved.is_approved_host, approved.available_earnings], ['Aarav', true, 12400]);
    await t.setState({ shell_summary: 'long_nickname' });
    assert.equal([...(await t.call('GET', '/v1/shell/summary', auth)).json.nickname].length, 20);
    await t.setState({ shell_summary: 'no_unread' });
    assert.equal((await t.call('GET', '/v1/shell/summary', auth)).json.unread_chats, 0);
    await t.setState({ shell_summary: 'many_unread' });
    assert.equal((await t.call('GET', '/v1/shell/summary', auth)).json.unread_chats, 120);
    await t.setState({ shell_summary: 'contract_error' });
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/shell/summary', auth)).json, 'public_id'), false);
  });

  await t.check('the shell balance follows the Store scenario', async () => {
    await t.resetMock();
    await t.setState({ wallet_store: 'balance_five_digit' });
    assert.equal((await t.call('GET', '/v1/shell/summary', auth)).json.diamond_balance, 12480);
  });

  await t.check('shell_summary=server_error / drop / slow', async () => {
    await t.resetMock();
    await t.setState({ shell_summary: 'server_error' });
    t.assertError(await t.call('GET', '/v1/shell/summary', auth), 500, 'SERVER_ERROR');
    await t.setState({ shell_summary: 'drop' });
    await t.assertDropped('GET', '/v1/shell/summary', auth);
    await t.setState({ shell_summary: 'slow' });
    const slow = await t.call('GET', '/v1/shell/summary', auth);
    assert.equal(slow.status, 200);
    assert.ok(slow.ms >= 2900 && slow.ms < 6000, `took ${Math.round(slow.ms)} ms`);
  });
}
