import { StrikesController } from "./api/strikes.controller.js";
import { StrikesService } from "./application/strikes.service.js";
import { Module } from "@nestjs/common";
import { BlocksModule } from "../blocks/blocks.module.js";
import { SafetyController } from "./api/safety.controller.js";
import { ReportsService } from "./application/reports.service.js";

@Module({
  imports: [BlocksModule],
  controllers: [SafetyController, StrikesController],
  providers: [ReportsService, StrikesService],
  exports: [StrikesService],
})
export class SafetyModule {}
