// Deterministic artwork and test-portrait crops from the supplied earnings reference.
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const require = createRequire(new URL('../../backend/package.json', import.meta.url));
const sharp = require('sharp');
const fixture = fileURLToPath(new URL('../test/fixtures/host-earnings/', import.meta.url));
const output = fileURLToPath(new URL('../assets/art/', import.meta.url));
const source = fixture + 'reference.png';
for (const [name, left, top, width, height, illustration] of [
  ['host-earnings-lifetime.webp', 74, 496, 37, 38, false],
  ['host-earnings-activity.webp', 43, 965, 46, 49, false],
  ['host-earnings-message.webp', 606, 829, 38, 35, false],
]) {
  const { data } = await sharp(source).extract({ left, top, width, height }).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  const n = width * height, solid = new Uint8Array(n), outside = new Uint8Array(n), queue = new Int32Array(n);
  for (let i = 0; i < n; i++) {
    const rgb = [data[i * 3], data[i * 3 + 1], data[i * 3 + 2]], hi = Math.max(...rgb), lo = Math.min(...rgb);
    solid[i] = illustration ? (hi - lo) / Math.max(hi, 1) > 0.30 : lo < 175;
  }
  let head = 0, tail = 0;
  const push = i => { if (!solid[i] && !outside[i]) { outside[i] = 1; queue[tail++] = i; } };
  for (let x = 0; x < width; x++) { push(x); push((height - 1) * width + x); }
  for (let y = 0; y < height; y++) { push(y * width); push(y * width + width - 1); }
  while (head < tail) {
    const i = queue[head++], x = i % width, y = Math.floor(i / width);
    if (x) push(i - 1); if (x < width - 1) push(i + 1);
    if (y) push(i - width); if (y < height - 1) push(i + width);
  }
  const rgba = Buffer.alloc(n * 4);
  for (let i = 0; i < n; i++) {
    const k = i * 3, hi = Math.max(data[k], data[k + 1], data[k + 2]), lo = Math.min(data[k], data[k + 1], data[k + 2]);
    const alpha = outside[i] ? (illustration ? Math.max(0, Math.min(1, ((hi - lo) / Math.max(hi, 1) - .2) / .15)) : Math.max(0, Math.min(1, (225 - lo) / 55))) : 1;
    rgba[i * 4] = data[k]; rgba[i * 4 + 1] = data[k + 1]; rgba[i * 4 + 2] = data[k + 2]; rgba[i * 4 + 3] = Math.round(alpha * 255);
  }
  const info = await sharp(rgba, { raw: { width, height, channels: 4 } }).webp({ lossless: true, effort: 6 }).toFile(output + name);
  console.log(`${name}: ${info.size} bytes`);
}
// Portrait crops stay in test fixtures. Production always uses the actual account photo.
for (const [name, left, top, width, height] of [
  ['host.webp', 79, 295, 133, 133], ['aarav.webp', 73, 1161, 94, 94], ['poorvi.webp', 73, 1429, 94, 94],
]) await sharp(source).extract({ left, top, width, height }).webp({ lossless: true }).toFile(fixture + name);
