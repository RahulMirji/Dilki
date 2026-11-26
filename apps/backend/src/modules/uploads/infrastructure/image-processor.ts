import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { UnsafeImage } from './media-scanner.js';
import { avatarPolicy } from '../domain/avatar-policy.js';
export function processAvatar(input: Buffer, type: string): Promise<Buffer> {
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
        timeout: 15_000,
        env: { PATH: process.env.PATH },
      },
    );
    const chunks: Buffer[] = [];
    let size = 0;
    child.on('error', () => reject(new Error('Image processor unavailable')));
    child.stdin.on('error', () => {});
    child.stdout.on('data', (chunk: Buffer) => {
      size += chunk.length;
      if (size > avatarPolicy.maxOutputBytes) child.kill('SIGKILL');
      else chunks.push(chunk);
    });
    child.on('close', (code) => {
      if (code !== 0 || !size || size > avatarPolicy.maxOutputBytes)
        reject(new UnsafeImage('IMAGE_INVALID'));
      else resolve(Buffer.concat(chunks));
    });
    child.stdin.end(input);
  });
}
