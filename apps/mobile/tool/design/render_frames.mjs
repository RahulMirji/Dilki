#!/usr/bin/env node
// Deterministic, offline SVG -> PNG renderer for the Dilki design frames.
//
//   node tool/design/render_frames.mjs [--design-dir DIR] [--out DIR] [--scale N] [--jobs N]
//                                      [--only SEL ...] [--list] [--force]
//
// Each SVG is inlined into a throw-away HTML page (so the bundled fonts and the local photos
// can be used), screenshotted with headless Chrome and written as <frame>.png. Zero npm
// dependencies: Node >= 18 plus a local Chrome/Chromium. See README.md for details.

import { spawn, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import fsp from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

// ---------------------------------------------------------------------------------------------
// Defaults
// ---------------------------------------------------------------------------------------------

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url)); // apps/mobile/tool/design
const MOBILE_DIR = path.resolve(SCRIPT_DIR, '..', '..'); // apps/mobile

const DEFAULTS = {
  // "../../design" is relative to apps/mobile (the Flutter project root): the repo-level design/ submodule,
  // which keeps its frames in its own design/ folder.
  designDir: path.resolve(MOBILE_DIR, '../../design/design'),
  outDir: path.join(MOBILE_DIR, 'build', 'parity', 'expected'), // build/ is git-ignored
  fontsDir: path.join(MOBILE_DIR, 'assets', 'fonts'),
  scale: 3,
  jobs: 4,
  budgetMs: 3000, // Chrome --virtual-time-budget (virtual ms, costs ~no real time)
  timeoutSec: 120,
  retries: 1,
};

/** Photos in the SVGs point here; they are rewritten to <img-dir> (see prepareSvg). */
const REMOTE_IMG_PREFIX = 'https://frndu-prototype.vercel.app/img/';

/** Bundled fonts, exposed to the page as @font-face (family + weight -> file in --fonts-dir). */
const FONT_FACES = [
  { family: 'Plus Jakarta Sans', weight: 400, file: 'PlusJakartaSans-Regular.ttf' },
  { family: 'Plus Jakarta Sans', weight: 500, file: 'PlusJakartaSans-Medium.ttf' },
  { family: 'Plus Jakarta Sans', weight: 600, file: 'PlusJakartaSans-SemiBold.ttf' },
  { family: 'Plus Jakarta Sans', weight: 700, file: 'PlusJakartaSans-Bold.ttf' },
  { family: 'Noto Sans Devanagari', weight: 400, file: 'NotoSansDevanagari-Regular.ttf' },
  { family: 'Noto Sans Devanagari', weight: 500, file: 'NotoSansDevanagari-Medium.ttf' },
  { family: 'Noto Sans Devanagari', weight: 600, file: 'NotoSansDevanagari-SemiBold.ttf' },
  { family: 'Noto Sans Devanagari', weight: 700, file: 'NotoSansDevanagari-Bold.ttf' },
  ...['Kannada', 'Tamil', 'Telugu'].flatMap((script) =>
    [
      [400, 'Regular'],
      [500, 'Medium'],
      [600, 'SemiBold'],
      [700, 'Bold'],
    ].map(([weight, name]) => ({ family: `Noto Sans ${script}`, weight, file: `NotoSans${script}-${name}.ttf` })),
  ),
];

/**
 * In-page self-check. Once the page has loaded it forces a layout (so every @font-face that the
 * text needs is requested), waits for the font set and logs which faces loaded / failed. The
 * tool reads that line from Chrome's stderr, so a font that silently fell back to a system font
 * fails the frame instead of producing a wrong PNG. Allowed by CSP through its sha256 hash.
 */
const FONT_REPORT_SCRIPT =
  "window.addEventListener('load',function(){void document.body.offsetHeight;" +
  'document.fonts.ready.then(function(){var l=[],e=[];document.fonts.forEach(function(f){' +
  "var k=String(f.family).replace(/[\"']/g,'').replace(/ /g,'_')+':'+f.weight;" +
  "if(f.status==='loaded')l.push(k);else if(f.status==='error')e.push(k);});" +
  "console.log('DILKI_FONTS loaded='+l.join(',')+' error='+e.join(','));});});";
const FONT_REPORT_HASH = createHash('sha256').update(FONT_REPORT_SCRIPT).digest('base64');

/** Console messages from the page that mean "a resource did not load / was blocked". */
const CONSOLE_PROBLEM_RE =
  /Content Security Policy|Failed to load resource|net::ERR_|Refused to|Uncaught|not allowed to load/i;

const USAGE = `Usage: node tool/design/render_frames.mjs [options]

Renders the Dilki design SVG frames to PNG with headless Chrome (offline, deterministic).

Options:
  --design-dir DIR   folder with one sub-folder per screen
                     (default: <repo>/design/design)
  --out DIR          output folder, flat, <frame>.png   (default: apps/mobile/build/parity/expected)
  --scale N          device scale factor                (default: 3, so 390x844 -> 1170x2532)
  --jobs N           parallel Chrome processes          (default: 4)
  --only SEL ...     one or more selectors (default: all frames):
                       screen id     02  03A  06.1  00C (00C = 00_Components, 00 = 00_App-Shell)
                       folder name   02_Phone-Input
                       name prefix   02_Phone-Input_Empty   (add .svg for exactly that frame)
  --list             print the matching frames and exit
  --force            re-render even if an up-to-date PNG already exists
  --quiet            only print failures and the summary line

Advanced:
  --img-dir DIR      local copies of the photos          (default: <design-dir>/../img)
  --fonts-dir DIR    folder with the bundled TTFs        (default: apps/mobile/assets/fonts)
  --budget MS        Chrome virtual-time budget          (default: ${DEFAULTS.budgetMs})
  --timeout SEC      kill a Chrome run after SEC seconds (default: ${DEFAULTS.timeoutSec})
  --retries N        extra attempts for a failed frame   (default: ${DEFAULTS.retries})
  --no-selfcheck     do not verify in the page that the bundled fonts loaded (not recommended)
  --transparent      keep the alpha channel (RGBA PNG) instead of compositing on white; used for art assets
  --debug            keep each run's temp dir (page + profile) and print the Chrome command and log
  -h, --help         show this help

Environment: CHROME_BIN overrides the Chrome/Chromium executable.
Exit code: 0 ok, 1 at least one frame failed, 2 usage / setup error.
`;

class UsageError extends Error {}

// ---------------------------------------------------------------------------------------------
// CLI
// ---------------------------------------------------------------------------------------------

function parseArgs(argv) {
  const opts = {
    designDir: undefined,
    outDir: undefined,
    imgDir: undefined,
    fontsDir: undefined,
    scale: DEFAULTS.scale,
    jobs: DEFAULTS.jobs,
    budgetMs: DEFAULTS.budgetMs,
    timeoutSec: DEFAULTS.timeoutSec,
    retries: DEFAULTS.retries,
    only: [],
    list: false,
    force: false,
    quiet: false,
    selfcheck: true,
    transparent: false,
    debug: false,
    help: false,
  };

  for (let i = 0; i < argv.length; i++) {
    let arg = argv[i];
    let inline;
    if (arg.startsWith('--') && arg.includes('=')) {
      inline = arg.slice(arg.indexOf('=') + 1);
      arg = arg.slice(0, arg.indexOf('='));
    }
    const value = () => {
      if (inline !== undefined) return inline;
      const next = argv[i + 1];
      if (next === undefined || next.startsWith('--')) throw new UsageError(`${arg} needs a value`);
      i++;
      return next;
    };
    const number = (min, max, integer) => {
      const raw = value();
      const n = Number(raw);
      if (!Number.isFinite(n) || n < min || n > max || (integer && !Number.isInteger(n))) {
        throw new UsageError(`${arg} must be ${integer ? 'an integer' : 'a number'} between ${min} and ${max} (got "${raw}")`);
      }
      return n;
    };

    switch (arg) {
      case '--design-dir': opts.designDir = path.resolve(value()); break;
      case '--out': opts.outDir = path.resolve(value()); break;
      case '--img-dir': opts.imgDir = path.resolve(value()); break;
      case '--fonts-dir': opts.fontsDir = path.resolve(value()); break;
      case '--scale': opts.scale = number(0.25, 8, false); break;
      case '--jobs': opts.jobs = number(1, 32, true); break;
      case '--budget': opts.budgetMs = number(100, 600000, true); break;
      case '--timeout': opts.timeoutSec = number(5, 3600, false); break;
      case '--retries': opts.retries = number(0, 5, true); break;
      case '--only': {
        // One or more selectors; stops at the next --flag. Commas also separate selectors.
        const first = inline !== undefined ? [inline] : [];
        while (inline === undefined && argv[i + 1] !== undefined && !argv[i + 1].startsWith('--')) first.push(argv[++i]);
        const sels = first.flatMap((s) => s.split(',')).map((s) => s.trim()).filter(Boolean);
        if (sels.length === 0) throw new UsageError('--only needs at least one selector');
        opts.only.push(...sels);
        break;
      }
      case '--list': opts.list = true; break;
      case '--force': opts.force = true; break;
      case '--quiet': opts.quiet = true; break;
      case '--no-selfcheck': opts.selfcheck = false; break;
      case '--transparent': opts.transparent = true; break;
      case '--debug': opts.debug = true; break;
      case '-h': case '--help': opts.help = true; break;
      default:
        throw new UsageError(`unknown argument "${argv[i]}" (try --help)`);
    }
  }
  return opts;
}

// ---------------------------------------------------------------------------------------------
// Frame discovery and selection
// ---------------------------------------------------------------------------------------------

/** Screen id as used in design/README.md: the folder prefix ("02", "03A", "06.1"); 00C = components. */
function screenIdOf(folder) {
  if (folder === '00_Components') return '00C';
  const m = /^([^_]+)_/.exec(folder);
  return m ? m[1] : folder;
}

const byCodeUnit = (a, b) => (a < b ? -1 : a > b ? 1 : 0);

async function discoverFrames(designDir) {
  let entries;
  try {
    entries = await fsp.readdir(designDir, { withFileTypes: true });
  } catch (err) {
    throw new UsageError(`cannot read design dir "${designDir}": ${err.code || err.message}`);
  }
  const frames = [];
  const seen = new Map();
  for (const entry of entries.filter((e) => e.isDirectory()).sort((a, b) => byCodeUnit(a.name, b.name))) {
    if (entry.name.startsWith('_') || entry.name.startsWith('.')) continue; // _assets, _gen, _refs
    const dir = path.join(designDir, entry.name);
    const files = (await fsp.readdir(dir))
      .filter((f) => f.toLowerCase().endsWith('.svg'))
      .map((file) => ({ file, name: file.slice(0, -'.svg'.length) }))
      .sort((a, b) => byCodeUnit(a.name, b.name)); // by frame name, so "Default" precedes "Default-Scrolled"
    for (const { file, name } of files) {
      if (seen.has(name)) {
        throw new UsageError(`duplicate frame name "${name}" in ${seen.get(name)} and ${entry.name} (output is flat)`);
      }
      seen.set(name, entry.name);
      frames.push({ folder: entry.name, id: screenIdOf(entry.name), name, svgPath: path.join(dir, file) });
    }
  }
  return frames;
}

/** Applies --only. Throws UsageError if a selector matches nothing. No selectors = everything. */
function selectFrames(frames, selectors) {
  if (selectors.length === 0) return frames;
  const ids = new Set(frames.map((f) => f.id.toLowerCase()));
  const folders = new Set(frames.map((f) => f.folder.toLowerCase()));

  const matchers = selectors.map((raw) => {
    // Accept paths too: ".../02_Phone-Input/02_Phone-Input_Empty.svg" -> "02_Phone-Input_Empty.svg".
    const trimmed = raw.replace(/\\/g, '/').replace(/\/+$/, '');
    const sel = trimmed.slice(trimmed.lastIndexOf('/') + 1);
    const lower = sel.toLowerCase();
    let test;
    if (/\.(svg|png)$/.test(lower)) {
      const exact = lower.replace(/\.(svg|png)$/, '');
      test = (f) => f.name.toLowerCase() === exact;
    } else if (ids.has(lower)) {
      test = (f) => f.id.toLowerCase() === lower; // exact, so "03" does not pull in "03A"
    } else if (folders.has(lower)) {
      test = (f) => f.folder.toLowerCase() === lower;
    } else {
      test = (f) => f.name.toLowerCase().startsWith(lower);
    }
    return { raw, test, hits: 0 };
  });

  const selected = frames.filter((f) => {
    let hit = false;
    for (const m of matchers) {
      if (m.test(f)) {
        m.hits++;
        hit = true;
      }
    }
    return hit;
  });
  const unmatched = matchers.filter((m) => m.hits === 0).map((m) => m.raw);
  if (unmatched.length > 0) {
    throw new UsageError(`no frame matches: ${unmatched.join(', ')} (use --list to see the frame names)`);
  }
  return selected;
}

// ---------------------------------------------------------------------------------------------
// SVG -> HTML
// ---------------------------------------------------------------------------------------------

const escapeAttr = (s) =>
  s.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/'/g, '&#39;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

/** width/height of the root <svg> in CSS px (falls back to the viewBox). */
function readSvgSize(svg) {
  const tag = /<svg\b((?:"[^"]*"|'[^']*'|[^>"'])*)>/.exec(svg);
  if (!tag) throw new Error('no <svg> root element');
  const attr = (name) => {
    const m = new RegExp(`\\s${name}\\s*=\\s*(?:"([^"]*)"|'([^']*)')`).exec(tag[1]);
    return m ? (m[1] ?? m[2]).trim() : undefined;
  };
  const px = (v) => {
    const m = /^([0-9]*\.?[0-9]+)\s*(?:px)?$/.exec(v ?? '');
    return m ? Number(m[1]) : undefined;
  };
  let width = px(attr('width'));
  let height = px(attr('height'));
  if (width === undefined || height === undefined) {
    const vb = (attr('viewBox') ?? '').split(/[\s,]+/).map(Number);
    if (vb.length === 4 && vb.every(Number.isFinite)) {
      width ??= vb[2];
      height ??= vb[3];
    }
  }
  if (!(width > 0) || !(height > 0)) throw new Error('cannot determine the size of the root <svg>');
  return { width, height };
}

const safeDecode = (s) => {
  try {
    return decodeURIComponent(s);
  } catch {
    return s;
  }
};

/**
 * Makes an SVG self-contained and offline:
 *   - drops the Google Fonts @import (the fonts come from @font-face in the wrapper page)
 *   - points the prototype photos at the local img dir (file:// URLs)
 */
function prepareSvg(raw, ctx) {
  let svg = raw.replace(/^\uFEFF/, '').replace(/^\s*<\?xml[^>]*\?>\s*/, '').replace(/^\s*<!DOCTYPE[^>]*>\s*/i, '');

  svg = svg.replace(/(<style\b[^>]*>)([\s\S]*?)(<\/style>)/gi, (_m, open, css, close) =>
    open + css.replace(/@import\s+(?:url\(\s*(?:"[^"]*"|'[^']*'|[^)]*)\s*\)|"[^"]*"|'[^']*')[^;]*;?/gi, '') + close,
  );

  const missing = new Set();
  const prefix = REMOTE_IMG_PREFIX.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&');
  svg = svg.replace(new RegExp(`${prefix}([^"'()\\s<>?#]+)`, 'g'), (_m, file) => {
    const local = path.join(ctx.imgDir, safeDecode(file));
    if (!fs.existsSync(local)) missing.add(file);
    return escapeAttr(pathToFileURL(local).href);
  });
  if (missing.size > 0) {
    throw new Error(`photo(s) not found in ${ctx.imgDir}: ${[...missing].join(', ')}`);
  }

  const warnings = [];
  const withoutComments = svg.replace(/<!--[\s\S]*?-->/g, '');
  const external = new Set(
    (withoutComments.match(/\b(?:https?|ftp|wss?):\/\/[^\s"'<>()]+/gi) ?? []).filter(
      (u) => !/^https?:\/\/www\.w3\.org\//i.test(u),
    ),
  );
  if (external.size > 0) warnings.push(`external URL(s) left in the SVG (blocked offline): ${[...external].join(' ')}`);
  if (/@import/i.test(withoutComments)) warnings.push('an @import is still present in the SVG');

  return {
    svg,
    warnings,
    hasText: /<text\b/.test(withoutComments),
    hasDevanagari: /[\u0900-\u097F]/.test(withoutComments),
    // Kannada, Tamil and Telugu (the other app languages of 01.1), each in its Noto family.
    scripts: [
      ['Kannada', /[\u0C80-\u0CFF]/],
      ['Tamil', /[\u0B80-\u0BFF]/],
      ['Telugu', /[\u0C00-\u0C7F]/],
    ].filter(([, re]) => re.test(withoutComments)).map(([name]) => name),
  };
}

function buildFontCss(fontsDir) {
  return FONT_FACES.map(({ family, weight, file }) => {
    const url = pathToFileURL(path.join(fontsDir, file)).href;
    // font-display:block: if a font ever failed to load, text stays invisible instead of silently
    // falling back to a different typeface.
    return `@font-face{font-family:'${family}';font-style:normal;font-weight:${weight};font-display:block;src:url("${url}") format("truetype");}`;
  }).join('\n');
}

function buildHtml(svg, fontCss, selfcheck) {
  // Defence in depth for "offline": the page may only touch local files (and the one script above).
  const csp = [
    "default-src 'none'",
    'img-src file: data:',
    'font-src file:',
    "style-src 'unsafe-inline'",
    selfcheck ? `script-src 'sha256-${FONT_REPORT_HASH}'` : "script-src 'none'",
    "base-uri 'none'",
    "form-action 'none'",
  ].join('; ');
  return `<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="${csp}">
<title>dilki frame</title>
<style>
${fontCss}
html,body{margin:0;padding:0;background:transparent;overflow:hidden}
body>svg{display:block}
</style>
</head>
<body>
${svg}
${selfcheck ? `<script>${FONT_REPORT_SCRIPT}</script>\n` : ''}</body>
</html>
`;
}

// ---------------------------------------------------------------------------------------------
// PNG helpers (IHDR is enough to verify the pixel size)
// ---------------------------------------------------------------------------------------------

const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
const PNG_IEND = Buffer.from('0000000049454e44ae426082', 'hex');

/** head = first 33 bytes, tail = last 12 bytes of the file. */
function parsePngEnds(head, tail) {
  if (head.length < 33 || !head.subarray(0, 8).equals(PNG_SIGNATURE) || head.toString('latin1', 12, 16) !== 'IHDR') {
    return { ok: false, reason: 'not a PNG file' };
  }
  const info = { ok: true, width: head.readUInt32BE(16), height: head.readUInt32BE(20) };
  if (!tail.equals(PNG_IEND)) return { ok: false, reason: 'truncated PNG (no IEND chunk)', ...info };
  return info;
}

function inspectPngBuffer(buf) {
  return parsePngEnds(buf.subarray(0, 33), buf.subarray(Math.max(0, buf.length - 12)));
}

async function inspectPngFile(file) {
  let fh;
  try {
    fh = await fsp.open(file, 'r');
    const { size } = await fh.stat();
    if (size < 45) return { ok: false, reason: 'file too small to be a PNG' };
    const head = Buffer.alloc(33);
    const tail = Buffer.alloc(12);
    await fh.read(head, 0, 33, 0);
    await fh.read(tail, 0, 12, size - 12);
    return parsePngEnds(head, tail);
  } catch (err) {
    return { ok: false, reason: err.code || err.message };
  } finally {
    await fh?.close();
  }
}

// ---------------------------------------------------------------------------------------------
// Chrome
// ---------------------------------------------------------------------------------------------

function findChrome() {
  if (process.env.CHROME_BIN) {
    if (!fs.existsSync(process.env.CHROME_BIN)) {
      throw new UsageError(`CHROME_BIN points to a missing file: ${process.env.CHROME_BIN}`);
    }
    return process.env.CHROME_BIN;
  }
  const absolute = [
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/Applications/Chromium.app/Contents/MacOS/Chromium',
    '/Applications/Google Chrome Canary.app/Contents/MacOS/Google Chrome Canary',
  ];
  for (const p of absolute) if (fs.existsSync(p)) return p;
  const names = ['google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser', 'chrome'];
  for (const dir of (process.env.PATH ?? '').split(path.delimiter).filter(Boolean)) {
    for (const n of names) {
      const p = path.join(dir, n);
      if (fs.existsSync(p)) return p;
    }
  }
  throw new UsageError('Chrome not found. Install Google Chrome or set CHROME_BIN=/path/to/chrome');
}

function chromeVersion(chrome) {
  const r = spawnSync(chrome, ['--version'], { encoding: 'utf8', timeout: 15000 });
  return (r.stdout || '').trim() || 'unknown version';
}

function chromeArgs({ profileDir, shotPath, pageUrl, winW, winH, scale, budgetMs, transparent }) {
  return [
    ...(transparent ? ['--default-background-color=00000000'] : []), // RGBA output for art assets
    // --- required behaviour -------------------------------------------------------------
    '--headless=new',
    '--disable-gpu', // software raster: no GPU-dependent output
    '--hide-scrollbars',
    '--no-sandbox',
    '--allow-file-access-from-files', // lets the file:// page load the file:// @font-face fonts
    `--force-device-scale-factor=${scale}`,
    `--window-size=${winW},${winH}`,
    `--screenshot=${shotPath}`,
    `--virtual-time-budget=${budgetMs}`,
    `--user-data-dir=${profileDir}`, // fresh profile per run
    '--font-render-hinting=none',
    '--disable-lcd-text', // grayscale AA, no sub-pixel (LCD) colour fringes
    '--run-all-compositor-stages-before-draw',
    '--host-resolver-rules=MAP * ~NOTFOUND', // every hostname fails to resolve: nothing can go online
    // --- hermetic / quiet (do not change the pixels) --------------------------------------
    '--force-color-profile=srgb', // never apply the display's ICC profile
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-background-networking',
    '--disable-component-update',
    '--disable-sync',
    '--disable-extensions',
    '--metrics-recording-only',
    '--mute-audio',
    '--use-mock-keychain', // macOS: never touch the real keychain
    '--password-store=basic',
    '--enable-logging=stderr', // console messages (CSP / font self-check) arrive on stderr
    pageUrl,
  ];
}

/** Runs Chrome to completion. Resolves with { code, signal, timedOut, output }. Never rejects. */
function runChrome(ctx, args) {
  return new Promise((resolve) => {
    const child = spawn(ctx.chrome, args, {
      stdio: ['ignore', 'pipe', 'pipe'],
      detached: process.platform !== 'win32', // own process group, so the whole tree can be killed
    });
    ctx.children.add(child);
    let output = '';
    const MAX = 256 * 1024;
    const collect = (chunk) => {
      output += chunk.toString('utf8');
      if (output.length > MAX) output = output.slice(-MAX);
    };
    child.stdout.on('data', collect);
    child.stderr.on('data', collect);

    let timedOut = false;
    const timer = setTimeout(() => {
      timedOut = true;
      killTree(child);
    }, ctx.timeoutSec * 1000);

    // 'close' only fires once every holder of our stdout/stderr pipes has let go, and Chrome's helper
    // processes inherit those pipes. So when the main process has exited but a straggler lingers,
    // kill the process group after a short grace period instead of waiting for it.
    let exitInfo;
    let reaper;
    child.on('exit', (code, signal) => {
      exitInfo = { code, signal };
      reaper = setTimeout(() => killTree(child), 500);
    });

    const finish = (code, signal) => {
      clearTimeout(timer);
      clearTimeout(reaper);
      killTree(child); // reap stragglers (crashpad, utility processes) of this run's process group
      ctx.children.delete(child);
      resolve({ code, signal, timedOut, output });
    };
    child.on('error', (err) => {
      output += `\nspawn error: ${err.message}`;
      finish(-1, null);
    });
    child.on('close', (code, signal) => finish(exitInfo?.code ?? code, exitInfo?.signal ?? signal));
  });
}

function killTree(child) {
  if (child.pid === undefined) return;
  try {
    if (process.platform === 'win32') child.kill('SIGKILL');
    else process.kill(-child.pid, 'SIGKILL');
  } catch {
    // already gone
  }
}

/** Looks at what the page logged. Returns a list of problems (empty = clean). */
function checkChromeLog(output, job, selfcheck) {
  const problems = [];
  const consoleLines = [];
  for (const line of output.split(/\r?\n/)) {
    const m = /CONSOLE[^\]]*\]\s*(.*)$/.exec(line);
    if (m) consoleLines.push(m[1]);
  }
  for (const l of consoleLines) {
    if (!l.includes('DILKI_FONTS') && CONSOLE_PROBLEM_RE.test(l)) problems.push(`page error: ${l.slice(0, 300)}`);
  }
  if (selfcheck) {
    const reportLine = consoleLines.find((l) => l.includes('DILKI_FONTS'));
    const m = reportLine && /DILKI_FONTS loaded=(\S*) error=(\S*?)"/.exec(reportLine);
    if (!m) {
      problems.push('font self-check did not report (retry, or use --no-selfcheck if Chrome stopped logging console messages)');
    } else {
      const loaded = m[1].split(',').filter(Boolean);
      const failed = m[2].split(',').filter(Boolean);
      if (failed.length > 0) problems.push(`bundled font(s) failed to load: ${failed.join(', ')}`);
      if (job.hasText && !loaded.some((k) => k.startsWith('Plus_Jakarta_Sans:'))) {
        problems.push('Plus Jakarta Sans was not loaded (text would use a system font)');
      }
      if (job.hasDevanagari && !loaded.some((k) => k.startsWith('Noto_Sans_Devanagari:'))) {
        problems.push('Noto Sans Devanagari was not loaded (Hindi text would use a system font)');
      }
      for (const script of job.scripts ?? []) {
        if (!loaded.some((k) => k.startsWith(`Noto_Sans_${script}:`))) {
          problems.push(`Noto Sans ${script} was not loaded (${script} text would use a system font)`);
        }
      }
    }
  }
  return problems;
}

const NOISE_RE = /CVDisplayLink|allocator multiple times|task_policy_set|No machine level policy|bytes written to file/;
const tailOf = (output, n = 8) =>
  output.split(/\r?\n/).filter((l) => l.trim() && !NOISE_RE.test(l)).slice(-n).join('\n    ');

// ---------------------------------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------------------------------

async function rmQuiet(dir) {
  await fsp.rm(dir, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 }).catch(() => {});
}

const shellQuote = (argv) =>
  argv.map((a) => (/^[\w@%+=:,./~-]+$/.test(a) ? a : `'${a.replace(/'/g, `'\\''`)}'`)).join(' ');

/** One Chrome run for one frame. Throws on any problem; leaves nothing in the out dir on failure. */
async function renderOnce(ctx, job) {
  const workDir = await fsp.mkdtemp(path.join(os.tmpdir(), 'dilki-render-'));
  ctx.tmpDirs.add(workDir);
  try {
    const htmlPath = path.join(workDir, 'frame.html');
    const shotPath = path.join(workDir, 'shot.png');
    await fsp.writeFile(htmlPath, job.html, 'utf8');

    const args = chromeArgs({
      profileDir: path.join(workDir, 'profile'),
      shotPath,
      pageUrl: pathToFileURL(htmlPath).href,
      winW: Math.ceil(job.width),
      winH: Math.ceil(job.height),
      scale: ctx.scale,
      budgetMs: ctx.budgetMs,
      transparent: ctx.transparent,
    });
    const run = await runChrome(ctx, args);
    if (ctx.debug) {
      const lines = run.output.trimEnd().split(/\r?\n/).map((l) => `[debug]   ${l}`);
      console.error(`[debug] ${job.frame.name}: work dir ${workDir} (kept)\n[debug] ${shellQuote([ctx.chrome, ...args])}\n${lines.join('\n')}`);
    }
    if (ctx.aborted) throw new Error('aborted');
    if (run.timedOut) throw new Error(`Chrome timed out after ${ctx.timeoutSec}s`);
    if (run.code !== 0) {
      throw new Error(`Chrome exited with ${run.signal ? `signal ${run.signal}` : `code ${run.code}`}\n    ${tailOf(run.output)}`);
    }

    let png;
    try {
      png = await fsp.readFile(shotPath);
    } catch {
      throw new Error(`Chrome did not write a screenshot\n    ${tailOf(run.output)}`);
    }
    const info = inspectPngBuffer(png);
    if (!info.ok) throw new Error(`bad screenshot: ${info.reason}`);
    if (info.width !== job.expectedW || info.height !== job.expectedH) {
      throw new Error(`screenshot is ${info.width}x${info.height}, expected ${job.expectedW}x${job.expectedH}`);
    }
    const problems = checkChromeLog(run.output, job, ctx.selfcheck);
    if (problems.length > 0) throw new Error(problems.join('\n    '));

    // Publish atomically: never leave a partial / wrong PNG under the final name.
    const finalPath = path.join(ctx.outDir, `${job.frame.name}.png`);
    const partPath = `${finalPath}.${process.pid}.part`;
    try {
      await fsp.writeFile(partPath, png);
      await fsp.rename(partPath, finalPath);
    } catch (err) {
      await fsp.rm(partPath, { force: true }).catch(() => {});
      throw err;
    }
    return { width: info.width, height: info.height, bytes: png.length };
  } finally {
    if (!ctx.debug) await rmQuiet(workDir); // --debug keeps the page + profile for inspection
    ctx.tmpDirs.delete(workDir);
  }
}

/** Skip test: a valid PNG of the expected size that is not older than its SVG. */
async function isUpToDate(ctx, job) {
  const png = path.join(ctx.outDir, `${job.frame.name}.png`);
  try {
    const [pngStat, svgStat] = await Promise.all([fsp.stat(png), fsp.stat(job.frame.svgPath)]);
    if (pngStat.mtimeMs < svgStat.mtimeMs) return false;
  } catch {
    return false;
  }
  const info = await inspectPngFile(png);
  return info.ok && info.width === job.expectedW && info.height === job.expectedH;
}

async function processFrame(ctx, frame) {
  const started = performance.now();
  const label = frame.name;
  let job;
  try {
    const raw = await fsp.readFile(frame.svgPath, 'utf8');
    const prepared = prepareSvg(raw, ctx);
    const { width, height } = readSvgSize(prepared.svg);
    job = {
      frame,
      width,
      height,
      expectedW: Math.round(width * ctx.scale),
      expectedH: Math.round(height * ctx.scale),
      hasText: prepared.hasText,
      hasDevanagari: prepared.hasDevanagari,
      scripts: prepared.scripts,
      html: buildHtml(prepared.svg, ctx.fontCss, ctx.selfcheck),
    };
    for (const w of prepared.warnings) report(ctx, `  warning  ${label}: ${w}`, true);
  } catch (err) {
    return { frame, status: 'failed', ms: performance.now() - started, error: err.message };
  }

  if (!ctx.force && (await isUpToDate(ctx, job))) {
    return { frame, status: 'skipped', ms: performance.now() - started };
  }

  let lastError;
  for (let attempt = 0; attempt <= ctx.retries; attempt++) {
    if (ctx.aborted) break;
    try {
      const result = await renderOnce(ctx, job);
      return { frame, status: 'rendered', ms: performance.now() - started, attempts: attempt + 1, ...result };
    } catch (err) {
      lastError = err.message;
    }
  }
  return { frame, status: 'failed', ms: performance.now() - started, error: lastError ?? 'aborted' };
}

// ---------------------------------------------------------------------------------------------
// Output + main
// ---------------------------------------------------------------------------------------------

function report(ctx, line, isError = false) {
  if (isError) console.error(line);
  else if (!ctx.quiet) console.log(line);
}

const secs = (ms) => `${(ms / 1000).toFixed(2)}s`;

async function runQueue(ctx, frames) {
  const results = [];
  let next = 0;
  let done = 0;
  const total = frames.length;
  const width = String(total).length;

  const worker = async () => {
    while (!ctx.aborted) {
      const i = next++;
      if (i >= total) return;
      const res = await processFrame(ctx, frames[i]);
      results.push(res);
      done++;
      const counter = `[${String(done).padStart(width)}/${total}]`;
      if (res.status === 'rendered') {
        const retried = res.attempts > 1 ? ` (attempt ${res.attempts})` : '';
        report(ctx, `${counter} rendered ${res.frame.name}  ${res.width}x${res.height}  ${secs(res.ms)}${retried}`);
      } else if (res.status === 'skipped') {
        report(ctx, `${counter} skipped  ${res.frame.name}`);
      } else {
        console.error(`${counter} FAILED   ${res.frame.name}: ${res.error}`);
      }
    }
  };
  await Promise.all(Array.from({ length: Math.min(ctx.jobs, total) }, worker));
  return results;
}

async function main() {
  const opts = parseArgs(process.argv.slice(2));
  if (opts.help) {
    process.stdout.write(USAGE);
    return 0;
  }

  const designDir = opts.designDir ?? DEFAULTS.designDir;
  const outDir = opts.outDir ?? DEFAULTS.outDir;
  const imgDir = opts.imgDir ?? path.resolve(designDir, '..', 'img');
  const fontsDir = opts.fontsDir ?? DEFAULTS.fontsDir;

  const allFrames = await discoverFrames(designDir);
  if (allFrames.length === 0) throw new UsageError(`no SVG frames found under ${designDir}`);
  const frames = selectFrames(allFrames, opts.only);

  if (opts.list) {
    for (const f of frames) console.log(f.name);
    console.error(`${frames.length} frame(s)`);
    return 0;
  }

  // Prerequisites (checked once, up front, so a typo does not fail 512 frames one by one).
  const chrome = findChrome();
  if (!fs.existsSync(imgDir)) {
    throw new UsageError(`photo dir not found: ${imgDir} (use --img-dir)`);
  }
  for (const { file } of FONT_FACES) {
    const p = path.join(fontsDir, file);
    let head;
    try {
      head = fs.readFileSync(p).subarray(0, 4);
    } catch {
      throw new UsageError(`bundled font missing: ${p} (use --fonts-dir)`);
    }
    const magic = head.toString('latin1');
    if (!(head.equals(Buffer.from([0, 1, 0, 0])) || magic === 'OTTO' || magic === 'true')) {
      throw new UsageError(`not a TrueType/OpenType font: ${p}`);
    }
  }
  await fsp.mkdir(outDir, { recursive: true });

  const ctx = {
    chrome,
    designDir,
    outDir,
    imgDir,
    fontCss: buildFontCss(fontsDir),
    scale: opts.scale,
    jobs: opts.jobs,
    budgetMs: opts.budgetMs,
    timeoutSec: opts.timeoutSec,
    retries: opts.retries,
    force: opts.force,
    quiet: opts.quiet,
    selfcheck: opts.selfcheck,
    transparent: opts.transparent,
    debug: opts.debug,
    children: new Set(),
    tmpDirs: new Set(),
    aborted: false,
  };

  const abort = (signal) => {
    ctx.aborted = true;
    for (const child of ctx.children) killTree(child);
    for (const dir of ctx.tmpDirs) fs.rmSync(dir, { recursive: true, force: true });
    console.error(`\n${signal}: aborted`);
    process.exit(130);
  };
  for (const sig of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.on(sig, () => abort(sig));

  if (!opts.quiet) {
    console.log(`Chrome: ${chromeVersion(chrome)}`);
    console.log(`Rendering ${frames.length} frame(s) at ${opts.scale}x, ${opts.jobs} job(s) -> ${outDir}`);
  }

  const started = performance.now();
  const results = await runQueue(ctx, frames);
  const elapsed = performance.now() - started;

  const count = (s) => results.filter((r) => r.status === s).length;
  const failed = results.filter((r) => r.status === 'failed');
  console.log(`rendered ${count('rendered')}, skipped ${count('skipped')}, failed ${failed.length} in ${(elapsed / 1000).toFixed(1)}s`);
  if (failed.length > 0) {
    console.error(`failed frames: ${failed.map((r) => r.frame.name).join(' ')}`);
    return 1;
  }
  return 0;
}

main().then(
  (code) => {
    process.exitCode = code;
  },
  (err) => {
    console.error(err instanceof UsageError ? `error: ${err.message}` : err.stack || err);
    process.exitCode = 2;
  },
);
