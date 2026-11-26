import sharp from 'sharp';
import { avatarPolicy } from '../domain/avatar-policy.js';
sharp.cache(false);
sharp.concurrency(1);
try {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of process.stdin) {
    size += chunk.length;
    if (size > avatarPolicy.maxInputBytes) throw new Error('INPUT_LIMIT');
    chunks.push(chunk);
  }
  const input = Buffer.concat(chunks);
  const options = {
    limitInputPixels: avatarPolicy.maxPixels,
    failOn: 'warning' as const,
    sequentialRead: true,
  };
  const metadata = await sharp(input, options).metadata();
  if (
    !['jpeg', 'png', 'webp'].includes(metadata.format ?? '') ||
    (metadata.pages ?? 1) !== 1 ||
    !metadata.width ||
    !metadata.height
  )
    throw new Error('FORMAT');
  let output: Buffer | undefined;
  for (const dimension of [512, 448, 384, 320, 256]) {
    for (const quality of [85, 75, 65, 55]) {
      const bytes = await sharp(input, options)
        .autoOrient()
        .resize(dimension, dimension, {
          fit: 'cover',
          withoutEnlargement: true,
        })
        .flatten({ background: '#f5efe7' })
        .toColourspace('srgb')
        .webp({ quality, effort: 4 })
        .toBuffer();
      if (bytes.length <= avatarPolicy.maxOutputBytes) {
        output = bytes;
        break;
      }
    }
    if (output) break;
  }
  if (!output) throw new Error('OUTPUT_LIMIT');
  process.stdout.write(output);
} catch {
  process.exitCode = 2;
}
