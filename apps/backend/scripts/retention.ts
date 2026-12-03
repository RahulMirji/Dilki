import { Pool } from 'pg';
import { config } from 'dotenv';
import { resolve } from 'node:path';
import { backendRoot } from '../src/platform/config/environment.js';

/** Retention uses the migration role; the API and worker never receive DELETE on auth_events. */
export async function purgeRetainedHistory(owner: Pool, auditDays = 180, smsDays = 30) {
  if (
    ![auditDays, smsDays].every((days) => Number.isInteger(days) && days >= 1 && days <= 2147483647)
  )
    throw new Error('Invalid retention period');
  const { rows } = await owner.query<{ role: string }>('SELECT current_user AS role');
  if (rows[0].role !== 'dilki_owner') throw new Error('Retention requires the migration role');
  const counts = { auth_events: 0, sms_deliveries: 0 };
  for (const [table, column, days] of [
    ['auth_events', 'created_at', auditDays],
    ['sms_deliveries', 'sent_at', smsDays],
  ] as const) {
    for (let batch = 0; batch < 10; batch++) {
      // Identifiers come only from this fixed list; retention values remain bound parameters.
      const result = await owner.query(
        `DELETE FROM ${table} WHERE id IN (
        SELECT id FROM ${table} WHERE ${column}<now()-($1::int*interval '1 day')
        ORDER BY ${column} LIMIT 1000 FOR UPDATE SKIP LOCKED)`,
        [days],
      );
      counts[table] += result.rowCount ?? 0;
      if ((result.rowCount ?? 0) < 1000) break;
    }
  }
  return counts;
}

/** Operational attempt keys are retained for seven days, without deleting a live allocation. */
export async function purgeQuickMatchAttempts(owner: Pool) {
  const { rows } = await owner.query<{ role: string }>('SELECT current_user AS role');
  if (rows[0].role !== 'dilki_owner') throw new Error('Retention requires the migration role');
  let deleted = 0;
  for (let batch = 0; batch < 10; batch++) {
    const result = await owner.query(`DELETE FROM quick_match_attempts WHERE (caller_id,caller_device_id,attempt_id) IN (
      SELECT a.caller_id,a.caller_device_id,a.attempt_id FROM quick_match_attempts a
      WHERE a.created_at<clock_timestamp()-interval '7 days'
      AND NOT EXISTS(SELECT 1 FROM call_sessions c WHERE c.id=a.call_id AND c.state<>'ENDED')
      ORDER BY a.created_at LIMIT 1000 FOR UPDATE OF a SKIP LOCKED)`);
    deleted += result.rowCount ?? 0;
    if ((result.rowCount ?? 0) < 1000) break;
  }
  return deleted;
}

if (process.argv[1]?.endsWith('/retention.js')) {
  config({ path: resolve(backendRoot, '.env'), quiet: true });
  if (!process.env.MIGRATE_DATABASE_URL?.trim()) throw new Error('Missing MIGRATE_DATABASE_URL');
  const owner = new Pool({
    connectionString: process.env.MIGRATE_DATABASE_URL,
    max: 1,
    connectionTimeoutMillis: 1000,
  });
  try {
    console.log({ quick_match_attempts: await purgeQuickMatchAttempts(owner) });
    console.log(
      await purgeRetainedHistory(
        owner,
        Number(process.env.AUTH_AUDIT_RETENTION_DAYS ?? 180),
        Number(process.env.SMS_RETENTION_DAYS ?? 30),
      ),
    );
  } catch {
    console.error('AUTH_RETENTION_FAILED');
    process.exitCode = 1;
  } finally {
    await owner.end();
  }
}
