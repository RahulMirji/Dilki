import { Inject, Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { Database } from '../../../platform/database/prisma.service.js';
import { Environment } from '../../../platform/config/environment.js';
import { CallConfig } from '../infrastructure/call-config.js';
import { FcmCallSender, PushSendError } from '../infrastructure/fcm-call-sender.js';

type Delivery = { id: string; call_id: string; event: string; expires_at: Date; attempts: number; lease_id: string };
type Target = { token: string; session_id: string; device_row_id: string; caller_id: string; host_id: string; mode: string; name: string; state: string; background_until: Date | null; availability_version: string | null; presence_version: string };

@Injectable()
export class SendCallPushJob implements OnModuleInit, OnModuleDestroy {
  private timer?: NodeJS.Timeout;
  private running?: Promise<void>;
  private readonly logger = new Logger(SendCallPushJob.name);
  readonly enabled: boolean;
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(Environment) env: Environment,
    @Inject(CallConfig) private readonly config: CallConfig,
    @Inject(FcmCallSender) private readonly sender: FcmCallSender,
  ) {
    this.enabled = env.values.CALL_PUSH_ENABLED === 'true';
    if (this.enabled) {
      if (!['local', 'test'].includes(env.appEnv)) throw new Error('Call push currently requires APP_ENV local/test');
      if (!/^[a-z][a-z0-9-]{4,62}$/.test(env.required('FIREBASE_PROJECT_ID'))) throw new Error('Invalid FIREBASE_PROJECT_ID');
    }
  }
  async onModuleInit() {
    if (!this.enabled) await this.db.$executeRaw`UPDATE host_profiles SET background_until=NULL,background_unavailable_at=NULL WHERE background_until IS NOT NULL OR background_unavailable_at IS NOT NULL`;
    if (this.enabled) this.timer = setInterval(() => void this.run().catch(() => this.logger.error('CALL_PUSH_SWEEP_FAILED')), 1000);
  }
  run() {
    if (!this.enabled) return Promise.resolve();
    return this.running ??= this.sweep().finally(() => { this.running = undefined; });
  }
  private async sweep() {
    // An old backlog must not starve fresh invitations after worker downtime.
    await this.db.$executeRaw`UPDATE call_push_deliveries SET completed_at=clock_timestamp(),result='EXPIRED',lease_id=NULL,lease_until=NULL
      WHERE id IN (SELECT id FROM call_push_deliveries WHERE completed_at IS NULL AND expires_at<=clock_timestamp()
        AND (lease_until IS NULL OR lease_until<clock_timestamp()) LIMIT 200 FOR UPDATE SKIP LOCKED)`;
    // Reclaim interrupted work; network delivery only claims still-current deadlines.
    const rows = await this.db.$queryRaw<Delivery[]>`UPDATE call_push_deliveries SET
      lease_id=${randomUUID()}::uuid,lease_until=clock_timestamp()+interval '60 seconds',attempts=attempts+1
      WHERE id IN (SELECT id FROM call_push_deliveries WHERE completed_at IS NULL
        AND expires_at>clock_timestamp() AND next_attempt_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp())
        ORDER BY next_attempt_at,id LIMIT 4 FOR UPDATE SKIP LOCKED) RETURNING *`;
    // Four provider requests at a time per worker. No network I/O holds a transaction lock.
    // Claim only available provider slots. Other replicas can pick up the rest while
    // these requests are slow; no process reserves five serial batches in advance.
    await Promise.all(rows.map((row) => this.deliver(row)));
    await this.db.$executeRaw`DELETE FROM call_push_deliveries WHERE id IN (
      SELECT id FROM call_push_deliveries WHERE completed_at<clock_timestamp()-interval '1 day' LIMIT 200)`;
  }
  private async complete(row: Delivery, result: string) {
    await this.db.$executeRaw`UPDATE call_push_deliveries SET completed_at=clock_timestamp(),result=${result},lease_id=NULL,lease_until=NULL
      WHERE id=${row.id}::uuid AND lease_id=${row.lease_id}::uuid`;
  }
  private async deliver(row: Delivery) {
    if (row.expires_at.getTime() <= Date.now() || row.attempts > 5) return this.complete(row, 'EXPIRED');
    const [target] = await this.db.$queryRaw<Target[]>`SELECT d.id AS device_row_id,d.push_token AS token,
      c.host_session_id AS session_id,c.caller_id,c.host_id,c.mode,COALESCE(u.nickname,'') AS name,c.state,p.background_until,c.host_availability_version AS availability_version,p.presence_version
      FROM call_sessions c JOIN host_profiles p ON p.user_id=c.host_id JOIN devices d ON d.user_id=c.host_id AND d.device_id=c.host_device_id
      JOIN sessions s ON s.id=c.host_session_id AND s.user_id=d.user_id AND s.device_id=d.device_id
      JOIN users h ON h.id=c.host_id JOIN users u ON u.id=c.caller_id
      WHERE c.id=${row.call_id}::uuid AND d.platform='ANDROID' AND d.push_token IS NOT NULL AND d.notifications_granted
        AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp() AND h.status='ACTIVE' AND u.status='ACTIVE'`;
    if (!target || !this.config.allows(target.host_id) || !this.config.allows(target.caller_id) ||
      (row.event === 'incoming' ? target.state !== 'RINGING' ||
        (target.availability_version !== null && target.availability_version !== target.presence_version) : target.state === 'RINGING')) return this.complete(row, 'SKIPPED');
    try {
      const accepted = await this.sender.send(target.token, {
        schema: '1', event: row.event, call_id: row.call_id, recipient_session_id: target.session_id,
        expires_at_ms: String(row.expires_at.getTime()), mode: target.mode,
        ...(row.event === 'incoming' ? { caller_name: target.name.slice(0, 80) } : {}),
      }, row.expires_at);
      await this.complete(row, accepted ? 'ACCEPTED_BY_FCM' : 'EXPIRED');
    } catch (error) {
      if (error instanceof PushSendError && error.result === 'INVALID_TOKEN') {
        // A rotated token must never be deleted by an older delivery failure.
        await this.db.$executeRaw`UPDATE devices SET push_token=NULL WHERE id=${target.device_row_id}::uuid AND push_token=${target.token}`;
        return this.complete(row, 'INVALID_TOKEN');
      }
      if (error instanceof PushSendError && error.result === 'PERMANENT') {
        if (row.event === 'incoming') await this.suspendBackground(target);
        return this.complete(row, 'REJECTED');
      }
      const delay = Math.min(8000, 500 * 2 ** row.attempts) + Math.floor(Math.random() * 500);
      if (Date.now() + delay >= row.expires_at.getTime() || row.attempts >= 5) {
        if (row.event === 'incoming') await this.suspendBackground(target);
        return this.complete(row, 'EXPIRED');
      }
      await this.db.$executeRaw`UPDATE call_push_deliveries SET lease_id=NULL,lease_until=NULL,result='RETRY',
        next_attempt_at=clock_timestamp()+(${delay}*interval '1 millisecond') WHERE id=${row.id}::uuid AND lease_id=${row.lease_id}::uuid`;
      this.logger.warn({ code: 'CALL_PUSH_RETRY', delivery_id: row.id });
    }
  }
  private async suspendBackground(target: Target) {
    // Conditional ownership/token checks keep an older failure from revoking a renewed route.
    await this.db.$executeRaw`UPDATE host_profiles p SET background_until=NULL,background_unavailable_at=clock_timestamp()
      WHERE p.presence_version=${target.availability_version}::uuid
        AND p.background_until IS NOT DISTINCT FROM ${target.background_until}::timestamptz
        AND p.user_id=${target.host_id}::uuid AND p.availability_session_id=${target.session_id}::uuid
        AND EXISTS(SELECT 1 FROM devices d WHERE d.id=${target.device_row_id}::uuid
          AND d.device_id=p.online_device_id AND d.push_token=${target.token})`;
  }
  async onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
    await this.running;
  }
}
