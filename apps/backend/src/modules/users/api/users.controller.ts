import {
  Body,
  Controller,
  Get,
  HttpCode,
  Inject,
  Post,
  Patch,
  Req,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiNoContentResponse,
  ApiOperation,
  ApiTags,
} from "@nestjs/swagger";
import { ProfileSetupService } from "../application/profile-setup.service.js";
import { CheckNicknameRequest } from "./dto/check-nickname.request.js";
import { CreateProfileRequest } from "./dto/create-profile.request.js";
import { CreateProfileResponse } from "./dto/create-profile.response.js";
import { SavePermissionsRequest } from "./dto/save-permissions.request.js";
import { SetRoleRequest } from "./dto/set-role.request.js";
import {
  clientContext,
  type AuthenticatedRequest,
} from "../../../platform/http/client-context.js";
import { SetGenderUseCase } from "../application/set-gender.use-case.js";
import { GetMyProfileUseCase } from "../application/get-my-profile.use-case.js";
import { SetGenderRequest } from "./dto/set-gender.request.js";
import { SetGenderResponse } from "./dto/set-gender.response.js";
import { GetMyProfileResponse } from "./dto/get-my-profile.response.js";
import { UpdateMyProfileRequest } from "./dto/update-my-profile.request.js";

@ApiTags("users")
@ApiBearerAuth()
@Controller("users")
export class UsersController {
  constructor(
    @Inject(SetGenderUseCase) private readonly setGender: SetGenderUseCase,
    @Inject(GetMyProfileUseCase)
    private readonly getMyProfile: GetMyProfileUseCase,
    @Inject(ProfileSetupService)
    private readonly profileSetup: ProfileSetupService,
  ) {}

  @Post("nickname/check")
  @HttpCode(204)
  @ApiOperation({ operationId: "usersCheckNickname" })
  @ApiNoContentResponse()
  checkNickname(@Body() body: CheckNicknameRequest) {
    this.profileSetup.checkNickname(body.nickname);
  }

  @Post("profile")
  @HttpCode(200)
  @ApiOperation({ operationId: "usersCreateProfile" })
  @ApiOkResponse({ type: CreateProfileResponse })
  profile(
    @Body() body: CreateProfileRequest,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.profileSetup.save(
      request.principal.user.id,
      request.principal.session.id,
      body,
      clientContext(request),
    );
  }

  @Post("role")
  @HttpCode(200)
  @ApiOperation({ operationId: "usersSetRole" })
  @ApiOkResponse({ type: CreateProfileResponse })
  role(@Body() body: SetRoleRequest, @Req() request: AuthenticatedRequest) {
    return this.profileSetup.setRole(
      request.principal.user.id,
      request.principal.session.id,
      body.role,
      clientContext(request),
    );
  }

  @Post("permissions")
  @HttpCode(200)
  @ApiOperation({ operationId: "usersSavePermissions" })
  @ApiOkResponse({ type: CreateProfileResponse })
  permissions(
    @Body() body: SavePermissionsRequest,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.profileSetup.savePermissions(
      request.principal.user.id,
      request.principal.session.id,
      body,
      clientContext(request),
    );
  }

  @Post("gender")
  @HttpCode(200)
  @ApiOperation({ operationId: "usersSetGender" })
  @ApiOkResponse({ type: SetGenderResponse })
  gender(@Body() body: SetGenderRequest, @Req() request: AuthenticatedRequest) {
    return this.setGender.execute(
      request.principal.user.id,
      request.principal.session.id,
      body.gender,
      clientContext(request),
    );
  }

  @Patch("me")
  @ApiOperation({
    operationId: "usersUpdateMe",
    description:
      "Update editable profile fields for a completed user or host account. Date of birth and gender remain locked.",
  })
  @ApiOkResponse({ type: GetMyProfileResponse })
  async updateMe(
    @Body() body: UpdateMyProfileRequest,
    @Req() request: AuthenticatedRequest,
  ) {
    await this.profileSetup.update(
      request.principal.user.id,
      request.principal.session.id,
      body,
      clientContext(request),
    );
    return this.getMyProfile.execute(request.principal.user.id);
  }

  @Get("me")
  @ApiOperation({
    operationId: "usersGetMe",
    description:
      "Saved account fields for onboarding and the user or host profile editor.",
  })
  @ApiOkResponse({ type: GetMyProfileResponse })
  me(@Req() request: AuthenticatedRequest) {
    return this.getMyProfile.execute(request.principal.user.id);
  }
}
