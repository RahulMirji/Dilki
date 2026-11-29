import { Inject, Injectable } from "@nestjs/common";
import { v7 as uuid } from "uuid";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { OtpPolicy } from "../../auth/domain/otp-policy.js";
import type {
  ClientContext,
  SessionRecord,
} from "../../auth/application/ports.js";
import { withCurrentLegalConsent } from "../../legal/infrastructure/current-consent.js";
import {
  UsersRepository,
  type MyAccount,
  type Gender,
} from "../application/ports.js";

@Injectable()
export class PrismaUsersRepository extends UsersRepository {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
  ) {
    super();
  }

  async mine(userId: string) {
    const [user] = await this.db.$queryRaw<
      MyAccount[]
    >`SELECT u.*,COALESCE(p.languages,u.languages) AS languages FROM users u
      LEFT JOIN host_profiles p ON p.user_id=u.id AND u.role='HOST' WHERE u.id=${userId}::uuid`;
    if (!user) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    if (user.status !== "ACTIVE")
      throw new ApiError("ACCOUNT_RESTRICTED", 403, { status: user.status });
    return user;
  }

  async setGender(
    userId: string,
    sessionId: string,
    gender: Gender,
    ctx: ClientContext,
  ) {
    return this.db.$transaction(async (tx) => {
      // Use the same lock order as legal consent: publication, account, then session.
      await tx.$queryRaw`SELECT 1 FROM pg_advisory_xact_lock_shared(hashtextextended('dilki:legal-publication',0))`;
      const [user] = await tx.$queryRaw<
        MyAccount[]
      >`SELECT * FROM users WHERE id=${userId}::uuid FOR UPDATE`;
      const [session] = await tx.$queryRaw<
        SessionRecord[]
      >`SELECT * FROM sessions WHERE id=${sessionId}::uuid
        AND user_id=${userId}::uuid AND device_id=${ctx.deviceId}::uuid AND revoked_at IS NULL AND expires_at>now() FOR UPDATE`;
      if (!user || !session) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
      if (user.status !== "ACTIVE")
        throw new ApiError("ACCOUNT_RESTRICTED", 403, { status: user.status });

      const current = await withCurrentLegalConsent(tx, user);
      if (user.gender !== null) {
        if (user.gender !== gender)
          throw new ApiError("USER_GENDER_LOCKED", 409);
        // A retry returns current progress, including any new legal/account gate.
        return current;
      }
      if (current.legal_acceptance_required)
        throw new ApiError("LEGAL_ACCEPTANCE_REQUIRED", 403);
      if (user.onboarding_step !== "GENDER" || user.role !== "USER")
        throw new ApiError("USER_ONBOARDING_STATE_INVALID", 409);
      const nextStep = gender === "FEMALE" ? "ROLE" : "PROFILE";
      const [saved] = await tx.$queryRaw<
        MyAccount[]
      >`UPDATE users SET gender=${gender},onboarding_step=${nextStep}
        WHERE id=${userId}::uuid RETURNING *`;
      await tx.$executeRaw`INSERT INTO auth_events(id,type,user_id,device_id,ip_hash,result)
        VALUES(${uuid()}::uuid,'GENDER_SET',${userId}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},'SUCCESS')`;
      return saved;
    });
  }
}
