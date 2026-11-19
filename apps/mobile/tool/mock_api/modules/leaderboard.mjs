/**
 * Host leaderboard (69 Host Leaderboard, the Leaderboard tab of the host bar). DEVELOPMENT ONLY:
 * this module serves sample data by design and must never be imported by the app. Contract and
 * scenarios: leaderboard.md.
 */

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  host_leaderboard: {
    endpoint: 'GET /v1/host/leaderboard',
    default: 'ok',
    values: {
      ok: "200, today's top 10; the host is #14 with 380 diamonds, 120 short of #10 (69 Default)",
      in_top: '200, the host is #2 in the top 10 (69 In-Top)',
      empty: '200, nobody has earned today yet: no entries, me.rank null (69 Empty)',
      server_error: '500 SERVER_ERROR (69 Error)',
    },
  },
};

// The photos are the mock's existing pictures (`/__mock/calls/photo/:name`, `/__mock/hosts/photo/:name`);
// a null photo shows the initial.
const TOP = [
  ['HST-1042', 'Priya', 'calls/photo/priya', 2340],
  ['HST-2210', 'Ananya', 'hosts/photo/ananya', 1980],
  ['HST-0871', 'Kavya', 'hosts/photo/priya_alt', 1725],
  ['HST-3305', 'Meera', 'hosts/photo/ananya_alt', 1410],
  ['HST-1190', 'Sneha', null, 1205],
  ['HST-4021', 'Divya', null, 980],
  ['HST-0563', 'Riya', null, 860],
  ['HST-2788', 'Pooja', null, 720],
  ['HST-3914', 'Isha', null, 610],
  ['HST-1517', 'Neha', null, 500],
];

/** The signed-in host when it is in the top 10 (`in_top`). */
const ME_IN_TOP = ['HST-7777', 'Aditi', 'calls/photo/priya', 2100];

function body(ctx, scenario) {
  const origin = `http://${ctx.req.headers.host}`;
  const rows = scenario === 'in_top' ? [TOP[0], ME_IN_TOP, ...TOP.slice(1, 9)] : TOP;
  const entries = rows.map(([id, name, photo, diamonds], i) => ({
    rank: i + 1,
    host_id: id,
    name,
    photo_url: photo ? `${origin}/__mock/${photo}` : null,
    diamonds,
  }));
  if (scenario === 'empty') return { period: 'TODAY', entries: [], me: { rank: null, diamonds: 0, to_next: null } };
  if (scenario === 'in_top') return { period: 'TODAY', entries, me: { rank: 2, diamonds: ME_IN_TOP[3], to_next: TOP[0][3] - ME_IN_TOP[3] } };
  return { period: 'TODAY', entries, me: { rank: 14, diamonds: 380, to_next: 120 } };
}

/** GET /v1/host/leaderboard (Bearer auth). */
async function getLeaderboard(ctx) {
  await ready();
  const scenario = ctx.app.store.get().host_leaderboard;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return lib.json(200, body(ctx, scenario));
}

export const routes = [{ method: 'GET', path: '/v1/host/leaderboard', keys: ['host_leaderboard'], handler: getLeaderboard }];

/** No in-memory state: the answer depends on the scenario only. */
export function reset() {}

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const path = '/v1/host/leaderboard';

  await t.check('host_leaderboard=ok -> 200, ranks 1-10 by diamonds, me #14 120 short', async () => {
    await t.resetMock();
    const res = await t.call('GET', path, auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.period, 'TODAY');
    assert.deepEqual(res.json.entries.map((e) => e.rank), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    const diamonds = res.json.entries.map((e) => e.diamonds);
    assert.deepEqual(diamonds, [...diamonds].sort((a, b) => b - a));
    assert.deepEqual(Object.keys(res.json.entries[0]), ['rank', 'host_id', 'name', 'photo_url', 'diamonds']);
    assert.match(res.json.entries[0].photo_url, /\/__mock\/calls\/photo\/priya$/);
    assert.deepEqual(res.json.me, { rank: 14, diamonds: 380, to_next: 120 });
    assert.equal(res.json.entries[9].diamonds - res.json.me.diamonds, res.json.me.to_next);
  });
  await t.check('host_leaderboard=ok -> the first photo loads', async () => {
    await t.resetMock();
    const res = await t.call('GET', path, auth);
    const photo = await t.call('GET', new URL(res.json.entries[0].photo_url).pathname);
    assert.equal(photo.status, 200);
  });
  await t.check('host_leaderboard=in_top -> 200, me #2 and the second entry', async () => {
    await t.setState({ host_leaderboard: 'in_top' });
    const res = await t.call('GET', path, auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.entries.length, 10);
    assert.equal(res.json.me.rank, 2);
    assert.equal(res.json.entries[1].diamonds, res.json.me.diamonds);
  });
  await t.check('host_leaderboard=empty -> 200, no entries, me.rank null', async () => {
    await t.setState({ host_leaderboard: 'empty' });
    const res = await t.call('GET', path, auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json.entries, []);
    assert.equal(res.json.me.rank, null);
  });
  await t.check('host_leaderboard=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ host_leaderboard: 'server_error' });
    t.assertError(await t.call('GET', path, auth), 500, 'SERVER_ERROR');
  });
  await t.check('host leaderboard without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', path), 401, 'AUTH_UNAUTHENTICATED');
  });
}
