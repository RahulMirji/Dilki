import {
  Inject,
  Injectable,
  Logger,
  type OnModuleDestroy,
  type OnModuleInit,
} from "@nestjs/common";
import { Database } from "../../platform/database/prisma.service.js";
import { StorageProvider } from "../uploads/infrastructure/storage.provider.js";

@Injectable()
export class AccountErasureJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(AccountErasureJob.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
  ) {}
  onModuleInit() {
    this.timer = setInterval(
      () =>
        void this.run().catch(() => this.logger.error("ACCOUNT_ERASURE_RETRY")),
      60_000,
    );
    void this.run().catch(() => this.logger.error("ACCOUNT_ERASURE_RETRY"));
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
  run(): Promise<void> {
    return (this.running ??= this.sweep().finally(() => {
      this.running = undefined;
    }));
  }
  private async sweep() {
    const due = await this.db.$queryRaw<
      { user_id: string }[]
    >`SELECT user_id FROM account_deletion_requests
      WHERE restored_at IS NULL AND completed_at IS NULL AND delete_at<=clock_timestamp() ORDER BY delete_at LIMIT 100`;
    for (const row of due) {
      try {
        const [result] = await this.db.$queryRaw<{ finalized: boolean }[]>`
          SELECT finalize_account_deletion(${row.user_id}::uuid) AS finalized`;
        if (!result?.finalized) {
          const [blocked] = await this.db.$queryRaw<
            { blocked_reason: string | null }[]
          >`
            SELECT blocked_reason FROM account_deletion_requests WHERE user_id=${row.user_id}::uuid
              AND restored_at IS NULL AND completed_at IS NULL`;
          if (blocked?.blocked_reason)
            this.logger.warn({
              code: "ACCOUNT_ERASURE_DEFERRED",
              account_id: row.user_id,
              reason: blocked.blocked_reason,
            });
        }
      } catch {
        this.logger.warn({
          code: "ACCOUNT_FINALIZE_RETRY",
          account_id: row.user_id,
        });
      }
    }
    // The durable DELETED/unpurged rows survive partial object-store failures and restarts.
    const media = await this.db.mediaWorker(
      (tx) => tx.$queryRaw<
        {
          id: string;
          quarantine_key: string;
          object_key: string | null;
        }[]
      >`SELECT a.id,a.quarantine_key,a.object_key FROM media_assets a JOIN users u ON u.id=a.user_id
      WHERE u.status='DELETED' AND a.status='DELETED' AND a.purged_at IS NULL ORDER BY a.updated_at LIMIT 100`,
    );
    for (const row of media) {
      try {
        await this.storage.removeAccountMedia(row.quarantine_key);
        if (row.object_key)
          await this.storage.removeAccountMedia(row.object_key);
        await this.db.mediaWorker(
          (
            tx,
          ) => tx.$executeRaw`UPDATE media_assets SET object_key=NULL,url=NULL,
          source_sha256=repeat('0',64),sha256=NULL,byte_size=NULL,width=NULL,height=NULL,
          raw_deleted_at=clock_timestamp(),purged_at=clock_timestamp(),updated_at=clock_timestamp()
          WHERE id=${row.id}::uuid AND status='DELETED'`,
        );
      } catch {
        this.logger.warn({
          code: "ACCOUNT_MEDIA_ERASURE_RETRY",
          asset_id: row.id,
        });
      }
    }
    await this.db
      .$executeRaw`DELETE FROM account_step_ups WHERE expires_at<clock_timestamp()-interval '1 day'
      AND (token_expires_at IS NULL OR token_expires_at<clock_timestamp()-interval '1 day')`;
  }
}
