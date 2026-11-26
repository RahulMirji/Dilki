import { Controller, Get, Inject, Req, Res } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { GetProfileOptionsUseCase } from '../application/get-profile-options.use-case.js';
import { GetProfileOptionsResponse } from './dto/get-profile-options.response.js';

@ApiTags('profile')
@ApiBearerAuth()
@Controller('profile')
export class ProfileOptionsController {
  constructor(
    @Inject(GetProfileOptionsUseCase) private readonly getOptions: GetProfileOptionsUseCase,
  ) {}

  @Get('options')
  @ApiOperation({
    operationId: 'profileGetOptions',
    description:
      'Localized form rules and stable language/state choices for active signed-in accounts. Unsupported avatar/referral rules are omitted.',
  })
  @ApiOkResponse({ type: GetProfileOptionsResponse })
  get(@Req() request: FastifyRequest, @Res({ passthrough: true }) reply: FastifyReply) {
    const { locale, options } = this.getOptions.execute(request.headers['accept-language']);
    reply.header('Content-Language', locale).header('Vary', 'Accept-Language, Origin');
    return options;
  }
}
