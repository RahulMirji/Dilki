import {
  Inject,
  Injectable,
  Logger,
  OnModuleInit,
  OnModuleDestroy,
} from "@nestjs/common";
import { createHash, randomUUID } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import {
  MediaScanner,
  UnsafeImage,
} from "../../uploads/infrastructure/media-scanner.js";
import type { AvatarAsset } from "../../uploads/application/avatar-uploads.service.js";
import { normalizeVerificationVideo } from "../infrastructure/video-validator.js";
import { verificationPolicy } from "../domain/verification-policy.js";
@Injectable()
export class ProcessVerificationMediaJob
  implements OnModuleInit, OnModuleDestroy
{
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(ProcessVerificationMediaJob.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(MediaScanner) private readonly scanner: MediaScanner,
  ) {}
  onModuleInit() {
    this.timer = setInterval(
      () =>
        void this.run().catch(() =>
          this.logger.error("VERIFICATION_MEDIA_PROCESS_FAILED"),
        ),
      1000,
    );
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
  run() {
    return (this.running ??= this.drain().finally(() => {
      this.running = undefined;
    }));
  }
  private async drain() {
    await this.db.mediaWorker(
      (
        tx,
      ) => tx.$executeRaw`UPDATE media_assets SET status='NEEDS_REVIEW',reason_code='PROCESSING_UNAVAILABLE',lease_id=NULL,lease_until=NULL,updated_at=now()
      WHERE purpose='HOST_VERIFICATION_VIDEO' AND attempts>=5 AND (status='UPLOADED' OR (status='SCANNING' AND lease_until<now()))`,
    );
    for (let i = 0; i < 3; i++) {
      const lease = randomUUID();
      const [row] = await this.db.mediaWorker(
        (tx) => tx.$queryRaw<
          AvatarAsset[]
        >`UPDATE media_assets SET status='SCANNING',attempts=attempts+1,
        lease_id=${lease}::uuid,lease_until=now()+interval '3 minutes',updated_at=now() WHERE id=(SELECT id FROM media_assets
        WHERE purpose='HOST_VERIFICATION_VIDEO' AND attempts<5 AND ((status='UPLOADED' AND available_at<=now()) OR (status='SCANNING' AND lease_until<now()))
        ORDER BY created_at FOR UPDATE SKIP LOCKED LIMIT 1) RETURNING *`,
      );
      if (!row) break;
      try {
        const bytes = await this.storage.read(
          row.quarantine_key,
          false,
          verificationPolicy.maxBytes,
        );
        if (
          bytes.length !== row.expected_bytes ||
          createHash("sha256").update(bytes).digest("hex") !== row.source_sha256
        )
          throw new UnsafeImage("UPLOAD_CHECKSUM_INVALID");
        await this.scanner.malware(bytes);
        const normalized = await normalizeVerificationVideo(bytes);
        await this.scanner.malware(normalized.bytes);
        const checksum = createHash("sha256")
          .update(normalized.bytes)
          .digest("hex");
        const key = `verification-videos/${row.id}.mp4`;
        // Publication and the final row update hold the asset lock, so retention cannot purge a late writer.
        const saved = await this.db.mediaWorker(
          async (tx) => {
            const [owned] = await tx.$queryRaw<
              { id: string }[]
            >`SELECT id FROM media_assets
            WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING' AND lease_until>now() FOR UPDATE`;
            if (!owned) return 0;
            await this.storage.publish(key, normalized.bytes);
            return tx.$executeRaw`UPDATE media_assets SET status='APPROVED',object_key=${key},url=NULL,
          byte_size=${normalized.bytes.length},width=${normalized.width},height=${normalized.height},sha256=${checksum},reason_code=NULL,
          lease_id=NULL,lease_until=NULL,updated_at=now() WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING'`;
          },
          { timeout: 30_000 },
        );
        if (saved) {
          await this.storage.removeRaw(row.quarantine_key);
          await this.db.mediaWorker(
            (tx) =>
              tx.$executeRaw`UPDATE media_assets SET raw_deleted_at=now() WHERE id=${row.id}::uuid`,
          );
        }
      } catch (error) {
        const rejected = error instanceof UnsafeImage;
        const saved = await this.db.mediaWorker(
          (
            tx,
          ) => tx.$executeRaw`UPDATE media_assets SET status=${rejected ? "REJECTED" : "UPLOADED"},
          reason_code=${rejected ? error.reason : "PROCESSING_UNAVAILABLE"},available_at=now()+interval '30 seconds',lease_id=NULL,lease_until=NULL,updated_at=now()
          WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING' AND lease_until>now()`,
        );
        if (saved && rejected) await this.storage.removeRaw(row.quarantine_key);
        if (!rejected)
          this.logger.warn({
            code: "VERIFICATION_MEDIA_RETRY",
            asset_id: row.id,
          });
      }
    }
  }
}
