import { config } from 'dotenv';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { randomUUID } from 'node:crypto';
import { Pool } from 'pg';
import { backendRoot } from '../src/platform/config/environment.js';

/** Explicit local-only data. Production migration intentionally publishes no legal text. */
export async function seedLegalSamples(owner: Pool, appEnv: string) {
  if (!['local', 'test'].includes(appEnv))
    throw new Error('Legal samples require APP_ENV local or test');
  const connection = await owner.connect();
  try {
    await connection.query('BEGIN');
    const {
      rows: [role],
    } = await connection.query('SELECT current_user AS role');
    if (role.role !== 'dilki_owner') throw new Error('Legal samples require the migration role');
    await connection.query(
      "SELECT pg_advisory_xact_lock(hashtextextended('dilki:legal-publication',0))",
    );
    const existing = await connection.query(
      "SELECT id FROM legal_documents WHERE published_at IS NOT NULL AND version<>'local-sample-1'",
    );
    if (existing.rowCount) throw new Error('Refusing to replace existing published legal content');
    const fixtures = resolve(backendRoot, '../mobile/test/fixtures/legal');
    for (const type of ['terms', 'privacy', 'community_guidelines']) {
      const id = randomUUID();
      const inserted = await connection.query(
        `INSERT INTO legal_documents(id,type,version,effective_date)
        VALUES($1,$2,'local-sample-1',(now() AT TIME ZONE 'UTC')::date) ON CONFLICT(type,version) DO NOTHING RETURNING id`,
        [id, type],
      );
      if (!inserted.rowCount) continue;
      for (const locale of type === 'terms' ? ['en', 'hi'] : ['en']) {
        const sample =
          type === 'community_guidelines'
            ? {
                title: 'Community Guidelines',
                blocks: [
                  {
                    type: 'paragraph',
                    text: 'Local development sample. Replace with approved community guidelines before release.',
                  },
                ],
              }
            : JSON.parse(readFileSync(resolve(fixtures, `${type}_${locale}.json`), 'utf8'));
        const blocks = [
          { type: 'heading', text: 'LOCAL TEST SAMPLE — NOT APPROVED LEGAL TEXT' },
          ...sample.blocks,
        ];
        await connection.query(
          `INSERT INTO legal_document_translations(document_id,locale,title,body)
          VALUES($1,$2,$3,$4::jsonb)`,
          [id, locale, `[Local sample] ${sample.title}`, JSON.stringify(blocks)],
        );
      }
      await connection.query('UPDATE legal_documents SET published_at=now() WHERE id=$1', [id]);
    }
    await connection.query('COMMIT');
  } catch (error) {
    await connection.query('ROLLBACK');
    throw error;
  } finally {
    connection.release();
  }
}

if (process.argv[1]?.endsWith('/seed-legal-samples.js')) {
  config({ path: resolve(backendRoot, '.env'), quiet: true });
  const url = process.env.MIGRATE_DATABASE_URL;
  if (!url || !['127.0.0.1', 'localhost', '[::1]'].includes(new URL(url).hostname))
    throw new Error('Legal samples require a loopback migration URL');
  const owner = new Pool({ connectionString: url, max: 1, connectionTimeoutMillis: 1000 });
  try {
    await seedLegalSamples(owner, process.env.APP_ENV ?? '');
    console.log('Local legal samples are ready.');
  } catch {
    console.error('LEGAL_SAMPLE_SEED_FAILED');
    process.exitCode = 1;
  } finally {
    await owner.end();
  }
}
