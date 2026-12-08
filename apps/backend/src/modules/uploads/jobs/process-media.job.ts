import { Inject, Injectable, Logger, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { createHash, randomUUID } from 'node:crypto';
import sharp from 'sharp';
import { Database } from '../../../platform/database/prisma.service.js';
import { StorageProvider } from '../infrastructure/storage.provider.js';
import { MediaScanner, UnsafeImage } from '../infrastructure/media-scanner.js';
import { processAvatar } from '../infrastructure/image-processor.js';
import type { AvatarAsset } from '../application/avatar-uploads.service.js';
@Injectable()
export class ProcessMediaJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(ProcessMediaJob.name);
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(MediaScanner) private readonly scanner: MediaScanner,
  ) {}
  onModuleInit() {
    this.timer = setInterval(() => {
      void this.run().catch(() => this.logger.error('MEDIA_PROCESS_FAILED'));
    }, 1000);
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
  run(): Promise<void> {
    return (this.running ??= this.drain().finally(() => {
      this.running = undefined;
    }));
  }
  private async drain() {
    await this.db.mediaWorker(
      (tx) => tx.$executeRaw`UPDATE media_assets
        SET status='NEEDS_REVIEW',reason_code='PROCESSING_UNAVAILABLE',lease_until=NULL,lease_id=NULL,updated_at=now()
        WHERE purpose='AVATAR' AND status='SCANNING' AND lease_until<now() AND attempts>=5`,
    );
    for (let i = 0; i < 10; i++) {
      const lease = randomUUID();
      const [row] = await this.db.mediaWorker(
        (tx) => tx.$queryRaw<
          AvatarAsset[]
        >`UPDATE media_assets SET status='SCANNING',attempts=attempts+1,
        lease_id=${lease}::uuid,lease_until=now()+interval '3 minutes',updated_at=now()
        WHERE id=(SELECT id FROM media_assets WHERE purpose='AVATAR' AND attempts<5 AND (
          (status='UPLOADED' AND available_at<=now()) OR (status='SCANNING' AND lease_until<now())
        ) ORDER BY created_at FOR UPDATE SKIP LOCKED LIMIT 1) RETURNING *`,
      );
      if (!row) break;
      try {
        const input = await this.storage.read(row.quarantine_key);
        if (
          input.length !== row.expected_bytes ||
          createHash('sha256').update(input).digest('hex') !== row.source_sha256
        )
          throw new UnsafeImage('UPLOAD_CHECKSUM_INVALID');
        await this.scanner.malware(input);
        const output = await processAvatar(input, row.content_type);
        const moderated = await this.db.mediaWorker(
          (tx) => tx.$executeRaw`UPDATE media_assets SET lease_until=now()+interval '3 minutes'
            WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING' AND lease_until>now()`,
        );
        if (moderated !== 1) continue;
        const status = await this.scanner.moderate(output);
        let transitioned = 0;
        if (status !== 'APPROVED') {
          transitioned = await this.finish(
            row,
            status,
            status === 'REJECTED' ? 'CONTENT_REJECTED' : 'CONTENT_REVIEW_REQUIRED',
          );
        } else {
          // A delayed worker must not publish or delete after another worker reclaimed its lease.
          const checksum = createHash('sha256').update(output).digest('hex');
          const key = `avatars/${row.id}-${checksum.slice(0, 16)}.webp`,
            url = this.storage.avatarUrl(row.id),
            metadata = await sharp(output).metadata();
          transitioned = await this.db.mediaWorker(
            async (tx) => {
              // Hold the asset lock through publication so account erasure cannot race a late writer.
              const [owned] = await tx.$queryRaw<{ id: string }[]>`SELECT id FROM media_assets
                WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING' AND lease_until>now() FOR UPDATE`;
              if (!owned) return 0;
              await this.storage.publish(key, output);
              return tx.$executeRaw`UPDATE media_assets SET status='APPROVED',object_key=${key},url=${url},byte_size=${output.length},
            width=${metadata.width!},height=${metadata.height!},sha256=${checksum},reason_code=NULL,
            lease_until=NULL,lease_id=NULL,updated_at=now() WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid
            AND status='SCANNING'`;
            },
            { timeout: 30_000 },
          );
        }
        // Keep borderline originals private for review; every other original can be removed.
        if (transitioned === 1 && status !== 'NEEDS_REVIEW')
          await this.storage.removeRaw(row.quarantine_key);
      } catch (error) {
        if (!(error instanceof UnsafeImage))
          this.logger.warn({
            code: 'MEDIA_PROCESS_RETRY',
            asset_id: row.id,
            attempt: row.attempts,
          });
        if (error instanceof UnsafeImage) {
          if ((await this.finish(row, 'REJECTED', error.reason)) === 1)
            await this.storage.removeRaw(row.quarantine_key);
        } else if (row.attempts >= 5)
          await this.finish(row, 'NEEDS_REVIEW', 'PROCESSING_UNAVAILABLE');
        else
          await this.db.mediaWorker(
            (
              tx,
            ) => tx.$executeRaw`UPDATE media_assets SET status='UPLOADED',lease_until=NULL,lease_id=NULL,
          available_at=now()+(${Math.min(300, 2 ** row.attempts * 5)}*interval '1 second'),updated_at=now()
          WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING' AND lease_until>now()`,
          );
      }
    }
  }
  private async finish(row: AvatarAsset, status: string, reason: string) {
    return this.db.mediaWorker(
      (
        tx,
      ) => tx.$executeRaw`UPDATE media_assets SET status=${status},reason_code=${reason},lease_until=NULL,lease_id=NULL,updated_at=now()
      WHERE id=${row.id}::uuid AND lease_id=${row.lease_id}::uuid AND status='SCANNING' AND lease_until>now()`,
    );
  }
}
