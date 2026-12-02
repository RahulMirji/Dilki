import { test } from 'node:test';
import assert from 'node:assert/strict';
import { jwtVerify } from 'jose';
import { startRtcSmoke } from '../scripts/rtc-smoke.js';

async function fixture() {
  let now = Date.now();
  const deleted: string[] = [];
  const probe = await startRtcSmoke({
    host: '127.0.0.1', port: 0, lanIp: '127.0.0.1',
    apiUrl: 'http://127.0.0.1:7880', publicUrl: 'ws://192.168.0.2:7880',
    apiKey: 'probe-key', apiSecret: 'a'.repeat(64), now: () => now,
    rooms: {
      createRoom: async (options) => { assert.equal(options.maxParticipants, 2); },
      deleteRoom: async (room) => { deleted.push(room); },
      listParticipants: async () => [{ identity: 'probe-a', tracks: [{ type: 0 }] }],
    },
  });
  const address = probe.server.address();
  assert(address && typeof address !== 'string');
  const url = `http://127.0.0.1:${address.port}`;
  const post = (path: string, code?: string) => fetch(url + path, {
    method: 'POST', headers: code ? { Authorization: `Bearer ${code}` } : {},
  });
  return { ...probe, deleted, post, advance: (milliseconds: number) => { now += milliseconds; } };
}

test('RTC probe requires pairing and issues distinct, short-lived microphone-only room tokens', async (t) => {
  const probe = await fixture();
  t.after(probe.stop);
  assert.equal((await probe.post('/join')).status, 401);
  assert.equal((await probe.post('/join', 'not-a-code')).status, 401);
  const identities = [];
  for (const phone of probe.participants) {
    const response = await probe.post('/join', phone.code);
    assert.equal(response.status, 200);
    assert.equal(response.headers.get('cache-control'), 'no-store');
    const data = await response.json() as { token: string; identity: string; room: string };
    const { payload } = await jwtVerify(data.token, new TextEncoder().encode('a'.repeat(64)));
    const grant = payload.video as Record<string, unknown>;
    assert.equal(payload.sub, phone.identity);
    assert.equal(grant.room, probe.room);
    assert.deepEqual(grant.canPublishSources, ['microphone']);
    assert.equal(grant.canPublishData, false);
    assert.equal(grant.roomAdmin, undefined);
    assert(Number(payload.exp) - Number(payload.nbf) <= 90);
    identities.push(data.identity);
  }
  assert.equal(new Set(identities).size, 2);
});

test('RTC probe bounds join attempts and refuses ended or expired probes', async (t) => {
  const probe = await fixture();
  t.after(probe.stop);
  const code = probe.participants[0].code;
  for (let i = 0; i < 6; i++) assert.equal((await probe.post('/join', code)).status, 200);
  assert.equal((await probe.post('/join', code)).status, 429);
  probe.advance(60_001);
  assert.equal((await probe.post('/join', code)).status, 200);
  assert.equal((await probe.post('/end', code)).status, 200);
  assert.deepEqual(probe.deleted, [probe.room]);
  assert.equal((await probe.post('/join', code)).status, 410);

  const expired = await fixture();
  t.after(expired.stop);
  expired.advance(31 * 60_000);
  assert.equal((await expired.post('/join', expired.participants[0].code)).status, 410);
});

test('RTC probe rate-limits invalid pairing attempts and cleans the room on shutdown', async () => {
  const probe = await fixture();
  try {
    for (let i = 0; i < 12; i++) assert.equal((await probe.post('/join', 'incorrect')).status, 401);
    assert.equal((await probe.post('/join', 'incorrect')).status, 429);
    probe.advance(60_001);
    const response = await probe.post('/status', probe.participants[0].code);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { participants: [{ identity: 'probe-a', audio_tracks: 1 }] });
  } finally {
    await probe.stop();
  }
  assert.deepEqual(probe.deleted, [probe.room]);
});
