import { Inject, Injectable } from '@nestjs/common';
import { SessionRepository } from './ports.js';
import type { ClientContext, SessionRecord, UserRecord } from './ports.js';

@Injectable()
export class LogoutUseCase {
  constructor(@Inject(SessionRepository) private readonly sessions: SessionRepository) {}
  execute(session: SessionRecord, user: UserRecord, ctx: ClientContext) {
    return this.sessions.logout(session, user, ctx);
  }
}
