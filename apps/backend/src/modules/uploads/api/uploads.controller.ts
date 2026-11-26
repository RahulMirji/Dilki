import {
  Body,
  Controller,
  Get,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
  Req,
  Res,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiCreatedResponse,
  ApiNoContentResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
  ApiAcceptedResponse,
  ApiExcludeEndpoint,
  ApiProduces,
} from '@nestjs/swagger';
import { RouteConfig } from '@nestjs/platform-fastify';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { clientContext, type AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { Public } from '../../../platform/auth/public-routes.js';
import { AvatarUploadsService } from '../application/avatar-uploads.service.js';
import {
  AvatarUploadResponse,
  SignAvatarUploadRequest,
  SignAvatarUploadResponse,
} from './dto/avatar-upload.dto.js';
@ApiTags('uploads')
@ApiBearerAuth()
@Controller('uploads')
export class UploadsController {
  constructor(
    @Inject(AvatarUploadsService)
    private readonly uploads: AvatarUploadsService,
  ) {}
  @Post('sign')
  @ApiOperation({ operationId: 'uploadsSignAvatar' })
  @ApiCreatedResponse({ type: SignAvatarUploadResponse })
  sign(@Body() body: SignAvatarUploadRequest, @Req() req: AuthenticatedRequest) {
    return this.uploads.sign(
      req.principal.user.id,
      req.principal.session.id,
      clientContext(req),
      body,
    );
  }
  @Post(':id/complete')
  @HttpCode(202)
  @ApiOperation({ operationId: 'uploadsComplete' })
  @ApiAcceptedResponse({ type: AvatarUploadResponse })
  complete(@Param('id', new ParseUUIDPipe()) id: string, @Req() req: AuthenticatedRequest) {
    return this.uploads.complete(
      id,
      req.principal.user.id,
      req.principal.session.id,
      clientContext(req),
    );
  }
  @Get(':id')
  @ApiOperation({ operationId: 'uploadsGet' })
  @ApiOkResponse({ type: AvatarUploadResponse })
  async get(@Param('id', new ParseUUIDPipe()) id: string, @Req() req: AuthenticatedRequest) {
    return this.uploads.view(await this.uploads.mine(id, req.principal.user.id));
  }
  @Get(':id/image')
  @ApiOperation({
    operationId: 'uploadsGetAvatarImage',
    summary: 'Read an approved personal avatar belonging to the authenticated account',
  })
  @ApiProduces('image/webp')
  @ApiOkResponse({ schema: { type: 'string', format: 'binary' } })
  async image(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() req: AuthenticatedRequest,
    @Res() reply: FastifyReply,
  ) {
    const bytes = await this.uploads.image(id, req.principal.user.id);
    return reply
      .header('Cache-Control', 'private, no-store')
      .header('Content-Type', 'image/webp')
      .header('X-Content-Type-Options', 'nosniff')
      .send(bytes);
  }
  // Local object-store emulator only. Production tickets point directly to private R2.
  @Public()
  @Put(':id/content')
  @HttpCode(204)
  @RouteConfig({ bodyLimit: 5_000_000 })
  @ApiExcludeEndpoint()
  @ApiNoContentResponse()
  content(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Query('expires') expires: string,
    @Query('token') token: string,
    @Req() req: FastifyRequest,
  ) {
    return this.uploads.localContent(
      id,
      expires ?? '',
      token ?? '',
      req.body as Buffer,
      (req.headers['content-type'] ?? '').split(';')[0]!,
    );
  }
}
