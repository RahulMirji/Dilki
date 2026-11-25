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
    schema: { type: 'object', required: ['id'], properties: { id: { type: 'string', format: 'uuid' } } },
  })
  post(@Body() data: UpsertDeviceRequest, @Req() request: AuthenticatedRequest) {
    return this.upsert.execute(request.principal.user, clientContext(request), data);
  }
}
