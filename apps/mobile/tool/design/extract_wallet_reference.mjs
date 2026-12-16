// Deterministic asset extraction from the owner-supplied Wallet reference.
// Usage: node tool/design/extract_wallet_reference.mjs
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const require = createRequire(new URL('../../../backend/package.json', import.meta.url));
const sharp = require('sharp');
const source = fileURLToPath(new URL('../../test/fixtures/wallet/reference.png', import.meta.url));
const output = fileURLToPath(new URL('../../assets/art/', import.meta.url));
const regions = [
  ['diamond-gem.webp', 103, 579, 108, 107],
  ['diamond-pair.webp', 361, 575, 139, 112],
  ['diamond-trio.webp', 632, 572, 151, 116],
  ['diamond-crystals.webp', 83, 899, 151, 125],
  ['diamond-crystals-popular.webp', 338, 925, 182, 96],
  ['diamond-chest.webp', 635, 894, 151, 132],
  ['diamond-chest-small.webp', 80, 1226, 157, 125],
  ['diamond-chest-medium.webp', 359, 1223, 153, 128],
  ['diamond-chest-large.webp', 626, 1227, 170, 128],
  ['diamond-balance-crystals.webp', 26, 210, 806, 225],
];
for (const [name, left, top, width, height] of regions) {
  const { data } = await sharp(source).extract({ left, top, width, height }).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  const total = width * height;
  const strength = new Float32Array(total);
  const solid = new Uint8Array(total);
  const bg = new Float32Array(total * 3);
  for (let i = 0; i < total; i++) {
    const k = i * 3;
    const popular = name === 'diamond-crystals-popular.webp';
    bg[k] = popular ? 236 : 253; bg[k + 1] = popular ? 237 : 249; bg[k + 2] = popular ? 255 : 244;
    const chroma = Math.max(data[k + 2] - data[k], data[k + 2] - data[k + 1]);
    const bright = ((data[k] + data[k + 1] + data[k + 2]) - (bg[k] + bg[k + 1] + bg[k + 2])) / 3;
    strength[i] = popular ? Math.max(chroma - 42, data[k] > 249 && data[k + 1] > 249 && data[k + 2] > 249 ? 30 : 0) : chroma;
    solid[i] = strength[i] > 22 ? 1 : 0;
  }
  // Fill interior white facets while preserving the transparent gaps between gems.
  const outside = new Uint8Array(total), queue = new Int32Array(total);
  let head = 0, tail = 0;
  function push(i) { if (!solid[i] && !outside[i]) { outside[i] = 1; queue[tail++] = i; } }
  for (let x = 0; x < width; x++) { push(x); push((height - 1) * width + x); }
  for (let y = 0; y < height; y++) { push(y * width); push(y * width + width - 1); }
  while (head < tail) {
    const i = queue[head++], x = i % width, y = Math.floor(i / width);
    if (x) push(i - 1); if (x < width - 1) push(i + 1);
    if (y) push(i - width); if (y < height - 1) push(i + width);
  }
  const rgba = Buffer.alloc(total * 4);
  for (let i = 0; i < total; i++) {
    const isBalance = name === 'diamond-balance-crystals.webp';
    const alpha = isBalance
      ? Math.max(0, Math.min(1, ((i % width) - 430) / 100))
      : outside[i] ? Math.max(0, Math.min(1, (strength[i] - 5) / 24)) : 1;
    for (let c = 0; c < 3; c++) rgba[i * 4 + c] = isBalance ? data[i * 3 + c] : alpha ? Math.max(0, Math.min(255, (data[i * 3 + c] - bg[i * 3 + c] * (1 - alpha)) / alpha)) : 0;
    rgba[i * 4 + 3] = Math.round(alpha * 255);
  }
  const info = await sharp(rgba, { raw: { width, height, channels: 4 } }).webp({ lossless: true, effort: 6 }).toFile(output + name);
  console.log(`${name}: ${width}x${height}, ${info.size} bytes`);
}
