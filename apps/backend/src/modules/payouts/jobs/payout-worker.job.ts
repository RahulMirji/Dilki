import {
  Inject,
  Injectable,
  Logger,
  type OnModuleInit,
  type OnModuleDestroy,
} from "@nestjs/common";
import { WithdrawalsService } from "../application/withdrawals.service.js";
import { FinancialAdminService } from "../application/financial-admin.service.js";
import { FinancialKycService } from "../application/financial-kyc.service.js";
@Injectable()
export class PayoutWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(PayoutWorker.name);
  constructor(
    @Inject(WithdrawalsService) readonly withdrawals: WithdrawalsService,
    @Inject(FinancialKycService) readonly kyc: FinancialKycService,
    @Inject(FinancialAdminService) readonly financial: FinancialAdminService,
  ) {}
  onModuleInit() {
    this.timer = setInterval(() => {
      void this.run().catch(() => this.logger.warn("PAYOUT_RECOVERY_RETRY"));
    }, 10000);
  }
  run() {
    return (this.running ??= this.kyc
      .provision()
      .then(() => this.withdrawals.run())
      .then(() => this.financial.runOperations())
      .finally(() => {
        this.running = undefined;
      }));
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
}
