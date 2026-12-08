import { Inject, Injectable } from "@nestjs/common";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { UserRecord } from "../../auth/index.js";
import { sessionView } from "../../auth/application/get-session.use-case.js";
import { withHostOnboarding } from "../../verification/application/host-onboarding-state.js";

@Injectable()
export class StrikesService {
  constructor(@Inject(Database) private readonly db: Database) {}
  async pending(account: string) {
    const [row] = await this.db.$queryRaw<
      { id: string; violation: string; expires_at: Date; call_at: Date }[]
    >`SELECT s.id,s.violation,s.expires_at,
      COALESCE(c.connected_at,c.created_at) call_at FROM account_strikes s JOIN call_sessions c ON c.id=s.call_id
      WHERE s.account_id=${account}::uuid AND s.acknowledged_at IS NULL AND s.reversed_at IS NULL AND s.expires_at>clock_timestamp()
      ORDER BY s.issued_at,s.id LIMIT 1`;
    return {
      strike: row
        ? {
            id: row.id,
            level: "WARNING",
            violation: row.violation,
            call_at: row.call_at.toISOString(),
            expires_at: row.expires_at.toISOString(),
            consequence: { code: "NONE" },
            thumbnail_url: null,
          }
        : null,
    };
  }
  async acknowledge(account: string, id: string) {
    return this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM users WHERE id=${account}::uuid FOR UPDATE`;
      const [found] = await tx.$queryRaw<
        { id: string }[]
      >`SELECT id FROM account_strikes WHERE id=${id}::uuid AND account_id=${account}::uuid`;
      if (!found) throw new ApiError("STRIKE_NOT_FOUND", 404);
      await tx.$executeRaw`SELECT acknowledge_account_strike(${account}::uuid,${id}::uuid)`;
      const [user] = await tx.$queryRaw<
        UserRecord[]
      >`SELECT * FROM users WHERE id=${account}::uuid`;
      return { session: sessionView(await withHostOnboarding(tx, user)) };
    });
  }
  async expire() {
    await this.db
      .$executeRaw`UPDATE users u SET strike_pending=false WHERE strike_pending AND NOT EXISTS
      (SELECT 1 FROM account_strikes s WHERE s.account_id=u.id AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp())`;
  }
}
