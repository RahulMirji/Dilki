import {
  Inject,
  Injectable,
  Logger,
  type OnModuleDestroy,
  type OnModuleInit,
} from "@nestjs/common";
import { CallsService } from "../application/calls.service.js";
@Injectable()
export class ReapCallsJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(ReapCallsJob.name);
  constructor(@Inject(CallsService) private readonly calls: CallsService) {}
  onModuleInit() {
    this.timer = setInterval(() => {
      void this.run().catch(() => this.logger.error("CALL_SWEEP_FAILED"));
    }, 1000);
  }
  run() {
    return (this.running ??= this.calls.sweep().finally(() => {
      this.running = undefined;
    }));
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
}
