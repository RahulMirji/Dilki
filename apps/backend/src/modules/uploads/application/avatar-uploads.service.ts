import { Inject, Injectable } from '@nestjs/common';
import { v7 as uuid } from 'uuid';
import { createHash } from 'node:crypto';
import { Database } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { StorageProvider } from '../infrastructure/storage.provider.js';
import { avatarPolicy } from '../domain/avatar-policy.js';
import type { SignAvatarUploadRequest } from '../api/dto/avatar-upload.dto.js';
import type { ClientContext } from '../../auth/application/ports.js';
import type { Prisma } from '@prisma/client';
import { lockHostAccount } from '../../verification/application/host-account.js';
import { applicationFor, submissionBudget, requireBudget } from '../../verification/application/verification.service.js';
import { verificationPolicy } from '../../verification/domain/verification-policy.js';
import {Environment} from '../../../platform/config/environment.js';
export interface AvatarAsset {
  id: string;
  purpose: string;
  user_id: string;
  status: string;
  content_type: string;
  expected_bytes: number;
  source_sha256: string;
  quarantine_key: string;
  url: string | null;
  reason_code: string | null;
  object_key: string | null;
  upload_expires_at: Date;
  attempts: number;
  lease_id: string;
}
@Injectable()
export class AvatarUploadsService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(Environment) private readonly env:Environment,
  ) {}
  private async live(
    tx: Prisma.TransactionClient,
    userId: string,
    sessionId: string,
    ctx: ClientContext,
  ) {
    const [user] = await tx.$queryRaw<
      { status: string }[]
    >`SELECT status FROM users WHERE id=${userId}::uuid FOR UPDATE`;
    const [session] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM sessions WHERE id=${sessionId}::uuid AND user_id=${userId}::uuid
      AND device_id=${ctx.deviceId}::uuid AND revoked_at IS NULL AND expires_at>now() FOR UPDATE`;
    if (!user || !session) throw new ApiError('AUTH_UNAUTHENTICATED', 401);
    if (user.status !== 'ACTIVE') throw new ApiError('ACCOUNT_RESTRICTED', 403);
  }
  async sign(userId: string, sessionId: string, ctx: ClientContext, body: SignAvatarUploadRequest) {
    const video = body.purpose === 'HOST_VERIFICATION_VIDEO';
    const kyc=body.purpose==='KYC_DOCUMENT';
    const payoutAdmission=(this.env.values.PAYOUTS_ACCOUNT_IDS??'').split(',').map(v=>v.trim().toLowerCase()).includes(userId.toLowerCase())||
      (this.env.publicTestAccess&&this.env.values.PAYOUTS_MODE==='razorpayx_test');
    if(kyc&&(!['local','test'].includes(this.env.appEnv)||!['simulation','razorpayx_test'].includes(this.env.values.PAYOUTS_MODE??'')||!payoutAdmission))throw new ApiError('PAYOUTS_UNAVAILABLE',503);
    if(kyc&&!['image/jpeg','image/png'].includes(body.content_type))throw new ApiError('UPLOAD_TYPE_NOT_ALLOWED',422);
    if ((video && (body.content_type !== 'video/mp4' || body.size_bytes > verificationPolicy.maxBytes)) ||
      (!video && (!avatarPolicy.types.includes(body.content_type as typeof avatarPolicy.types[number]) || body.size_bytes > avatarPolicy.maxInputBytes)))
      throw new ApiError('UPLOAD_TYPE_NOT_ALLOWED', 422);
    const id = uuid(),
      key = `quarantine/${id}.bin`,
      expires = new Date(Date.now() + 300_000);
    await this.db.mediaOwner(userId, async (tx) => {
      if (video) {
        await lockHostAccount(tx,userId,sessionId,ctx);
        requireBudget(await submissionBudget(tx,userId));
        const current = await applicationFor(tx,userId);
        if (current && current.status !== 'REJECTED') throw new ApiError('HOST_VERIFICATION_ALREADY_SUBMITTED',409);
      } else {
        await this.live(tx,userId,sessionId,ctx);
        if(kyc){
          const [u]=await tx.$queryRaw<{role:string}[]>`SELECT role FROM users WHERE id=${userId}::uuid`;
          const [k]=await tx.$queryRaw<{revision:number}[]>`SELECT revision FROM host_financial_kyc WHERE account_id=${userId}::uuid AND status='DRAFT'`;
          if(u?.role!=='HOST'||!k)throw new ApiError('KYC_REVISION_CONFLICT',409);
        }
      }
      const [count] = await tx.$queryRaw<
        { count: number }[]
      >`SELECT count(*)::int AS count FROM media_assets WHERE user_id=${userId}::uuid AND created_at>now()-interval '1 hour'`;
      if (count.count >= 20) throw new ApiError('UPLOAD_RATE_LIMITED', 429, null, 3600);
      await tx.$executeRaw`INSERT INTO media_assets(id,user_id,purpose,content_type,expected_bytes,source_sha256,quarantine_key,upload_expires_at,created_at)
        VALUES(${id}::uuid,${userId}::uuid,${body.purpose},${body.content_type},${body.size_bytes},${body.sha256},${key},${expires},CASE WHEN ${kyc} THEN clock_timestamp() ELSE transaction_timestamp() END)`;
    });
    const ticket = await this.storage.sign(
      id,
      key,
      body.content_type,
      body.size_bytes,
      body.sha256,
      expires,
    );
    return {
      upload_id: id,
      method: 'PUT',
      ...ticket,
      expires_in: 300,
      expires_at: expires.toISOString(),
    };
  }
  async mine(id: string, userId: string) {
    const [row] = await this.db.mediaOwner(
      userId,
      (tx) =>
        tx.$queryRaw<
          AvatarAsset[]
        >`SELECT * FROM media_assets WHERE id=${id}::uuid AND user_id=${userId}::uuid`,
    );
    if (!row) throw new ApiError('UPLOAD_NOT_FOUND', 404);
    return row;
  }
  view(row: AvatarAsset) {
    return {
      upload_id: row.id,
      status: row.status,
      url: row.status === 'APPROVED' && row.purpose === 'AVATAR' ? this.storage.avatarUrl(row.id) : null,
      reason_code: row.reason_code,
    };
  }
  async complete(id: string, userId: string, sessionId: string, ctx: ClientContext) {
    const row = await this.mine(id, userId);
    if (row.status !== 'PENDING_UPLOAD') return this.view(row);
    if (row.upload_expires_at.getTime() < Date.now()) throw new ApiError('UPLOAD_URL_EXPIRED', 410);
    const size = await this.storage.size(row.quarantine_key);
    if (size === null) throw new ApiError('UPLOAD_INCOMPLETE', 409);
    const maxBytes = row.purpose === 'HOST_VERIFICATION_VIDEO' ? verificationPolicy.maxBytes : avatarPolicy.maxInputBytes;
    if (size > maxBytes || size !== row.expected_bytes) {
      await this.db.mediaOwner(
        userId,
        (tx) =>
          tx.$executeRaw`UPDATE media_assets SET status='REJECTED',reason_code='UPLOAD_SIZE_INVALID',updated_at=now() WHERE id=${id}::uuid AND status='PENDING_UPLOAD'`,
      );
      await this.storage.removeRaw(row.quarantine_key);
      throw new ApiError('UPLOAD_SIZE_INVALID', 422);
    }
    // The durable database row is the work queue; no database/queue dual-write gap.
    await this.db.mediaOwner(userId, async (tx) => {
      await this.live(tx, userId, sessionId, ctx);
      await tx.$executeRaw`UPDATE media_assets SET status='UPLOADED',available_at=now(),updated_at=now()
        WHERE id=${id}::uuid AND user_id=${userId}::uuid AND status='PENDING_UPLOAD'`;
    });
    return this.view(await this.mine(id, userId));
  }
  async image(id: string, userId: string) {
    const row = await this.mine(id, userId);
    if (row.purpose !== 'AVATAR' || row.status !== 'APPROVED' || !row.object_key) throw new ApiError('UPLOAD_NOT_FOUND', 404);
    return this.storage.read(row.object_key);
  }

  async localContent(id: string, expires: string, token: string, bytes: Buffer, type: string) {
    // This local storage-emulator route authenticates the upload ticket below.
    const [row] = await this.db.mediaWorker(
      (tx) => tx.$queryRaw<AvatarAsset[]>`SELECT * FROM media_assets WHERE id=${id}::uuid`,
    );
    if (!row) throw new ApiError('UPLOAD_NOT_FOUND', 404);
    this.storage.verifyLocal(id, expires, token, row.source_sha256);
    if (row.status !== 'PENDING_UPLOAD') throw new ApiError('UPLOAD_ALREADY_EXISTS', 409);
    if (
      !Buffer.isBuffer(bytes) ||
      bytes.length !== row.expected_bytes ||
      bytes.length > (row.purpose === 'HOST_VERIFICATION_VIDEO' ? verificationPolicy.maxBytes : avatarPolicy.maxInputBytes) ||
      type !== row.content_type
    )
      throw new ApiError('UPLOAD_SIZE_INVALID', 422);
    if (createHash('sha256').update(bytes).digest('hex') !== row.source_sha256)
      throw new ApiError('UPLOAD_CHECKSUM_INVALID', 422);
    await this.storage.putLocal(row.quarantine_key, bytes);
  }
}
