import { config } from 'dotenv';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { randomUUID } from 'node:crypto';
import { Pool } from 'pg';
import { backendRoot } from '../src/platform/config/environment.js';

// Development publication only. Production legal copy follows the existing review workflow.
config({ path: resolve(backendRoot, '.env'), quiet: true });
const url = process.env.MIGRATE_DATABASE_URL;
if (
  !['local', 'test'].includes(process.env.APP_ENV ?? '') ||
  !url ||
  !['127.0.0.1', 'localhost', '[::1]'].includes(new URL(url).hostname)
)
  throw new Error('Wallet terms publication requires a local/test loopback migration URL');

const pool = new Pool({ connectionString: url, max: 1, connectionTimeoutMillis: 2000 });
const client = await pool.connect();
try {
  await client.query('BEGIN');
  const { rows: [role] } = await client.query('SELECT current_user AS role');
  if (role.role !== 'dilki_owner') throw new Error('Wallet terms publication requires the migration role');
  await client.query("SELECT pg_advisory_xact_lock(hashtextextended('dilki:legal-publication',0))");
  const { rows: [source] } = await client.query<{ id: string; version: string }>(
    `SELECT id,version FROM legal_documents WHERE type='terms' AND published_at<=now()
     AND effective_date<=(now() AT TIME ZONE 'UTC')::date ORDER BY published_at DESC LIMIT 1`,
  );
  if (!source) throw new Error('Seed or publish the development Terms before adding the disclosure');
  const { rows: translations } = await client.query<{
    locale: string; title: string; body: { type: string; text?: string; items?: string[] }[];
  }>('SELECT locale,title,body FROM legal_document_translations WHERE document_id=$1 ORDER BY locale', [source.id]);
  if (!translations.some((translation) => translation.locale === 'en'))
    throw new Error('Current Terms require an English translation');
  const updated = translations.map((translation) => {
    const strings = JSON.parse(readFileSync(resolve(backendRoot, `../mobile/lib/l10n/app_${translation.locale}.arb`), 'utf8'));
    const text: unknown = strings.storeDiamondRounding;
    if (typeof text !== 'string' || !text.trim()) throw new Error('Missing rounding disclosure translation');
    const exists = translation.body.some((block) => block.type === 'paragraph' && block.text === text);
    return { ...translation, exists, body: exists ? translation.body : [...translation.body, { type: 'paragraph', text }] };
  });
  if (updated.every((translation) => translation.exists)) {
    await client.query('COMMIT');
    console.log(`Wallet rounding disclosure already published in Terms ${source.version}.`);
  } else {
    const version = `${source.version}-diamonds`;
    if (version.length > 64) throw new Error('Terms version is too long; publish through the reviewed legal workflow');
    const id = randomUUID();
    await client.query(
      `INSERT INTO legal_documents(id,type,version,effective_date)
       VALUES($1,'terms',$2,(now() AT TIME ZONE 'UTC')::date)`, [id, version],
    );
    for (const translation of updated)
      await client.query(
        'INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,$2,$3,$4::jsonb)',
        [id, translation.locale, translation.title, JSON.stringify(translation.body)],
      );
    await client.query('UPDATE legal_documents SET published_at=clock_timestamp() WHERE id=$1', [id]);
    await client.query('COMMIT');
    console.log(`Published Terms ${version}; prior Terms and consent evidence retained.`);
  }
} catch (error) {
  await client.query('ROLLBACK');
  throw error;
} finally {
  client.release();
  await pool.end();
}
