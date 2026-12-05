import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { generateKeyPairSync, randomBytes } from 'node:crypto';
import { parse } from 'dotenv';
import { Pool } from 'pg';
import { resolve } from 'node:path';
import { backendRoot } from '../src/platform/config/environment.js';

if (process.env.CI !== 'true') throw new Error('This initializer is for disposable CI services');
const values = parse(readFileSync(resolve(backendRoot, '.env.example')));
values.DATABASE_URL = process.env.DATABASE_URL!;
values.MIGRATE_DATABASE_URL = process.env.MIGRATE_DATABASE_URL!;
values.REDIS_URL = process.env.REDIS_URL!;
values.OTP_PROVIDER = 'fake';
const appPassword = new URL(values.DATABASE_URL).password.replaceAll("'", "''");
const owner = new Pool({ connectionString: values.MIGRATE_DATABASE_URL });
try {
  await owner.query(`CREATE ROLE dilki_app LOGIN PASSWORD '${appPassword}'`);
} finally {
  await owner.end();
}
for (const name of ['OTP_HMAC_KEY', 'PHONE_HASH_KEY', 'IP_HASH_KEY'])
  values[name] = randomBytes(32).toString('hex');
const keys = generateKeyPairSync('ec', { namedCurve: 'prime256v1' });
mkdirSync(resolve(backendRoot, 'secrets'), { recursive: true, mode: 0o700 });
writeFileSync(
  resolve(backendRoot, values.JWT_PRIVATE_KEY_PATH),
  keys.privateKey.export({ type: 'pkcs8', format: 'pem' }),
  { mode: 0o600, flag: 'wx' },
);
writeFileSync(
  resolve(backendRoot, values.JWT_PUBLIC_KEY_PATH),
  keys.publicKey.export({ type: 'spki', format: 'pem' }),
  { mode: 0o600, flag: 'wx' },
);
writeFileSync(
  resolve(backendRoot, '.env'),
  Object.entries(values)
    .map(([key, value]) => `${key}=${value}`)
    .join('\n') + '\n',
  { mode: 0o600, flag: 'wx' },
);
