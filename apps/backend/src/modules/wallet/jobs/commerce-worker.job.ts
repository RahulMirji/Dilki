import {
  Inject,
  Injectable,
  Logger,
  type OnModuleInit,
  type OnModuleDestroy,
} from "@nestjs/common";
import { WalletService } from "../application/wallet.service.js";
@Injectable()
export class CommerceWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(CommerceWorker.name);
  constructor(@Inject(WalletService) private readonly wallet: WalletService) {}
  onModuleInit() {
    this.timer = setInterval(() => {
      void this.run().catch(() => this.logger.warn("COMMERCE_RECOVERY_RETRY"));
    }, 10000);
  }
  run() {
    return (this.running ??= Promise.all([
      this.wallet.reconcilePending(),
      this.wallet.deliverUpdates(),
    ])
      .then(() => {})
      .finally(() => {
        this.running = undefined;
      }));
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
}
