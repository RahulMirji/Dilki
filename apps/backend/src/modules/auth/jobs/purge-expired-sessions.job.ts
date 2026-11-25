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
      await this.db.$transaction(async (tx) => {
        const sessions = await tx.$queryRaw<
          { id: string }[]
        >`SELECT id FROM sessions WHERE expires_at < now() - interval '1 day' FOR UPDATE SKIP LOCKED LIMIT 100`;
        for (const session of sessions) {
          // A token family is removed as a whole after its absolute lifetime, preserving replay history.
          await tx.$executeRaw`DELETE FROM refresh_tokens WHERE session_id=${session.id}::uuid`;
          await tx.$executeRaw`DELETE FROM sessions WHERE id=${session.id}::uuid`;
        }
      });
    } finally {
      this.running = false;
    }
  }
}
