import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module.js";
import { UsersController } from "./api/users.controller.js";
import { UsersRepository } from "./application/ports.js";
import { SetGenderUseCase } from "./application/set-gender.use-case.js";
import { GetMyProfileUseCase } from "./application/get-my-profile.use-case.js";
import { PrismaUsersRepository } from "./infrastructure/prisma-users.repository.js";
import { ProfileOptionsController } from "./api/profile-options.controller.js";
import { ShellController } from "./api/shell.controller.js";
import { GetProfileOptionsUseCase } from "./application/get-profile-options.use-case.js";
import { ProfileSetupService } from "./application/profile-setup.service.js";
import { UploadsModule } from "../uploads/uploads.module.js";
import { ChatModule } from "../chat/chat.module.js";

@Module({
  imports: [AuthModule, UploadsModule, ChatModule],
  controllers: [UsersController, ProfileOptionsController, ShellController],
  providers: [
    { provide: UsersRepository, useClass: PrismaUsersRepository },
    SetGenderUseCase,
    GetMyProfileUseCase,
    GetProfileOptionsUseCase,
    ProfileSetupService,
  ],
})
export class UsersModule {}
