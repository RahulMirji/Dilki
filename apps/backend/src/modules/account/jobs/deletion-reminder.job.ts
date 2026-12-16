import {
  Inject,
  Injectable,
  Logger,
  type OnModuleDestroy,
  type OnModuleInit,
} from "@nestjs/common";
import { randomUUID } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import {
  OutboundDelivery,
  OutboundFailure,
} from "../../notifications/index.js";

type Candidate = { id: string; request_id: string; user_id: string };
type DeliveryClaim = { lease: string; priorAmbiguous: boolean };
type Account = { status: string; phone_e164: string | null };
type Request = {
  origin: "USER" | "ADMIN";
  delete_at: Date;
  restored_at: Date | null;
  completed_at: Date | null;
  expired: boolean;
  latest_day: number;
};
type Delivery = {
  reminder_day: number;
  state: string;
  attempts: number;
  failure_code: string | null;
  outside_retry_window: boolean;
};

/** Deletion revokes push destinations; reminders use the registered phone and an approved SMS template. */
@Injectable()
export class DeletionReminderJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(DeletionReminderJob.name);

  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(OutboundDelivery) private readonly outbound: OutboundDelivery,
  ) {}

  onModuleInit() {
    this.timer = setInterval(
      () =>
        void this.run().catch(() =>
          this.logger.error("DELETION_REMINDER_SWEEP_RETRY"),
        ),
      60_000,
    );
    void this.run().catch(() =>
      this.logger.error("DELETION_REMINDER_SWEEP_RETRY"),
    );
  }

  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }

  run(): Promise<void> {
    return (this.running ??= this.sweep().finally(() => {
      this.running = undefined;
    }));
  }

  private async sweep() {
    // Filter already-created deliveries before LIMIT so earlier accounts cannot starve later requests.
    await this.db
      .$executeRaw`INSERT INTO deletion_reminder_deliveries(request_id,reminder_day)
      SELECT r.id,CASE WHEN r.requested_at+interval '13 days'<=clock_timestamp() THEN 13 ELSE 7 END
      FROM account_deletion_requests r JOIN users u ON u.id=r.user_id
      WHERE u.status='DELETING' AND r.origin='USER' AND r.restored_at IS NULL AND r.completed_at IS NULL
        AND r.requested_at+interval '7 days'<=clock_timestamp() AND r.delete_at>clock_timestamp()
        AND NOT EXISTS(SELECT 1 FROM deletion_reminder_deliveries d WHERE d.request_id=r.id
          AND d.reminder_day=CASE WHEN r.requested_at+interval '13 days'<=clock_timestamp() THEN 13 ELSE 7 END
          AND d.channel='SMS')
      ORDER BY r.requested_at,r.id LIMIT 100 ON CONFLICT(request_id,reminder_day,channel) DO NOTHING`;

    const due = await this.db.$queryRaw<
      Candidate[]
    >`SELECT d.id,d.request_id,r.user_id
      FROM deletion_reminder_deliveries d JOIN account_deletion_requests r ON r.id=d.request_id
      WHERE d.state IN('PENDING','PROCESSING') AND d.next_attempt_at<=clock_timestamp()
        AND (d.state<>'PROCESSING' OR d.lease_until IS NULL OR d.lease_until<=clock_timestamp())
      ORDER BY d.next_attempt_at,d.id LIMIT 100`;
    for (const candidate of due) {
      try {
        await this.deliver(candidate);
      } catch {
        // Database failures may leave the provider result uncertain. The stable provider key fences retries.
        this.logger.warn({
          code: "DELETION_REMINDER_RETRY",
          delivery_id: candidate.id,
        });
      }
    }
  }

  private async deliver(candidate: Candidate) {
    const claim = await this.attempt(candidate);
    if (claim) await this.attempt(candidate, claim);
  }

  private async attempt(
    candidate: Candidate,
    claim?: DeliveryClaim,
  ): Promise<DeliveryClaim | undefined> {
    return this.db.$transaction(
      async (tx) => {
        // Match restore/finalization lock order. Hold the account lock through the bounded provider call.
        // A committed claim owns dispatch. Wait for brief account contention so a
        // competing claimant cannot strand it until lease expiry; then recheck state.
        const [account] = claim
          ? await tx.$queryRaw<Account[]>`SELECT status,phone_e164 FROM users
            WHERE id=${candidate.user_id}::uuid FOR UPDATE`
          : await tx.$queryRaw<Account[]>`SELECT status,phone_e164 FROM users
            WHERE id=${candidate.user_id}::uuid FOR UPDATE SKIP LOCKED`;
        if (!account) return;
        const [request] = await tx.$queryRaw<
          Request[]
        >`SELECT origin,delete_at,restored_at,completed_at,
        delete_at<=clock_timestamp() expired,
        CASE WHEN requested_at+interval '13 days'<=clock_timestamp() THEN 13
          WHEN requested_at+interval '7 days'<=clock_timestamp() THEN 7 ELSE 0 END latest_day
        FROM account_deletion_requests WHERE id=${candidate.request_id}::uuid
          AND user_id=${candidate.user_id}::uuid FOR UPDATE`;
        if (!request) return;
        const [delivery] = await tx.$queryRaw<
          Delivery[]
        >`SELECT reminder_day,state,attempts,failure_code,
        created_at<=clock_timestamp()-interval '23 hours' outside_retry_window
        FROM deletion_reminder_deliveries WHERE id=${candidate.id}::uuid
          AND request_id=${candidate.request_id}::uuid AND state IN('PENDING','PROCESSING')
          AND ((${claim?.lease ?? null}::uuid IS NULL AND next_attempt_at<=clock_timestamp()
            AND (state<>'PROCESSING' OR lease_until IS NULL OR lease_until<=clock_timestamp()))
            OR (state='PROCESSING' AND lease_id=${claim?.lease ?? null}::uuid AND lease_until>clock_timestamp())) FOR UPDATE`;
        if (!delivery) return;
        const priorAmbiguous =
          claim?.priorAmbiguous ??
          (delivery.state === "PROCESSING" ||
            delivery.failure_code?.startsWith("AMBIGUOUS/") === true);

        const finish = (state: string, code: string | null) => tx.$executeRaw`
        UPDATE deletion_reminder_deliveries SET state=${state},failure_code=${code},
          lease_id=NULL,lease_until=NULL,completed_at=clock_timestamp() WHERE id=${candidate.id}::uuid`;
        if (
          request.origin === "ADMIN" ||
          request.restored_at ||
          request.completed_at ||
          account.status !== "DELETING"
        ) {
          await finish("CANCELLED", "ACCOUNT_NOT_DELETING");
          return;
        }
        if (request.expired) {
          await finish("EXPIRED", "DELETION_DEADLINE_PASSED");
          return;
        }
        if (request.latest_day > delivery.reminder_day) {
          await finish("CANCELLED", "SUPERSEDED");
          return;
        }
        if (request.latest_day < delivery.reminder_day) return;
        if (!account.phone_e164) {
          await finish("FAILED", "NO_REGISTERED_PHONE");
          return;
        }
        if (
          delivery.outside_retry_window ||
          (!claim && delivery.attempts >= 5)
        ) {
          await finish(
            priorAmbiguous ? "REVIEW" : "FAILED",
            priorAmbiguous
              ? "AMBIGUOUS/RETRY_WINDOW_EXHAUSTED"
              : "RETRY_WINDOW_EXHAUSTED",
          );
          return;
        }

        if (!claim) {
          const lease = randomUUID();
          // Persist a possible send before provider I/O; a crashed dispatch must retain uncertainty.
          await tx.$executeRaw`UPDATE deletion_reminder_deliveries SET state='PROCESSING',attempts=attempts+1,
            lease_id=${lease}::uuid,lease_until=clock_timestamp()+interval '30 seconds',
            failure_code='AMBIGUOUS/OUTBOUND_PROVIDER_UNCERTAIN',completed_at=NULL WHERE id=${candidate.id}::uuid`;
          return { lease, priorAmbiguous };
        }
        const lease = claim.lease;
        try {
          const providerId = await this.outbound.sms(
            account.phone_e164,
            request.delete_at.toISOString(),
            `deletion/${candidate.request_id}/${delivery.reminder_day}`,
          );
          await tx.$executeRaw`UPDATE deletion_reminder_deliveries SET state='ACCEPTED',provider_id=${providerId},
          failure_code=NULL,lease_id=NULL,lease_until=NULL,completed_at=clock_timestamp()
          WHERE id=${candidate.id}::uuid AND lease_id=${lease}::uuid`;
        } catch (error) {
          if (!(error instanceof OutboundFailure)) {
            await finish("REVIEW", "AMBIGUOUS/PROVIDER_OUTCOME_UNKNOWN");
            return;
          }
          const code = /^[A-Z0-9_]{1,64}$/.test(error.code)
            ? error.code
            : "PROVIDER_FAILURE";
          const ambiguous = priorAmbiguous || error.ambiguous;
          if (!error.retryable || delivery.attempts >= 5) {
            await finish(
              ambiguous ? "REVIEW" : "FAILED",
              ambiguous ? `AMBIGUOUS/${code}` : code,
            );
            return;
          }
          const backoff = Math.min(
            3600,
            60 * 2 ** Math.max(0, delivery.attempts - 1),
          );
          await tx.$executeRaw`UPDATE deletion_reminder_deliveries SET state='PENDING',
          failure_code=${ambiguous ? `AMBIGUOUS/${code}` : code},lease_id=NULL,lease_until=NULL,
          next_attempt_at=clock_timestamp()+make_interval(secs=>${backoff}::int)
          WHERE id=${candidate.id}::uuid AND lease_id=${lease}::uuid`;
        }
      },
      { maxWait: 1000, timeout: 10_000 },
    );
  }
}
