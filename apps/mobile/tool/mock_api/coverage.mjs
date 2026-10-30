/**
 * Does every API call of the app have a route on the mock? DEVELOPMENT ONLY. Phase 2 shipped without a mock
 * for Explore, so the tab never loaded; smoke.mjs runs this check so a new endpoint cannot go without one.
 * By hand: node tool/mock_api/coverage.mjs
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadModules, routes } from './server.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const LIB = path.join(HERE, '..', '..', 'lib');

// `_dio.get<Object?>('/hosts', ...)`, `dio.post('/x')`, `_api.get(...)`: the first argument is a literal path.
const CALL = /\b(?:_dio|dio|_api|_http)\s*\.\s*(get|post|put|patch|delete)\s*(?:<[^>]*>)?\s*\(\s*'((?:\/|\$)[^']*)'/g;
// `final path = '/hosts/${id}/favorite';` used by two methods one line later.
const PATH_VARIABLE = /final\s+path\s*=\s*'(\/[^']*)'/g;
// `static String _chat(String id) => '/chats/${Uri.encodeComponent(id)}';` used as `'${_chat(id)}/messages'`.
const HELPER = /String\s+(_\w+)\(\s*String\s+\w+\s*\)\s*=>\s*'(\/[^']*)'/g;

function dartFiles(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) return entry.name === 'l10n' ? [] : dartFiles(full);
    return entry.name.endsWith('.dart') ? [full] : [];
  });
}

/** A path with every Dart interpolation (`${...}`, `$id`) turned into one segment character. */
const flatten = (p) => p.replace(/\$\{(?:[^{}]|\{[^{}]*\})*\}|\$\w+/g, 'X');

/** The API calls found in the app: [{ method, path, file }]; method is `?` when the call is made through a variable. */
export function appCalls(libDir = LIB) {
  const calls = [];
  for (const file of dartFiles(libDir)) {
    const source = fs.readFileSync(file, 'utf8');
    const helpers = new Map([...source.matchAll(HELPER)].map((m) => [m[1], m[2]]));
    const resolve = (p) => {
      let out = p;
      for (const [name, template] of helpers) out = out.replace(new RegExp(`\\$\\{${name}\\([^)]*\\)\\}`, 'g'), template);
      return flatten(out);
    };
    const rel = path.relative(libDir, file);
    for (const m of source.matchAll(CALL)) calls.push({ method: m[1].toUpperCase(), path: resolve(m[2]), file: rel });
    for (const m of source.matchAll(PATH_VARIABLE)) calls.push({ method: '?', path: resolve(m[1]), file: rel });
  }
  return calls;
}

function routePattern(route) {
  return new RegExp(`^${route.path.replace(/:\w+/g, '[^/]+')}$`);
}

/** The app calls no route of the mock answers, once per method and path. */
export async function appCallsWithoutRoute(libDir = LIB) {
  await loadModules();
  const patterns = routes.map((route) => ({ method: route.method, regex: routePattern(route) }));
  const missing = new Map();
  for (const call of appCalls(libDir)) {
    const path = call.path.startsWith('/v1') ? call.path : `/v1${call.path}`;
    const served = patterns.some((p) => (call.method === '?' || p.method === call.method) && p.regex.test(path));
    if (!served) missing.set(`${call.method} ${call.path}`, call);
  }
  return [...missing.values()].sort((a, b) => a.file.localeCompare(b.file) || a.path.localeCompare(b.path));
}

if (process.argv[1] && fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url))) {
  const missing = await appCallsWithoutRoute();
  const total = appCalls().length;
  console.log(`${routes.length} mock routes, ${total} API calls found in lib/, ${missing.length} without a route`);
  for (const c of missing) console.log(`  ${c.method.padEnd(6)} ${c.path.padEnd(44)} ${c.file}`);
  process.exit(missing.length === 0 ? 0 : 1);
}
