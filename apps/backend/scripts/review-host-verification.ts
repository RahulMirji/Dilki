import { config } from 'dotenv';
import { randomUUID } from 'node:crypto';
import { resolve } from 'node:path';
import { Pool } from 'pg';
import { backendRoot, loadEnvironment } from '../src/platform/config/environment.js';
import { MediaConfig } from '../src/modules/uploads/infrastructure/media-config.js';
import { StorageProvider } from '../src/modules/uploads/infrastructure/storage.provider.js';
import {
  rejectReasons,
  verificationMediaDeadline,
  verificationPolicy,
} from '../src/modules/verification/domain/verification-policy.js';

/** Migration credentials, never an app bearer token, authorize human review. Decisions are immutable. */
export async function reviewHostVerification(
  owner: Pool,
  id: string,
  reviewer: string,
  decision: 'APPROVED' | 'REJECTED',
  reason?: string,
  permanent = false,
) {
  if (
    !reviewer.trim() ||
    reviewer.length > 128 ||
    !['APPROVED', 'REJECTED'].includes(decision) ||
    (decision === 'REJECTED' &&
      !rejectReasons.includes(reason as (typeof rejectReasons)[number])) ||
    (decision === 'APPROVED' && (reason !== undefined || permanent))
  )
    throw new Error('Invalid review decision');
  const client = await owner.connect();
  try {
    await client.query('BEGIN');
    const {
      rows: [role],
    } = await client.query('SELECT current_user AS role');
    if (role.role !== 'dilki_owner') throw new Error('Host review requires the migration role');
    const {
      rows: [found],
    } = await client.query('SELECT user_id FROM host_verifications WHERE id=$1::uuid', [id]);
    if (!found) throw new Error('Verification not found');
    const {
      rows: [user],
    } = await client.query('SELECT status FROM users WHERE id=$1::uuid FOR UPDATE', [
      found.user_id,
    ]);
    const {
      rows: [application],
    } = await client.query('SELECT * FROM host_verifications WHERE id=$1::uuid FOR UPDATE', [id]);
    if (application.status !== 'PENDING') {
      if (
        application.status === decision &&
        application.reason_code === (reason ?? null) &&
        application.permanent === permanent
      ) {
        await client.query('COMMIT');
        return application;
      }
      throw new Error('Verification already decided');
    }
    if (decision === 'APPROVED' && user.status !== 'ACTIVE')
      throw new Error('Restricted account cannot be approved');
    const {
      rows: [saved],
    } = await client.query(
      `UPDATE host_verifications SET status=$2,reason_code=$3,permanent=$4,reviewer_id=$5,decided_at=now()
      WHERE id=$1::uuid RETURNING *`,
      [id, decision, reason ?? null, permanent, reviewer],
    );
    await client.query(
      `INSERT INTO host_verification_events(id,verification_id,reviewer_id,type,reason_code)
      VALUES($1::uuid,$2::uuid,$3,$4,$5)`,
      [randomUUID(), id, reviewer, decision, reason ?? null],
    );
    await client.query('COMMIT');
    return saved;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

export async function inspectHostVerification(
  owner: Pool,
  storage: StorageProvider,
  id: string,
  reviewer: string,
) {
  if (!reviewer.trim() || reviewer.length > 128) throw new Error('Reviewer identity is required');
  const client = await owner.connect();
  try {
    await client.query('BEGIN');
    const {
      rows: [role],
    } = await client.query('SELECT current_user AS role');
    if (role.role !== 'dilki_owner') throw new Error('Host review requires the migration role');
    const {
      rows: [row],
    } = await client.query(
      `SELECT v.id,v.status,v.submitted_at,v.sla_due_at,v.decided_at,v.reason_code,v.permanent,
      c.language,c.sentences,m.object_key,m.status AS media_status,u.nickname
      FROM host_verifications v JOIN host_verification_challenges c ON c.id=v.challenge_id
      JOIN media_assets m ON m.id=v.asset_id JOIN users u ON u.id=v.user_id WHERE v.id=$1::uuid`,
      [id],
    );
    if (!row?.object_key || row.media_status === 'DELETED')
      throw new Error('Verification media not available');
    const access = await storage.reviewerLocation(
      row.object_key,
      verificationMediaDeadline(row.decided_at),
    );
    await client.query(
      "INSERT INTO host_verification_events(id,verification_id,reviewer_id,type) VALUES($1::uuid,$2::uuid,$3,'VIEWED')",
      [randomUUID(), id, reviewer],
    );
    await client.query('COMMIT');
    const { object_key, media_status, ...application } = row;
    return {
      ...application,
      private_video: access.location,
      expires_in: access.expires_in,
      expires_at: access.expires_at,
      deletion_due_at: access.deletion_due_at,
    };
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

/** Read-only rollout inventory. It never returns object locations or deletes bytes. */
export async function previewVerificationRetention(owner: Pool) {
  const client = await owner.connect();
  try {
    await client.query('BEGIN READ ONLY');
    const {
      rows: [role],
    } = await client.query('SELECT current_user AS role');
    if (role.role !== 'dilki_owner')
      throw new Error('Retention preview requires the migration role');
    const {
      rows: [summary],
    } = await client.query<{ total: number; reviewed: number; unsubmitted: number }>(
      `SELECT count(*)::int AS total,
      count(*) FILTER (WHERE v.id IS NOT NULL)::int AS reviewed,
      count(*) FILTER (WHERE v.id IS NULL)::int AS unsubmitted
      FROM media_assets m LEFT JOIN host_verifications v ON v.asset_id=m.id
      WHERE m.purpose='HOST_VERIFICATION_VIDEO' AND m.purged_at IS NULL
      AND ((v.id IS NULL AND m.created_at<=now()-interval '24 hours')
        OR v.decided_at<=now()-$1*interval '24 hours')`,
      [verificationPolicy.retentionDays],
    );
    const { rows: examples } = await client.query<{
      asset_id: string;
      application_id: string | null;
      review_status: string | null;
      decided_at: Date | null;
      deletion_due_at: Date;
    }>(
      `SELECT m.id AS asset_id,v.id AS application_id,v.status AS review_status,
      v.decided_at,CASE WHEN v.id IS NULL THEN m.created_at+interval '24 hours'
      ELSE v.decided_at+$1*interval '24 hours' END AS deletion_due_at
      FROM media_assets m LEFT JOIN host_verifications v ON v.asset_id=m.id
      WHERE m.purpose='HOST_VERIFICATION_VIDEO' AND m.purged_at IS NULL
      AND ((v.id IS NULL AND m.created_at<=now()-interval '24 hours') OR v.decided_at<=now()-$1*interval '24 hours')
      ORDER BY deletion_due_at,m.id LIMIT 20`,
      [verificationPolicy.retentionDays],
    );
    await client.query('COMMIT');
    return {
      dry_run: true,
      retention_days: verificationPolicy.retentionDays,
      ...summary,
      examples,
    };
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

if (process.argv[1]?.endsWith('/review-host-verification.js')) {
  config({ path: resolve(backendRoot, '.env'), quiet: true });
  const [command, id, reviewer, decision, reason, ...flags] = process.argv.slice(2);
  const url = process.env.MIGRATE_DATABASE_URL;
  if (!url) throw new Error('Missing MIGRATE_DATABASE_URL');
  const owner = new Pool({ connectionString: url, max: 1, connectionTimeoutMillis: 1000 });
  try {
    if (command === 'retention-preview') {
      console.log(JSON.stringify(await previewVerificationRetention(owner), null, 2));
    } else if (command === 'list') {
      const {
        rows: [role],
      } = await owner.query('SELECT current_user AS role');
      if (role.role !== 'dilki_owner') throw new Error('Host review requires the migration role');
      const { rows } = await owner.query(
        "SELECT id,user_id,submitted_at,sla_due_at FROM host_verifications WHERE status='PENDING' ORDER BY submitted_at LIMIT 100",
      );
      console.log(JSON.stringify(rows, null, 2));
    } else if (command === 'show' && id && reviewer) {
      const storage = new StorageProvider(new MediaConfig(loadEnvironment()));
      console.log(
        JSON.stringify(await inspectHostVerification(owner, storage, id, reviewer), null, 2),
      );
    } else if (
      command === 'decide' &&
      id &&
      reviewer &&
      ['APPROVED', 'REJECTED'].includes(decision)
    ) {
      const result = await reviewHostVerification(
        owner,
        id,
        reviewer,
        decision as 'APPROVED' | 'REJECTED',
        reason === '--permanent' ? undefined : reason,
        reason === '--permanent' || flags.includes('--permanent'),
      );
      console.log(JSON.stringify({ id: result.id, status: result.status }));
    } else
      throw new Error(
        'Usage: host:review list | retention-preview | show <application-uuid> <reviewer> | decide <application-uuid> <reviewer> APPROVED|REJECTED [reason] [--permanent]',
      );
  } catch (error) {
    console.error(error instanceof Error ? error.message : 'HOST_REVIEW_FAILED');
    process.exitCode = 1;
  } finally {
    await owner.end();
  }
}
