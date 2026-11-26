import { Controller, Get, Inject, Param, Req, Res } from '@nestjs/common';
import { ApiExcludeController } from '@nestjs/swagger';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { createHash } from 'node:crypto';
import { Public } from '../../../platform/auth/public-routes.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { avatarPresets } from '../domain/avatar-policy.js';
import { StorageProvider } from '../infrastructure/storage.provider.js';

const ALLOWED_PRESET_FILES = new Set(avatarPresets.map((preset) => `${preset.id}.webp`));

@ApiExcludeController()
@Controller('media')
export class PublicMediaController {
  constructor(
    @Inject(StorageProvider) private readonly storage: StorageProvider,
  ) {}
  @Public()
  @Get(':namespace/:filename')
  async get(
    @Param('namespace') namespace: string,
    @Param('filename') filename: string,
    @Req() req: FastifyRequest,
    @Res() reply: FastifyReply,
  ) {
    if (namespace !== 'presets' || !ALLOWED_PRESET_FILES.has(filename))
      throw new ApiError('NOT_FOUND', 404);
    try {
      const bytes = await this.storage.read(`${namespace}/${filename}`, true);
      const etag = '"' + createHash('sha256').update(bytes).digest('hex') + '"';
      reply
        .header('Cache-Control', 'public, max-age=31536000, immutable')
        .header('ETag', etag)
        .header('Content-Type', 'image/webp');
      if (req.headers['if-none-match'] === etag) return reply.code(304).send();
      return reply.send(bytes);
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === 'ENOENT')
        throw new ApiError('NOT_FOUND', 404);
      throw error;
    }
  }
}
