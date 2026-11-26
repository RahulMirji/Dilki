import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { mkdtemp, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { UnsafeImage } from '../../uploads/infrastructure/media-scanner.js';
const execute = promisify(execFile);
/** Probe untrusted local bytes with a bounded process and no network protocols. */
export async function validateVerificationVideo(bytes: Buffer) {
  if (bytes.length < 12 || bytes.toString('ascii', 4, 8) !== 'ftyp')
    throw new UnsafeImage('VIDEO_FORMAT_INVALID');
  const directory = await mkdtemp(join(tmpdir(), 'dilki-verification-'));
  try {
    const file = join(directory, 'recording.mp4');
    await writeFile(file, bytes, { mode: 0o600 });
    let output: string;
    try {
      ({ stdout: output } = await execute(
        'ffprobe',
        [
          '-v',
          'error',
          '-protocol_whitelist',
          'file',
          '-show_streams',
          '-show_format',
          '-of',
          'json',
          file,
        ],
        { timeout: 20_000, maxBuffer: 256 * 1024, encoding: 'utf8' },
      ));
    } catch (error) {
      if (
        (error as NodeJS.ErrnoException).code === 'ENOENT' ||
        (error as { killed?: boolean }).killed
      )
        throw error;
      throw new UnsafeImage('VIDEO_FORMAT_INVALID');
    }
    const data = JSON.parse(output) as {
      streams?: {
        codec_type: string;
        codec_name: string;
        width?: number;
        height?: number;
        duration?: string;
        avg_frame_rate?: string;
      }[];
      format?: { duration?: string; format_name?: string };
    };
    const streams = data.streams ?? [],
      video = streams.filter((s) => s.codec_type === 'video'),
      audio = streams.filter((s) => s.codec_type === 'audio');
    const duration = Number(data.format?.duration);
    const v = video[0],
      a = audio[0];
    if (
      streams.length !== 2 ||
      video.length !== 1 ||
      audio.length !== 1 ||
      v.codec_name !== 'h264' ||
      a.codec_name !== 'aac' ||
      !data.format?.format_name?.split(',').includes('mp4')
    )
      throw new UnsafeImage('VIDEO_FORMAT_INVALID');
    const videoDuration = Number(v.duration),
      audioDuration = Number(a.duration),
      [numerator, denominator] = (v.avg_frame_rate ?? '0/1').split('/').map(Number);
    const fps = numerator / denominator;
    if (
      !Number.isFinite(duration) ||
      duration < 14 ||
      duration > 16.5 ||
      !Number.isFinite(videoDuration) ||
      videoDuration < 14 ||
      videoDuration > 16.5 ||
      !Number.isFinite(audioDuration) ||
      audioDuration < 14 ||
      audioDuration > 16.5
    )
      throw new UnsafeImage('VIDEO_DURATION_INVALID');
    if (
      !v.width ||
      !v.height ||
      Math.min(v.width, v.height) < 720 ||
      Math.max(v.width, v.height) > 1920 ||
      !Number.isFinite(fps) ||
      fps < 15 ||
      fps > 60
    )
      throw new UnsafeImage('VIDEO_DIMENSIONS_INVALID');
    return { width: v.width, height: v.height };
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
}
