import { Body, Controller, Get, Inject, Patch, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import type { AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { NotificationPreferencesService } from '../application/notification-preferences.service.js';
import {
  NotificationPreferencesResponse,
  UpdateNotificationPreferencesRequest,
} from './dto/notification-preferences.dto.js';

@ApiTags('notifications')
@ApiBearerAuth()
@Controller('notification-preferences')
export class NotificationsController {
  constructor(
    @Inject(NotificationPreferencesService) private readonly preferences: NotificationPreferencesService,
  ) {}

  @Get()
  @ApiOperation({
    operationId: 'notificationPreferencesGet',
    description: 'Saved notification choices with role defaults and locks. This stores choices only; it does not send notifications.',
  })
  @ApiOkResponse({ type: NotificationPreferencesResponse })
  get(@Req() request: AuthenticatedRequest) {
    return this.preferences.get(request.principal.user);
  }

  @Patch()
  @ApiOperation({
    operationId: 'notificationPreferencesUpdate',
    description: 'Merge the sent fields into the saved choices and return the saved state. Locked categories are refused with 409.',
  })
  @ApiOkResponse({ type: NotificationPreferencesResponse })
  update(@Body() body: UpdateNotificationPreferencesRequest, @Req() request: AuthenticatedRequest) {
    return this.preferences.update(request.principal.user, body);
  }
}
