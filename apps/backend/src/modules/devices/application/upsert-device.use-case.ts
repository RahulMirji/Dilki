import { Inject, Injectable } from '@nestjs/common';
import { SessionRepository, type ClientContext, type UserRecord } from '../../auth/index.js';
import type { UpsertDeviceRequest } from '../api/dto/upsert-device.request.js';
@Injectable()
export class UpsertDeviceUseCase {
  constructor(@Inject(SessionRepository) private readonly sessions: SessionRepository) {}
  execute(user: UserRecord, ctx: ClientContext, data: UpsertDeviceRequest) {
    return this.sessions.registerDevice(user, ctx, data);
  }
}
