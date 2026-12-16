import { DeletionReminderJob } from "./modules/account/jobs/deletion-reminder.job.js";
import { ReceiptExportsJob } from "./modules/wallet/jobs/receipt-exports.job.js";
import { NonPayoutMaintenanceJob } from "./modules/safety/jobs/non-payout-maintenance.job.js";
import { SafetyModule } from "./modules/safety/safety.module.js";
import { NotificationsModule } from "./modules/notifications/index.js";
import { Module } from "@nestjs/common";
import { PlatformModule } from "./platform/platform.module.js";
import { PurgeExpiredSessionsJob } from "./modules/auth/jobs/purge-expired-sessions.job.js";
import { MediaWorkerModule } from "./modules/uploads/media-worker.module.js";
import { VerificationWorkerModule } from "./modules/verification/verification-worker.module.js";
import { CallsWorkerModule } from "./modules/calls/calls-worker.module.js";
import { ChatWorkerModule } from "./modules/chat/chat-worker.module.js";
import { WalletModule } from "./modules/wallet/wallet.module.js";
import { CommerceWorker } from "./modules/wallet/jobs/commerce-worker.job.js";
import { AccountErasureJob } from "./modules/account/account-erasure.job.js";
import { UploadsModule } from "./modules/uploads/uploads.module.js";
import { PayoutsModule } from "./modules/payouts/payouts.module.js";
import { PayoutWorker } from "./modules/payouts/jobs/payout-worker.job.js";
import { UsersMaintenanceJob } from "./modules/users/admin/admin-users.module.js";

@Module({
  imports: [
    PlatformModule,
    MediaWorkerModule,
    VerificationWorkerModule,
    CallsWorkerModule,
    ChatWorkerModule,
    WalletModule,
    SafetyModule,
    NotificationsModule,
    UploadsModule,
    PayoutsModule,
  ],
  providers: [
    PayoutWorker,
    UsersMaintenanceJob,
    DeletionReminderJob,
    ReceiptExportsJob,
    NonPayoutMaintenanceJob,
    PurgeExpiredSessionsJob,
    CommerceWorker,
    AccountErasureJob,
  ],
})
export class WorkerModule {}
