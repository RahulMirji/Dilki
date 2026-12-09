import {
  Inject,
  Injectable,
  Logger,
  type OnModuleInit,
  type OnModuleDestroy,
} from "@nestjs/common";
import { StrikesService } from "../application/strikes.service.js";
@Injectable()
export class NonPayoutMaintenanceJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(NonPayoutMaintenanceJob.name);
  constructor(
    @Inject(StrikesService) private readonly strikes: StrikesService,
  ) {}
  run() {
    return (this.running ??= this.strikes
      .expire()
      .then(() => {})
      .finally(() => {
        this.running = undefined;
      }));
  }
  onModuleInit() {
    const run = () =>
      void this.run().catch(() => this.logger.warn("STRIKE_EXPIRY_RETRY"));
    this.timer = setInterval(run, 60000);
    run();
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
}
