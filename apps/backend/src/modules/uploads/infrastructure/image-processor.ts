import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { UnsafeImage } from './media-scanner.js';
import { avatarPolicy } from '../domain/avatar-policy.js';
export function processAvatar(
  input: Buffer,
  type: string,
  timeoutMs = 15_000,
): Promise<Buffer> {
  const actual =
    input[0] === 0xff && input[1] === 0xd8 && input[2] === 0xff
      ? 'image/jpeg'
      : input
            .subarray(0, 8)
            .equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]))
        ? 'image/png'
        : input.toString('ascii', 0, 4) === 'RIFF' &&
            input.toString('ascii', 8, 12) === 'WEBP'
          ? 'image/webp'
          : null;
  if (input.length > avatarPolicy.maxInputBytes || actual !== type)
    throw new UnsafeImage('IMAGE_TYPE_INVALID');
  return new Promise((resolve, reject) => {
    const child = spawn(
      process.execPath,
      [
        '--max-old-space-size=128',
        fileURLToPath(new URL('./image-processor-child.js', import.meta.url)),
      ],
      {
        stdio: ['pipe', 'pipe', 'ignore'],
        timeout: timeoutMs,
        env: { PATH: process.env.PATH },
      },
    );
    const chunks: Buffer[] = [];
    let size = 0;
    let exceededOutput = false;
    child.on('error', () => reject(new Error('Image processor unavailable')));
    child.stdin.on('error', () => {});
    child.stdout.on('data', (chunk: Buffer) => {
      size += chunk.length;
      if (size > avatarPolicy.maxOutputBytes) {
        exceededOutput = true;
        child.kill('SIGKILL');
      } else chunks.push(chunk);
    });
    child.on('close', (code, signal) => {
      if (signal && !exceededOutput) {
        reject(new Error(`Image processor killed (${signal})`));
        return;
      }
      if (exceededOutput || code === 2 || (code === 0 && !size)) {
        reject(new UnsafeImage('IMAGE_INVALID'));
        return;
      }
      if (code !== 0) {
        reject(new Error(`Image processor failed (${code})`));
        return;
      }
      resolve(Buffer.concat(chunks));
    });
    child.stdin.end(input);
  });
}
