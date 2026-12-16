import { Inject, Injectable } from "@nestjs/common";
import type { Prisma } from "@prisma/client";
import {
  createHash,
  createHmac,
  randomBytes,
  randomInt,
  randomUUID,
  timingSafeEqual,
} from "node:crypto";
import { Database } from "../../../platform/database/prisma.service.js";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { assertPostOnboardingAccess } from "../../../platform/auth/onboarding-access.js";
import type { SessionRecord, UserRecord } from "../../auth/index.js";
import {
  OutboundDelivery,
  OutboundFailure,
} from "../../notifications/index.js";
import type { ReceiptExportRequest } from "../api/dto/receipt-export.dto.js";

type Principal = { user: UserRecord; session: SessionRecord };
type Receipt = Record<string, string>;
type ExportRow = {
  id: string;
  account_id: string;
  email: string | null;
  request_hash: string;
  state: string;
  provider_id: string | null;
  failure_code: string | null;
  receipt_snapshot: Receipt[];
  created_at: Date;
  attempts: number;
  lease_until: Date | null;
};
type ExportClaim = { lease: string; priorAmbiguous: boolean };
const digest = (s: string) => createHash("sha256").update(s).digest("hex");
const mask = (email: string | null) =>
  email ? email.slice(0, 1) + "***@" + email.split("@")[1] : null;

/** Quotes, codes and destination grants belong to one account/session; payment execution is untouched. */
@Injectable()
export class ReceiptExportsService {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(Environment) private readonly env: Environment,
    @Inject(OutboundDelivery) private readonly delivery: OutboundDelivery,
  ) {}
  private assert(user: UserRecord) {
    assertPostOnboardingAccess(user);
    if (user.role !== "USER" || user.status !== "ACTIVE")
      throw new ApiError("RECEIPT_EXPORT_NOT_ALLOWED", 403);
  }
  private async lock(
    tx: Prisma.TransactionClient,
    user: UserRecord,
    session: SessionRecord,
  ) {
    const [current] = await tx.$queryRaw<
      { status: string }[]
    >`SELECT status FROM users WHERE id=${user.id}::uuid FOR UPDATE`;
    if (current?.status !== "ACTIVE")
      throw new ApiError("ACCOUNT_RESTRICTED", 403);
    const [valid] = await tx.$queryRaw<
      { id: string }[]
    >`SELECT id FROM sessions WHERE id=${session.id}::uuid AND user_id=${user.id}::uuid AND device_id=${session.device_id}::uuid AND revoked_at IS NULL AND expires_at>clock_timestamp()`;
    if (!valid) throw new ApiError("AUTH_UNAUTHENTICATED", 401);
  }
  private codeHash(id: string, code: string) {
    return createHmac("sha256", this.env.required("OTP_HMAC_KEY"))
      .update(`receipt-email:${id}:${code}`)
      .digest("hex");
  }
  async challenge({ user, session }: Principal, destination: string) {
    this.assert(user);
    try {
      this.delivery.assertEmail();
    } catch {
      throw new ApiError("RECEIPT_EMAIL_UNAVAILABLE", 503);
    }
    const email = destination.trim().toLowerCase(),
      id = randomUUID(),
      code = String(randomInt(1_000_000)).padStart(6, "0"),
      hash = digest(email);
    await this.db.$transaction(async (tx) => {
      await this.lock(tx, user, session);
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtextextended(${`receipt-device:${session.device_id}`},0))`;
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtextextended(${`receipt-email:${hash}`},0))`;
      const [budget] = await tx.$queryRaw<
        {
          cooldown: boolean;
          account: bigint;
          destination: bigint;
          device: bigint;
        }[]
      >`SELECT
        EXISTS(SELECT 1 FROM receipt_email_challenges WHERE account_id=${user.id}::uuid AND created_at>clock_timestamp()-interval '60 seconds') cooldown,
        count(*) FILTER(WHERE account_id=${user.id}::uuid) account,count(*) FILTER(WHERE email_hash=${hash}) destination,
        count(*) FILTER(WHERE device_id=${session.device_id}::uuid) device FROM receipt_email_challenges WHERE created_at>clock_timestamp()-interval '1 hour'`;
      if (
        budget.cooldown ||
        budget.account >= 5n ||
        budget.destination >= 5n ||
        budget.device >= 5n
      )
        throw new ApiError("RECEIPT_EMAIL_RATE_LIMITED", 429, null, 60);
      await tx.$executeRaw`UPDATE receipt_email_challenges SET expires_at=clock_timestamp(),grant_expires_at=clock_timestamp() WHERE account_id=${user.id}::uuid AND session_id=${session.id}::uuid AND consumed_at IS NULL`;
      await tx.$executeRaw`INSERT INTO receipt_email_challenges(id,account_id,session_id,device_id,email,email_hash,code_hash,expires_at)
        VALUES(${id}::uuid,${user.id}::uuid,${session.id}::uuid,${session.device_id}::uuid,${email},${hash},${this.codeHash(id, code)},clock_timestamp()+interval '10 minutes')`;
    });
    try {
      await this.delivery.email(
        {
          to: email,
          subject: "Verify your Dilki receipt destination",
          text: `${code} is your receipt email verification code. It expires in 10 minutes. Do not share it. If you did not request this, ignore this email.`,
        },
        `receipt-code/${id}`,
      );
      await this.db
        .$executeRaw`UPDATE receipt_email_challenges SET sent_at=clock_timestamp() WHERE id=${id}::uuid`;
    } catch {
      throw new ApiError("RECEIPT_EMAIL_UNAVAILABLE", 503, null, 60);
    }
    return {
      challenge_id: id,
      masked_destination: mask(email)!,
      resend_after_seconds: 60,
      expires_in_seconds: 600,
    };
  }
  async verify({ user, session }: Principal, id: string, code: string) {
    this.assert(user);
    const grant = randomBytes(32).toString("base64url");
    const result = await this.db.$transaction(async (tx) => {
      await this.lock(tx, user, session);
      const [row] = await tx.$queryRaw<
        {
          code_hash: string;
          valid: boolean;
          attempts: number;
          verified_at: Date | null;
        }[]
      >`SELECT code_hash,attempts,verified_at,
        expires_at>clock_timestamp() AND sent_at IS NOT NULL AND consumed_at IS NULL valid FROM receipt_email_challenges
        WHERE id=${id}::uuid AND account_id=${user.id}::uuid AND session_id=${session.id}::uuid AND device_id=${session.device_id}::uuid FOR UPDATE`;
      if (!row || !row.valid || row.attempts >= 5 || row.verified_at)
        return false;
      await tx.$executeRaw`UPDATE receipt_email_challenges SET attempts=attempts+1 WHERE id=${id}::uuid`;
      if (
        !timingSafeEqual(
          Buffer.from(row.code_hash),
          Buffer.from(this.codeHash(id, code)),
        )
      )
        return false;
      await tx.$executeRaw`UPDATE receipt_email_challenges SET verified_at=clock_timestamp(),grant_hash=${digest(grant)},grant_expires_at=clock_timestamp()+interval '5 minutes' WHERE id=${id}::uuid`;
      return true;
    });
    if (!result) throw new ApiError("RECEIPT_EMAIL_CODE_INVALID", 422);
    return { destination_grant: grant, expires_in_seconds: 300 };
  }
  private view(row: ExportRow) {
    return {
      export_id: row.id,
      status: row.state,
      masked_destination: mask(row.email),
      failure_code: row.failure_code,
      captured: row.provider_id?.startsWith("capture:") ?? false,
    };
  }
  async status(user: UserRecord, id: string) {
    this.assert(user);
    const [row] = await this.db.$queryRaw<
      ExportRow[]
    >`SELECT * FROM receipt_exports WHERE id=${id}::uuid AND account_id=${user.id}::uuid`;
    if (!row) throw new ApiError("RECEIPT_EXPORT_NOT_FOUND", 404);
    return this.view(row);
  }
  async create(
    { user, session }: Principal,
    body: ReceiptExportRequest,
    key: string,
  ) {
    this.assert(user);
    const hash = digest(
      JSON.stringify({
        grant: digest(body.destination_grant),
        from: body.from ?? null,
        to: body.to ?? null,
      }),
    );
    return this.db.$transaction(async (tx) => {
      await this.lock(tx, user, session);
      const [prior] = await tx.$queryRaw<
        ExportRow[]
      >`SELECT * FROM receipt_exports WHERE account_id=${user.id}::uuid AND idempotency_key=${key}::uuid`;
      if (prior) {
        if (prior.request_hash !== hash)
          throw new ApiError("RECEIPT_EXPORT_CONFLICT", 409);
        return this.view(prior);
      }
      const [grant] = await tx.$queryRaw<
        { id: string; email: string }[]
      >`SELECT id,email FROM receipt_email_challenges
        WHERE account_id=${user.id}::uuid AND session_id=${session.id}::uuid AND device_id=${session.device_id}::uuid AND grant_hash=${digest(body.destination_grant)}
        AND grant_expires_at>clock_timestamp() AND consumed_at IS NULL FOR UPDATE`;
      if (!grant) throw new ApiError("RECEIPT_EMAIL_GRANT_INVALID", 422);
      const [clock] = await tx.$queryRaw<
        { now: Date }[]
      >`SELECT clock_timestamp() now`;
      const end = body.to ? new Date(body.to) : clock.now,
        start = body.from
          ? new Date(body.from)
          : new Date(end.getTime() - 90 * 86400000);
      if (
        !Number.isFinite(start.getTime()) ||
        !Number.isFinite(end.getTime()) ||
        start >= end ||
        end > clock.now ||
        end.getTime() - start.getTime() > 366 * 86400000
      )
        throw new ApiError("RECEIPT_RANGE_INVALID", 422);
      const [budget] = await tx.$queryRaw<
        { n: bigint }[]
      >`SELECT count(*) n FROM receipt_exports WHERE account_id=${user.id}::uuid AND created_at>clock_timestamp()-interval '1 hour'`;
      if (budget.n >= 3n)
        throw new ApiError("RECEIPT_EXPORT_RATE_LIMITED", 429, null, 3600);
      const receipts = await tx.$queryRaw<
        Receipt[]
      >`SELECT o.id::text order_id,o.realm,o.currency,o.amount_paise::text paid_paise,o.bundle_name,
        o.credited_subunits::text credited_subunits,p.subunits_per_diamond::text subunits_per_diamond,
        (o.credited_subunits::numeric/p.subunits_per_diamond)::text credited_diamonds,o.fulfilled_at::text purchased_at
        FROM wallet_purchase_orders o JOIN wallet_pricing_versions p ON p.id=o.pricing_version_id
        WHERE o.user_id=${user.id}::uuid AND o.state='SUCCEEDED' AND o.fulfilled_at>=${start} AND o.fulfilled_at<${end}
        ORDER BY o.fulfilled_at,o.id LIMIT 1001`;
      if (receipts.length > 1000)
        throw new ApiError("RECEIPT_RANGE_TOO_LARGE", 422);
      const id = randomUUID(),
        snapshot = JSON.stringify(receipts);
      if (Buffer.byteLength(snapshot) > 400000)
        throw new ApiError("RECEIPT_RANGE_TOO_LARGE", 422);
      await tx.$executeRaw`UPDATE receipt_email_challenges SET consumed_at=clock_timestamp() WHERE id=${grant.id}::uuid`;
      const [row] = await tx.$queryRaw<
        ExportRow[]
      >`INSERT INTO receipt_exports(id,account_id,idempotency_key,request_hash,email,range_start,range_end,receipt_snapshot,state)
        VALUES(${id}::uuid,${user.id}::uuid,${key}::uuid,${hash},${grant.email},${start},${end},${snapshot}::jsonb,${receipts.length ? "QUEUED" : "EMPTY"}) RETURNING *`;
      return this.view(row);
    });
  }
  async run() {
    const rows = await this.db.$queryRaw<
      { id: string; account_id: string }[]
    >`SELECT id,account_id FROM receipt_exports WHERE state IN('QUEUED','PROCESSING')
      AND next_attempt_at<=clock_timestamp() AND (lease_until IS NULL OR lease_until<clock_timestamp()) ORDER BY created_at LIMIT 10`;
    for (const candidate of rows) await this.process(candidate);
    await this.db
      .$executeRaw`DELETE FROM receipt_email_challenges WHERE created_at<clock_timestamp()-interval '1 day'`;
    await this.db
      .$executeRaw`UPDATE receipt_exports SET email=NULL,receipt_snapshot='[]' WHERE created_at<clock_timestamp()-interval '1 day' AND state NOT IN('QUEUED','PROCESSING')`;
  }
  private async process(candidate: { id: string; account_id: string }) {
    const claim = await this.claim(candidate);
    if (!claim) return;
    await this.db.$transaction(
      async (tx) => {
        // Dispatch already owns a durable lease. Wait for account contention and
        // recheck access instead of abandoning the claim until its lease expires.
        const [user] = await tx.$queryRaw<
          { status: string }[]
        >`SELECT status FROM users WHERE id=${candidate.account_id}::uuid FOR UPDATE`;
        if (!user) return;
        const [row] = await tx.$queryRaw<
          ExportRow[]
        >`SELECT * FROM receipt_exports WHERE id=${candidate.id}::uuid AND account_id=${candidate.account_id}::uuid
          AND state='PROCESSING' AND lease_id=${claim.lease}::uuid AND lease_until>clock_timestamp() FOR UPDATE`;
        if (!row) return;
        const [clock] = await tx.$queryRaw<
          { now: Date }[]
        >`SELECT clock_timestamp() now`;
        let state = "ACCEPTED",
          failure: string | null = null,
          provider: string | null = null;
        if (user.status !== "ACTIVE" || !row.email) {
          state = claim.priorAmbiguous ? "REVIEW" : "CANCELLED";
          failure = claim.priorAmbiguous
            ? "AMBIGUOUS/ACCOUNT_NOT_ACTIVE"
            : null;
        } else if (
          clock.now.getTime() - row.created_at.getTime() >
          23 * 3600000
        ) {
          state = "REVIEW";
          failure = "PROVIDER_DEDUPLICATION_WINDOW_EXPIRED";
        } else {
          try {
            provider = await this.delivery.email(
              {
                to: row.email,
                subject: "Your Dilki purchase receipt export",
                text: "Your purchase receipt summary is attached as CSV. TEST rows are test purchases. This is a payment summary, not a tax invoice.",
                attachment: {
                  filename: "dilki-purchase-receipts.csv",
                  content: Buffer.from(
                    receiptCsv(row.receipt_snapshot),
                  ).toString("base64"),
                },
              },
              `receipt-export/${row.id}`,
            );
          } catch (error) {
            const safe =
              error instanceof OutboundFailure
                ? error
                : new OutboundFailure(
                    "OUTBOUND_PROVIDER_UNCERTAIN",
                    false,
                    true,
                  );
            const code = /^[A-Z0-9_]{1,64}$/.test(safe.code)
              ? safe.code
              : "OUTBOUND_PROVIDER_FAILURE";
            const ambiguous = claim.priorAmbiguous || safe.ambiguous;
            failure = ambiguous ? `AMBIGUOUS/${code}` : code;
            state =
              safe.retryable && row.attempts < 5
                ? "QUEUED"
                : ambiguous
                  ? "REVIEW"
                  : "FAILED";
          }
        }
        await this.finish(tx, row, state, failure, provider);
      },
      { maxWait: 1000, timeout: 12000 },
    );
  }

  private async claim(candidate: {
    id: string;
    account_id: string;
  }): Promise<ExportClaim | null> {
    return this.db.$transaction(
      async (tx) => {
        const [user] = await tx.$queryRaw<{ status: string }[]>`
        SELECT status FROM users WHERE id=${candidate.account_id}::uuid FOR UPDATE SKIP LOCKED`;
        if (!user) return null;
        const [row] = await tx.$queryRaw<ExportRow[]>`
        SELECT * FROM receipt_exports WHERE id=${candidate.id}::uuid AND account_id=${candidate.account_id}::uuid
          AND state IN('QUEUED','PROCESSING') AND next_attempt_at<=clock_timestamp()
          AND (lease_until IS NULL OR lease_until<clock_timestamp()) FOR UPDATE SKIP LOCKED`;
        if (!row) return null;
        const priorAmbiguous =
          row.state === "PROCESSING" ||
          row.failure_code?.startsWith("AMBIGUOUS/") === true;
        if (user.status !== "ACTIVE" || !row.email) {
          await this.finish(
            tx,
            row,
            priorAmbiguous ? "REVIEW" : "CANCELLED",
            priorAmbiguous ? "AMBIGUOUS/ACCOUNT_NOT_ACTIVE" : null,
            null,
          );
          return null;
        }
        const [clock] = await tx.$queryRaw<
          { now: Date }[]
        >`SELECT clock_timestamp() now`;
        if (
          clock.now.getTime() - row.created_at.getTime() > 23 * 3600000 ||
          row.attempts >= 5
        ) {
          const state =
            priorAmbiguous || row.attempts < 5 ? "REVIEW" : "FAILED";
          const code =
            row.attempts >= 5
              ? "RETRY_WINDOW_EXHAUSTED"
              : "PROVIDER_DEDUPLICATION_WINDOW_EXPIRED";
          await this.finish(
            tx,
            row,
            state,
            priorAmbiguous ? `AMBIGUOUS/${code}` : code,
            null,
          );
          return null;
        }
        const lease = randomUUID();
        // Commit uncertainty before provider I/O. A crash cannot turn a possibly accepted send into a definite rejection.
        await tx.$executeRaw`UPDATE receipt_exports SET state='PROCESSING',attempts=attempts+1,
        lease_id=${lease}::uuid,lease_until=clock_timestamp()+interval '30 seconds',
        failure_code='AMBIGUOUS/OUTBOUND_PROVIDER_UNCERTAIN',completed_at=NULL WHERE id=${row.id}::uuid`;
        return { lease, priorAmbiguous };
      },
      { maxWait: 1000, timeout: 5000 },
    );
  }

  private async finish(
    tx: Prisma.TransactionClient,
    row: ExportRow,
    state: string,
    failure: string | null,
    provider: string | null,
  ) {
    await tx.$executeRaw`UPDATE receipt_exports SET state=${state},failure_code=${failure},provider_id=${provider},lease_id=NULL,lease_until=NULL,
      next_attempt_at=clock_timestamp()+${Math.min(3600, 60 * 2 ** Math.max(0, row.attempts - 1))}*interval '1 second',
      completed_at=CASE WHEN ${state}='QUEUED' THEN NULL ELSE clock_timestamp() END WHERE id=${row.id}::uuid`;
    // Captures and unknown outcomes must not become notices claiming a real send or rejection.
    if (
      state === "FAILED" ||
      (state === "ACCEPTED" && !provider?.startsWith("capture:"))
    )
      await tx.$executeRaw`INSERT INTO system_notices(account_id,event_key,kind,template)
        VALUES(${row.account_id}::uuid,${`receipt:${row.id}`},'ANNOUNCEMENT',${state === "ACCEPTED" ? "RECEIPT_ACCEPTED" : "RECEIPT_FAILED"}) ON CONFLICT DO NOTHING`;
  }
}

export function receiptCsv(receipts: Receipt[]): string {
  const columns = [
    "order_id",
    "realm",
    "currency",
    "paid_paise",
    "bundle_name",
    "credited_diamonds",
    "credited_subunits",
    "subunits_per_diamond",
    "purchased_at",
  ];
  const cell = (value: string) =>
    '"' +
    (/^[\s]*[=+\-@\t\r]/.test(value) ? "'" + value : value).replaceAll(
      '"',
      '""',
    ) +
    '"';
  return (
    [
      columns.join(","),
      ...receipts.map((row) =>
        columns.map((c) => cell(String(row[c] ?? ""))).join(","),
      ),
    ].join("\r\n") + "\r\n"
  );
}
