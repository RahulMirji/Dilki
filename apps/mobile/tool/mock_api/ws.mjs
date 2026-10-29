/**
 * The app WebSocket of the mock (`architecture.md` §7.4). DEVELOPMENT ONLY. Node built-ins only:
 * a minimal RFC 6455 server for text frames, enough for the app's `web_socket_channel` client.
 *
 * Connect `ws://<host>/ws`, send `{"type":"auth","token":"..."}` first (any non-empty token),
 * then `{"type":"ping"}` every 15 s. Modules push events with `publish(type, payload)`; every
 * authenticated socket gets them in the §7.4 envelope `{id, type, seq, ts, payload}`.
 */
import crypto from 'node:crypto';

const GUID = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11';
const sockets = new Set();
let seq = 0;

/** Encodes one unmasked server text frame. */
function frame(text, opcode = 0x1) {
  const body = Buffer.from(text);
  const len = body.length;
  const head = len < 126 ? Buffer.from([0x80 | opcode, len]) : len < 65536 ? Buffer.alloc(4) : Buffer.alloc(10);
  if (len >= 126 && len < 65536) {
    head[0] = 0x80 | opcode;
    head[1] = 126;
    head.writeUInt16BE(len, 2);
  } else if (len >= 65536) {
    head[0] = 0x80 | opcode;
    head[1] = 127;
    head.writeBigUInt64BE(BigInt(len), 2);
  }
  return Buffer.concat([head, body]);
}

/** Splits masked client frames out of `buf`; returns the frames and the unread rest. */
function readFrames(buf) {
  const out = [];
  let at = 0;
  while (buf.length - at >= 2) {
    const opcode = buf[at] & 0x0f;
    const masked = (buf[at + 1] & 0x80) !== 0;
    let len = buf[at + 1] & 0x7f;
    let p = at + 2;
    if (len === 126) {
      if (buf.length - p < 2) break;
      len = buf.readUInt16BE(p);
      p += 2;
    } else if (len === 127) {
      if (buf.length - p < 8) break;
      len = Number(buf.readBigUInt64BE(p));
      p += 8;
    }
    const maskLen = masked ? 4 : 0;
    if (buf.length - p < maskLen + len) break;
    const mask = masked ? buf.subarray(p, p + 4) : null;
    p += maskLen;
    const data = Buffer.from(buf.subarray(p, p + len));
    if (mask) for (let i = 0; i < data.length; i++) data[i] ^= mask[i % 4];
    out.push({ opcode, data });
    at = p + len;
  }
  return { frames: out, rest: buf.subarray(at) };
}

function send(socket, type, payload) {
  seq += 1;
  const envelope = { id: crypto.randomUUID(), type, seq, ts: new Date().toISOString(), payload };
  if (!socket.destroyed) socket.write(frame(JSON.stringify(envelope)));
}

/** Sends a server event to every authenticated socket. */
export function publish(type, payload) {
  for (const s of sockets) if (s.authed) send(s.socket, type, payload);
}

/** Number of authenticated sockets (smoke checks). */
export const connectedSockets = () => [...sockets].filter((s) => s.authed).length;

/** Answers the HTTP upgrade of `/ws`; any other upgrade is refused. */
export function handleUpgrade(req, socket, log = () => {}) {
  const key = req.headers['sec-websocket-key'];
  const path = (req.url ?? '').split('?')[0].replace(/\/+$/, '');
  if (path !== '/ws' || typeof key !== 'string' || (req.headers.upgrade ?? '').toLowerCase() !== 'websocket') {
    socket.end('HTTP/1.1 400 Bad Request\r\nConnection: close\r\n\r\n');
    return;
  }
  const accept = crypto.createHash('sha1').update(key + GUID).digest('base64');
  socket.write(
    'HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n' +
      `Sec-WebSocket-Accept: ${accept}\r\n\r\n`,
  );
  const entry = { socket, authed: false };
  sockets.add(entry);
  log('WS   /ws connected');
  // The first frame must authenticate within 10 s (§7.4: the server replies auth.ok or closes).
  const authTimer = setTimeout(() => entry.authed || socket.end(frame('', 0x8)), 10_000);
  let pending = Buffer.alloc(0);
  socket.on('data', (chunk) => {
    const { frames, rest } = readFrames(Buffer.concat([pending, chunk]));
    pending = rest;
    for (const f of frames) {
      if (f.opcode === 0x8) return socket.end(frame('', 0x8));
      if (f.opcode === 0x9) {
        socket.write(frame(f.data.toString(), 0xa));
        continue;
      }
      if (f.opcode !== 0x1) continue;
      let msg;
      try {
        msg = JSON.parse(f.data.toString());
      } catch {
        continue;
      }
      if (!entry.authed) {
        if (msg?.type !== 'auth' || typeof msg.token !== 'string' || msg.token.length === 0) {
          return socket.end(frame('', 0x8));
        }
        entry.authed = true;
        clearTimeout(authTimer);
        send(socket, 'auth.ok', {});
      } else if (msg?.type === 'ping') {
        send(socket, 'pong', {});
      }
    }
  });
  const drop = () => {
    clearTimeout(authTimer);
    sockets.delete(entry);
  };
  socket.on('close', drop);
  socket.on('error', drop);
}

/** Closes every socket (server stop and /__mock/reset). */
export function closeAllSockets() {
  for (const s of sockets) s.socket.destroy();
  sockets.clear();
}
