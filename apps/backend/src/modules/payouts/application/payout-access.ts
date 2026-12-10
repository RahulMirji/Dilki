import { Inject, Injectable } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { withCurrentLegalConsent } from "../../legal/infrastructure/current-consent.js";
import type {
  SessionRecord,
  UserRecord,
} from "../../auth/application/ports.js";
import { RazorpayXGateway } from "../infrastructure/razorpayx-gateway.js";
import { Environment } from "../../../platform/config/environment.js";
export type PayoutPrincipal = { user: UserRecord; session: SessionRecord };
export type PayoutTx = Prisma.TransactionClient;
@Injectable()
export class PayoutAccess {
  constructor(
    @Inject(Database) readonly db: Database,
    @Inject(RazorpayXGateway) readonly gateway: RazorpayXGateway,
    @Inject(Environment) readonly env: Environment,
  ) {}
  read(user: UserRecord) {
    if (user.role !== "HOST") throw new ApiError("HOST_ACCOUNT_REQUIRED", 403);
  }
  async lock(tx: PayoutTx, { user, session }: PayoutPrincipal) {
    this.read(user);
    if (
      !this.gateway.admits(user.id) ||
      this.env.values.PAYOUTS_DISPATCH_ENABLED === "false"
    )
      throw new ApiError("PAYOUTS_UNAVAILABLE", 503);
    const [current] = await tx.$queryRaw<
      UserRecord[]
    >`SELECT * FROM users WHERE id=${user.id}::uuid FOR UPDATE`;
    const [valid] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM sessions WHERE id=${session.id}::uuid AND user_id=${user.id}::uuid AND device_id=${session.device_id}::uuid AND revoked_at IS NULL AND expires_at>clock_timestamp() FOR UPDATE`;
    if (!valid) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
    if (current?.status !== "ACTIVE" || current.role !== "HOST")
      throw new ApiError("ACCOUNT_RESTRICTED", 403);
    const live = await withCurrentLegalConsent(tx, current);
    if (live.legal_acceptance_required)
      throw new ApiError("LEGAL_ACCEPTANCE_REQUIRED", 403);
    if (live.host_onboarding?.stage !== "ACTIVE")
      throw new ApiError("HOST_ACCOUNT_REQUIRED", 403);
    const [warning] = await tx.$queryRaw<
      { pending: boolean }[]
    >`SELECT EXISTS(SELECT 1 FROM account_strikes WHERE account_id=${user.id}::uuid AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) pending`;
    if (warning.pending) throw new ApiError("STRIKE_ACK_REQUIRED", 403);
  }
}
