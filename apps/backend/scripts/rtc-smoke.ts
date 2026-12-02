import { createServer, type IncomingMessage, type ServerResponse } from 'node:http';
import { createHash, randomBytes, randomUUID, timingSafeEqual } from 'node:crypto';
import { mkdir, readFile, writeFile, chmod } from 'node:fs/promises';
import { createReadStream } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { AccessToken, RoomServiceClient, TrackSource } from 'livekit-server-sdk';
import { backendRoot, loadEnvironment } from '../src/platform/config/environment.js';

interface SmokeRuntime {
  lanIp: string;
  apiUrl: string;
  publicUrl: string;
  apiKey: string;
  apiSecret: string;
}

export interface SmokeOptions extends SmokeRuntime {
  host: string;
  port: number;
  now?: () => number;
  ttlMs?: number;
  apkPath?: string;
  rooms: {
    createRoom(options: { name: string; maxParticipants: number; emptyTimeout: number }): Promise<unknown>;
    deleteRoom(name: string): Promise<unknown>;
    listParticipants(name: string): Promise<Array<{ identity: string; tracks: Array<{ type: number }> }>>;
  };
}

const digest = (value: string) => createHash('sha256').update(value).digest();

/** Owner-run, expiring network probe. This is never registered in the product API. */
export async function startRtcSmoke(options: SmokeOptions) {
  const now = options.now ?? Date.now;
  const expiresAt = now() + (options.ttlMs ?? 30 * 60_000);
  const room = `rtc_smoke_${randomUUID()}`;
  const participants = ['A', 'B'].map((label) => ({
    label,
    identity: `probe-${label.toLowerCase()}`,
    code: randomBytes(18).toString('base64url'),
    attempts: 0,
    window: now(),
  }));
  let ended = false;
  let closing: Promise<void> | undefined;
  const failures = new Map<string, { count: number; until: number }>();
  await options.rooms.createRoom({ name: room, maxParticipants: 2, emptyTimeout: 1800 });

  const send = (response: ServerResponse, status: number, body: unknown) => {
    response.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' });
    response.end(JSON.stringify(body));
  };
  const server = createServer((request: IncomingMessage, response) => {
    void (async () => {
      if (request.url === '/apk' && request.method === 'GET' && options.apkPath && now() < expiresAt) {
        response.writeHead(200, { 'Content-Type': 'application/vnd.android.package-archive',
          'Content-Disposition': 'attachment; filename="dilki-rtc-check.apk"', 'Cache-Control': 'no-store' });
        const file = createReadStream(options.apkPath);
        file.on('error', () => response.destroy());
        response.on('close', () => file.destroy());
        file.pipe(response);
        return;
      }
      if (request.url === '/health' && request.method === 'GET') {
        send(response, 200, { status: ended ? 'ended' : 'ready', expires_at: new Date(expiresAt).toISOString() });
        return;
      }
      if (request.method !== 'POST' || !['/join', '/status', '/end'].includes(request.url ?? '')) {
        send(response, 404, { error: 'NOT_FOUND' });
        return;
      }
      if (now() >= expiresAt || ended) {
        send(response, 410, { error: 'PROBE_ENDED' });
        return;
      }
      const address = request.socket.remoteAddress ?? 'unknown';
      let failed = failures.get(address);
      if (failed && failed.until <= now()) {
        failures.delete(address);
        failed = undefined;
      }
      if (failed && failed.count >= 12) {
        send(response, 429, { error: 'RATE_LIMITED' });
        return;
      }
      const auth = request.headers.authorization;
      const code = typeof auth === 'string' && auth.startsWith('Bearer ') && auth.length < 128 ? auth.slice(7) : '';
      const hash = digest(code);
      const participant = participants.find((candidate) => timingSafeEqual(digest(candidate.code), hash));
      if (!participant) {
        if (failures.size >= 128 && !failures.has(address)) failures.delete(failures.keys().next().value!);
        failures.set(address, { count: (failed?.count ?? 0) + 1, until: failed?.until ?? now() + 60_000 });
        send(response, 401, { error: 'INVALID_PAIRING_CODE' });
        return;
      }
      if (request.url === '/join') {
        if (participant.window + 60_000 <= now()) {
          participant.window = now();
          participant.attempts = 0;
        }
        if (++participant.attempts > 6) {
          send(response, 429, { error: 'RATE_LIMITED' });
          return;
        }
        const ttl = Math.min(90, Math.max(1, Math.floor((expiresAt - now()) / 1000)));
        const token = new AccessToken(options.apiKey, options.apiSecret, { identity: participant.identity, ttl });
        token.addGrant({ roomJoin: true, room, canSubscribe: true, canPublish: true,
          canPublishSources: [TrackSource.MICROPHONE], canPublishData: false });
        send(response, 200, { url: options.publicUrl, token: await token.toJwt(), identity: participant.identity,
          room, expires_at: new Date(now() + ttl * 1000).toISOString() });
      } else if (request.url === '/status') {
        const connected = await options.rooms.listParticipants(room);
        send(response, 200, { participants: connected.map((p) => ({ identity: p.identity, audio_tracks: p.tracks.filter((t) => t.type === 0).length })) });
      } else {
        ended = true;
        await options.rooms.deleteRoom(room);
        send(response, 200, { status: 'ended' });
      }
    })().catch(() => {
      if (!response.headersSent) send(response, 503, { error: 'RTC_UNAVAILABLE' });
      else response.end();
    });
  });
  server.requestTimeout = 5000;
  server.headersTimeout = 5000;
  server.maxHeadersCount = 20;
  try {
    await new Promise<void>((done, reject) => {
      server.once('error', reject);
      server.listen(options.port, options.host, () => { server.off('error', reject); done(); });
    });
  } catch (error) {
    await options.rooms.deleteRoom(room).catch(() => {});
    throw error;
  }
  const stop = () => (closing ??= (async () => {
    clearTimeout(expiry);
    ended = true;
    server.closeAllConnections();
    await new Promise<void>((done) => server.close(() => done()));
    await options.rooms.deleteRoom(room).catch(() => {});
  })());
  const expiry = setTimeout(() => void stop(), Math.max(1, expiresAt - now()));
  return { server, room, participants, expiresAt, stop };
}

async function main() {
  const env = loadEnvironment();
  if (!['local', 'test'].includes(env.appEnv)) throw new Error('RTC probe requires local/test');
  const stateDirectory = resolve(backendRoot, '../../.local/voice');
  const runtime = JSON.parse(await readFile(resolve(stateDirectory, 'runtime.json'), 'utf8')) as SmokeRuntime;
  const rooms = new RoomServiceClient(runtime.apiUrl, runtime.apiKey, runtime.apiSecret);
  const probe = await startRtcSmoke({ ...runtime, rooms, host: runtime.lanIp, port: 8091,
    apkPath: resolve(stateDirectory, 'dilki-rtc-check.apk') });
  await mkdir(stateDirectory, { recursive: true, mode: 0o700 });
  const pairingFile = resolve(stateDirectory, 'pairing.json');
  await writeFile(pairingFile, JSON.stringify({ url: `http://${runtime.lanIp}:8091`,
    expires_at: new Date(probe.expiresAt).toISOString(),
    phones: probe.participants.map(({ label, code }) => ({ phone: label, code })),
  }, null, 2) + '\n', { mode: 0o600 });
  await chmod(pairingFile, 0o600);
  console.log(`RTC probe ready at http://${runtime.lanIp}:8091; private pairing codes: ${pairingFile}`);
  console.log('Expires in 30 minutes. No product calls, account data or wallet writes are involved.');
  for (const signal of ['SIGINT', 'SIGTERM'] as const) process.once(signal, () => { void probe.stop(); });
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  void main().catch(() => {
    console.error('RTC probe failed. Check local/test configuration and the LiveKit service.');
    process.exitCode = 1;
  });
}
