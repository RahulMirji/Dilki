import { Controller, Get, Inject, Req } from "@nestjs/common";
import { ChatService } from "../../chat/application/chat.service.js";
import {WalletService} from '../../wallet/application/wallet.service.js';
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { GetShellSummaryResponse } from "./dto/get-shell-summary.response.js";

@ApiTags("shell")
@ApiBearerAuth()
@Controller("shell")
export class ShellController {
  constructor(@Inject(ChatService) private readonly chats: ChatService,@Inject(WalletService) private readonly wallet:WalletService) {}
  @Get("summary")
  @ApiOperation({ operationId: "shellGetSummary" })
  @ApiOkResponse({ type: GetShellSummaryResponse })
  async summary(
    @Req() request: AuthenticatedRequest,
  ): Promise<GetShellSummaryResponse> {
    const user = request.principal.user;
    assertPostOnboardingAccess(user);
    const approvedHost =
      user.role === "HOST" && user.onboarding_step === "DONE";
    const balance=await this.wallet.balance(user.id);
    return {
      nickname: user.nickname ?? "",
      public_id: user.public_id ?? "",
      host_id: approvedHost ? user.id : null,
      avatar_url: user.avatar_url,
      diamond_balance: Math.floor(balance.balance_subunits/balance.subunits_per_diamond),
      diamond_balance_subunits: balance.balance_subunits,
      subunits_per_diamond: balance.subunits_per_diamond,
      available_earnings: null,
      is_approved_host: approvedHost,
      unread_chats: await this.chats.unread(user),
    };
  }
}
