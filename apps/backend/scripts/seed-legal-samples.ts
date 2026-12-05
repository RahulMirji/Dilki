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
      `SELECT id FROM legal_documents
      WHERE published_at IS NOT NULL
        AND NOT (
          (type='terms' AND version='3.2')
          OR (type='privacy' AND version='2.1')
          OR (type='community_guidelines' AND version='1.4')
          OR (type='host_terms' AND version='1.0')
        )`,
    );
    if (existing.rowCount) throw new Error('Refusing to replace existing published legal content');
    const fixtures = resolve(backendRoot, '../mobile/test/fixtures/legal');
    const versions: Record<string, string> = {
      terms: '3.2',
      privacy: '2.1',
      community_guidelines: '1.4',
      host_terms: '1.0',
    };
    for (const type of ['terms', 'privacy', 'community_guidelines', 'host_terms'] as const) {
      const id = randomUUID();
      const inserted = await connection.query(
        `INSERT INTO legal_documents(id,type,version,effective_date)
        VALUES($1,$2,$3,(now() AT TIME ZONE 'UTC')::date) ON CONFLICT(type,version) DO NOTHING RETURNING id`,
        [id, type, versions[type]],
      );
      if (!inserted.rowCount) continue;
      for (const locale of type === 'terms' ? ['en', 'hi'] : ['en']) {
        const sample =
          type === 'community_guidelines'
            ? {
                title: 'Community Guidelines',
                blocks: [
                  { type: 'heading', text: 'Be kind' },
                  { type: 'paragraph', text: 'Treat everyone with respect, on calls and in chat.' },
                  { type: 'heading', text: 'Not allowed' },
                  {
                    type: 'list',
                    items: [
                      'Nudity or sexual content',
                      'Harassment, hate or threats',
                      'Asking for or sharing personal contact details',
                      'Fraud or scams',
                    ],
                  },
                  { type: 'heading', text: 'What happens if you break the rules' },
                  {
                    type: 'paragraph',
                    text: 'We may end a call, issue a strike, or suspend the account.',
                  },
                ],
              }
            : JSON.parse(readFileSync(resolve(fixtures, `${type}_${locale}.json`), 'utf8'));
        await connection.query(
          `INSERT INTO legal_document_translations(document_id,locale,title,body)
          VALUES($1,$2,$3,$4::jsonb)`,
          [id, locale, sample.title, JSON.stringify(sample.blocks)],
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
