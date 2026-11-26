import {
  Controller,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Put,
  Query,
  Req,
} from '@nestjs/common';
import { ApiExcludeEndpoint, ApiNoContentResponse } from '@nestjs/swagger';
import type { FastifyRequest } from 'fastify';
import { Public } from '../../../platform/auth/public-routes.js';
import { AvatarUploadsService } from '../application/avatar-uploads.service.js';

// Dev/test-only storage emulator controller; omitted when MEDIA_STORAGE_DRIVER is r2.
@Controller('uploads')
export class LocalUploadsController {
  constructor(
    @Inject(AvatarUploadsService)
    private readonly uploads: AvatarUploadsService,
  ) {}

  @Public()
  @Put(':id/content')
  @HttpCode(204)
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
      (req.headers['content-type'] ?? '').split(';')[0]!.trim().toLowerCase(),
    );
  }
}
