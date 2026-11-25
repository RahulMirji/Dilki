import { Controller, Get, Inject, Res } from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import type { FastifyReply } from 'fastify';
import { Public } from '../../auth/public-routes.js';
import { GetLivenessUseCase } from '../application/get-liveness.use-case.js';
import { GetReadinessUseCase } from '../application/get-readiness.use-case.js';

@ApiTags('health')
@Public()
@Controller('health')
export class HealthController {
  constructor(
    @Inject(GetLivenessUseCase) private readonly live: GetLivenessUseCase,
    @Inject(GetReadinessUseCase) private readonly ready: GetReadinessUseCase,
  ) {}
  @Get('live')
  @ApiOperation({ operationId: 'healthLive' })
  @ApiResponse({
    status: 200,
    schema: { type: 'object', required: ['status'], properties: { status: { type: 'string' } } },
  })
  liveness() {
    return this.live.execute();
  }
  @Get('ready')
  @ApiOperation({ operationId: 'healthReady' })
  @ApiResponse({
    status: 200,
    schema: {
      type: 'object',
      required: ['status', 'checks'],
      properties: {
        status: { type: 'string' },
        checks: { type: 'object', additionalProperties: { type: 'string' } },
      },
    },
  })
  async readiness(@Res({ passthrough: true }) reply: FastifyReply) {
    const result = await this.ready.execute();
    reply.code(result.status === 'ok' ? 200 : 503);
    return result;
  }
}
