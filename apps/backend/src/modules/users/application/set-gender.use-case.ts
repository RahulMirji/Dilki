import { Inject, Injectable } from '@nestjs/common';
import type { ClientContext } from '../../auth/application/ports.js';
import { sessionView } from '../../auth/application/get-session.use-case.js';
import { UsersRepository, type Gender } from './ports.js';

@Injectable()
export class SetGenderUseCase {
  constructor(@Inject(UsersRepository) private readonly users: UsersRepository) {}
  async execute(userId: string, sessionId: string, gender: Gender, ctx: ClientContext) {
    return { session: sessionView(await this.users.setGender(userId, sessionId, gender, ctx)) };
  }
}
