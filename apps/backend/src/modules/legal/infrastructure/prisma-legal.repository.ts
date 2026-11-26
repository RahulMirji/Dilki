import { Inject, Injectable } from '@nestjs/common';
import { v7 as uuid } from 'uuid';
import { Database } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { OtpPolicy } from '../../auth/domain/otp-policy.js';
import type { ClientContext, UserRecord, SessionRecord } from '../../auth/application/ports.js';
import {
  LegalRepository,
  type LegalType,
  type LegalDocument,
  type LegalBlock,
} from '../application/ports.js';
import { withCurrentLegalConsent } from './current-consent.js';

interface PublishedDocument {
  id: string;
  type: LegalType;
  version: string;
  effective_date: string;
  published_at: Date;
}

/** Refuse malformed stored text rather than silently omitting any legal content. */
export function validLegalBlocks(value: unknown): value is LegalBlock[] {
  if (!Array.isArray(value) || value.length === 0) return false;
  return value.every((block) => {
    if (!block || typeof block !== 'object' || Array.isArray(block)) return false;
    if (block.type === 'heading' || block.type === 'paragraph') {
      return (
        Object.keys(block).length === 2 &&
        typeof block.text === 'string' &&
        block.text.trim().length > 0
      );
    }
    return (
      block.type === 'list' &&
      Object.keys(block).length === 2 &&
      Array.isArray(block.items) &&
      block.items.length > 0 &&
      block.items.every((item: unknown) => typeof item === 'string' && item.trim().length > 0)
    );
  });
}

@Injectable()
export class PrismaLegalRepository extends LegalRepository {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
  ) {
    super();
  }

  async document(type: LegalType, language: string): Promise<LegalDocument> {
    // Choose the version first. Never fall back to a translation of an older version.
    const [row] = await this.db.$queryRaw<
      (PublishedDocument & { locale: string; title: string; body: unknown })[]
    >`
      WITH current AS (SELECT id,type,version,effective_date,published_at FROM legal_documents
        WHERE type=${type} AND published_at<=now() AND effective_date<=(now() AT TIME ZONE 'UTC')::date
        ORDER BY published_at DESC LIMIT 1)
      SELECT d.id,d.type,d.version,d.effective_date::text AS effective_date,d.published_at,t.locale,t.title,t.body FROM current d
      JOIN legal_document_translations t ON t.document_id=d.id
      WHERE t.locale IN(${language},'en') ORDER BY (t.locale=${language}) DESC LIMIT 1`;
    if (!row) throw new ApiError('LEGAL_NOT_FOUND', 404);
    if (!validLegalBlocks(row.body)) throw new ApiError('SERVER_ERROR', 500);
    return {
      type: row.type,
      version: row.version,
      locale: row.locale,
      title: row.title,
      effective_date: row.effective_date,
      published_at: row.published_at.toISOString(),
      blocks: row.body,
    };
  }

  async accept(
    type: LegalType,
    version: string,
    userId: string,
    sessionId: string,
    ctx: ClientContext,
  ) {
    if (type === 'host_terms') throw new ApiError('HOST_TERMS_ACCEPTANCE_REQUIRED', 409);
    return this.db.$transaction(async (tx) => {
      // The publication trigger takes the exclusive form of this same advisory lock.
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
      const [user] = await tx.$queryRaw<
        UserRecord[]
      >`SELECT * FROM users WHERE id=${userId}::uuid FOR UPDATE`;
      const [session] = await tx.$queryRaw<
        SessionRecord[]
      >`SELECT * FROM sessions WHERE id=${sessionId}::uuid
        AND user_id=${userId}::uuid AND device_id=${ctx.deviceId}::uuid AND revoked_at IS NULL AND expires_at>now() FOR UPDATE`;
      if (!user || !session) throw new ApiError('AUTH_UNAUTHENTICATED', 401);
      if (user.status !== 'ACTIVE')
        throw new ApiError('ACCOUNT_RESTRICTED', 403, { status: user.status });
      const [document] = await tx.$queryRaw<
        PublishedDocument[]
      >`SELECT id,type,version FROM legal_documents
        WHERE type=${type} AND published_at<=now() AND effective_date<=(now() AT TIME ZONE 'UTC')::date
        ORDER BY published_at DESC LIMIT 1`;
      if (!document) throw new ApiError('LEGAL_NOT_FOUND', 404);
      if (document.version !== version) throw new ApiError('LEGAL_VERSION_MISMATCH', 409);
      const inserted =
        await tx.$executeRaw`INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash)
        VALUES (${userId}::uuid,${document.id}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)}) ON CONFLICT DO NOTHING`;
      // Only an explicit acceptance of current terms clears a forced terms-consent flag.
      const next = await withCurrentLegalConsent(
        tx,
        type === 'terms' ? { ...user, legal_acceptance_required: false } : user,
      );
      if (type === 'terms')
        await tx.$executeRaw`UPDATE users SET legal_acceptance_required=${next.legal_acceptance_required} WHERE id=${userId}::uuid`;
      if (inserted)
        await tx.$executeRaw`INSERT INTO auth_events(id,type,user_id,device_id,ip_hash,result)
        VALUES (${uuid()}::uuid,'LEGAL_ACCEPTED',${userId}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},'SUCCESS')`;
      return next;
    });
  }
}
