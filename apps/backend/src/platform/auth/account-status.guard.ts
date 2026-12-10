import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
} from "@nestjs/common";
import { Reflector } from "@nestjs/core";
import type { AuthenticatedRequest } from "../http/client-context.js";
import { ApiError } from "../http/api-exception.filter.js";
import { Database } from "../database/prisma.service.js";

// Recovery is explicit: a warning never prevents reading it, leaving a call, or closing an account.
const warningRecovery = new Set([
  "GET /v1/host/kyc",
  "GET /v1/host/payout-method",
  "GET /v1/host/payout-method/by-request/:key",
  "GET /v1/host/withdrawals/options",
  "GET /v1/host/withdrawals",
  "GET /v1/host/withdrawals/:id",
  "GET /v1/host/withdrawals/by-request/:key",
  "GET /v1/auth/session",
  "POST /v1/auth/logout",
  "GET /v1/strikes/pending",
  "POST /v1/strikes/:id/ack",
  "GET /v1/help/articles",
  "POST /v1/help/articles/:id/feedback",
  "GET /v1/safety",
  "GET /v1/reports/target",
  "POST /v1/reports",
  "GET /v1/blocks",
  "POST /v1/blocks",
  "GET /v1/app-info",
  "GET /v1/notices",
  "POST /v1/legal/accept",
  "GET /v1/legal/:type",
  "GET /v1/account/deletion",
  "POST /v1/account/restore",
  "POST /v1/account/delete",
  "POST /v1/auth/step-up/send",
  "POST /v1/auth/step-up/verify",
  "GET /v1/calls/active",
  "GET /v1/calls/:id",
  "GET /v1/calls/:id/peer-photo",
  "POST /v1/calls/:id/media-state",
  "GET /v1/calls/:id/summary",
  "POST /v1/calls/:id/end",
  "POST /v1/calls/:id/decline",
  "POST /v1/calls/quick-match/:attempt/cancel",
  "POST /v1/calls/:id/upgrade-video/cancel",
  "POST /v1/calls/:id/upgrade-video/decline",
  "GET /v1/wallet/orders",
  "GET /v1/wallet/orders/:id",
  "POST /v1/wallet/orders/:id/verify",
  "POST /v1/wallet/orders/:id/checkout/close",
]);

@Injectable()
export class AccountStatusGuard implements CanActivate {
  constructor(
    @Inject(Reflector) private readonly reflector: Reflector,
    @Inject(Database) private readonly db: Database,
  ) {}
  async canActivate(context: ExecutionContext) {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    if (!request.principal) return true;
    const restrictedAllowed = this.reflector.getAllAndOverride(
      "restrictedAllowed",
      [context.getHandler(), context.getClass()],
    );
    if (request.principal.user.status !== "ACTIVE" && !restrictedAllowed)
      throw new ApiError("ACCOUNT_RESTRICTED", 403, {
        status: request.principal.user.status,
      });
    const [row] = await this.db.$queryRaw<
      { pending: boolean }[]
    >`SELECT EXISTS(SELECT 1 FROM account_strikes WHERE account_id=${request.principal.user.id}::uuid
      AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) pending`;
    request.principal.user.strike_pending = row.pending;
    if (
      row.pending &&
      !warningRecovery.has(`${request.method} ${request.routeOptions.url}`)
    )
      throw new ApiError("STRIKE_ACK_REQUIRED", 403);
    return true;
  }
}
