import { Controller, Get, Headers, Inject, Query, Req } from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiProperty,
  ApiQuery,
  ApiTags,
} from "@nestjs/swagger";
import { Prisma } from "@prisma/client";
import { isUUID } from "class-validator";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { noticeText } from "../../help/index.js";
class NoticeResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["RECHARGE", "VERIFICATION", "SAFETY", "ANNOUNCEMENT"] })
  kind!: string;
  @ApiProperty() title!: string;
  @ApiProperty() body!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
}
class NoticesResponse {
  @ApiProperty({ type: [NoticeResponse] }) items!: NoticeResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
@ApiTags("notifications")
@ApiBearerAuth()
@Controller("notices")
export class NoticesController {
  constructor(@Inject(Database) private readonly db: Database) {}
  @Get()
  @ApiOperation({ operationId: "noticesList" })
  @ApiQuery({ name: "cursor", required: false })
  @ApiOkResponse({ type: NoticesResponse })
  async list(
    @Req() req: AuthenticatedRequest,
    @Query("cursor") cursor?: string,
    @Headers("accept-language") language?: string,
  ) {
    let after = Prisma.empty;
    if (cursor) {
      try {
        if (cursor.length > 300 || !/^[\w-]+$/.test(cursor)) throw new Error();
        const [account, time, id] = JSON.parse(
          Buffer.from(cursor, "base64url").toString(),
        );
        if (
          account !== req.principal.user.id ||
          !isUUID(id) ||
          new Date(time).toISOString() !== time
        )
          throw new Error();
        after = Prisma.sql`AND (created_at,id)<(${new Date(time)},${id}::uuid)`;
      } catch {
        throw new ApiError("NOTICE_CURSOR_INVALID", 422);
      }
    }
    const rows = await this.db.$queryRaw<
      { id: string; kind: string; template: string; created_at: Date }[]
    >`SELECT id,kind,template,created_at FROM system_notices
      WHERE account_id=${req.principal.user.id}::uuid ${after} ORDER BY created_at DESC,id DESC LIMIT 31`;
    const page = rows.slice(0, 30),
      last = page.at(-1);
    return {
      items: page.map((r) => ({
        id: r.id,
        kind: r.kind,
        ...noticeText(r.template, language),
        created_at: r.created_at.toISOString(),
      })),
      next_cursor:
        rows.length > 30 && last
          ? Buffer.from(
              JSON.stringify([
                req.principal.user.id,
                last.created_at.toISOString(),
                last.id,
              ]),
            ).toString("base64url")
          : null,
    };
  }
}
