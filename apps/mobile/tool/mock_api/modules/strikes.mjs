/**
 * Strikes and warnings (57 Strike Notice). DEVELOPMENT ONLY: this module serves sample data by
 * design and must never be imported by the app. Contract and scenarios: strikes.md.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// The helpers of server.mjs (`lib.json`, `lib.ApiError`, ...), loaded by `ready()` at the start of
// every handler. A static `import ... from '../server.mjs'` deadlocks `node server.mjs`: its
// top-level `await main()` is still pending while main() imports this module (exit code 13).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const HERE = path.dirname(fileURLToPath(import.meta.url));
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const EXPIRY_DAYS = 90; // PRD §8.6: strikes expire after 90 days by default (OPEN #24)

// The flagged content of strike_2_thumbnail: the picture the 57 golden test uses (the frame's
// own illustration), served by this mock so the app can load it like a CDN thumbnail.
const THUMBNAIL_PATH = '/__mock/strikes/thumbnail.png';
const THUMBNAIL_FILE = path.join(HERE, '..', '..', '..', 'test', 'fixtures', 'strike', 'flagged_thumbnail.png');

export const scenarios = {
  strikes_pending: {
    endpoint: 'GET /v1/strikes/pending',
    default: 'strike_1',
    values: {
      warning: '200, a warning without a penalty (57 Warning)',
      strike_1: '200, strike 1 of 3, less in search for 3 days (57 Strike-1)',
      strike_2_thumbnail: '200, strike 2 of 3 with a thumbnail of the flagged content (57 Strike-2-Thumbnail)',
      final_warning: '200, the final warning (57 Final-Warning)',
      none: '200 with strike null: nothing left to acknowledge, the app moves on',
      contract_error: '200 without the required violation field (57 error state)',
      slow: 'Waits 3 s, then answers like strike_1 (57 loading)',
      drop: 'Closes the connection without a response (57 error state)',
      server_error: '500 SERVER_ERROR (57 error state)',
    },
  },
  strikes_ack: {
    endpoint: 'POST /v1/strikes/:id/ack',
    default: 'ok',
    values: {
      ok: '200 with the next session (strike_pending false)',
      slow: 'Waits 3 s, then answers like ok (57 Acknowledging)',
      drop: 'Closes the connection without a response (error line on 57)',
      server_error: '500 SERVER_ERROR (error line on 57)',
    },
  },
};

/** The notice of each `strikes_pending` value. The call was 2 hours ago. */
function pendingStrike(kind, base) {
  const callAt = Date.now() - 2 * HOUR;
  const dates = {
    violation: 'INAPPROPRIATE_CONTENT',
    call_at: new Date(callAt).toISOString(),
    expires_at: new Date(callAt + EXPIRY_DAYS * DAY).toISOString(),
    thumbnail_url: null,
  };
  switch (kind) {
    case 'warning':
      return { id: 'STR-1000', level: 'WARNING', ...dates, consequence: { code: 'NONE' } };
    case 'strike_2_thumbnail':
      return {
        id: 'STR-1002',
        level: 'STRIKE',
        strike_number: 2,
        strike_limit: 3,
        ...dates,
        thumbnail_url: `${base}${THUMBNAIL_PATH}`,
        consequence: { code: 'VISIBILITY_REDUCED', days: 7 },
      };
    case 'final_warning':
      return { id: 'STR-1003', level: 'FINAL_WARNING', ...dates, consequence: { code: 'SUSPENSION_NEXT' } };
    case 'contract_error': {
      const { violation: _missing, ...broken } = pendingStrike('strike_1', base);
      return broken;
    }
    default: // strike_1, slow
      return {
        id: 'STR-1001',
        level: 'STRIKE',
        strike_number: 1,
        strike_limit: 3,
        ...dates,
        consequence: { code: 'SEARCH_REDUCED', days: 3 },
      };
  }
}

const KNOWN_IDS = new Set(['STR-1000', 'STR-1001', 'STR-1002', 'STR-1003']);

/** GET /v1/strikes/pending (Bearer auth): the oldest notice not acknowledged yet, or null. */
async function getPending(ctx) {
  await ready();
  const scenario = ctx.app.store.get().strikes_pending;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (scenario === 'none') return lib.json(200, { strike: null });
  return lib.json(200, { strike: pendingStrike(scenario, `http://${ctx.req.headers.host}`) });
}

/** POST /v1/strikes/:id/ack (Bearer auth): logs the acknowledgement, answers with the next session. */
async function acknowledge(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().strikes_ack);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (!KNOWN_IDS.has(ctx.params.id)) throw new lib.ApiError(404, 'STRIKE_NOT_FOUND', 'There is no notice with this ID.');
  return lib.json(200, { session: lib.sessionWith({ strike_pending: false }) });
}

/** GET /__mock/strikes/thumbnail.png (mock only, no auth): the flagged-content picture. */
async function getThumbnail(ctx) {
  await ready();
  let png;
  try {
    png = fs.readFileSync(THUMBNAIL_FILE);
  } catch {
    throw new lib.ApiError(404, 'NOT_FOUND', 'The thumbnail fixture test/fixtures/strike/flagged_thumbnail.png is missing.');
  }
  ctx.res.writeHead(200, {
    'Content-Type': 'image/png',
    'Content-Length': png.length,
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
  });
  ctx.res.end(png); // written here: the dispatcher skips a finished response
  return { status: 200 };
}

export const routes = [
  { method: 'GET', path: '/v1/strikes/pending', keys: ['strikes_pending'], handler: getPending },
  { method: 'POST', path: '/v1/strikes/:id/ack', keys: ['strikes_ack'], handler: acknowledge },
  { method: 'GET', path: THUMBNAIL_PATH, keys: [], handler: getThumbnail },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const isoUtc = (v) => typeof v === 'string' && v.endsWith('Z') && !Number.isNaN(Date.parse(v));
  const common = { violation: 'INAPPROPRIATE_CONTENT' };
  const expected = {
    warning: { id: 'STR-1000', level: 'WARNING', ...common, consequence: { code: 'NONE' } },
    strike_1: { id: 'STR-1001', level: 'STRIKE', strike_number: 1, strike_limit: 3, ...common, consequence: { code: 'SEARCH_REDUCED', days: 3 } },
    strike_2_thumbnail: { id: 'STR-1002', level: 'STRIKE', strike_number: 2, strike_limit: 3, ...common, consequence: { code: 'VISIBILITY_REDUCED', days: 7 } },
    final_warning: { id: 'STR-1003', level: 'FINAL_WARNING', ...common, consequence: { code: 'SUSPENSION_NEXT' } },
  };
  const thumbnailUrl = `${t.server.base}${THUMBNAIL_PATH}`;

  function assertStrike(strike, value) {
    const { call_at: callAt, expires_at: expiresAt, thumbnail_url: thumbnail, ...rest } = strike;
    assert.deepEqual(rest, expected[value]);
    assert.ok(isoUtc(callAt) && isoUtc(expiresAt), `dates must be ISO 8601 UTC: ${callAt}, ${expiresAt}`);
    assert.ok(Date.parse(callAt) < Date.now(), 'the call lies in the past');
    assert.equal(Date.parse(expiresAt) - Date.parse(callAt), EXPIRY_DAYS * DAY);
    assert.equal(thumbnail, value === 'strike_2_thumbnail' ? thumbnailUrl : null);
  }

  for (const value of Object.keys(expected)) {
    await t.check(`strikes_pending=${value} -> 200 with the ${value} notice`, async () => {
      await t.setState({ strikes_pending: value });
      const res = await t.call('GET', '/v1/strikes/pending', auth);
      assert.equal(res.status, 200, res.text);
      assert.deepEqual(Object.keys(res.json), ['strike']);
      assertStrike(res.json.strike, value);
    });
  }
  await t.check('strikes_pending=none -> 200 {"strike":null}', async () => {
    await t.setState({ strikes_pending: 'none' });
    const res = await t.call('GET', '/v1/strikes/pending', auth);
    assert.equal(res.status, 200);
    assert.deepEqual(res.json, { strike: null });
  });
  await t.check('strikes_pending=contract_error -> 200 without violation', async () => {
    await t.setState({ strikes_pending: 'contract_error' });
    const res = await t.call('GET', '/v1/strikes/pending', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json.strike, 'violation'), false);
    assert.equal(res.json.strike.id, 'STR-1001');
  });
  await t.check('strikes_pending=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ strikes_pending: 'server_error' });
    t.assertError(await t.call('GET', '/v1/strikes/pending', auth), 500, 'SERVER_ERROR');
  });
  await t.check('strikes_pending=drop -> connection destroyed with no response', async () => {
    await t.setState({ strikes_pending: 'drop' });
    await t.assertDropped('GET', '/v1/strikes/pending', auth);
  });
  await t.check('GET /v1/strikes/pending and POST /v1/strikes/:id/ack without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/strikes/pending'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/strikes/STR-1001/ack'), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('strikes_ack=ok -> 200 with the next session (strike_pending false)', async () => {
    await t.resetMock();
    const res = await t.call('POST', '/v1/strikes/STR-1001/ack', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, {
      session: { status: 'ACTIVE', role: 'USER', onboarding_step: 'DONE', legal_acceptance_required: false, strike_pending: false },
    });
  });
  await t.check('POST /v1/strikes/:id/ack with an unknown id -> 404 STRIKE_NOT_FOUND', async () => {
    t.assertError(await t.call('POST', '/v1/strikes/STR-9999/ack', auth), 404, 'STRIKE_NOT_FOUND');
  });
  await t.check('strikes_ack=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ strikes_ack: 'server_error' });
    t.assertError(await t.call('POST', '/v1/strikes/STR-1001/ack', auth), 500, 'SERVER_ERROR');
  });
  await t.check('strikes_ack=drop -> connection destroyed with no response', async () => {
    await t.setState({ strikes_ack: 'drop' });
    await t.assertDropped('POST', '/v1/strikes/STR-1001/ack', auth);
  });
  await t.check('strikes_pending=slow and strikes_ack=slow -> 3 s, then like strike_1 and ok', async () => {
    await t.setState({ strikes_pending: 'slow', strikes_ack: 'slow' });
    const [pending, ack] = await Promise.all([
      t.call('GET', '/v1/strikes/pending', auth),
      t.call('POST', '/v1/strikes/STR-1001/ack', auth),
    ]);
    for (const res of [pending, ack]) {
      assert.equal(res.status, 200, res.text);
      assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
    }
    assertStrike(pending.json.strike, 'strike_1');
    assert.equal(ack.json.session.strike_pending, false);
  });
  await t.check(`GET ${THUMBNAIL_PATH} -> 200 image/png`, async () => {
    const res = await fetch(thumbnailUrl);
    assert.equal(res.status, 200);
    assert.equal(res.headers.get('content-type'), 'image/png');
    const bytes = Buffer.from(await res.arrayBuffer());
    assert.deepEqual([...bytes.subarray(0, 8)], [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  });
}
