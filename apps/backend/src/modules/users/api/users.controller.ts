import { Body, Controller, Get, HttpCode, Inject, Post, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { clientContext, type AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { SetGenderUseCase } from '../application/set-gender.use-case.js';
import { GetMyProfileUseCase } from '../application/get-my-profile.use-case.js';
import { SetGenderRequest } from './dto/set-gender.request.js';
import { SetGenderResponse } from './dto/set-gender.response.js';
import { GetMyProfileResponse } from './dto/get-my-profile.response.js';

@ApiTags('users')
@ApiBearerAuth()
@Controller('users')
export class UsersController {
  constructor(
    @Inject(SetGenderUseCase) private readonly setGender: SetGenderUseCase,
    @Inject(GetMyProfileUseCase) private readonly getMyProfile: GetMyProfileUseCase,
  ) {}

  @Post('gender')
  @HttpCode(200)
  @ApiOperation({ operationId: 'usersSetGender' })
  @ApiOkResponse({ type: SetGenderResponse })
  gender(@Body() body: SetGenderRequest, @Req() request: AuthenticatedRequest) {
    return this.setGender.execute(
      request.principal.user.id,
      request.principal.session.id,
      body.gender,
      clientContext(request),
    );
  }

  @Get('me')
  @ApiOperation({
    operationId: 'usersGetMe',
    description:
      'Account fields for onboarding. Full profile fields are added with the profile feature.',
  })
  @ApiOkResponse({ type: GetMyProfileResponse })
  me(@Req() request: AuthenticatedRequest) {
    return this.getMyProfile.execute(request.principal.user.id);
  }
}
