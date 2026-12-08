import { Inject, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { Database } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { assertPostOnboardingAccess } from '../../../platform/auth/onboarding-access.js';
import type { UserRecord } from '../../auth/application/ports.js';
import { StorageProvider } from '../../uploads/infrastructure/storage.provider.js';
import { BlockEvents, type BlockCommitted } from './block-events.js';
import { InteractionGuard, lockPair } from './interaction-guard.js';

const pageSize = 30;
const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export interface BlockedRow {
  user_id: string;
  display_name: string;
  avatar_url: string | null;
  blocked_at: string;
}

@Injectable()
export class BlocksService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(BlockEvents) private readonly events: BlockEvents,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(InteractionGuard) private readonly interactions: InteractionGuard,
  ) {}

  /**
   * Inserts the block inside [tx] after taking the pair lock. Returns the block time and whether
   * this call created it; the caller emits [BlockEvents] only after its transaction commits.
   */
  async blockIn(tx: Prisma.TransactionClient, blockerId: string, targetId: string) {
    if (blockerId === targetId) throw new ApiError('BLOCK_SELF', 422);
    await lockPair(tx, blockerId, targetId);
    const [target] = await tx.$queryRaw<{ id: string }[]>`SELECT id FROM users
      WHERE id=${targetId}::uuid AND profile_completed_at IS NOT NULL AND nickname IS NOT NULL`;
    if (!target) throw new ApiError('BLOCK_TARGET_NOT_FOUND', 404);
    const [created] = await tx.$queryRaw<{ created_at: Date }[]>`INSERT INTO user_blocks(blocker_id,blocked_id)
      VALUES (${blockerId}::uuid,${targetId}::uuid) ON CONFLICT DO NOTHING RETURNING created_at`;
    await tx.$executeRaw`DELETE FROM host_favorites WHERE (account_id=${blockerId}::uuid AND host_id=${targetId}::uuid)
      OR (account_id=${targetId}::uuid AND host_id=${blockerId}::uuid)`;
    if (created) {
      await this.interactions.recordBlock(tx, blockerId, targetId);
      return { blockedAt: created.created_at, created: true };
    }
    const [existing] = await tx.$queryRaw<{ created_at: Date }[]>`SELECT created_at FROM user_blocks
      WHERE blocker_id=${blockerId}::uuid AND blocked_id=${targetId}::uuid`;
    return { blockedAt: existing!.created_at, created: false };
  }

  async notify(event: BlockCommitted | null) {
    if (event) await this.events.emit(event);
  }

  async block(user: UserRecord, targetId: string) {
    assertPostOnboardingAccess(user);
    const result = await this.db.$transaction((tx) => this.blockIn(tx, user.id, targetId));
    await this.notify(
      result.created ? { blockerId: user.id, blockedId: targetId, blockedAt: result.blockedAt } : null,
    );
    return { user_id: targetId, blocked_at: result.blockedAt.toISOString() };
  }

  async unblock(user: UserRecord, targetId: string) {
    assertPostOnboardingAccess(user);
    await this.db.$transaction(async (tx) => {
      await lockPair(tx, user.id, targetId);
      await tx.$executeRaw`DELETE FROM user_blocks WHERE blocker_id=${user.id}::uuid AND blocked_id=${targetId}::uuid`;
    });
  }

  async list(user: UserRecord, cursor?: string) {
    assertPostOnboardingAccess(user);
    const after = cursor ? this.decode(cursor) : null;
    const pageFilter = after
      ? Prisma.sql`AND (b.created_at,b.blocked_id) < (${after[0]},${after[1]}::uuid)`
      : Prisma.empty;
    const rows = await this.db.$queryRaw<
      { user_id: string; nickname: string | null; avatar_preset_id: string | null; created_at: Date }[]
    >`SELECT b.blocked_id AS user_id,u.nickname,u.avatar_preset_id,b.created_at
      FROM user_blocks b JOIN users u ON u.id=b.blocked_id
      WHERE b.blocker_id=${user.id}::uuid ${pageFilter}
      ORDER BY b.created_at DESC,b.blocked_id DESC LIMIT ${pageSize + 1}`;
    const page = rows.slice(0, pageSize),
      last = page.at(-1);
    return {
      items: page.map(
        (row): BlockedRow => ({
          user_id: row.user_id,
          // Blocking requires a nickname and editing cannot clear one.
          display_name: row.nickname ?? '',
          // A personal photo is private once the pair is blocked; only the shared preset is public.
          avatar_url: row.avatar_preset_id ? this.storage.publicUrl(`presets/${row.avatar_preset_id}.webp`) : null,
          blocked_at: row.created_at.toISOString(),
        }),
      ),
      next_cursor:
        rows.length > pageSize && last
          ? Buffer.from(JSON.stringify([last.created_at.toISOString(), last.user_id])).toString('base64url')
          : null,
    };
  }

  private decode(cursor: string): [Date, string] {
    try {
      if (!/^[A-Za-z0-9_-]+$/.test(cursor)) throw new Error();
      const decoded: unknown = JSON.parse(Buffer.from(cursor, 'base64url').toString('utf8'));
      if (!Array.isArray(decoded) || decoded.length !== 2) throw new Error();
      const [time, id] = decoded;
      if (typeof time !== 'string' || typeof id !== 'string' || !uuidPattern.test(id)) throw new Error();
      const at = new Date(time);
      if (Number.isNaN(at.getTime()) || at.toISOString() !== time) throw new Error();
      return [at, id];
    } catch {
      throw new ApiError('BLOCK_CURSOR_INVALID', 422);
    }
  }
}
