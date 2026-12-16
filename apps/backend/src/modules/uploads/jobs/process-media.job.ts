import {
  Inject,
  Injectable,
  Logger,
  OnModuleInit,
  OnModuleDestroy,
} from "@nestjs/common";
import { createHash, randomUUID } from "node:crypto";
import sharp from "sharp";
import { Database } from "../../../platform/database/prisma.service.js";
import { StorageProvider } from "../infrastructure/storage.provider.js";
import { MediaScanner, UnsafeImage } from "../infrastructure/media-scanner.js";
import { processAvatar } from "../infrastructure/image-processor.js";
import type { AvatarAsset } from "../application/avatar-uploads.service.js";

/** Preserve the whole document; Sharp omits EXIF/IPTC/XMP unless metadata is explicitly retained. */
export async function processKycDocument(
  input: Buffer,
  type: string,
): Promise<Buffer> {
  const actual =
    input[0] === 0xff && input[1] === 0xd8 && input[2] === 0xff
      ? "image/jpeg"
      : input
            .subarray(0, 8)
            .equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]))
        ? "image/png"
        : null;
  if (
    input.length > 5_000_000 ||
    actual !== type ||
    !["image/jpeg", "image/png"].includes(type)
  )
    throw new UnsafeImage("KYC_DOCUMENT_TYPE_INVALID");
  try {
    const options = {
      limitInputPixels: 20_000_000,
      failOn: "warning" as const,
      sequentialRead: true,
    };
    const metadata = await sharp(input, options).metadata();
    if (
      !["jpeg", "png"].includes(metadata.format ?? "") ||
      (metadata.pages ?? 1) !== 1 ||
      !metadata.width ||
      !metadata.height
    )
      throw new UnsafeImage("KYC_DOCUMENT_INVALID");
    const output = await sharp(input, options)
      .autoOrient()
      .toColourspace("srgb")
      .webp({ lossless: true, effort: 4 })
      .timeout({ seconds: 15 })
      .toBuffer();
    if (!output.length || output.length > 5_000_000)
      throw new UnsafeImage("KYC_DOCUMENT_TOO_LARGE");
    return output;
  } catch (error) {
    if (error instanceof UnsafeImage) throw error;
    throw new UnsafeImage("KYC_DOCUMENT_INVALID");
  }
}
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
      void this.run().catch(() => this.logger.error("MEDIA_PROCESS_FAILED"));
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
    await this.cleanKycOriginals();
    await this.expireTestKycDocuments();
    await this.db.mediaWorker(
      (tx) => tx.$executeRaw`UPDATE media_assets
        SET status='NEEDS_REVIEW',reason_code='PROCESSING_UNAVAILABLE',lease_until=NULL,lease_id=NULL,updated_at=now()
        WHERE purpose IN('AVATAR','KYC_DOCUMENT') AND status='SCANNING' AND lease_until<now() AND attempts>=5`,
    );
    for (let i = 0; i < 10; i++) {
      const lease = randomUUID();
      const [row] = await this.db.mediaWorker(
        (tx) => tx.$queryRaw<
          AvatarAsset[]
        >`UPDATE media_assets SET status='SCANNING',attempts=attempts+1,
        lease_id=${lease}::uuid,lease_until=now()+interval '3 minutes',updated_at=now(),
        object_key=CASE WHEN purpose='KYC_DOCUMENT' THEN 'kyc/'||id::text||'.webp' ELSE object_key END
        WHERE id=(SELECT id FROM media_assets WHERE purpose IN('AVATAR','KYC_DOCUMENT') AND attempts<5 AND (
          (status='UPLOADED' AND available_at<=now()) OR (status='SCANNING' AND lease_until<now())
        ) ORDER BY created_at FOR UPDATE SKIP LOCKED LIMIT 1) RETURNING *`,
      );
      if (!row) break;
      try {
        const input = await this.storage.read(row.quarantine_key);
        if (
          input.length !== row.expected_bytes ||
          createHash("sha256").update(input).digest("hex") !== row.source_sha256
        )
          throw new UnsafeImage("UPLOAD_CHECKSUM_INVALID");
        await this.scanner.malware(input);
        const kyc = row.purpose === "KYC_DOCUMENT";
        const output = kyc
          ? await processKycDocument(input, row.content_type)
          : await processAvatar(input, row.content_type);
        const moderated = await this.db.mediaWorker(
          (
            tx,
          ) => tx.$executeRaw`UPDATE media_assets SET lease_until=now()+interval '3 minutes'
            WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING' AND lease_until>now()`,
        );
        if (moderated !== 1) continue;
        const status = kyc ? "APPROVED" : await this.scanner.moderate(output);
        let transitioned = 0;
        if (status !== "APPROVED") {
          transitioned = await this.finish(
            row,
            status,
            status === "REJECTED"
              ? "CONTENT_REJECTED"
              : "CONTENT_REVIEW_REQUIRED",
          );
        } else {
          // A delayed worker must not publish or delete after another worker reclaimed its lease.
          const checksum = createHash("sha256").update(output).digest("hex");
          const key = kyc
              ? `kyc/${row.id}.webp`
              : `avatars/${row.id}-${checksum.slice(0, 16)}.webp`,
            url = kyc ? null : this.storage.avatarUrl(row.id),
            metadata = await sharp(output).metadata();
          // Commit the intended key before object-store I/O. A rolled-back publication
          // must still be discoverable by account erasure after the worker crashes.
          const staged = await this.db.mediaWorker((tx) => tx.$executeRaw`
            UPDATE media_assets SET object_key=${key}
            WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid AND status='SCANNING' AND lease_until>now()
              AND (object_key IS NULL OR object_key=${key})`);
          if (staged !== 1) throw new Error("Media publication intent changed or its lease expired");
          transitioned = await this.db.mediaWorker(
            async (tx) => {
              // Hold the asset lock through publication so account erasure cannot race a late writer.
              const [owned] = await tx.$queryRaw<
                { id: string }[]
              >`SELECT id FROM media_assets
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
        if (transitioned === 1 && status !== "NEEDS_REVIEW")
          await this.storage.removeRaw(row.quarantine_key);
      } catch (error) {
        if (!(error instanceof UnsafeImage))
          this.logger.warn({
            code: "MEDIA_PROCESS_RETRY",
            asset_id: row.id,
            attempt: row.attempts,
          });
        if (error instanceof UnsafeImage) {
          if ((await this.finish(row, "REJECTED", error.reason)) === 1)
            await this.storage.removeRaw(row.quarantine_key);
        } else if (row.attempts >= 5)
          await this.finish(row, "NEEDS_REVIEW", "PROCESSING_UNAVAILABLE");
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
  private async expireTestKycDocuments() {
    // These are synthetic TEST retention fixtures, never a live financial-document policy.
    if (!["local", "test"].includes(this.storage.config.env.appEnv)) return;
    const rows = await this.db.mediaWorker(
      (tx) => tx.$queryRaw<{ id: string; user_id: string }[]>`
      SELECT a.id,a.user_id FROM media_assets a
      LEFT JOIN host_kyc_documents d ON d.upload_id=a.id
      LEFT JOIN host_financial_kyc k ON k.account_id=a.user_id
      WHERE a.purpose='KYC_DOCUMENT' AND a.purged_at IS NULL AND a.upload_expires_at<now()-interval '1 hour'
        AND ((a.status='DELETED' AND a.reason_code='KYC_TEST_RETENTION_EXPIRED' AND a.available_at<=now()
          AND (a.lease_until IS NULL OR a.lease_until<now()))
        OR (a.status IN('APPROVED','NEEDS_REVIEW','REJECTED') AND (
          (d.id IS NULL AND a.created_at<=now()-interval '24 hours')
          OR (d.id IS NOT NULL AND (
            (d.revision=k.revision AND k.status IN('IN_REVIEW','VERIFIED')
              AND a.reason_code IN('KYC_TEST_RETENTION_DRAFT','KYC_TEST_RETENTION_RETIRED'))
            OR ((d.revision IS DISTINCT FROM k.revision OR k.status NOT IN('IN_REVIEW','VERIFIED') OR k.status IS NULL)
              AND (a.reason_code IS DISTINCT FROM CASE WHEN d.revision=k.revision AND k.status='DRAFT'
                THEN 'KYC_TEST_RETENTION_DRAFT' ELSE 'KYC_TEST_RETENTION_RETIRED' END OR a.available_at<=now())))))))
      ORDER BY a.available_at,a.created_at,a.id LIMIT 10`,
    );
    for (const row of rows) {
      const lease = randomUUID();
      try {
        const claimed = await this.db.mediaWorker(async (tx) => {
          const [account] = await tx.$queryRaw<
            { id: string }[]
          >`SELECT id FROM users WHERE id=${row.user_id}::uuid FOR UPDATE SKIP LOCKED`;
          if (!account) return false;
          const [asset] = await tx.$queryRaw<
            {
              id: string;
              status: string;
              reason_code: string | null;
              available_at: Date;
              created_at: Date;
              now: Date;
              lease_until: Date | null;
              document_id: string | null;
              document_revision: number | null;
              attached_at: Date | null;
              revision: number | null;
              kyc_status: string | null;
              updated_at: Date | null;
              reviewed_at: Date | null;
            }[]
          >`SELECT a.id,a.status,a.reason_code,a.available_at,a.created_at,a.lease_until,clock_timestamp() now,
              d.id document_id,d.revision document_revision,d.created_at attached_at,k.revision,k.status kyc_status,k.updated_at,k.reviewed_at
            FROM media_assets a LEFT JOIN host_kyc_documents d ON d.upload_id=a.id
            LEFT JOIN host_financial_kyc k ON k.account_id=a.user_id
            WHERE a.id=${row.id}::uuid AND a.user_id=${row.user_id}::uuid AND a.purpose='KYC_DOCUMENT'
              AND a.purged_at IS NULL AND a.upload_expires_at<now()-interval '1 hour' FOR UPDATE OF a SKIP LOCKED`;
          if (!asset) return false;
          if (asset.status === "DELETED") {
            if (
              asset.reason_code !== "KYC_TEST_RETENTION_EXPIRED" ||
              asset.available_at > asset.now ||
              (asset.lease_until && asset.lease_until > asset.now)
            )
              return false;
          } else {
            if (
              !["APPROVED", "NEEDS_REVIEW", "REJECTED"].includes(asset.status)
            )
              return false;
            if (!asset.document_id) {
              if (asset.created_at.getTime() > asset.now.getTime() - 86_400_000)
                return false;
            } else {
              const current = asset.document_revision === asset.revision;
              if (
                current &&
                ["IN_REVIEW", "VERIFIED"].includes(asset.kyc_status ?? "")
              ) {
                if (
                  [
                    "KYC_TEST_RETENTION_DRAFT",
                    "KYC_TEST_RETENTION_RETIRED",
                  ].includes(asset.reason_code ?? "")
                )
                  await tx.$executeRaw`UPDATE media_assets SET reason_code=NULL,available_at=clock_timestamp() WHERE id=${row.id}::uuid`;
                return false;
              }
              const marker =
                current && asset.kyc_status === "DRAFT"
                  ? "KYC_TEST_RETENTION_DRAFT"
                  : "KYC_TEST_RETENTION_RETIRED";
              if (asset.reason_code !== marker) {
                const anchor =
                  current && asset.kyc_status === "REJECTED"
                    ? asset.reviewed_at
                    : asset.updated_at;
                const deadline = new Date(
                  Math.max(
                    asset.attached_at!.getTime(),
                    (anchor ?? asset.attached_at!).getTime(),
                  ) +
                    7 * 86_400_000,
                );
                await tx.$executeRaw`UPDATE media_assets SET reason_code=${marker},available_at=${deadline} WHERE id=${row.id}::uuid`;
                if (deadline > asset.now) return false;
              } else if (asset.available_at > asset.now) return false;
            }
          }
          // Commit the non-attachable state before external deletion; partial failures cannot revive a missing document.
          await tx.$executeRaw`UPDATE media_assets SET status='DELETED',url=NULL,reason_code='KYC_TEST_RETENTION_EXPIRED',
            lease_id=${lease}::uuid,lease_until=clock_timestamp()+interval '3 minutes',updated_at=clock_timestamp() WHERE id=${row.id}::uuid`;
          return true;
        });
        if (!claimed) continue;
        await this.db.mediaWorker(
          async (tx) => {
            await tx.$queryRaw`SELECT id FROM users WHERE id=${row.user_id}::uuid FOR UPDATE`;
            const [asset] = await tx.$queryRaw<
              { object_key: string | null; quarantine_key: string }[]
            >`
            SELECT object_key,quarantine_key FROM media_assets WHERE id=${row.id}::uuid AND user_id=${row.user_id}::uuid
              AND purpose='KYC_DOCUMENT' AND status='DELETED' AND reason_code='KYC_TEST_RETENTION_EXPIRED'
              AND lease_id=${lease}::uuid AND lease_until>clock_timestamp() AND purged_at IS NULL FOR UPDATE`;
            if (!asset) return;
            if (asset.object_key)
              await this.storage.removeAccountMedia(asset.object_key);
            await this.storage.removeRaw(asset.quarantine_key);
            await tx.$executeRaw`UPDATE media_assets SET object_key=NULL,url=NULL,raw_deleted_at=clock_timestamp(),purged_at=clock_timestamp(),
            lease_id=NULL,lease_until=NULL,updated_at=clock_timestamp() WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid`;
          },
          { timeout: 60_000 },
        );
      } catch {
        await this.db.mediaWorker(async (tx) => {
          const [account] = await tx.$queryRaw<
            { id: string }[]
          >`SELECT id FROM users WHERE id=${row.user_id}::uuid FOR UPDATE SKIP LOCKED`;
          if (!account) return;
          await tx.$executeRaw`UPDATE media_assets SET lease_id=NULL,lease_until=NULL,
            available_at=clock_timestamp()+interval '1 minute' WHERE id=${row.id}::uuid AND lease_id=${lease}::uuid
            AND status='DELETED' AND reason_code='KYC_TEST_RETENTION_EXPIRED' AND purged_at IS NULL`;
        });
        this.logger.warn({
          code: "KYC_TEST_RETENTION_RETRY",
          asset_id: row.id,
        });
      }
    }
  }
  private async cleanKycOriginals() {
    // Wait beyond signed-upload expiry so a late original cannot survive a completed cleanup mark.
    const rows = await this.db.mediaWorker(
      (tx) => tx.$queryRaw<{ id: string }[]>`
      SELECT id FROM media_assets WHERE purpose='KYC_DOCUMENT' AND raw_deleted_at IS NULL
        AND upload_expires_at<now()-interval '1 hour'
        AND status IN('PENDING_UPLOAD','APPROVED','REJECTED','DELETED') ORDER BY upload_expires_at,id LIMIT 10`,
    );
    for (const row of rows) {
      try {
        await this.db.mediaWorker(
          async (tx) => {
            const [asset] = await tx.$queryRaw<
              {
                quarantine_key: string;
                object_key: string | null;
                status: string;
              }[]
            >`
            SELECT quarantine_key,object_key,status FROM media_assets WHERE id=${row.id}::uuid AND purpose='KYC_DOCUMENT'
              AND raw_deleted_at IS NULL AND upload_expires_at<now()-interval '1 hour'
              AND status IN('PENDING_UPLOAD','APPROVED','REJECTED','DELETED') FOR UPDATE SKIP LOCKED`;
            if (!asset) return;
            await this.storage.removeRaw(asset.quarantine_key);
            if (asset.object_key && asset.status !== "APPROVED")
              await this.storage.removeAccountMedia(asset.object_key);
            await tx.$executeRaw`UPDATE media_assets SET raw_deleted_at=now(),
            status=CASE WHEN status='PENDING_UPLOAD' THEN 'DELETED' ELSE status END,
            reason_code=CASE WHEN status='PENDING_UPLOAD' THEN 'UPLOAD_EXPIRED' ELSE reason_code END,
            updated_at=now() WHERE id=${row.id}::uuid`;
          },
          { timeout: 30_000 },
        );
      } catch {
        this.logger.warn({
          code: "KYC_ORIGINAL_CLEANUP_RETRY",
          asset_id: row.id,
        });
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
