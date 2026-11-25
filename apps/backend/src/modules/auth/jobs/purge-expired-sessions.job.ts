import { Inject, Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { Database } from '../../../platform/database/prisma.service.js';

@Injectable()
export class PurgeExpiredSessionsJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running = false;
  private readonly logger = new Logger(PurgeExpiredSessionsJob.name);
  constructor(@Inject(Database) private readonly db: Database) {}
  onModuleInit() {
    this.timer = setInterval(
      () => void this.run().catch(() => this.logger.error('SESSION_PURGE_FAILED')),
      3600000,
    );
  }
  onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
  }
  async run() {
    if (this.running) return;
    this.running = true;
    try {
      // Bound each run while draining more than a single hourly batch. Keep every live family's history.
      for (let batch = 0; batch < 1000; batch++) {
        const removed = await this.db.$transaction(
          async (tx) => {
            const [session] = await tx.$queryRaw<{ id: string }[]>`SELECT s.id FROM sessions s
            WHERE (s.expires_at < now()-interval '1 day'
              OR s.revoked_at < now()-interval '1 day'
              OR (s.last_used_at < now()-interval '1 day' AND NOT EXISTS (
                SELECT 1 FROM refresh_tokens t WHERE t.session_id=s.id AND t.expires_at>now()
                  AND t.rotated_at IS NULL AND t.revoked_at IS NULL)))
            ORDER BY s.expires_at FOR UPDATE OF s SKIP LOCKED LIMIT 1`;
            if (!session) return false;
            // A family is removed as a whole only after it can no longer authenticate.
            await tx.$executeRaw`DELETE FROM refresh_tokens WHERE session_id=${session.id}::uuid`;
            await tx.$executeRaw`DELETE FROM sessions WHERE id=${session.id}::uuid`;
            return true;
          },
          { timeout: 30000 },
        );
        if (!removed) break;
      }
    } finally {
      this.running = false;
    }
  }
}
