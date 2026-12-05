import { config } from 'dotenv';
import { randomUUID } from 'node:crypto';
import { resolve } from 'node:path';
import { Pool } from 'pg';
import { underageBlockHash } from '../src/modules/auth/domain/otp-policy.js';
import { backendRoot } from '../src/platform/config/environment.js';

/** Lift an UNDERAGE_BLOCKED hold after back-office ID verification with an immutable audit event. */
export async function unblockUnderageUser(
  owner: Pool,
  userId: string,
  phoneHashKey: string,
) {
  const client = await owner.connect();
  try {
    await client.query('BEGIN');
    const {
      rows: [role],
    } = await client.query<{ role: string }>('SELECT current_user AS role');
    if (role.role !== 'dilki_owner')
      throw new Error('Underage unblock requires the migration role');
    const {
      rows: [user],
    } = await client.query<{
      id: string;
      phone_hash: string;
      status: string;
      gender: string | null;
    }>('SELECT id,phone_hash,status,gender FROM users WHERE id=$1::uuid FOR UPDATE', [
      userId,
    ]);
    if (!user) throw new Error('User not found');
    if (user.status !== 'UNDERAGE_BLOCKED')
      throw new Error(`User status is ${user.status}, expected UNDERAGE_BLOCKED`);
    const blockHash = underageBlockHash(user.phone_hash, phoneHashKey);
    await client.query('DELETE FROM underage_blocks WHERE block_hash=$1', [blockHash]);
    await client.query(
      `UPDATE users
       SET status='ACTIVE',
           date_of_birth=NULL,
           profile_completed_at=NULL,
           onboarding_step=CASE WHEN gender IS NULL THEN 'GENDER' ELSE 'PROFILE' END
       WHERE id=$1::uuid`,
      [userId],
    );
    await client.query(
      "INSERT INTO auth_events(id,type,phone_hash,user_id,result) VALUES($1::uuid,'PROFILE_UNDERAGE_UNBLOCKED',$2,$3::uuid,'SUCCESS')",
      [randomUUID(), user.phone_hash, userId],
    );
    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

if (process.argv[1]?.endsWith('/unblock-underage.js')) {
  config({ path: resolve(backendRoot, '.env'), quiet: true });
  const userId = process.argv[2]?.trim();
  if (!userId || !/^[0-9a-f-]{36}$/i.test(userId)) {
    console.error('Usage: node dist/scripts/unblock-underage.js <user-uuid>');
    process.exit(2);
  }
  const url = process.env.MIGRATE_DATABASE_URL;
  const key = process.env.PHONE_HASH_KEY;
  if (!url || !key) throw new Error('Missing MIGRATE_DATABASE_URL or PHONE_HASH_KEY');
  const owner = new Pool({ connectionString: url, max: 1, connectionTimeoutMillis: 1000 });
  try {
    await unblockUnderageUser(owner, userId, key);
    console.log(`Unblocked underage hold for user ${userId}.`);
  } finally {
    await owner.end();
  }
}
