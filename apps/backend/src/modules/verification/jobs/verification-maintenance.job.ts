import {
  Inject,
  Injectable,
  Logger,
  OnModuleInit,
  OnModuleDestroy,
} from "@nestjs/common";
import { Database } from "../../../platform/database/prisma.service.js";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import { randomUUID } from "node:crypto";
import { verificationPolicy } from "../domain/verification-policy.js";
@Injectable()
export class VerificationMaintenanceJob
  implements OnModuleInit, OnModuleDestroy
{
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(VerificationMaintenanceJob.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
  ) {}
  onModuleInit() {
    this.timer = setInterval(
      () =>
        void this.run().catch(() =>
          this.logger.error("VERIFICATION_MAINTENANCE_FAILED"),
        ),
      60_000,
    );
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
  run() {
    return (this.running ??= this.maintain().finally(() => {
      this.running = undefined;
    }));
  }
  private async maintain() {
    const warnings = await this.db.$queryRaw<
      { id: string }[]
    >`UPDATE host_verifications SET sla_warning_at=now()
      WHERE status='PENDING' AND sla_warning_at IS NULL AND now()>=submitted_at+(sla_due_at-submitted_at)*0.75 RETURNING id`;
    const breaches = await this.db.$queryRaw<
      { id: string }[]
    >`UPDATE host_verifications SET sla_breached_at=now()
      WHERE status='PENDING' AND sla_breached_at IS NULL AND sla_due_at<now() RETURNING id`;
    for (const row of warnings)
      this.logger.warn({
        code: "VERIFICATION_SLA_WARNING",
        verification_id: row.id,
      });
    for (const row of breaches)
      this.logger.error({
        code: "VERIFICATION_SLA_BREACHED",
        verification_id: row.id,
      });
    const candidates = await this.db.mediaWorker(
      (tx) => tx.$queryRaw<
        { id: string; user_id: string }[]
      >`SELECT m.id,m.user_id,CASE WHEN v.id IS NULL THEN m.created_at+interval '24 hours'
        ELSE v.decided_at+${verificationPolicy.retentionDays}*interval '24 hours' END AS deletion_due_at FROM media_assets m
      LEFT JOIN host_verifications v ON v.asset_id=m.id WHERE m.purpose='HOST_VERIFICATION_VIDEO' AND (
        (v.id IS NULL AND m.created_at<=now()-interval '24 hours') OR (v.decided_at<=now()-${verificationPolicy.retentionDays}*interval '24 hours'))
      AND (m.lease_until IS NULL OR m.lease_until<now())
      AND m.purged_at IS NULL AND m.available_at<=now() ORDER BY deletion_due_at,m.id LIMIT 100`,
    );
    for (const item of candidates) {
      const lease = randomUUID();
      const row = await this.db.mediaWorker(async (tx) => {
        await tx.$queryRaw`SELECT id FROM users WHERE id=${item.user_id}::uuid FOR UPDATE`;
        const [asset] = await tx.$queryRaw<
          { quarantine_key: string; object_key: string | null }[]
        >`SELECT m.quarantine_key,m.object_key FROM media_assets m
          LEFT JOIN host_verifications v ON v.asset_id=m.id WHERE m.id=${item.id}::uuid
          AND m.purpose='HOST_VERIFICATION_VIDEO' AND m.purged_at IS NULL AND m.available_at<=now()
          AND ((v.id IS NULL AND m.created_at<=now()-interval '24 hours')
          OR v.decided_at<=now()-${verificationPolicy.retentionDays}*interval '24 hours')
          AND (m.lease_until IS NULL OR m.lease_until<now()) FOR UPDATE OF m`;
        if (!asset) return null;
        // Hide expired media immediately; purged_at remains NULL until both objects are removed.
        await tx.$executeRaw`UPDATE media_assets SET status='DELETED',lease_id=${lease}::uuid,
          lease_until=now()+interval '2 minutes',updated_at=now() WHERE id=${item.id}::uuid`;
        return asset;
      });
      if (!row) continue;
      try {
        await this.storage.removeRaw(row.quarantine_key);
        if (row.object_key) {
          await this.storage.removeVerification(row.object_key);
        } else {
          // A worker may have published before a crash without saving its object key.
          await this.storage.removeVerification(
            `verification-videos/${item.id}.mp4`,
          );
          await this.storage.removeVerification(`verification/${item.id}.mp4`);
        }
        const completed = await this.db.mediaWorker(
          (tx) =>
            tx.$executeRaw`UPDATE media_assets SET raw_deleted_at=COALESCE(raw_deleted_at,now()),object_key=NULL,purged_at=now(),
              lease_id=NULL,lease_until=NULL,updated_at=now() WHERE id=${item.id}::uuid AND status='DELETED'
              AND lease_id=${lease}::uuid AND purged_at IS NULL`,
        );
        if (completed)
          this.logger.log({
            code: "VERIFICATION_MEDIA_PURGED",
            asset_id: item.id,
          });
      } catch {
        await this.db.mediaWorker(
          (
            tx,
          ) => tx.$executeRaw`UPDATE media_assets SET lease_id=NULL,lease_until=NULL,
          available_at=now()+interval '5 minutes',updated_at=now() WHERE id=${item.id}::uuid
          AND lease_id=${lease}::uuid AND purged_at IS NULL`,
        );
        this.logger.error({
          code: "VERIFICATION_PURGE_RETRY",
          asset_id: item.id,
        });
      }
    }
    const [overdue] = await this.db.mediaWorker(
      (tx) => tx.$queryRaw<{ count: number; oldest_due_at: Date | null }[]>`
      SELECT count(*)::int AS count,min(CASE WHEN v.id IS NULL THEN m.created_at+interval '24 hours'
        ELSE v.decided_at+${verificationPolicy.retentionDays}*interval '24 hours' END) AS oldest_due_at
      FROM media_assets m LEFT JOIN host_verifications v ON v.asset_id=m.id
      WHERE m.purpose='HOST_VERIFICATION_VIDEO' AND m.purged_at IS NULL
      AND ((v.id IS NULL AND m.created_at<=now()-interval '24 hours 5 minutes')
        OR v.decided_at<=now()-${verificationPolicy.retentionDays}*interval '24 hours'-interval '5 minutes')`,
    );
    if (overdue.count)
      this.logger.error({
        code: "VERIFICATION_RETENTION_OVERDUE",
        count: overdue.count,
        oldest_due_at: overdue.oldest_due_at?.toISOString(),
      });
  }
}
