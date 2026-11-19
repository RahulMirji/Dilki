#!/usr/bin/env node
/**
 * Design token audit (docs/planning/ui_implementation_phases.md §4, step 1).
 *
 * Reads every SVG frame of the design set and writes tool/design/tokens.json: every hex
 * color with its use count, every text size/weight pair, and every rect radius.
 *
 * --check also verifies the app against it:
 *   - each color in lib/core/theme/app_colors.dart is one the frames use;
 *   - each FStyle size/weight pair in lib/core/theme/app_text.dart is one the frames use.
 * (Raw colors anywhere else in lib/ are caught by tool/content_gate.dart.)
 *
 * Run from apps/mobile:  node tool/design/audit_tokens.mjs [--check] [--design-dir DIR]
 * Exit code 1 when --check finds a value the frames do not contain.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const MOBILE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const args = process.argv.slice(2);
const check = args.includes('--check');
const dirArg = args.indexOf('--design-dir');
const designDir = dirArg >= 0 ? path.resolve(args[dirArg + 1]) : path.resolve(MOBILE, '../../docs/design_tasks/frndu-design/design');

if (!fs.existsSync(designDir)) {
  console.error(`design set not found: ${designDir}`);
  process.exit(2);
}

const colors = new Map();
const text = new Map();
const radii = new Map();
let frames = 0;
for (const folder of fs.readdirSync(designDir).sort()) {
  const dir = path.join(designDir, folder);
  if (folder.startsWith('_') || folder.startsWith('.') || !fs.statSync(dir).isDirectory()) continue;
  for (const file of fs.readdirSync(dir).filter((f) => f.endsWith('.svg'))) {
    frames++;
    const svg = fs.readFileSync(path.join(dir, file), 'utf8');
    for (const m of svg.matchAll(/(?:fill|stroke|stop-color|flood-color)="(#[0-9A-Fa-f]{6})"/g)) {
      const c = m[1].toUpperCase();
      colors.set(c, (colors.get(c) ?? 0) + 1);
    }
    for (const m of svg.matchAll(/<text\b[^>]*?font-size="([\d.]+)"[^>]*?font-weight="(\d+)"/g)) {
      const k = `${Number(m[1])}/${m[2]}`;
      text.set(k, (text.get(k) ?? 0) + 1);
    }
    for (const m of svg.matchAll(/<rect\b[^>]*?\srx="([\d.]+)"/g)) {
      const k = String(Number(m[1]));
      radii.set(k, (radii.get(k) ?? 0) + 1);
    }
  }
}

const byCount = (m) => Object.fromEntries([...m].sort((a, b) => b[1] - a[1]));
const tokens = { frames, colors: byCount(colors), text_styles: byCount(text), rect_radii: byCount(radii) };
fs.writeFileSync(path.join(MOBILE, 'tool/design/tokens.json'), `${JSON.stringify(tokens, null, 1)}\n`);
console.log(`audited ${frames} frames: ${colors.size} colors, ${text.size} text styles, ${radii.size} radii -> tool/design/tokens.json`);

if (check) {
  const problems = [];
  const appColors = fs.readFileSync(path.join(MOBILE, 'lib/core/theme/app_colors.dart'), 'utf8');
  for (const m of appColors.matchAll(/Color\(0x([0-9A-Fa-f]{8})\)/g)) {
    const hex = `#${m[1].slice(2).toUpperCase()}`;
    if (m[1].slice(0, 2).toUpperCase() !== 'FF') problems.push(`app_colors.dart: ${m[0]} is not opaque (use withValues(alpha:) on a token)`);
    if (!colors.has(hex)) problems.push(`app_colors.dart: ${hex} is not used by any frame`);
  }
  const appText = fs.readFileSync(path.join(MOBILE, 'lib/core/theme/app_text.dart'), 'utf8');
  for (const m of appText.matchAll(/FStyle\(size:\s*([\d.]+),\s*weight:\s*FontWeight\.w(\d+)/g)) {
    const k = `${Number(m[1])}/${m[2]}`;
    if (!text.has(k)) problems.push(`app_text.dart: text style ${k} is not used by any frame`);
  }
  if (problems.length) {
    problems.forEach((p) => console.error(p));
    process.exit(1);
  }
  console.log('check: every app color and text style appears in the frames');
}
