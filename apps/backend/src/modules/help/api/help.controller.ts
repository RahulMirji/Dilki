import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  Inject,
  Param,
  Post,
  Query,
  Req,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import { isEmail } from "class-validator";
import { Database } from "../../../platform/database/prisma.service.js";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { RestrictedAllowed } from "../../../platform/auth/public-routes.js";
import {
  helpPage,
  safetyResources,
  legalLinks,
} from "../domain/content-catalogue.js";
import {
  HelpQueryRequest,
  HelpFeedbackRequest,
} from "./dto/content.request.js";
import {
  HelpContentResponse,
  SafetyContentResponse,
  AppInfoContentResponse,
} from "./dto/content.response.js";

@ApiTags("help")
@ApiBearerAuth()
@RestrictedAllowed()
@Controller("help")
export class HelpController {
  constructor(@Inject(Database) private readonly db: Database) {}
  @Get("articles")
  @ApiOperation({ operationId: "helpListArticles" })
  @ApiOkResponse({ type: HelpContentResponse })
  articles(
    @Query() query: HelpQueryRequest,
    @Headers("accept-language") language?: string,
  ) {
    if (query.q !== undefined && query.category !== undefined)
      throw new ApiError("VALIDATION_FAILED", 422);
    const page = helpPage(language);
    if (query.category && !page.categories.some((c) => c.id === query.category))
      throw new ApiError("HELP_CATEGORY_NOT_FOUND", 404);
    return helpPage(language, query.category, query.q);
  }
  @Post("articles/:id/feedback")
  @HttpCode(204)
  @ApiOperation({ operationId: "helpSubmitFeedback" })
  @ApiNoContentResponse()
  async feedback(
    @Req() req: AuthenticatedRequest,
    @Param("id") id: string,
    @Body() body: HelpFeedbackRequest,
  ) {
    if (!helpPage().articles.some((a) => a.id === id))
      throw new ApiError("HELP_ARTICLE_NOT_FOUND", 404);
    await this.db.$transaction(async (tx) => {
      const [account] = await tx.$queryRaw<
        { status: string }[]
      >`SELECT status FROM users WHERE id=${req.principal.user.id}::uuid FOR UPDATE`;
      if (!account || ["DELETED", "DELETING"].includes(account.status))
        throw new ApiError("ACCOUNT_RESTRICTED", 403);
      await tx.$executeRaw`INSERT INTO help_feedback(account_id,article_id,helpful) VALUES(${req.principal.user.id}::uuid,${id},${body.helpful})
        ON CONFLICT(account_id,article_id) DO UPDATE SET helpful=excluded.helpful,updated_at=clock_timestamp()`;
    });
  }
}

@ApiTags("information")
@ApiBearerAuth()
@RestrictedAllowed()
@Controller()
export class ContentController {
  constructor(
    @Inject(Environment) private readonly env: Environment,
    @Inject(Database) private readonly db: Database,
  ) {}
  @Get("safety")
  @ApiOperation({ operationId: "safetyGetResources" })
  @ApiOkResponse({ type: SafetyContentResponse })
  async safety(
    @Req() req: AuthenticatedRequest,
    @Headers("accept-language") language?: string,
  ) {
    const [account] = await this.db.$queryRaw<
      { india: boolean }[]
    >`SELECT phone_e164 LIKE '+91%' AS india FROM users WHERE id=${req.principal.user.id}::uuid`;
    if (!account?.india) throw new ApiError("SAFETY_COUNTRY_UNSUPPORTED", 404);
    return safetyResources(language);
  }
  @Get("app-info")
  @ApiOperation({ operationId: "appGetInfo" })
  @ApiOkResponse({ type: AppInfoContentResponse })
  info(@Headers("accept-language") language?: string): AppInfoContentResponse {
    const values = this.env.values;
    const name = values.DILKI_OPERATOR_NAME?.trim();
    const local = ["local", "test"].includes(this.env.appEnv);
    if (!name && !local) throw new ApiError("APP_INFO_NOT_CONFIGURED", 503);
    const email = (key: string) => {
      const value = values[key]?.trim();
      if (value && !isEmail(value))
        throw new ApiError("APP_INFO_NOT_CONFIGURED", 503);
      return value ? { email: value } : undefined;
    };
    const licence = values.DILKI_LICENCES_URL;
    if (
      licence &&
      (!URL.canParse(licence) || new URL(licence).protocol !== "https:")
    )
      throw new ApiError("APP_INFO_NOT_CONFIGURED", 503);
    return {
      company: { name: name || "Dilki local test environment" },
      legal: legalLinks(language),
      support: email("DILKI_SUPPORT_EMAIL"),
      grievance_officer: email("DILKI_GRIEVANCE_EMAIL"),
      latest_version: values.DILKI_LATEST_VERSION || undefined,
      licences_url: licence || undefined,
      ...(!name ? { test_content: true } : {}),
    };
  }
}
