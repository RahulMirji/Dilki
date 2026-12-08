import { Module } from "@nestjs/common";
import { BlocksModule } from "../blocks/index.js";
import { RelationshipsController } from "./api/relationships.controller.js";
import { RelationshipsService } from "./application/relationships.service.js";

@Module({
  imports: [BlocksModule],
  controllers: [RelationshipsController],
  providers: [RelationshipsService],
  exports: [RelationshipsService],
})
export class RelationshipsModule {}
