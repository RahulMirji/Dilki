import { Inject, Injectable } from '@nestjs/common';
import { UsersRepository } from './ports.js';

@Injectable()
export class GetMyProfileUseCase {
  constructor(@Inject(UsersRepository) private readonly users: UsersRepository) {}
  async execute(userId: string) {
    const user = await this.users.mine(userId);
    return {
      id: user.id,
      gender: user.gender,
      phone_masked: '+91******' + user.phone_e164.slice(-4),
      nickname: user.nickname,
      avatar_url: user.avatar_url,
      role: user.role,
      status: user.status,
      onboarding_step: user.onboarding_step,
      created_at: user.created_at.toISOString(),
    };
  }
}
