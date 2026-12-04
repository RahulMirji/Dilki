import {
  Inject,
  Injectable,
  Logger,
  type OnModuleDestroy,
  type OnModuleInit,
} from "@nestjs/common";
import { randomUUID } from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import type { UserRecord } from "../../auth/application/ports.js";
import { lockPair } from "../../blocks/application/interaction-guard.js";
import {
  FcmCallSender,
  PushSendError,
} from "../../calls/infrastructure/fcm-call-sender.js";
import { NotificationPreferencesService } from "../../notifications/application/notification-preferences.service.js";
import { ChatConfig } from "../domain/chat-config.js";

interface Delivery {
  id: string;
  message_id: string;
  recipient_id: string;
  device_id: string;
  session_id: string;
  kind: "chat_messages" | "chat_requests";
  attempts: number;
  claim_id: string;
  created_at: Date;
}
interface Target extends UserRecord {
  chat_id: string;
  sender_id: string;
  device_row_id: string;
  token: string;
}
interface ExpiredThread {
  id: string;
  user_id: string;
  host_id: string;
}

/** Bounded database claims survive worker restarts; network I/O never holds transaction locks. */
@Injectable()
export class ChatMaintenanceJob implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(ChatMaintenanceJob.name);
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;

  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(ChatConfig) private readonly config: ChatConfig,
    @Inject(NotificationPreferencesService)
    private readonly preferences: NotificationPreferencesService,
    @Inject(FcmCallSender) private readonly sender: FcmCallSender,
  ) {}

  onModuleInit() {
    if (!this.config.enabled) return;
    this.timer = setInterval(() => {
      void this.run().catch(() => this.logger.error("CHAT_MAINTENANCE_FAILED"));
    }, 5000);
    this.timer.unref();
  }

  run(): Promise<void> {
    if (!this.config.enabled) return Promise.resolve();
    return (this.running ??= this.sweep().finally(() => {
      this.running = undefined;
    }));
  }

  private async sweep() {
    await this.expireRequests();
    // Do not replay day-old alerts after a long worker outage.
    await this.db
      .$executeRaw`UPDATE chat_push_deliveries SET state='SKIPPED',claim_id=NULL,lease_until=NULL,
      available_at=clock_timestamp() WHERE id IN (SELECT id FROM chat_push_deliveries
        WHERE state='PENDING' AND created_at<=clock_timestamp()-interval '1 day'
          AND (lease_until IS NULL OR lease_until<=clock_timestamp()) LIMIT 500 FOR UPDATE SKIP LOCKED)`;
    const rows = await this.db.$queryRaw<
      Delivery[]
    >`UPDATE chat_push_deliveries SET
      claim_id=${randomUUID()}::uuid,lease_until=clock_timestamp()+interval '60 seconds',attempts=attempts+1
      WHERE id IN (SELECT id FROM chat_push_deliveries WHERE state='PENDING'
        AND created_at>clock_timestamp()-interval '1 day' AND available_at<=clock_timestamp()
        AND (lease_until IS NULL OR lease_until<=clock_timestamp())
        ORDER BY available_at,id LIMIT 4 FOR UPDATE SKIP LOCKED) RETURNING *`;
    await Promise.all(rows.map((row) => this.deliver(row)));
    await this.db
      .$executeRaw`DELETE FROM chat_events WHERE id IN (SELECT id FROM chat_events
      WHERE created_at<clock_timestamp()-interval '7 days' ORDER BY id LIMIT 500 FOR UPDATE SKIP LOCKED)`;
    await this.db
      .$executeRaw`DELETE FROM chat_push_deliveries WHERE id IN (SELECT id FROM chat_push_deliveries
      WHERE state<>'PENDING' AND available_at<clock_timestamp()-interval '7 days'
      ORDER BY available_at,id LIMIT 500 FOR UPDATE SKIP LOCKED)`;
  }

  private async expireRequests() {
    const rows = await this.db.$queryRaw<
      ExpiredThread[]
    >`SELECT id,user_id,host_id FROM chat_threads
      WHERE state='PENDING' AND request_expires_at<=clock_timestamp()
      ORDER BY request_expires_at,id LIMIT 20`;
    for (const row of rows) {
      await this.db.$transaction(async (tx) => {
        // Match send/accept/block lock order, then recheck expiry under the same locks.
        await lockPair(tx, row.user_id, row.host_id);
        const changed =
          await tx.$executeRaw`UPDATE chat_threads SET state='EXPIRED',updated_at=clock_timestamp()
          WHERE id=${row.id}::uuid AND state='PENDING' AND request_expires_at<=clock_timestamp()`;
        if (!changed) return;
        await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtextextended('dilki:chat:event-order',0))`;
        const payload = JSON.stringify({ chat_id: row.id });
        await tx.$executeRaw`INSERT INTO chat_events(recipient_id,chat_id,type,payload)
          VALUES(${row.user_id}::uuid,${row.id}::uuid,'chat.changed',${payload}::jsonb),
            (${row.host_id}::uuid,${row.id}::uuid,'chat.changed',${payload}::jsonb)`;
      });
    }
  }

  private async complete(row: Delivery, state: "SENT" | "SKIPPED" | "FAILED") {
    // available_at records completion time for request notification throttling.
    await this.db
      .$executeRaw`UPDATE chat_push_deliveries SET state=${state},available_at=clock_timestamp(),
      claim_id=NULL,lease_until=NULL WHERE id=${row.id}::uuid AND state='PENDING' AND claim_id=${row.claim_id}::uuid`;
  }

  private async target(row: Delivery) {
    const [target] = await this.db.$queryRaw<
      Target[]
    >`SELECT recipient.id,recipient.phone_hash,recipient.status,
      recipient.role,recipient.onboarding_step,recipient.profile_completed_at,recipient.nickname,recipient.avatar_url,
      recipient.legal_acceptance_required,recipient.strike_pending,recipient.restriction,recipient.deletion,
      m.chat_id,m.sender_id,d.id AS device_row_id,d.push_token AS token
      FROM chat_messages m JOIN chat_threads t ON t.id=m.chat_id
      JOIN chat_push_deliveries claimed ON claimed.id=${row.id}::uuid AND claimed.message_id=m.id
        AND claimed.state='PENDING' AND claimed.claim_id=${row.claim_id}::uuid AND claimed.lease_until>clock_timestamp()
      JOIN chat_participants p ON p.chat_id=t.id AND p.user_id=${row.recipient_id}::uuid
      JOIN users recipient ON recipient.id=p.user_id JOIN users sender ON sender.id=m.sender_id
      JOIN devices d ON d.id=${row.device_id}::uuid AND d.user_id=recipient.id
      JOIN sessions s ON s.id=${row.session_id}::uuid AND s.user_id=d.user_id AND s.device_id=d.device_id
      WHERE m.id=${row.message_id}::uuid AND recipient.id<>m.sender_id
        AND recipient.id IN(t.user_id,t.host_id) AND m.sender_id IN(t.user_id,t.host_id)
        AND d.platform='ANDROID' AND d.push_token IS NOT NULL AND d.push_token<>'' AND d.notifications_granted
        AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp()
        AND recipient.status='ACTIVE' AND sender.status='ACTIVE'
        AND NOT recipient.legal_acceptance_required AND NOT sender.legal_acceptance_required
        AND recipient.profile_completed_at IS NOT NULL AND sender.profile_completed_at IS NOT NULL
        AND recipient.onboarding_step IN('DONE','HOST_VERIFICATION') AND sender.onboarding_step IN('DONE','HOST_VERIFICATION')
        AND EXISTS(SELECT 1 FROM discovery_hosts WHERE id=t.host_id)
        AND NOT p.hidden AND NOT p.muted_always AND (p.mute_until IS NULL OR p.mute_until<=clock_timestamp())
        AND m.seq>GREATEST(p.read_seq,p.cleared_seq)
        AND (t.state='ACCEPTED' OR (t.state='PENDING' AND t.request_expires_at>clock_timestamp()))
        AND NOT EXISTS(SELECT 1 FROM user_blocks b WHERE
          (b.blocker_id=t.user_id AND b.blocked_id=t.host_id) OR (b.blocker_id=t.host_id AND b.blocked_id=t.user_id))
        AND NOT EXISTS(SELECT 1 FROM users u WHERE u.id IN(t.user_id,t.host_id) AND NOT EXISTS(
          SELECT 1 FROM legal_acceptances a WHERE a.user_id=u.id AND a.document_id=(
            SELECT id FROM legal_documents WHERE type='terms' AND published_at<=now()
              AND effective_date<=(now() AT TIME ZONE 'UTC')::date ORDER BY published_at DESC LIMIT 1)))`;
    return target;
  }

  private async requestThrottled(row: Delivery, chat: string) {
    if (row.kind !== "chat_requests")
      return { suppressed: false, in_flight: false };
    const [result] = await this.db.$queryRaw<
      { suppressed: boolean; in_flight: boolean }[]
    >`SELECT EXISTS(
      SELECT 1 FROM chat_push_deliveries other JOIN chat_messages m ON m.id=other.message_id
      WHERE other.recipient_id=${row.recipient_id}::uuid AND other.kind='chat_requests' AND m.chat_id=${chat}::uuid
        AND other.id<>${row.id}::uuid AND other.state='SENT'
        AND other.available_at>clock_timestamp()-interval '10 minutes') AS suppressed,
      EXISTS(SELECT 1 FROM chat_push_deliveries other JOIN chat_messages m ON m.id=other.message_id
        WHERE other.recipient_id=${row.recipient_id}::uuid AND other.kind='chat_requests' AND m.chat_id=${chat}::uuid
          AND other.id<>${row.id}::uuid AND other.state='PENDING' AND other.lease_until>clock_timestamp()
          AND (other.created_at,other.id)<(${row.created_at},${row.id}::uuid)) AS in_flight`;
    return result ?? { suppressed: false, in_flight: false };
  }

  private async deferRequest(row: Delivery) {
    // Waiting for another device's result is contention, not a provider attempt or a delivered alert.
    await this.db
      .$executeRaw`UPDATE chat_push_deliveries SET claim_id=NULL,lease_until=NULL,
      attempts=GREATEST(attempts-1,0),available_at=clock_timestamp()+interval '5 seconds'
      WHERE id=${row.id}::uuid AND state='PENDING' AND claim_id=${row.claim_id}::uuid`;
  }

  private async deliver(row: Delivery) {
    if (row.attempts > 8) return this.complete(row, "FAILED");
    try {
      const target = await this.target(row);
      if (
        !target ||
        !this.config.allows(target.id) ||
        !this.config.allows(target.sender_id)
      )
        return this.complete(row, "SKIPPED");
      const preferences = await this.preferences.get(target);
      const enabled = preferences.groups.some((group) =>
        group.categories.some(
          (category) => category.key === row.kind && category.enabled,
        ),
      );
      if (!enabled) return this.complete(row, "SKIPPED");
      const throttle = await this.requestThrottled(row, target.chat_id);
      if (throttle.suppressed) return this.complete(row, "SKIPPED");
      if (throttle.in_flight) return this.deferRequest(row);
      try {
        const accepted = await this.sender.sendChat(target.token, {
          schema: "1",
          event: "chat",
          chat_id: target.chat_id,
          recipient_session_id: row.session_id,
          kind: row.kind,
        });
        return this.complete(row, accepted ? "SENT" : "SKIPPED");
      } catch (error) {
        if (
          error instanceof PushSendError &&
          error.result === "INVALID_TOKEN"
        ) {
          // A delayed invalid-token response must not delete a newly rotated registration.
          await this.db.$executeRaw`UPDATE devices SET push_token=NULL
            WHERE id=${target.device_row_id}::uuid AND user_id=${target.id}::uuid AND push_token=${target.token}`;
          return this.complete(row, "SKIPPED");
        }
        throw error;
      }
    } catch (error) {
      if (
        (error instanceof PushSendError && error.result === "PERMANENT") ||
        row.attempts >= 8
      )
        return this.complete(row, "FAILED");
      const delay =
        Math.min(300_000, 1000 * 2 ** row.attempts) +
        Math.floor(Math.random() * 500);
      await this.db
        .$executeRaw`UPDATE chat_push_deliveries SET claim_id=NULL,lease_until=NULL,
        available_at=clock_timestamp()+(${delay}*interval '1 millisecond')
        WHERE id=${row.id}::uuid AND state='PENDING' AND claim_id=${row.claim_id}::uuid`;
      this.logger.warn("CHAT_PUSH_RETRY");
    }
  }

  async onModuleDestroy() {
    clearInterval(this.timer);
    await this.running;
  }
}
