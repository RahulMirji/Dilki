import 'reflect-metadata';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import sharp from 'sharp';
import { validateNickname } from '../src/modules/users/domain/nickname-policy.js';
import { validateProfile } from '../src/modules/users/domain/profile-policy.js';
import { processAvatar } from '../src/modules/uploads/infrastructure/image-processor.js';
import { avatarPresets } from '../src/modules/uploads/domain/avatar-policy.js';
import { verificationMediaDeadline, verificationPolicy } from '../src/modules/verification/domain/verification-policy.js';

test('verification retention is seven elapsed days after the review decision, with no deadline for pending reviews', () => {
  assert.equal(verificationPolicy.retentionDays, 7);
  assert.equal(verificationMediaDeadline(null), null);
  assert.equal(verificationMediaDeadline(new Date('2026-11-26T18:40:12.500Z'))?.toISOString(), '2026-12-03T18:40:12.500Z');
});

test('nickname normalization, visible length, supported scripts and content rules', () => {
  for (const name of [
    'Aarav_22',
    'अनन्या',
    'ಕಾವ್ಯ',
    'நிலா',
    'లక్ష్మి',
    'a'.repeat(20),
  ])
    assert.equal(validateNickname(' ' + name + ' '), name);
  assert.equal(validateNickname('Ame\u0301lie'), 'Amélie');
  for (const name of [
    '',
    '  ',
    '_',
    'a'.repeat(21),
    'Aarav!',
    'a\u200Bb',
    'Aarav 98765',
    '९८७६५',
    '9 8 7 6 5',
    'chutiya',
    'Test\nName',
  ])
    assert.throws(() => validateNickname(name), { status: 422 });
});
test('profile date validation handles invalid dates, Asia/Kolkata birthdays and age bounds', () => {
  const profile = {
    nickname: 'Aarav',
    date_of_birth: '2008-11-26',
    state: 'KA',
    languages: ['hi'],
  };
  const today = new Date('2026-11-26T00:00:00Z');
  assert.equal(validateProfile(profile, today).age, 18);
  // 00:30 IST on 2026-11-26 (19:00 UTC on 2026-11-25) already treats 2026-11-26 as today.
  assert.equal(validateProfile(profile, new Date('2026-11-25T19:00:00Z')).age, 18);
  // 23:59 IST on 2026-11-25 (18:29 UTC on 2026-11-25) is still the day before the birthday.
  assert.equal(validateProfile(profile, new Date('2026-11-25T18:29:00Z')).age, 17);
  assert.equal(
    validateProfile({ ...profile, date_of_birth: '2008-11-27' }, today).age,
    17,
  );
  for (const date of ['2024-02-30', '2026-11-26', '1920-01-01', '0000-00-00'])
    assert.throws(
      () => validateProfile({ ...profile, date_of_birth: date }, today),
      { code: 'PROFILE_DOB_INVALID' },
    );
  assert.throws(
    () => validateProfile({ ...profile, languages: ['hi', 'hi'] }, today),
    { code: 'PROFILE_LANGUAGES_INVALID' },
  );
  assert.throws(
    () =>
      validateProfile(
        { ...profile, avatar_upload_id: 'id', avatar_preset_id: 'v1-male-01' },
        today,
      ),
    { code: 'PROFILE_AVATAR_INVALID' },
  );
});
test('catalogue has exactly ten versioned male and ten female identities', () => {
  assert.equal(new Set(avatarPresets.map((row) => row.id)).size, 20);
  for (const gender of ['MALE', 'FEMALE'])
    assert.equal(
      avatarPresets.filter((row) => row.gender === gender).length,
      10,
    );
});
test('isolated encoder strips metadata, honors orientation, crops and caps final size', async () => {
  const input = await sharp({
    create: { width: 900, height: 600, channels: 3, background: '#dbb99a' },
  })
    .jpeg()
    .withExif({
      IFD0: { Artist: 'Private owner', Copyright: 'Private' },
      IFD3: { GPSLatitudeRef: 'N', GPSLongitudeRef: 'E' },
    })
    .toBuffer();
  const output = await processAvatar(input, 'image/jpeg');
  const metadata = await sharp(output).metadata();
  assert.equal(metadata.format, 'webp');
  assert.equal(metadata.width, 512);
  assert.equal(metadata.height, 512);
  assert.equal(metadata.exif, undefined);
  assert.equal(metadata.xmp, undefined);
  assert.equal(metadata.icc, undefined);
  assert(output.length <= 100_000);
  assert(output.length > 0);
});
test('encoder rejects disguised, truncated, animated and oversized images', async () => {
  const png = await sharp({
    create: { width: 16, height: 16, channels: 3, background: 'red' },
  })
    .png()
    .toBuffer();
  assert.throws(() => processAvatar(png, 'image/jpeg'), {
    reason: 'IMAGE_TYPE_INVALID',
  });
  assert.throws(() => processAvatar(Buffer.alloc(5_000_001), 'image/png'), {
    reason: 'IMAGE_TYPE_INVALID',
  });
  await assert.rejects(processAvatar(png.subarray(0, 16), 'image/png'), {
    reason: 'IMAGE_INVALID',
  });
  const animated = await sharp(
    Buffer.concat([Buffer.alloc(8 * 8 * 3), Buffer.alloc(8 * 8 * 3, 255)]),
    { raw: { width: 8, height: 16, channels: 3, pageHeight: 8 } },
  )
    .webp({ loop: 0 })
    .toBuffer();
  await assert.rejects(processAvatar(animated, 'image/webp'), {
    reason: 'IMAGE_INVALID',
  });
});

test('image processor timeout fails with a retryable error rather than permanent rejection', async () => {
  const { UnsafeImage } = await import(
    '../src/modules/uploads/infrastructure/media-scanner.js'
  );
  const input = await sharp({
    create: { width: 900, height: 600, channels: 3, background: '#dbb99a' },
  })
    .jpeg()
    .toBuffer();
  await assert.rejects(processAvatar(input, 'image/jpeg', 1), (error: unknown) => {
    assert(error instanceof Error);
    assert(!(error instanceof UnsafeImage));
    return true;
  });
});

test('R2 publish handles 412 idempotency on private avatar keys and maps NoSuchKey to 404', async () => {
  const { MediaConfig } = await import(
    '../src/modules/uploads/infrastructure/media-config.js'
  );
  const { StorageProvider } = await import(
    '../src/modules/uploads/infrastructure/storage.provider.js'
  );
  const values = {
    MEDIA_STORAGE_DRIVER: 'r2',
    MEDIA_API_BASE_URL: 'https://api.test/v1',
    MEDIA_PUBLIC_BASE_URL: 'https://cdn.test',
    MEDIA_SCANNER: 'clamav',
    MEDIA_MODERATION: 'vision',
    R2_ENDPOINT: 'https://example.r2.cloudflarestorage.com',
    R2_ACCESS_KEY_ID: 'test-access',
    R2_SECRET_ACCESS_KEY: 'test-secret',
    R2_QUARANTINE_BUCKET: 'private',
    R2_PUBLIC_BUCKET: 'public',
    R2_AVATAR_BUCKET: 'private-avatars',
    R2_VERIFICATION_BUCKET: 'private-verification',
  };
  const storage = new StorageProvider(
    new MediaConfig({
      appEnv: 'production',
      values,
      required: (key: string) => values[key as keyof typeof values],
    } as any),
  );
  const bytes = Buffer.from('webp-avatar-bytes');
  let reads = 0;
  const { Readable } = await import('node:stream');
  (storage as unknown as { s3: { send: (cmd: unknown) => Promise<unknown> } }).s3 = {
    send: async (cmd: any) => {
      if (cmd?.constructor?.name === 'PutObjectCommand') {
        throw Object.assign(new Error('PreconditionFailed'), { $metadata: { httpStatusCode: 412 } });
      }
      if (cmd?.constructor?.name === 'GetObjectCommand') {
        reads++;
        if (cmd.input?.Key === 'avatars/missing.webp') {
          throw Object.assign(new Error('NoSuchKey'), { name: 'NoSuchKey' });
        }
        return {
          ContentLength: bytes.length,
          Body: Readable.from([bytes]),
        };
      }
      throw new Error('Unexpected command');
    },
  };
  await storage.publish('avatars/test-123.webp', bytes);
  assert.equal(reads, 1);
  await assert.rejects(storage.read('avatars/missing.webp'), { status: 404, code: 'NOT_FOUND' });
});

test('content moderation refuses missing/unknown values and separates review from approval', async () => {
  const { safeSearchVerdict } = await import(
    '../src/modules/uploads/infrastructure/media-scanner.js'
  );
  const safe = {
    adult: 'VERY_UNLIKELY',
    violence: 'UNLIKELY',
    racy: 'VERY_UNLIKELY',
  };
  assert.equal(safeSearchVerdict(safe), 'APPROVED');
  assert.equal(
    safeSearchVerdict({ ...safe, racy: 'POSSIBLE' }),
    'NEEDS_REVIEW',
  );
  assert.equal(
    safeSearchVerdict({ ...safe, adult: 'VERY_LIKELY' }),
    'REJECTED',
  );
  for (const value of ['UNKNOWN', 'garbage', ''])
    assert.throws(() => safeSearchVerdict({ ...safe, adult: value }));
  assert.throws(() => safeSearchVerdict({ adult: 'UNLIKELY' }));
});

test('R2 tickets bind size/type/create-only headers while delivery URLs contain no credentials', async () => {
  const { MediaConfig } = await import(
    '../src/modules/uploads/infrastructure/media-config.js'
  );
  const { StorageProvider } = await import(
    '../src/modules/uploads/infrastructure/storage.provider.js'
  );
  const values = {
    MEDIA_STORAGE_DRIVER: 'r2',
    MEDIA_API_BASE_URL: 'https://api.test/v1',
    MEDIA_PUBLIC_BASE_URL: 'https://cdn.test',
    MEDIA_SCANNER: 'clamav',
    MEDIA_MODERATION: 'vision',
    R2_ENDPOINT: 'https://example.r2.cloudflarestorage.com',
    R2_ACCESS_KEY_ID: 'test-access',
    R2_SECRET_ACCESS_KEY: 'test-secret',
    R2_QUARANTINE_BUCKET: 'private',
    R2_PUBLIC_BUCKET: 'public',
    R2_AVATAR_BUCKET: 'private-avatars',
    R2_VERIFICATION_BUCKET: 'private-verification',
  };
  const env = {
    appEnv: 'production',
    values,
    required: (key: string) => {
      const value = values[key as keyof typeof values];
      if (!value) throw new Error(key);
      return value;
    },
  };
  const storage = new StorageProvider(new MediaConfig(env as any));
  const deadline = new Date(Date.now() + 90_000);
  const playback = await storage.reviewerLocation('verification/test-id.mp4', deadline);
  assert(playback.expires_in! > 0 && playback.expires_in! <= 90);
  const signedPlayback = new URL(playback.location);
  assert.equal(signedPlayback.searchParams.get('X-Amz-Expires'), String(playback.expires_in));
  const signedAt = signedPlayback.searchParams.get('X-Amz-Date')!;
  const issuedAt = Date.parse(signedAt.replace(/^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z$/, '$1-$2-$3T$4:$5:$6Z'));
  assert(issuedAt + playback.expires_in! * 1000 <= deadline.getTime());
  assert.equal(playback.expires_at, new Date(issuedAt + playback.expires_in! * 1000).toISOString());
  assert.equal(playback.deletion_due_at, deadline.toISOString());
  const pendingPlayback = await storage.reviewerLocation('verification/test-id.mp4');
  assert.equal(pendingPlayback.expires_in, 300);
  assert.equal(pendingPlayback.deletion_due_at, null);
  assert(pendingPlayback.expires_at !== null);
  assert(Date.parse(pendingPlayback.expires_at) <= Date.now() + 300_000);
  await assert.rejects(storage.reviewerLocation('verification/test-id.mp4', new Date(Date.now() - 1)), { code: 'HOST_VERIFICATION_MEDIA_EXPIRED', status: 410 });
  const ticket = await storage.sign(
    'test-id',
    'quarantine/test-id.bin',
    'image/jpeg',
    500,
    'a'.repeat(64),
    new Date(Date.now() + 300000),
  );
  const url = new URL(ticket.url),
    signed = url.searchParams.get('X-Amz-SignedHeaders')!;
  for (const header of ['content-length', 'content-type', 'if-none-match'])
    assert(signed.includes(header));
  assert.equal(ticket.headers['Content-Length'], '500');
  assert.equal(ticket.headers['If-None-Match'], '*');
  assert.equal(
    storage.publicUrl('presets/test-id.webp'),
    'https://cdn.test/presets/test-id.webp',
  );
  assert.equal(storage.avatarUrl('019a0000-0000-7000-8000-000000000001'), 'https://api.test/v1/uploads/019a0000-0000-7000-8000-000000000001/image');
  assert.throws(() => storage.publicUrl('avatars/test-id.webp'));
  assert.throws(() => new MediaConfig({ ...env, values: { ...values, R2_AVATAR_BUCKET: 'public' } } as any));
  assert.throws(
    () =>
      new MediaConfig({
        ...env,
        values: { ...values, MEDIA_SCANNER: 'stub' },
      } as any),
  );
  assert.throws(
    () =>
      new MediaConfig({
        ...env,
        values: { ...values, MEDIA_MODERATION: 'stub' },
      } as any),
  );
  assert.throws(
    () =>
      new MediaConfig({
        ...env,
        values: {
          ...values,
          MEDIA_PUBLIC_BASE_URL: 'https://cdn.test?expires=123',
        },
      } as any),
  );
});

test('ClamAV INSTREAM adapter rejects an infected result and scanner protocol failures', async () => {
  const { createServer } = await import('node:net');
  const { MediaScanner } = await import(
    '../src/modules/uploads/infrastructure/media-scanner.js'
  );
  let reply = 'stream: OK\0';
  const server = createServer((socket) => {
    let data = Buffer.alloc(0);
    socket.on('data', (chunk) => {
      data = Buffer.concat([data, typeof chunk === 'string' ? Buffer.from(chunk) : chunk]);
      if (data.length >= 18) socket.end(reply);
    });
  });
  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', resolve));
  try {
    const port = (server.address() as { port: number }).port;
    const config = {
      scanner: 'clamav',
      env: { values: { CLAMAV_HOST: '127.0.0.1' }, number: () => port },
    };
    const scanner = new MediaScanner(config as any);
    await scanner.malware(Buffer.from('test'));
    reply = 'stream: Eicar-Test-Signature FOUND\0';
    await assert.rejects(scanner.malware(Buffer.from('test')), {
      reason: 'MALWARE_DETECTED',
    });
    reply = 'stream: engine unavailable ERROR\0';
    await assert.rejects(scanner.malware(Buffer.from('test')));
  } finally {
    await new Promise<void>((resolve, reject) =>
      server.close((error) => (error ? reject(error) : resolve())),
    );
  }
});

test('all twenty reviewed avatars match their manifest, mobile bundles and storage limits',async()=>{
  const {readFile,readdir}=await import('node:fs/promises');
  const {resolve}=await import('node:path');
  const {createHash}=await import('node:crypto');
  const {backendRoot}=await import('../src/platform/config/environment.js');
  const directory=resolve(backendRoot,'../../packages/media');
  const manifest=JSON.parse(await readFile(resolve(directory,'avatar-manifest.json'),'utf8'));
  assert(typeof manifest.provenance === 'string' && manifest.provenance.length > 0);
  assert(typeof manifest.license === 'string' && manifest.license.length > 0);
  assert.equal(manifest.assets.length,20);
  assert.equal((await readdir(resolve(directory,'avatars'))).filter(file=>file.endsWith('.webp')).length,20);
  for(const entry of manifest.assets) {
    const bytes=await readFile(resolve(directory,'avatars',entry.file));
    assert.equal(entry.sha256,createHash('sha256').update(bytes).digest('hex'));
    assert.equal(bytes.length,entry.bytes);assert(bytes.length<=100000);
    const metadata=await sharp(bytes).metadata();
    assert.equal(metadata.width,512);assert.equal(metadata.height,512);assert.equal(metadata.format,'webp');
    assert.equal(metadata.exif,undefined);assert.equal(metadata.xmp,undefined);
    assert(bytes.equals(await readFile(resolve(backendRoot,'../mobile/assets/avatars',entry.file))));
    assert(entry.prompt.includes('fictional Indian adult'));
  }
});
