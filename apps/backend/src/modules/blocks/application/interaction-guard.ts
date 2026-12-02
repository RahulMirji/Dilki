import { Injectable } from '@nestjs/common';
import type { Prisma } from '@prisma/client';
import { ApiError } from '../../../platform/http/api-exception.filter.js';

/**
 * Serializes every block write and every interaction check for one pair of accounts, in either
 * order. Call creation/acceptance takes the same lock through [assertCanInteract], so a call and
 * a block racing for one pair commit one after the other: either the call sees the block, or the
 * block's after-commit event sees the call.
 */
export async function lockPair(tx: Prisma.TransactionClient, a: string, b: string) {
  const [low, high] = a < b ? [a, b] : [b, a];
  // Calling takes these same account locks before sessions, host profile and call rows.
  await tx.$queryRaw`SELECT id FROM users WHERE id IN (${low}::uuid,${high}::uuid) ORDER BY id FOR UPDATE`;
  await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtextextended(${`dilki:pair:${low}:${high}`},0))`;
}

/** True when either account has blocked the other. */
export async function isBlockedPair(tx: Prisma.TransactionClient, a: string, b: string) {
  const [row] = await tx.$queryRaw<{ blocked: boolean }[]>`SELECT EXISTS (
    SELECT 1 FROM user_blocks
    WHERE (blocker_id=${a}::uuid AND blocked_id=${b}::uuid) OR (blocker_id=${b}::uuid AND blocked_id=${a}::uuid)
  ) AS blocked`;
  return row?.blocked ?? false;
}

/**
 * The public check other features use before two accounts interact (call create/accept, later
 * matching and chat). Run it inside the transaction that commits the interaction.
 */
@Injectable()
export class InteractionGuard {
  lock(tx: Prisma.TransactionClient, a: string, b: string) {
    return lockPair(tx, a, b);
  }

  /** Read under the pair lock when committing an interaction or a terminal transition. */
  async state(tx: Prisma.TransactionClient, a: string, b: string) {
    const [low, high] = a < b ? [a, b] : [b, a];
    const [row] = await tx.$queryRaw<{ blocked: boolean; version: string | null }[]>`SELECT
      EXISTS(SELECT 1 FROM user_blocks WHERE
        (blocker_id=${a}::uuid AND blocked_id=${b}::uuid) OR
        (blocker_id=${b}::uuid AND blocked_id=${a}::uuid)) AS blocked,
      (SELECT version FROM interaction_pair_versions WHERE low_user_id=${low}::uuid AND high_user_id=${high}::uuid) AS version`;
    return row!;
  }

  /** The block and revocation generation commit together. Unblock never rolls this back. */
  async recordBlock(tx: Prisma.TransactionClient, a: string, b: string) {
    const [low, high] = a < b ? [a, b] : [b, a];
    await tx.$executeRaw`INSERT INTO interaction_pair_versions(low_user_id,high_user_id)
      VALUES (${low}::uuid,${high}::uuid) ON CONFLICT(low_user_id,high_user_id)
      DO UPDATE SET version=gen_random_uuid()`;
  }

  /** Locks the pair until the transaction ends, then throws INTERACTION_BLOCKED (403) if either side blocked the other. */
  async assertCanInteract(tx: Prisma.TransactionClient, a: string, b: string): Promise<void> {
    if (a === b) return;
    await lockPair(tx, a, b);
    if (await isBlockedPair(tx, a, b)) throw new ApiError('INTERACTION_BLOCKED', 403);
  }
}
