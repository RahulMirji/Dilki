/**
 * Uploads (architecture.md §9.2 and §11): sign, PUT the bytes to storage, complete, poll.
 * DEVELOPMENT ONLY: sample behaviour for the app, never shipped. Contract and scenarios in uploads.md.
 *
 * Used by 06 Basic Profile (purpose AVATAR), 06A Live Photo (purpose LIVE_PHOTO) and 39 Report Sheet
 * (purpose REPORT_EVIDENCE).
 * The signed URL points at this server (`/mock-storage/uploads/:id`), standing in for the storage
 * bucket; it carries no API token, exactly like a signed GCS or S3 URL.
 */
import crypto from 'node:crypto';

// The helpers of server.mjs (`lib.json`, `lib.ApiError`, ...), loaded by `ready()` at the start of
// every handler. A static `import ... from '../server.mjs'` deadlocks `node server.mjs`: its
// top-level `await main()` is still pending while main() imports this module, and the module would
// wait for server.mjs to finish evaluating (exit code 13, "unsettled top-level await").
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const MAX_UPLOAD_BYTES = 10 * 1024 * 1024; // largest object the signed URL accepts
const SIGNED_URL_TTL = 600; // seconds (`expires_in`)
const PROCESSING_MS = 1200; // how long the moderation scan takes before READY or REJECTED
const KEEP_UPLOADS = 50; // older uploads are forgotten so the mock never grows without bound
const PURPOSES = new Set(['AVATAR', 'LIVE_PHOTO', 'REPORT_EVIDENCE', 'KYC_DOCUMENT']);
/** The first bytes of each content type: the scan refuses a body that is not what was signed (§14). */
const MAGIC = { 'image/jpeg': [0xff, 0xd8, 0xff] };
const CONTENT_TYPES = new Set(['image/jpeg']);

/** upload_id -> { purpose, contentType, size, bytes, completedAt, outcome } */
const uploads = new Map();

export const scenarios = {
  uploads: {
    endpoint: 'POST /v1/uploads/sign, PUT /mock-storage/uploads/:id, POST /v1/uploads/:id/complete, GET /v1/uploads/:id',
    default: 'ok',
    values: {
      ok: 'Signs, stores the bytes, PROCESSING for 1.2 s after complete, then READY with a url',
      rejected: 'Same as ok, but the scan ends REJECTED (reject_reason MODERATION)',
      slow: 'Every uploads call waits 3 s, then answers like ok',
      drop: 'Every uploads call closes the connection without a response',
      server_error: 'Every uploads call answers 500 SERVER_ERROR',
    },
  },
};

/** The upload with this id, for other modules (profile.mjs checks avatar_upload_id). */
export function findUpload(id) {
  const upload = uploads.get(id);
  return upload ? { ...upload, status: statusOf(upload) } : null;
}

function statusOf(upload) {
  if (upload.completedAt === null) return null;
  if (Date.now() - upload.completedAt < PROCESSING_MS) return 'PROCESSING';
  return upload.outcome;
}

function remember(id, upload) {
  uploads.set(id, upload);
  while (uploads.size > KEEP_UPLOADS) uploads.delete(uploads.keys().next().value);
}

const notFound = () => new lib.ApiError(404, 'UPLOAD_NOT_FOUND', 'There is no upload with this id.');

function requireBearer(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

function uploadOf(ctx) {
  const upload = uploads.get(ctx.params.id);
  if (!upload) throw notFound();
  return upload;
}

/** The status object of POST /complete and GET /uploads/:id. */
function statusBody(ctx, id, upload) {
  const status = statusOf(upload);
  const body = { upload_id: id, status };
  if (status === 'READY') body.url = `http://${ctx.req.headers.host}/mock-storage/uploads/${id}`;
  if (status === 'REJECTED') body.reject_reason = upload.rejectReason ?? 'MODERATION';
  return body;
}

/** POST /v1/uploads/sign {"purpose","content_type","size"} */
async function sign(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().uploads);
  requireBearer(ctx);
  const body = lib.bodyObject(ctx.body);
  const { purpose, content_type: contentType, sha256 } = body;
  // The generated production transport uses size_bytes and a checksum. Keep size for older mock clients.
  const size = body.size_bytes ?? body.size;
  if (sha256 !== undefined && !/^[a-f0-9]{64}$/.test(sha256)) throw lib.errors.badRequest('sha256 must be 64 lowercase hex characters.');
  if (!PURPOSES.has(purpose)) {
    throw new lib.ApiError(400, 'UPLOAD_PURPOSE_INVALID', `purpose must be one of ${[...PURPOSES].join(', ')}.`);
  }
  if (!CONTENT_TYPES.has(contentType)) {
    throw new lib.ApiError(400, 'UPLOAD_TYPE_UNSUPPORTED', `content_type must be one of ${[...CONTENT_TYPES].join(', ')}.`);
  }
  if (!Number.isInteger(size) || size <= 0) throw lib.errors.badRequest('size must be a positive integer (bytes).');
  if (size > MAX_UPLOAD_BYTES) throw new lib.ApiError(413, 'UPLOAD_TOO_LARGE', 'The file is too large.');
  const id = `upl_${crypto.randomBytes(8).toString('hex')}`;
  remember(id, { purpose, contentType, size, sha256, bytes: null, completedAt: null, outcome: null });
  const expires = Math.floor(Date.now() / 1000) + SIGNED_URL_TTL;
  const signature = crypto.randomBytes(12).toString('hex');
  return lib.json(200, {
    upload_id: id,
    url: `http://${ctx.req.headers.host}/mock-storage/uploads/${id}?expires=${expires}&signature=${signature}`,
    method: 'PUT',
    headers: { 'Content-Type': contentType },
    expires_in: SIGNED_URL_TTL,
  });
}

/** Reads the raw request body (raw route: the server does not parse it). */
async function readBytes(req) {
  const chunks = [];
  let size = 0;
  let tooLarge = false;
  for await (const chunk of req) {
    size += chunk.length;
    if (size > MAX_UPLOAD_BYTES) tooLarge = true; // keep draining, stop buffering
    else chunks.push(chunk);
  }
  if (tooLarge) throw new lib.ApiError(413, 'PAYLOAD_TOO_LARGE', 'Request body is too large.');
  return Buffer.concat(chunks);
}

/** PUT /mock-storage/uploads/:id (the signed URL): raw bytes, no API token. */
async function putBytes(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().uploads);
  const bytes = await readBytes(ctx.req);
  const upload = uploadOf(ctx);
  const type = (ctx.req.headers['content-type'] ?? '').split(';')[0].trim().toLowerCase();
  if (type !== upload.contentType) {
    throw new lib.ApiError(400, 'UPLOAD_TYPE_MISMATCH', `Content-Type must be ${upload.contentType}, as signed.`);
  }
  if (bytes.length !== upload.size) {
    throw new lib.ApiError(400, 'UPLOAD_SIZE_MISMATCH', `The body has ${bytes.length} bytes; ${upload.size} were signed.`);
  }
  if (upload.sha256 && crypto.createHash('sha256').update(bytes).digest('hex') !== upload.sha256) {
    throw new lib.ApiError(400, 'UPLOAD_CHECKSUM_INVALID', 'The body does not match the signed checksum.');
  }
  upload.bytes = bytes;
  return lib.noContent();
}

/** GET /mock-storage/uploads/:id: the stored bytes (the `url` of a READY upload). */
async function getBytes(ctx) {
  await ready();
  const upload = uploadOf(ctx);
  if (!upload.bytes) throw notFound();
  ctx.res.writeHead(200, {
    'Content-Type': upload.contentType,
    'Content-Length': upload.bytes.length,
    'Cache-Control': 'no-store',
  });
  ctx.res.end(upload.bytes);
  return { status: 200 }; // already written; the dispatcher sees the ended response and skips it
}

/** POST /v1/uploads/:id/complete */
async function complete(ctx) {
  await ready();
  const scenario = ctx.app.store.get().uploads;
  await lib.applyTransportScenario(ctx, scenario);
  requireBearer(ctx);
  const upload = uploadOf(ctx);
  if (!upload.bytes) throw new lib.ApiError(409, 'UPLOAD_NOT_RECEIVED', 'PUT the bytes to the signed URL first.');
  if (upload.completedAt === null) {
    upload.completedAt = Date.now();
    const magic = MAGIC[upload.contentType] ?? [];
    if (!magic.every((b, i) => upload.bytes[i] === b)) {
      // A PNG labelled image/jpeg, for example: what a server checking magic bytes does.
      upload.outcome = 'REJECTED';
      upload.rejectReason = 'CONTENT_MISMATCH';
    } else {
      upload.outcome = scenario === 'rejected' ? 'REJECTED' : 'READY';
    }
  }
  return lib.json(200, statusBody(ctx, ctx.params.id, upload));
}

/** GET /v1/uploads/:id (polling) */
async function status(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().uploads);
  requireBearer(ctx);
  const upload = uploadOf(ctx);
  if (upload.completedAt === null) {
    throw new lib.ApiError(409, 'UPLOAD_NOT_COMPLETED', 'Call POST /v1/uploads/:id/complete first.');
  }
  return lib.json(200, statusBody(ctx, ctx.params.id, upload));
}

export const routes = [
  { method: 'POST', path: '/v1/uploads/sign', keys: ['uploads'], handler: sign },
  { method: 'PUT', path: '/mock-storage/uploads/:id', keys: ['uploads'], raw: true, handler: putBytes },
  { method: 'GET', path: '/mock-storage/uploads/:id', keys: [], handler: getBytes },
  { method: 'POST', path: '/v1/uploads/:id/complete', keys: ['uploads'], handler: complete },
  { method: 'GET', path: '/v1/uploads/:id', keys: ['uploads'], handler: status },
];

// ---------------------------------------------------------------- smoke checks (smoke.mjs)

const TOKEN = 'smoke-token';
const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01, 0xff, 0xd9]);

/** The path and query of a signed URL (smoke calls go to the same server). */
const pathOf = (url) => {
  const u = new URL(url);
  return u.pathname + u.search;
};

export async function smoke(t) {
  await ready();
  const signBody = { purpose: 'AVATAR', content_type: 'image/jpeg', size: JPEG.length };
  const signed = async (body = signBody) => {
    const res = await t.call('POST', '/v1/uploads/sign', { body, token: TOKEN });
    t.assert.equal(res.status, 200, res.text);
    return res.json;
  };
  const put = (ticket, bytes = JPEG, type = 'image/jpeg') =>
    t.call('PUT', pathOf(ticket.url), { rawBody: bytes, headers: { 'Content-Type': type } });

  await t.check('POST /v1/uploads/sign -> 200 with upload_id, a PUT url, headers and expires_in', async () => {
    const ticket = await signed();
    t.assert.match(ticket.upload_id, /^upl_[0-9a-f]{16}$/);
    t.assert.equal(ticket.method, 'PUT');
    t.assert.deepEqual(ticket.headers, { 'Content-Type': 'image/jpeg' });
    t.assert.equal(ticket.expires_in, SIGNED_URL_TTL);
    t.assert.match(ticket.url, /^http:\/\/[^/]+\/mock-storage\/uploads\/upl_[0-9a-f]{16}\?expires=\d+&signature=[0-9a-f]+$/);
  });
  await t.check('POST /v1/uploads/sign accepts LIVE_PHOTO (06A)', async () => {
    await signed({ ...signBody, purpose: 'LIVE_PHOTO' });
  });
  await t.check('POST /v1/uploads/sign accepts REPORT_EVIDENCE (39)', async () => {
    await signed({ ...signBody, purpose: 'REPORT_EVIDENCE' });
  });
  await t.check('bytes that are not what was signed (a PNG as image/jpeg) end REJECTED, CONTENT_MISMATCH', async () => {
    const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
    const ticket = await signed({ ...signBody, size: png.length });
    t.assert.equal((await put(ticket, png)).status, 204);
    await t.call('POST', `/v1/uploads/${ticket.upload_id}/complete`, { token: TOKEN });
    await t.sleep(PROCESSING_MS + 150);
    const res = await t.call('GET', `/v1/uploads/${ticket.upload_id}`, { token: TOKEN });
    t.assert.deepEqual(res.json, { upload_id: ticket.upload_id, status: 'REJECTED', reject_reason: 'CONTENT_MISMATCH' });
  });
  await t.check('POST /v1/uploads/sign accepts KYC_DOCUMENT (51)', async () => {
    await signed({ ...signBody, purpose: 'KYC_DOCUMENT' });
  });
  await t.check('POST /v1/uploads/sign validates purpose, content_type, size and the bearer token', async () => {
    const call = (body, token = TOKEN) => t.call('POST', '/v1/uploads/sign', { body, token });
    t.assertError(await call({ ...signBody, purpose: 'COVER' }), 400, 'UPLOAD_PURPOSE_INVALID');
    t.assertError(await call({ ...signBody, content_type: 'image/gif' }), 400, 'UPLOAD_TYPE_UNSUPPORTED');
    t.assertError(await call({ ...signBody, size: 0 }), 400, 'BAD_REQUEST');
    t.assertError(await call({ ...signBody, size: MAX_UPLOAD_BYTES + 1 }), 413, 'UPLOAD_TOO_LARGE');
    t.assertError(await call(signBody, null), 401, 'AUTH_UNAUTHENTICATED');
  });
  await t.check('PUT <url> takes the raw bytes (204); size and type must match what was signed', async () => {
    const ticket = await signed();
    t.assertError(await put(ticket, JPEG, 'image/png'), 400, 'UPLOAD_TYPE_MISMATCH');
    t.assertError(await put(ticket, JPEG.subarray(2)), 400, 'UPLOAD_SIZE_MISMATCH');
    const res = await put(ticket);
    t.assert.equal(res.status, 204, res.text);
  });
  await t.check('PUT <url> accepts 10 MB and refuses more', async () => {
    const big = Buffer.alloc(MAX_UPLOAD_BYTES, 1);
    const ticket = await signed({ ...signBody, size: big.length });
    t.assert.equal((await put(ticket, big)).status, 204);
    const over = await signed({ ...signBody, size: 1 });
    t.assertError(await put(over, Buffer.alloc(MAX_UPLOAD_BYTES + 1, 1)), 413, 'PAYLOAD_TOO_LARGE');
  });
  await t.check('complete -> PROCESSING, GET polls -> READY with a url that serves the bytes', async () => {
    const ticket = await signed();
    t.assertError(await t.call('POST', `/v1/uploads/${ticket.upload_id}/complete`, { token: TOKEN }), 409, 'UPLOAD_NOT_RECEIVED');
    await put(ticket);
    t.assertError(await t.call('GET', `/v1/uploads/${ticket.upload_id}`, { token: TOKEN }), 409, 'UPLOAD_NOT_COMPLETED');
    const done = await t.call('POST', `/v1/uploads/${ticket.upload_id}/complete`, { token: TOKEN });
    t.assert.equal(done.status, 200, done.text);
    t.assert.deepEqual(done.json, { upload_id: ticket.upload_id, status: 'PROCESSING' });
    const early = await t.call('GET', `/v1/uploads/${ticket.upload_id}`, { token: TOKEN });
    t.assert.equal(early.json.status, 'PROCESSING');
    await t.sleep(PROCESSING_MS + 150);
    const ready = await t.call('GET', `/v1/uploads/${ticket.upload_id}`, { token: TOKEN });
    t.assert.equal(ready.json.status, 'READY');
    const file = await fetch(ready.json.url);
    t.assert.equal(file.status, 200);
    t.assert.deepEqual(Buffer.from(await file.arrayBuffer()), JPEG);
  });
  await t.check('uploads=rejected -> the scan ends REJECTED with reject_reason', async () => {
    await t.setState({ uploads: 'rejected' });
    try {
      const ticket = await signed();
      await put(ticket);
      await t.call('POST', `/v1/uploads/${ticket.upload_id}/complete`, { token: TOKEN });
      await t.sleep(PROCESSING_MS + 150);
      const res = await t.call('GET', `/v1/uploads/${ticket.upload_id}`, { token: TOKEN });
      t.assert.deepEqual(res.json, { upload_id: ticket.upload_id, status: 'REJECTED', reject_reason: 'MODERATION' });
    } finally {
      await t.setState({ uploads: 'ok' });
    }
  });
  await t.check('unknown upload ids -> 404 UPLOAD_NOT_FOUND', async () => {
    t.assertError(await t.call('GET', '/v1/uploads/upl_0000', { token: TOKEN }), 404, 'UPLOAD_NOT_FOUND');
    t.assertError(await t.call('POST', '/v1/uploads/upl_0000/complete', { token: TOKEN }), 404, 'UPLOAD_NOT_FOUND');
    t.assertError(await t.call('PUT', '/mock-storage/uploads/upl_0000', { rawBody: JPEG, headers: { 'Content-Type': 'image/jpeg' } }), 404, 'UPLOAD_NOT_FOUND');
  });
  await t.check('uploads=server_error -> 500, uploads=drop -> no response, uploads=slow -> 3 s', async () => {
    try {
      await t.setState({ uploads: 'server_error' });
      t.assertError(await t.call('POST', '/v1/uploads/sign', { body: signBody, token: TOKEN }), 500, 'SERVER_ERROR');
      await t.setState({ uploads: 'drop' });
      await t.assertDropped('POST', '/v1/uploads/sign', { body: signBody, token: TOKEN });
      await t.setState({ uploads: 'slow' });
      const res = await t.call('POST', '/v1/uploads/sign', { body: signBody, token: TOKEN });
      t.assert.equal(res.status, 200);
      t.assert.ok(res.ms >= 2900, `answered after ${Math.round(res.ms)} ms`);
    } finally {
      await t.setState({ uploads: 'ok' });
    }
  });
}
