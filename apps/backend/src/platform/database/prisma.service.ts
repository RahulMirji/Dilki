import {
  Inject,
  Injectable,
  OnModuleDestroy,
  OnModuleInit,
} from "@nestjs/common";
import { PrismaClient, type Prisma } from "@prisma/client";
import { PrismaPg } from "@prisma/adapter-pg";
import { Environment } from "../config/environment.js";

/** Transaction-local identity prevents pooled connections from leaking media access. */
export async function bindMediaOwner(
  tx: Prisma.TransactionClient,
  userId: string,
) {
  await tx.$queryRaw`SELECT set_config('dilki.media_owner', ${userId}, true), set_config('dilki.media_worker', 'off', true), set_config('dilki.media_viewer', '', true)`;
}

@Injectable()
export class Database
  extends PrismaClient
  implements OnModuleDestroy, OnModuleInit
{
  constructor(@Inject(Environment) env: Environment) {
    super({
      adapter: new PrismaPg({
        connectionString: env.databaseUrl,
        max: 10,
        connectionTimeoutMillis: 1000,
      }),
      log: [],
    });
  }
  mediaOwner<T>(
    userId: string,
    work: (tx: Prisma.TransactionClient) => Promise<T>,
  ): Promise<T> {
    return this.$transaction(async (tx) => {
      await bindMediaOwner(tx, userId);
      return work(tx);
    });
  }

  /** Shared host avatars are readable only under the actual authenticated viewer. */
  mediaViewer<T>(
    userId: string,
    work: (tx: Prisma.TransactionClient) => Promise<T>,
  ): Promise<T> {
    return this.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT set_config('dilki.media_owner', '', true), set_config('dilki.media_worker', 'off', true), set_config('dilki.media_viewer', ${userId}, true)`;
      return work(tx);
    });
  }

  /** Trusted server workers may scan all owners; never exposed through request input. */
  mediaWorker<T>(
    work: (tx: Prisma.TransactionClient) => Promise<T>,
    options?: { timeout: number },
  ): Promise<T> {
    return this.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT set_config('dilki.media_owner', '', true), set_config('dilki.media_worker', 'on', true), set_config('dilki.media_viewer', '', true)`;
      return work(tx);
    }, options);
  }

  async onModuleInit() {
    const [role] = await this.$queryRaw<{ unsafe: boolean }[]>`SELECT
      has_table_privilege(current_user,'auth_events','UPDATE') OR
      has_table_privilege(current_user,'auth_events','DELETE') OR
      has_table_privilege(current_user,'auth_events','TRUNCATE') AS unsafe`;
    if (role.unsafe)
      throw new Error(
        "Runtime database role can mutate authentication history",
      );
    const [legal] = await this.$queryRaw<{ unsafe: boolean }[]>`SELECT
      has_table_privilege(current_user,'legal_documents','INSERT,UPDATE,DELETE,TRUNCATE') OR
      has_table_privilege(current_user,'legal_document_translations','INSERT,UPDATE,DELETE,TRUNCATE') OR
      has_table_privilege(current_user,'legal_acceptances','UPDATE,DELETE,TRUNCATE') AS unsafe`;
    if (legal.unsafe)
      throw new Error("Runtime database role can mutate legal evidence");
    // Require the additive gender migration before exposing its routes.
    await this.$queryRaw`SELECT gender FROM users LIMIT 0`;
    await this.$queryRaw`SELECT profile_completed_at FROM users LIMIT 0`;
    await this.$queryRaw`SELECT delete_at,blocked_reason FROM account_deletion_requests LIMIT 0`;
    await this.$queryRaw`SELECT token_expires_at FROM account_step_ups LIMIT 0`;
    await this.$queryRaw`SELECT public_id FROM users LIMIT 0`;
    await this.$queryRaw`SELECT id FROM receipt_exports LIMIT 0`;
    await this.$queryRaw`SELECT id FROM deletion_reminder_deliveries LIMIT 0`;
    await this.$queryRaw`SELECT id FROM account_strikes LIMIT 0`;
    await this.$queryRaw`SELECT intent_id FROM account_step_ups LIMIT 0`;
    await this.$queryRaw`SELECT id FROM host_withdrawals LIMIT 0`;
    const [payouts]=await this.$queryRaw<{unsafe:boolean}[]>`SELECT
      has_table_privilege(current_user,'payout_policy_versions','INSERT,UPDATE,DELETE,TRUNCATE') OR
      has_table_privilege(current_user,'payout_audit_events','UPDATE,DELETE,TRUNCATE') OR
      has_table_privilege(current_user,'host_withdrawals','DELETE,TRUNCATE') OR
      has_function_privilege(current_user,'lock_payout_review_account(uuid)','EXECUTE') AS unsafe`;
    if(payouts?.unsafe)throw new Error('Runtime database role can rewrite payout policy or audit evidence');
    const [safety] = await this.$queryRaw<{unsafe:boolean}[]>`SELECT
      has_table_privilege(current_user,'account_strikes','INSERT,UPDATE,DELETE,TRUNCATE') OR
      has_table_privilege(current_user,'safety_action_events','INSERT,UPDATE,DELETE,TRUNCATE') OR
      has_table_privilege(current_user,'call_ratings','UPDATE,DELETE,TRUNCATE') AS unsafe`;
    if(safety?.unsafe)throw new Error('Runtime database role can rewrite ratings or safety evidence');

    await this.$queryRaw`SELECT camera_granted FROM devices LIMIT 0`;
    await this.$queryRaw`SELECT id FROM media_assets LIMIT 0`;
    await this.$queryRaw`SELECT purged_at FROM media_assets LIMIT 0`;
    await this.$queryRaw`SELECT id FROM host_verifications LIMIT 0`;
    await this.$queryRaw`SELECT id FROM discovery_hosts LIMIT 0`;
    await this
      .$queryRaw`SELECT presence_version,background_until,availability_session_id FROM host_profiles LIMIT 0`;
    await this.$queryRaw`SELECT went_online_at FROM host_profiles LIMIT 0`;
    await this
      .$queryRaw`SELECT host_availability_version FROM call_sessions LIMIT 0`;
    await this.$queryRaw`SELECT id FROM call_push_deliveries LIMIT 0`;
    await this.$queryRaw`SELECT attempt_id FROM quick_match_attempts LIMIT 0`;
    await this.$queryRaw`SELECT id FROM chat_threads LIMIT 0`;
    await this.$queryRaw`SELECT session_id FROM chat_push_deliveries LIMIT 0`;
    await this.$queryRaw`SELECT reconcile_attempts,review_reason FROM wallet_purchase_orders LIMIT 0`;
    const [wallet] = await this.$queryRaw<{ unsafe: boolean }[]>`SELECT
      EXISTS(SELECT 1 FROM unnest(ARRAY['wallet_pricing_versions','wallet_bundles','commercial_audit_events','wallet_promotion_campaigns']) t
        WHERE has_table_privilege(current_user,t,'INSERT,UPDATE,DELETE,TRUNCATE')) OR
      EXISTS(SELECT 1 FROM unnest(ARRAY['ledger_accounts','wallet_purchase_orders','wallet_payment_attempts','webhook_events','call_billing_states','call_media_intervals','chat_daily_usage']) t
        WHERE has_table_privilege(current_user,t,'DELETE,TRUNCATE')) OR
      EXISTS(SELECT 1 FROM unnest(ARRAY['ledger_journals','ledger_lines','call_usage_charges','chat_message_billing','wallet_spin_attempts','wallet_recharge_quotes']) t
        WHERE has_table_privilege(current_user,t,'UPDATE,DELETE,TRUNCATE')) AS unsafe`;
    if (wallet?.unsafe) throw new Error('Runtime database role can rewrite wallet terms or financial evidence');
    await this
      .$queryRaw`SELECT quiet_timezone FROM notification_preferences LIMIT 0`;
    // Discovery filters on blocks, so the API must not start without them.
    await this.$queryRaw`SELECT blocker_id FROM user_blocks LIMIT 0`;
    await this.$queryRaw`SELECT case_ref FROM user_reports LIMIT 0`;
    await this.$queryRaw`SELECT version FROM interaction_pair_versions LIMIT 0`;
    await this.$queryRaw`SELECT interaction_version FROM call_sessions LIMIT 0`;
    const [reports] = await this.$queryRaw<{ unsafe: boolean }[]>`SELECT
      has_table_privilege(current_user,'user_reports','UPDATE,DELETE,TRUNCATE') AS unsafe`;
    if (reports?.unsafe)
      throw new Error("Runtime database role can mutate report evidence");
    const [review] = await this.$queryRaw<{ unsafe: boolean }[]>`SELECT
      has_column_privilege(current_user,'host_verifications','status','UPDATE') OR
      has_table_privilege(current_user,'host_verifications','DELETE,TRUNCATE') OR
      has_table_privilege(current_user,'host_verification_events','INSERT,UPDATE,DELETE,TRUNCATE') AS unsafe`;
    if (review.unsafe)
      throw new Error("Runtime database role can mutate host review evidence");
    const [media] = await this.$queryRaw<
      { enabled: boolean; bypassed: boolean }[]
    >`SELECT c.relrowsecurity AS enabled,
      (r.rolsuper OR r.rolbypassrls OR (c.relowner = r.oid AND NOT c.relforcerowsecurity)) AS bypassed
      FROM pg_class c, pg_roles r
      WHERE c.oid='media_assets'::regclass AND r.rolname=current_user`;
    if (!media?.enabled)
      throw new Error("Media row-level security migration is required");
    if (media.bypassed)
      throw new Error(
        "Runtime database role bypasses media row-level security",
      );
  }
  async onModuleDestroy() {
    await this.$disconnect();
  }
}
