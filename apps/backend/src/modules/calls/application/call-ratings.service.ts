import { Inject, Injectable } from "@nestjs/common";
import { createHash } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { UserRecord } from "../../auth/index.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import { RelationshipsService } from "../../relationships/index.js";
import { InteractionGuard } from "../../blocks/index.js";
import { CallRatingRequest } from "../api/dto/call-rating.request.js";

@Injectable()
export class CallRatingsService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(RelationshipsService)
    private readonly relationships: RelationshipsService,
    @Inject(InteractionGuard) private readonly interactions: InteractionGuard,
  ) {}
  async eligible(account: string, id: string) {
    const [row] = await this.db.$queryRaw<
      { eligible: boolean }[]
    >`SELECT c.caller_id=${account}::uuid AND c.state='ENDED' AND c.billing_mode='PAID_TEST'
      AND COALESCE((SELECT sum(seconds) FROM call_usage_charges WHERE call_id=c.id),0)>=30
      AND NOT EXISTS(SELECT 1 FROM call_ratings WHERE call_id=c.id AND rater_id=${account}::uuid) AS eligible FROM call_sessions c WHERE c.id=${id}::uuid`;
    return row?.eligible ?? false;
  }
  async rate(user: UserRecord, id: string, body: CallRatingRequest) {
    assertPostOnboardingAccess(user);
    if (body.add_friend) throw new ApiError("FRIENDS_UNAVAILABLE", 409);
    if (user.role !== "USER")
      throw new ApiError("CALL_RATING_NOT_ALLOWED", 403);
    const hash = createHash("sha256")
      .update(
        JSON.stringify({
          stars: body.stars,
          tags: [...new Set(body.tags ?? [])].sort(),
          comment: body.comment?.trim() ?? "",
          add_favorite: body.add_favorite ?? false,
        }),
      )
      .digest("hex");
    await this.db.$transaction(async (tx) => {
      const [call] = await tx.$queryRaw<
        {
          caller_id: string;
          host_id: string;
          state: string;
          billing_mode: string;
        }[]
      >`SELECT caller_id,host_id,state,billing_mode FROM call_sessions WHERE id=${id}::uuid`;
      if (!call || call.caller_id !== user.id)
        throw new ApiError("CALL_NOT_FOUND", 404);
      await this.interactions.lock(tx, user.id, call.host_id);
      const [actor] = await tx.$queryRaw<
        { status: string }[]
      >`SELECT status FROM users WHERE id=${user.id}::uuid`;
      if (actor?.status !== "ACTIVE")
        throw new ApiError("ACCOUNT_RESTRICTED", 403);

      const [prior] = await tx.$queryRaw<
        { request_hash: string }[]
      >`SELECT request_hash FROM call_ratings WHERE call_id=${id}::uuid AND rater_id=${user.id}::uuid`;
      if (prior) {
        if (prior.request_hash !== hash)
          throw new ApiError("CALL_RATING_CONFLICT", 409);
        return;
      }
      const [duration] = await tx.$queryRaw<
        { seconds: bigint }[]
      >`SELECT COALESCE(sum(seconds),0)::bigint seconds FROM call_usage_charges WHERE call_id=${id}::uuid`;
      if (
        call.state !== "ENDED" ||
        call.billing_mode !== "PAID_TEST" ||
        duration.seconds < 30n
      )
        throw new ApiError("CALL_RATING_INELIGIBLE", 409);
      if (body.add_favorite)
        await this.relationships.favoriteIn(tx, user.id, call.host_id);
      await tx.$executeRaw`INSERT INTO call_ratings(call_id,rater_id,host_id,stars,tags,comment,request_hash)
        VALUES(${id}::uuid,${user.id}::uuid,${call.host_id}::uuid,${body.stars},${body.tags ?? []}::text[],${body.comment?.trim() || null},${hash})`;
    });
  }
}
