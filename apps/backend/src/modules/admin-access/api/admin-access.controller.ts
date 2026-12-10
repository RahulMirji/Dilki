import {
  Body,
  Controller,
  Get,
  HttpCode,
  Inject,
  Post,
  Req,
  UseGuards,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import { AdminAuthService } from "../application/admin-auth.service.js";
import {
  AdminArea,
  AdminPublic,
  AdminSessionGuard,
  type AdminRequest,
} from "./admin-session.guard.js";
import {
  AdminLoginRequest,
  AdminChallengeRequest,
  AdminVerifyRequest,
  AdminChallengeResponse,
  AdminSessionResponse,
  AdminProfileResponse,
  AdminLogoutResponse,
} from "./dto/admin-auth.dto.js";

@AdminArea()
@UseGuards(AdminSessionGuard)
@ApiTags("admin-access")
@Controller("admin/v1")
export class AdminAccessController {
  constructor(
    @Inject(AdminAuthService) private readonly auth: AdminAuthService,
  ) {}
  @AdminPublic()
  @Post("auth/login")
  @HttpCode(200)
  @ApiOperation({ operationId: "adminLogin" })
  @ApiOkResponse({ type: AdminChallengeResponse })
  login(@Body() body: AdminLoginRequest, @Req() req: AdminRequest) {
    return this.auth.login(body.email, body.password, req.ip);
  }
  @AdminPublic()
  @Post("auth/otp/resend")
  @HttpCode(200)
  @ApiOperation({ operationId: "adminResendOtp" })
  @ApiOkResponse({ type: AdminChallengeResponse })
  resend(@Body() body: AdminChallengeRequest, @Req() req: AdminRequest) {
    return this.auth.resend(body.challenge_token, req.ip);
  }
  @AdminPublic()
  @Post("auth/otp/verify")
  @HttpCode(200)
  @ApiOperation({ operationId: "adminVerifyOtp" })
  @ApiOkResponse({ type: AdminSessionResponse })
  verify(@Body() body: AdminVerifyRequest, @Req() req: AdminRequest) {
    return this.auth.verify(body.challenge_token, body.code, req.ip);
  }
  @Post("auth/logout")
  @HttpCode(200)
  @ApiBearerAuth()
  @ApiOperation({ operationId: "adminLogout" })
  @ApiOkResponse({ type: AdminLogoutResponse })
  logout(@Req() req: AdminRequest) {
    return this.auth.logout(req.admin, req.ip);
  }
  @Get("me")
  @ApiBearerAuth()
  @ApiOperation({ operationId: "adminProfile" })
  @ApiOkResponse({ type: AdminProfileResponse })
  profile(@Req() req: AdminRequest) {
    const { id, email, name, avatar_url } = req.admin;
    return {
      id,
      email,
      name,
      avatar_url,
      capabilities: {
        finance_read: req.admin.finance_read === true,
        pricing_write: req.admin.pricing_write === true,
        kyc_review: req.admin.kyc_review === true,
        payout_review: req.admin.payout_review === true,
        users_read: req.admin.users_read === true,
        users_manage: req.admin.users_manage === true,
        users_delete: req.admin.users_delete === true,
      },
    };
  }
}
