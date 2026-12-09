import { Inject, Injectable } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { UserRecord } from "../../auth/index.js";
import { InteractionGuard } from "../../blocks/index.js";

@Injectable()
export class RelationshipsService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(InteractionGuard) private readonly interactions: InteractionGuard,
  ) {}
  async favoriteIn(
    tx: Prisma.TransactionClient,
    account: string,
    host: string,
  ) {
    if (account === host) throw new ApiError("FAVORITE_SELF", 422);
    await this.interactions.assertCanInteract(tx, account, host);
    const [actor] = await tx.$queryRaw<
      { status: string }[]
    >`SELECT status FROM users WHERE id=${account}::uuid`;
    if (actor?.status !== "ACTIVE")
      throw new ApiError("ACCOUNT_RESTRICTED", 403);

    const [found] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM discovery_hosts WHERE id=${host}::uuid`;
    if (!found) throw new ApiError("HOST_NOT_FOUND", 404);
    await tx.$executeRaw`INSERT INTO host_favorites(account_id,host_id) VALUES(${account}::uuid,${host}::uuid) ON CONFLICT DO NOTHING`;
  }
  async set(user: UserRecord, host: string, favorite: boolean) {
    assertPostOnboardingAccess(user);
    await this.db.$transaction(async (tx) => {
      if (favorite) await this.favoriteIn(tx, user.id, host);
      else {
        await this.interactions.lock(tx, user.id, host);
        await tx.$executeRaw`DELETE FROM host_favorites WHERE account_id=${user.id}::uuid AND host_id=${host}::uuid`;
      }
    });
  }
}
