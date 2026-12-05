import { Controller, Get, Inject } from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { Public } from '../../../platform/auth/public-routes.js';
import { GetPublicConfigUseCase } from '../application/get-public-config.use-case.js';

@ApiTags('config')
@Public()
@Controller('config')
export class ConfigController {
  constructor(@Inject(GetPublicConfigUseCase) private readonly config: GetPublicConfigUseCase) {}
  @Get()
  @ApiOperation({ operationId: 'configGet' })
  @ApiResponse({
    status: 200,
    schema: {
      type: 'object',
      required: ['min_supported_version', 'maintenance', 'features', 'otp', 'server_time'],
      properties: {
        min_supported_version: { type: 'string' },
        maintenance: { type: 'object', additionalProperties: true },
        features: { type: 'object', additionalProperties: { type: 'boolean' } },
        otp: { type: 'object', properties: { length: { type: 'integer' } }, required: ['length'] },
        links: { type: 'object', additionalProperties: { type: 'string' } },
        server_time: { type: 'string', format: 'date-time' },
      },
    },
  })
  get() {
    return this.config.execute();
  }
}
