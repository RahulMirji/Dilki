import "reflect-metadata";
import { test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { chmod, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { createHash } from "node:crypto";
import {
  normalizeVerificationVideo,
  validateVerificationVideo,
} from "../src/modules/verification/infrastructure/video-validator.js";
import {
  verificationPolicy,
  verificationMediaDeadline,
} from "../src/modules/verification/domain/verification-policy.js";
import { MediaConfig } from "../src/modules/uploads/infrastructure/media-config.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import { backendRoot } from "../src/platform/config/environment.js";
import { UnsafeImage } from "../src/modules/uploads/infrastructure/media-scanner.js";

function command(program: string, args: string[]) {
  return execFileSync(program, args, {
    encoding: "utf8",
    timeout: 30_000,
    maxBuffer: 256 * 1024,
  });
}

async function fixture(
  directory: string,
  audio: "aac" | "amr" = "aac",
  fps = 30,
) {
  const file = join(directory, `source-${audio}-${fps}.mp4`);
  command("ffmpeg", [
    "-v",
    "error",
    "-y",
    "-f",
    "lavfi",
    "-i",
    `testsrc2=size=1280x720:rate=${fps}`,
    ...(audio === "amr"
      ? ["-i", join(backendRoot, "test/fixtures/verification-tone.amr")]
      : ["-f", "lavfi", "-i", "sine=frequency=440:sample_rate=44100"]),
    "-t",
    "15",
    "-c:v",
    "libx264",
    "-preset",
    "ultrafast",
    "-pix_fmt",
    "yuv420p",
    "-threads",
    "2",
    ...(fps === 30
      ? []
      : ["-b:v", "500000", "-maxrate:v", "500000", "-bufsize:v", "500000"]),
    // Ubuntu's FFmpeg decodes AMR but does not ship its optional encoder.
    // Stream-copy our synthetic tone so CI still tests real AMR conversion.
    ...(audio === "amr"
      ? ["-c:a", "copy"]
      : ["-c:a", "aac", "-ar", "44100", "-ac", "1"]),
    "-metadata",
    "title=PRIVATE_TEST_TITLE",
    "-metadata",
    "encoder=PRIVATE_TEST_ENCODER",
    "-metadata:s:v:0",
    "encoder=PRIVATE_TEST_ENCODER",
    "-metadata",
    "creation_time=2026-01-01T00:00:00Z",
    "-metadata",
    "location=+12.34+056.78/",
    "-movflags",
    "+faststart",
    "-f",
    audio === "amr" ? "3gp" : "mp4",
    file,
  ]);
  return file;
}

function probe(path: string) {
  return JSON.parse(
    command("ffprobe", [
      "-v",
      "error",
      "-show_streams",
      "-show_format",
      "-of",
      "json",
      path,
    ]),
  );
}

test("verification normalization converts AMR-NB to AAC, caps size and removes private metadata", async () => {
  const directory = await mkdtemp(join(tmpdir(), "dilki-video-test-"));
  try {
    const path = await fixture(directory, "amr");
    const source = await readFile(path);
    const checksum = createHash("sha256").update(source).digest("hex");
    assert.equal(
      probe(path).streams.find((s: any) => s.codec_type === "audio").codec_name,
      "amr_nb",
    );
    const output = await normalizeVerificationVideo(source);
    assert(
      output.bytes.length > 0 &&
        output.bytes.length <= verificationPolicy.maxOutputBytes,
    );
    assert.equal(createHash("sha256").update(source).digest("hex"), checksum);
    assert.notEqual(
      createHash("sha256").update(output.bytes).digest("hex"),
      checksum,
    );
    await validateVerificationVideo(output.bytes);
    const prepared = join(directory, "prepared.mp4");
    await writeFile(prepared, output.bytes, { mode: 0o600 });
    const data = probe(prepared);
    assert.equal(data.streams.length, 2);
    assert.equal(
      data.streams.find((s: any) => s.codec_type === "audio").codec_name,
      "aac",
    );
    assert.equal(
      data.streams.find((s: any) => s.codec_type === "video").codec_name,
      "h264",
    );
    for (const tags of [
      data.format.tags,
      ...data.streams.map((s: any) => s.tags),
    ]) {
      for (const [key, value] of Object.entries(tags ?? {})) {
        // FFmpeg 6 adds this version-free codec label after stripping input
        // metadata. Never allow an input encoder name or a version through.
        if (key === "encoder") {
          assert.equal(value, "Lavc libx264");
          continue;
        }
        assert(
          !/creation_time|location|title|comment|artist|copyright|make|model/i.test(
            key,
          ),
          key,
        );
      }
    }
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});

test("camera recordings below 15 fps normalize without weakening the published frame-rate check", async () => {
  const directory = await mkdtemp(join(tmpdir(), "dilki-video-camera-fps-"));
  try {
    const sourcePath = await fixture(directory, "aac", 8);
    const source = await readFile(sourcePath);
    assert(source.length <= verificationPolicy.maxOutputBytes);
    // A camera can drop frames. Only the normalized output must meet the final frame-rate policy.
    await assert.rejects(validateVerificationVideo(source), {
      reason: "VIDEO_DIMENSIONS_INVALID",
    });
    const output = await normalizeVerificationVideo(source);
    await validateVerificationVideo(output.bytes);
    const outputPath = join(directory, "prepared.mp4");
    await writeFile(outputPath, output.bytes);
    const before = probe(sourcePath),
      after = probe(outputPath);
    assert.equal(
      after.streams.find((s: any) => s.codec_type === "video").avg_frame_rate,
      "30/1",
    );
    assert(
      Math.abs(
        Number(before.format.duration) - Number(after.format.duration),
      ) <= 0.3,
    );
    assert.equal(
      after.streams.find((s: any) => s.codec_type === "audio").codec_name,
      "aac",
    );
    assert(output.bytes.length <= verificationPolicy.maxOutputBytes);
    const unusablySparse = await readFile(await fixture(directory, "aac", 4));
    await assert.rejects(normalizeVerificationVideo(unusablySparse), {
      reason: "VIDEO_DIMENSIONS_INVALID",
    });
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});

test("verification normalization bakes rotation into pixels and preserves the whole recording", async () => {
  const directory = await mkdtemp(join(tmpdir(), "dilki-video-rotate-"));
  try {
    const source = await fixture(directory);
    const rotated = join(directory, "rotated.mp4");
    command("ffmpeg", [
      "-v",
      "error",
      "-display_rotation:v:0",
      "90",
      "-i",
      source,
      "-c",
      "copy",
      rotated,
    ]);
    const before = probe(rotated);
    assert(
      before.streams[0].side_data_list.some((s: any) => s.rotation === 90),
    );
    const output = await normalizeVerificationVideo(await readFile(rotated));
    assert.equal(output.width, 720);
    assert.equal(output.height, 1280);
    const path = join(directory, "prepared.mp4");
    await writeFile(path, output.bytes);
    const after = probe(path);
    assert(
      Math.abs(
        Number(before.format.duration) - Number(after.format.duration),
      ) <= 0.3,
    );
    assert(
      !(after.streams[0].side_data_list ?? []).some((s: any) => s.rotation),
    );
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});

test("verification normalization rejects malformed and oversized media before publication", async () => {
  await assert.rejects(normalizeVerificationVideo(Buffer.alloc(20)), {
    reason: "VIDEO_FORMAT_INVALID",
  });
  await assert.rejects(
    normalizeVerificationVideo(Buffer.alloc(verificationPolicy.maxBytes + 1)),
    { reason: "UPLOAD_SIZE_INVALID" },
  );
  await assert.rejects(
    validateVerificationVideo(
      Buffer.alloc(verificationPolicy.maxOutputBytes + 1),
    ),
    { reason: "UPLOAD_SIZE_INVALID" },
  );
});

test("allocator exhaustion stays retryable and media children bound glibc arenas", async () => {
  const directory = await mkdtemp(join(tmpdir(), "dilki-video-allocation-"));
  const originalPath = process.env.PATH;
  const originalArenas = process.env.MALLOC_ARENA_MAX;
  try {
    const source = await readFile(await fixture(directory));
    const encoder = join(directory, "ffmpeg");
    await writeFile(
      encoder,
      `#!/bin/sh
if [ "$MALLOC_ARENA_MAX" != 2 ]; then
  echo "arena limit missing" >&2
  exit 1
fi
echo "x264 [error]: malloc of size 3418304 failed" >&2
exit 1
`,
    );
    await chmod(encoder, 0o700);
    process.env.PATH = `${directory}:${originalPath}`;
    process.env.MALLOC_ARENA_MAX = "64";
    await assert.rejects(
      normalizeVerificationVideo(source),
      (error: unknown) =>
        error instanceof Error &&
        !(error instanceof UnsafeImage) &&
        /malloc of size 3418304 failed/.test(
          (error as Error & { stderr?: string }).stderr ?? "",
        ),
    );
  } finally {
    if (originalPath === undefined) delete process.env.PATH;
    else process.env.PATH = originalPath;
    if (originalArenas === undefined) delete process.env.MALLOC_ARENA_MAX;
    else process.env.MALLOC_ARENA_MAX = originalArenas;
    await rm(directory, { recursive: true, force: true });
  }
});

test("private verification prefixes retain expiring reviewer access and seven-day retention", async () => {
  const values: Record<string, string> = {
    MEDIA_STORAGE_DRIVER: "r2",
    MEDIA_API_BASE_URL: "https://api.test/v1",
    MEDIA_PUBLIC_BASE_URL: "https://cdn.test",
    MEDIA_SCANNER: "clamav",
    MEDIA_MODERATION: "vision",
    R2_ENDPOINT: "https://example.r2.cloudflarestorage.com",
    R2_ACCESS_KEY_ID: "test-access",
    R2_SECRET_ACCESS_KEY: "test-secret",
    R2_QUARANTINE_BUCKET: "quarantine",
    R2_PUBLIC_BUCKET: "public",
    R2_AVATAR_BUCKET: "avatars",
    R2_VERIFICATION_BUCKET: "private-verification",
  };
  const storage = new StorageProvider(
    new MediaConfig({
      appEnv: "production",
      values,
      required: (key: string) => {
        if (!values[key]) throw new Error(key);
        return values[key];
      },
    } as any),
  );
  const deadline = new Date(Date.now() + 90_000);
  for (const prefix of ["verification", "verification-videos"]) {
    const access = await storage.reviewerLocation(
      `${prefix}/existing-asset.mp4`,
      deadline,
    );
    const url = new URL(access.location);
    assert.equal(url.pathname, `/${prefix}/existing-asset.mp4`);
    assert(url.hostname.startsWith("private-verification."));
    assert(access.expires_in! > 0 && access.expires_in! <= 90);
    assert(Date.parse(access.expires_at!) <= deadline.getTime());
    await assert.rejects(
      storage.reviewerLocation(
        `${prefix}/existing-asset.mp4`,
        new Date(Date.now() - 1),
      ),
      { status: 410 },
    );
  }
  assert.equal(verificationMediaDeadline(null), null);
  assert.equal(
    verificationMediaDeadline(
      new Date("2026-11-26T18:40:12.500Z"),
    )?.toISOString(),
    "2026-12-03T18:40:12.500Z",
  );
});
