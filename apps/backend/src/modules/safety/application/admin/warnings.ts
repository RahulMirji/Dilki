import { randomUUID } from "node:crypto";
import type { Pool, PoolClient } from "pg";
import { isUUID } from "class-validator";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";

export const warningViolations = [
  "INAPPROPRIATE_CONTENT",
  "HARASSMENT",
  "FRAUD",
  "IMPERSONATION",
] as const;

export interface IssueWarningInput {
  accountId: string;
  callId: string;
  violation: string;
  expiresAt: string | Date;
  actor: string;
  operationId: string;
  reason: string;
}

export interface ReverseWarningInput {
  strikeId: string;
  actor: string;
  reason: string;
}

export interface WarningRecord {
  id: string;
  account_id: string;
  call_id: string;
  operation_id: string;
  violation: string;
  level: "WARNING";
  consequence: "NONE";
  issued_at: Date;
  expires_at: Date;
  acknowledged_at: Date | null;
  reversed_at: Date | null;
  issuer: string;
}

function identity(value: string, maximum: number) {
  if (
    typeof value !== "string" ||
    !value.trim() ||
    value.trim().length > maximum
  )
    throw new ApiError("VALIDATION_FAILED", 422);
  return value.trim();
}

function uuid(value: string) {
  if (typeof value !== "string" || !isUUID(value))
    throw new ApiError("VALIDATION_FAILED", 422);
  return value.toLowerCase();
}

async function authorize(client: PoolClient) {
  const {
    rows: [role],
  } = await client.query<{ role: string }>("SELECT current_user AS role");
  if (
    role?.role !== "dilki_owner" &&
    !/^dilki_admin(?:_[a-z0-9_]+)?$/.test(role?.role ?? "")
  )
    throw new ApiError("ADMIN_ROLE_REQUIRED", 403);
}

async function lockAccount(client: PoolClient, accountId: string) {
  const {
    rows: [account],
  } = await client.query<{ status: string }>(
    "SELECT status FROM users WHERE id=$1::uuid FOR UPDATE",
    [accountId],
  );
  if (!account) throw new ApiError("ACCOUNT_NOT_FOUND", 404);
  if (["DELETED", "DELETING"].includes(account.status))
    throw new ApiError("ADMIN_ACCOUNT_RESTRICTED", 409);
}

/** Only migration/admin credentials can issue an audited warning; no account penalty is invented here. */
export async function issueWarning(
  pool: Pool,
  input: IssueWarningInput,
): Promise<WarningRecord> {
  const accountId = uuid(input.accountId),
    callId = uuid(input.callId),
    operationId = uuid(input.operationId);
  const actor = identity(input.actor, 128),
    reason = identity(input.reason, 500);
  if (
    !warningViolations.includes(
      input.violation as (typeof warningViolations)[number],
    )
  )
    throw new ApiError("VALIDATION_FAILED", 422);
  if (
    !(input.expiresAt instanceof Date) &&
    (typeof input.expiresAt !== "string" ||
      !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,3})?(?:Z|[+-]\d{2}:\d{2})$/.test(
        input.expiresAt,
      ))
  )
    throw new ApiError("VALIDATION_FAILED", 422);
  const expiresAt = new Date(input.expiresAt);
  if (!Number.isFinite(expiresAt.getTime()))
    throw new ApiError("VALIDATION_FAILED", 422);
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    await authorize(client);
    await lockAccount(client, accountId);
    // Account-first ordering matches restore/erasure; the operation lock also serializes cross-account key reuse.
    await client.query(
      "SELECT pg_advisory_xact_lock(hashtextextended('safety:warning:'||$1,0))",
      [operationId],
    );
    const {
      rows: [existing],
    } = await client.query<WarningRecord>(
      "SELECT * FROM account_strikes WHERE operation_id=$1::uuid",
      [operationId],
    );
    if (existing) {
      const {
        rows: [event],
      } = await client.query<{ reason: string }>(
        "SELECT reason FROM safety_action_events WHERE strike_id=$1::uuid AND action='ISSUED' ORDER BY created_at,id LIMIT 1",
        [existing.id],
      );
      if (
        existing.account_id !== accountId ||
        existing.call_id !== callId ||
        existing.issuer !== actor ||
        existing.violation !== input.violation ||
        existing.expires_at.getTime() !== expiresAt.getTime() ||
        event?.reason !== reason
      )
        throw new ApiError("STRIKE_OPERATION_CONFLICT", 409);
      await client.query("COMMIT");
      return existing;
    }
    const {
      rows: [time],
    } = await client.query<{ now: Date }>("SELECT clock_timestamp() AS now");
    if (
      expiresAt.getTime() <= time.now.getTime() ||
      expiresAt.getTime() > time.now.getTime() + 366 * 86_400_000
    )
      throw new ApiError("VALIDATION_FAILED", 422);
    const {
      rows: [call],
    } = await client.query<{
      state: string;
      caller_id: string;
      host_id: string;
    }>("SELECT state,caller_id,host_id FROM call_sessions WHERE id=$1::uuid", [
      callId,
    ]);
    if (!call || ![call.caller_id, call.host_id].includes(accountId))
      throw new ApiError("CALL_NOT_FOUND", 404);
    if (call.state !== "ENDED") throw new ApiError("CALL_NOT_ENDED", 409);
    const {
      rows: [warning],
    } = await client.query<WarningRecord>(
      `INSERT INTO account_strikes(id,account_id,call_id,operation_id,violation,expires_at,issuer)
       VALUES($1::uuid,$2::uuid,$3::uuid,$4::uuid,$5,$6::timestamptz,$7) RETURNING *`,
      [
        randomUUID(),
        accountId,
        callId,
        operationId,
        input.violation,
        expiresAt.toISOString(),
        actor,
      ],
    );
    await client.query(
      "INSERT INTO safety_action_events(strike_id,actor,action,reason) VALUES($1::uuid,$2,'ISSUED',$3)",
      [warning.id, actor, reason],
    );
    await client.query(
      "UPDATE users SET strike_pending=true WHERE id=$1::uuid",
      [accountId],
    );
    await client.query(
      `INSERT INTO system_notices(account_id,event_key,kind,template)
       VALUES($1::uuid,$2,'SAFETY','SAFETY_WARNING') ON CONFLICT DO NOTHING`,
      [accountId, `strike:${warning.id}:ISSUED`],
    );
    await client.query("COMMIT");
    return warning;
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

/** Reversal preserves the original warning and appends immutable operator evidence. */
export async function reverseWarning(
  pool: Pool,
  input: ReverseWarningInput,
): Promise<WarningRecord> {
  const strikeId = uuid(input.strikeId),
    actor = identity(input.actor, 128),
    reason = identity(input.reason, 500);
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    await authorize(client);
    const {
      rows: [target],
    } = await client.query<{ account_id: string }>(
      "SELECT account_id FROM account_strikes WHERE id=$1::uuid",
      [strikeId],
    );
    if (!target) throw new ApiError("STRIKE_NOT_FOUND", 404);
    await lockAccount(client, target.account_id);
    const {
      rows: [warning],
    } = await client.query<WarningRecord>(
      "SELECT * FROM account_strikes WHERE id=$1::uuid FOR UPDATE",
      [strikeId],
    );
    if (warning.reversed_at) {
      const {
        rows: [event],
      } = await client.query<{ actor: string; reason: string }>(
        "SELECT actor,reason FROM safety_action_events WHERE strike_id=$1::uuid AND action='REVERSED' ORDER BY created_at,id LIMIT 1",
        [strikeId],
      );
      if (event?.actor !== actor || event.reason !== reason)
        throw new ApiError("STRIKE_OPERATION_CONFLICT", 409);
      await client.query("COMMIT");
      return warning;
    }
    const {
      rows: [saved],
    } = await client.query<WarningRecord>(
      "UPDATE account_strikes SET reversed_at=clock_timestamp() WHERE id=$1::uuid RETURNING *",
      [strikeId],
    );
    await client.query(
      "INSERT INTO safety_action_events(strike_id,actor,action,reason) VALUES($1::uuid,$2,'REVERSED',$3)",
      [strikeId, actor, reason],
    );
    await client.query(
      `UPDATE users SET strike_pending=EXISTS(SELECT 1 FROM account_strikes
       WHERE account_id=$1::uuid AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp())
       WHERE id=$1::uuid`,
      [warning.account_id],
    );
    await client.query(
      `INSERT INTO system_notices(account_id,event_key,kind,template)
       VALUES($1::uuid,$2,'SAFETY','SAFETY_REVERSED') ON CONFLICT DO NOTHING`,
      [warning.account_id, `strike:${strikeId}:REVERSED`],
    );
    await client.query("COMMIT");
    return saved;
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}
