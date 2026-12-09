import { Module } from "@nestjs/common";
import { HelpController, ContentController } from "./api/help.controller.js";
@Module({ controllers: [HelpController, ContentController] })
export class HelpModule {}
