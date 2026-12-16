import { Body, Controller, HttpCode, Inject, Post, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { clientContext, type AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { UpsertDeviceUseCase } from '../application/upsert-device.use-case.js';
import { UpsertDeviceRequest } from './dto/upsert-device.request.js';
@ApiTags('devices')
@ApiBearerAuth()
@Controller('devices')
export class DevicesController {
  constructor(@Inject(UpsertDeviceUseCase) private readonly upsert: UpsertDeviceUseCase) {}
  @Post()
  @HttpCode(200)
  @ApiOperation({ operationId: 'devicesUpsert' })
  @ApiOkResponse({
    schema: { type: 'object', required: ['id', 'session_id', 'server_time'], properties: { id: { type: 'string', format: 'uuid' }, session_id: { type: 'string', format: 'uuid' }, server_time: { type: 'string', format: 'date-time' } } },
  })
  async post(@Body() data: UpsertDeviceRequest, @Req() request: AuthenticatedRequest) {
    return { ...await this.upsert.execute(request.principal.user, clientContext(request), data), session_id: request.principal.session.id, server_time: new Date().toISOString() };
  }
}
