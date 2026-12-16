import { Module } from "@nestjs/common";
import { AdminAccessModule } from "../../admin-access/index.js";
import { AdminUsersController } from "./admin-users.controller.js";
import { AdminUsersService } from "./admin-users.service.js";

@Module({
  imports: [AdminAccessModule],
  controllers: [AdminUsersController],
  providers: [AdminUsersService],
  exports: [AdminUsersService],
})
export class AdminUsersModule {}

// Register the maintenance provider only in WorkerModule, not the HTTP module.
export { UsersMaintenanceJob } from "./users-maintenance.job.js";
