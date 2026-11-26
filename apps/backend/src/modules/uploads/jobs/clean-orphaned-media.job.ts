import { Inject, Injectable, Logger, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { Database } from '../../../platform/database/prisma.service.js';
import { StorageProvider } from '../infrastructure/storage.provider.js';
@Injectable()
export class CleanOrphanedMediaJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(CleanOrphanedMediaJob.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
  ) {}
  onModuleInit() {
    this.timer = setInterval(
      () => void this.run().catch(() => this.logger.error('MEDIA_CLEANUP_FAILED')),
      3_600_000,
    );
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
  run(): Promise<void> {
    return (this.running ??= this.clean().finally(() => {
      this.running = undefined;
    }));
  }
  private async clean() {
    const rows = await this.db.mediaWorker(
      (tx) => tx.$queryRaw<
        { id: string; quarantine_key: string }[]
      >`SELECT id,quarantine_key FROM media_assets
      WHERE purpose='AVATAR' AND raw_deleted_at IS NULL AND ((status='PENDING_UPLOAD' AND upload_expires_at<now()-interval '1 hour')
      OR (status IN ('REJECTED','APPROVED','DELETED') AND upload_expires_at<now())
      OR (status='NEEDS_REVIEW' AND updated_at<now()-interval '7 days'))
      ORDER BY updated_at LIMIT 1000`,
    );
    for (const row of rows) {
      try {
        await this.storage.removeRaw(row.quarantine_key);
        await this.db.mediaWorker(
          (tx) =>
            tx.$executeRaw`UPDATE media_assets SET raw_deleted_at=now() WHERE id=${row.id}::uuid`,
        );
        await this.db.mediaWorker(
          (
            tx,
          ) => tx.$executeRaw`UPDATE media_assets SET status='DELETED',reason_code='UPLOAD_EXPIRED',updated_at=now()
          WHERE id=${row.id}::uuid AND status='PENDING_UPLOAD'`,
        );
      } catch {
        this.logger.warn({
          code: 'MEDIA_CLEANUP_ROW_FAILED',
          asset_id: row.id,
        });
      }
    }
    await this.db.mediaWorker(
      (tx) => tx.$executeRaw`DELETE FROM underage_blocks WHERE expires_at<now()`,
    );
  }
}
