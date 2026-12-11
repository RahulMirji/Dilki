import {
  Body,
  Controller,
  Get,
  Header,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import {
  AdminArea,
  AdminSessionGuard,
  type AdminRequest,
} from "../../admin-access/index.js";
import { AdminUsersService } from "./admin-users.service.js";
import {
  AdminUsersQuery,
  AdminUserPageQuery,
  AdminPhoneLookup,
  AdminUserAction,
  AdminUserCommand,
  AdminIssueWarning,
  AdminUsersPage,
  AdminUserDetail,
  AdminUserCallsPage,
  AdminUserWarningsPage,
  AdminUserSessionsPage,
  AdminUserEventsPage,
  AdminUserFinancialSummary,
  AdminUserReceipt,
  AdminUserInsights,
  AdminUserPurchasesPage,
} from "./admin-users.dto.js";

@AdminArea()
@UseGuards(AdminSessionGuard)
@ApiBearerAuth()
@ApiTags("admin-users")
@Controller("admin/v1/users")
export class AdminUsersController {
  constructor(
    @Inject(AdminUsersService) private readonly users: AdminUsersService,
  ) {}

  @Get()
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminListUsers" })
  @ApiOkResponse({ type: AdminUsersPage })
  list(@Req() req: AdminRequest, @Query() query: AdminUsersQuery) {
    return this.users.list(req.admin, query);
  }

  @Get("insights")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminUserInsights",
    description:
      "India-time registration cohorts. Paid means at least one successful TEST recharge, at any time, by someone in that registration cohort. Payment counts and amounts require finance_read.",
  })
  @ApiOkResponse({ type: AdminUserInsights })
  insights(@Req() req: AdminRequest) {
    return this.users.insights(req.admin);
  }

  @Post("lookup")
  @HttpCode(200)
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminLookupUserPhone",
    description:
      "Exact phone lookup is POST-only. List/detail values remain masked; no search text enters the audit event.",
  })
  @ApiOkResponse({ type: AdminUsersPage })
  lookup(@Req() req: AdminRequest, @Body() body: AdminPhoneLookup) {
    return this.users.lookup(req.admin, body.phone);
  }

  @Get(":id")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminGetUser" })
  @ApiOkResponse({ type: AdminUserDetail })
  get(@Req() req: AdminRequest, @Param("id", new ParseUUIDPipe()) id: string) {
    return this.users.detail(req.admin, id);
  }

  @Get(":id/calls")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminListUserCalls" })
  @ApiOkResponse({ type: AdminUserCallsPage })
  calls(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Query() query: AdminUserPageQuery,
  ) {
    return this.users.section(req.admin, id, "calls", query);
  }

  @Get(":id/warnings")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminListUserWarnings" })
  @ApiOkResponse({ type: AdminUserWarningsPage })
  warnings(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Query() query: AdminUserPageQuery,
  ) {
    return this.users.section(req.admin, id, "warnings", query);
  }

  @Get(":id/sessions")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminListUserSessions" })
  @ApiOkResponse({ type: AdminUserSessionsPage })
  sessions(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Query() query: AdminUserPageQuery,
  ) {
    return this.users.section(req.admin, id, "sessions", query);
  }

  @Get(":id/events")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminListUserEvents" })
  @ApiOkResponse({ type: AdminUserEventsPage })
  events(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Query() query: AdminUserPageQuery,
  ) {
    return this.users.section(req.admin, id, "events", query);
  }

  @Get(":id/financial-summary")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminUserFinancialSummary",
    description:
      "Requires users_read and finance_read. No financial identity or destination is returned.",
  })
  @ApiOkResponse({ type: AdminUserFinancialSummary })
  financial(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
  ) {
    return this.users.financial(req.admin, id);
  }

  @Get(":id/purchases")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminListUserPurchases",
    description:
      "Requires users_read and finance_read. Paginated TEST recharge order history; no provider credentials or raw payloads.",
  })
  @ApiOkResponse({ type: AdminUserPurchasesPage })
  purchases(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Query() query: AdminUserPageQuery,
  ) {
    return this.users.section(req.admin, id, "purchases", query);
  }

  @Get(":id/operations/by-key/:key")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminUserOperationByKey",
    description:
      "Actor/target-bound original receipt recovery. A temporary not-found never authorizes a fresh key.",
  })
  @ApiOkResponse({ type: AdminUserReceipt })
  operationByKey(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Param("key", new ParseUUIDPipe()) key: string,
  ) {
    return this.users.operation(req.admin, id, key, true);
  }

  @Get(":id/operations/:operation")
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminGetUserOperation" })
  @ApiOkResponse({ type: AdminUserReceipt })
  operation(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Param("operation", new ParseUUIDPipe()) operation: string,
  ) {
    return this.users.operation(req.admin, id, operation);
  }

  @Post(":id/actions")
  @HttpCode(200)
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminApplyUserAction",
    description:
      "Explicit revisioned, audited action. Ban/delete require typed public-ID confirmation. Cannot change money, role, gender or registered phone.",
  })
  @ApiOkResponse({ type: AdminUserReceipt })
  action(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: AdminUserAction,
  ) {
    return this.users.action(req.admin, id, body);
  }

  @Post(":id/warnings")
  @HttpCode(200)
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({
    operationId: "adminIssueUserWarning",
    description:
      "Manual warning for an ended call involving this user. Numbered penalties remain disabled.",
  })
  @ApiOkResponse({ type: AdminUserReceipt })
  issue(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: AdminIssueWarning,
  ) {
    return this.users.issueWarning(req.admin, id, body);
  }

  @Post(":id/warnings/:warning/reverse")
  @HttpCode(200)
  @Header("Cache-Control", "private, no-store")
  @ApiOperation({ operationId: "adminReverseUserWarning" })
  @ApiOkResponse({ type: AdminUserReceipt })
  reverse(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Param("warning", new ParseUUIDPipe()) warning: string,
    @Body() body: AdminUserCommand,
  ) {
    return this.users.reverseWarning(req.admin, id, warning, body);
  }
}
