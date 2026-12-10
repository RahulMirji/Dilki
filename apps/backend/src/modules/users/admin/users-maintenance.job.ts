import {
  Inject,
  Injectable,
  Logger,
  type OnModuleInit,
  type OnModuleDestroy,
} from "@nestjs/common";
import { Database } from "../../../platform/database/prisma.service.js";

/** Bounded suspension expiry in the existing worker; generation/state checks live in PostgreSQL. */
@Injectable()
export class UsersMaintenanceJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(UsersMaintenanceJob.name);
  constructor(@Inject(Database) private readonly db: Database) {}
  run(): Promise<void> {
    return (this.running ??= this.db
      .$queryRaw`SELECT expire_admin_suspensions(50)`
      .then(() => {})
      .finally(() => {
        this.running = undefined;
      }));
  }
  onModuleInit() {
    const run = () =>
      void this.run().catch(() => this.logger.warn("ACCOUNT_EXPIRY_RETRY"));
    this.timer = setInterval(run, 60_000);
    run();
  }
  async onModuleDestroy() {
    clearInterval(this.timer);
    await this.running;
  }
}
