import {
  Inject,
  Injectable,
  Logger,
  type OnModuleDestroy,
  type OnModuleInit,
} from "@nestjs/common";
import { ReceiptExportsService } from "../application/receipt-exports.service.js";
@Injectable()
export class ReceiptExportsJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(ReceiptExportsJob.name);
  constructor(
    @Inject(ReceiptExportsService)
    private readonly exports: ReceiptExportsService,
  ) {}
  run() {
    return (this.running ??= this.exports.run().finally(() => {
      this.running = undefined;
    }));
  }
  onModuleInit() {
    const sweep = () =>
      void this.run().catch(() => this.logger.warn("RECEIPT_EXPORT_RETRY"));
    this.timer = setInterval(sweep, 60000);
    sweep();
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
}
