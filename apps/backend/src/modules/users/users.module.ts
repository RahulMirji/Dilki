import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { UsersController } from './api/users.controller.js';
import { UsersRepository } from './application/ports.js';
import { SetGenderUseCase } from './application/set-gender.use-case.js';
import { GetMyProfileUseCase } from './application/get-my-profile.use-case.js';
import { PrismaUsersRepository } from './infrastructure/prisma-users.repository.js';

@Module({
  imports: [AuthModule],
  controllers: [UsersController],
  providers: [
    { provide: UsersRepository, useClass: PrismaUsersRepository },
    SetGenderUseCase,
    GetMyProfileUseCase,
  ],
})
export class UsersModule {}
