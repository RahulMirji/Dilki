import { Inject, Injectable } from "@nestjs/common";
import { createHash, createHmac, timingSafeEqual } from "node:crypto";
import { isUUID } from "class-validator";
import { Environment } from "../../../platform/config/environment.js";
import { Database } from "../../../platform/database/prisma.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

export type PayoutMode = "disabled" | "simulation" | "razorpayx_test";
export type PayoutRail = "IMPS" | "NEFT" | "RTGS" | "UPI";
export type FundAccountType = "BANK" | "UPI";
export interface PayoutEntity {
  id: string;
  fundAccountId: string;
  amountPaise: number;
  currency: "INR";
  status: string;
  reference: string;
  utr: string | null;
  feesPaise: number;
  taxPaise: number;
}
export interface CreateContactInput {
  reference: string;
  name: string;
}
export interface CreateFundAccountInput {
  reference: string;
  contactId: string;
  type: FundAccountType;
  holderName: string;
  accountNumber?: string;
  ifsc?: string;
  upiId?: string;
}
export interface CreatePayoutInput {
  key: string;
  reference: string;
  fundAccountId: string;
  amountPaise: number;
  mode: PayoutRail;
  sourceAccount?: string;
}

type FailureCode =
  | "PAYOUT_PROVIDER_UNAVAILABLE"
  | "PAYOUT_PROVIDER_REQUEST_CONFLICT"
  | "PAYOUT_PROVIDER_INPUT_INVALID";
export class PayoutGatewayFailure extends ApiError {
  constructor(
    readonly outcome: "REJECTED" | "UNCERTAIN",
    readonly retryable = false,
    code: FailureCode = "PAYOUT_PROVIDER_UNAVAILABLE",
  ) {
    super(
      code,
      code === "PAYOUT_PROVIDER_REQUEST_CONFLICT"
        ? 409
        : code === "PAYOUT_PROVIDER_INPUT_INVALID"
          ? 422
          : 503,
      null,
      retryable ? 5 : null,
    );
  }
}

type SimulatedRow = {
  id: string;
  kind: string;
  request_hash: string;
  payload: Record<string, unknown>;
};
const statuses = new Set([
  "queued",
  "pending",
  "rejected",
  "processing",
  "processed",
  "cancelled",
  "reversed",
  "failed",
]);
const providerId = (value: unknown, prefix: string) =>
  typeof value === "string" &&
  new RegExp(`^${prefix}_[A-Za-z0-9]{1,80}$`).test(value);
const digest = (value: string) =>
  createHash("sha256").update(value).digest("hex");
const invalid = () =>
  new PayoutGatewayFailure("REJECTED", false, "PAYOUT_PROVIDER_INPUT_INVALID");
function object(value: unknown): Record<string, unknown> {
  if (!value || typeof value !== "object" || Array.isArray(value))
    throw new PayoutGatewayFailure("UNCERTAIN", true);
  return value as Record<string, unknown>;
}
function integer(value: unknown, minimum = 0): number {
  if (!Number.isSafeInteger(value) || (value as number) < minimum)
    throw new PayoutGatewayFailure("UNCERTAIN", true);
  return value as number;
}
function reference(value: string) {
  if (typeof value !== "string" || !/^[A-Za-z0-9_-]{1,40}$/.test(value))
    throw invalid();
  return value;
}
export function payoutHolderNameValid(value: string, maximum = 50) {
  return (
    typeof value === "string" &&
    value.length >= 3 &&
    value.length <= maximum &&
    value === value.trim() &&
    /^[A-Za-z0-9 .’'()/_-]+$/.test(value) &&
    /[A-Za-z0-9.]$/.test(value)
  );
}
function name(value: string, maximum: number) {
  if (!payoutHolderNameValid(value, maximum)) throw invalid();
  return value;
}
function entity(value: unknown, simulated = false): PayoutEntity {
  const row = object(value);
  const id = row.id,
    fund = simulated ? row.fundAccountId : row.fund_account_id;
  const ref = simulated ? row.reference : row.reference_id;
  if (
    (!simulated && row.entity !== "payout") ||
    !providerId(id, "pout") ||
    !providerId(fund, "fa") ||
    row.currency !== "INR" ||
    typeof row.status !== "string" ||
    !statuses.has(row.status) ||
    typeof ref !== "string" ||
    !ref ||
    ref.length > 40 ||
    !(
      row.utr === null ||
      (typeof row.utr === "string" &&
        row.utr.length > 0 &&
        row.utr.length <= 100)
    )
  )
    throw new PayoutGatewayFailure("UNCERTAIN", true);
  return {
    id: id as string,
    fundAccountId: fund as string,
    amountPaise: integer(simulated ? row.amountPaise : row.amount, 100),
    currency: "INR",
    status: row.status,
    reference: ref,
    utr: row.utr as string | null,
    feesPaise: integer((simulated ? row.feesPaise : row.fees) ?? 0),
    taxPaise: integer((simulated ? row.taxPaise : row.tax) ?? 0),
  };
}

/** Test-only disbursements. Merchant collection credentials and live payout modes are never used here. */
@Injectable()
export class RazorpayXGateway {
  readonly mode: PayoutMode;
  private readonly accounts: Set<string>;
  private readonly upi: boolean;
  readonly bankModes: PayoutRail[];
  constructor(
    @Inject(Environment) private readonly env: Environment,
    @Inject(Database) private readonly db: Database,
  ) {
    const configured = env.values.PAYOUTS_MODE || "disabled";
    if (!["disabled", "simulation", "razorpayx_test"].includes(configured))
      throw new Error("Invalid PAYOUTS_MODE");
    this.mode = configured as PayoutMode;
    if (
      env.values.PAYOUTS_DISPATCH_ENABLED &&
      !["true", "false"].includes(env.values.PAYOUTS_DISPATCH_ENABLED)
    )
      throw new Error("Invalid PAYOUTS_DISPATCH_ENABLED");
    this.bankModes = (env.values.RAZORPAYX_BANK_MODES || "IMPS,NEFT")
      .split(",")
      .map((x) => x.trim()) as PayoutRail[];
    if (
      !this.bankModes.length ||
      new Set(this.bankModes).size !== this.bankModes.length ||
      this.bankModes.some((x) => !["IMPS", "NEFT", "RTGS"].includes(x))
    )
      throw new Error("Invalid RAZORPAYX_BANK_MODES");
    if (this.mode !== "disabled" && !["local", "test"].includes(env.appEnv))
      throw new Error("Test payouts require local/test environment");
    const key = env.values.RAZORPAYX_KEY_ID;
    if (key && !/^rzp_test_[A-Za-z0-9]+$/.test(key))
      throw new Error("RazorpayX requires test credentials");
    if (
      env.values.RAZORPAYX_UPI_ENABLED &&
      !["true", "false"].includes(env.values.RAZORPAYX_UPI_ENABLED)
    )
      throw new Error("Invalid RAZORPAYX_UPI_ENABLED");
    this.upi = env.values.RAZORPAYX_UPI_ENABLED === "true";
    this.accounts = new Set(
      (env.values.PAYOUTS_ACCOUNT_IDS || "")
        .split(",")
        .map((value) => value.trim().toLowerCase())
        .filter(Boolean),
    );
    if ([...this.accounts].some((value) => !isUUID(value)))
      throw new Error("Invalid PAYOUTS_ACCOUNT_IDS");
  }
  get merchantId(): string | null {
    return this.env.values.RAZORPAYX_MERCHANT_ID?.trim() || null;
  }
  get sourceAccount(): string {
    return this.mode === "simulation"
      ? "SIMULATION"
      : (this.env.values.RAZORPAYX_SOURCE_ACCOUNT?.trim() ?? "");
  }
  /** Provider objects cannot cross the simulation/provider boundary when test setup changes. */
  fundAccountUsable(id: string | null): boolean {
    if (!id || !providerId(id, "fa") || this.mode === "disabled") return false;
    const simulated = /^fa_sim[a-f0-9]{24}$/.test(id);
    return this.mode === "simulation" ? simulated : !simulated;
  }
  contactUsable(id: string | null): boolean {
    if (!id || !providerId(id, "cont") || this.mode === "disabled") return false;
    const simulated = /^cont_sim[a-f0-9]{24}$/.test(id);
    return this.mode === "simulation" ? simulated : !simulated;
  }
  get supportedTypes(): FundAccountType[] {
    return this.upi ? ["BANK", "UPI"] : ["BANK"];
  }
  private get testEnvironment(): boolean {
    const key = this.env.values.RAZORPAYX_KEY_ID;
    return (
      ["local", "test"].includes(this.env.appEnv) &&
      (!key || /^rzp_test_[A-Za-z0-9]+$/.test(key))
    );
  }
  private get readCredentialsReady(): boolean {
    return (
      this.testEnvironment &&
      /^rzp_test_[A-Za-z0-9]+$/.test(this.env.values.RAZORPAYX_KEY_ID || "") &&
      Boolean(this.env.values.RAZORPAYX_KEY_SECRET?.trim())
    );
  }
  get ready(): boolean {
    if (!this.testEnvironment) return false;
    if (this.mode === "simulation") return true;
    return (
      this.mode === "razorpayx_test" &&
      /^rzp_test_[A-Za-z0-9]+$/.test(this.env.values.RAZORPAYX_KEY_ID || "") &&
      Boolean(this.env.values.RAZORPAYX_KEY_SECRET?.trim()) &&
      /^[A-Za-z0-9_-]{3,64}$/.test(
        this.env.values.RAZORPAYX_SOURCE_ACCOUNT || "",
      ) &&
      Boolean(this.env.values.RAZORPAYX_WEBHOOK_SECRET?.trim()) &&
      Boolean(this.merchantId)
    );
  }
  admits(accountId: string): boolean {
    return (
      this.ready &&
      typeof accountId === "string" &&
      (this.accounts.has(accountId.toLowerCase()) ||
        (this.env.publicTestAccess === true && this.mode === "razorpayx_test" && isUUID(accountId)))
    );
  }
  private assertReady() {
    if (!this.ready) throw new PayoutGatewayFailure("REJECTED");
  }
  private async safe<T>(run: () => Promise<T>, admission = true): Promise<T> {
    if (admission) this.assertReady();
    else if (!this.testEnvironment) throw new PayoutGatewayFailure("REJECTED");
    try {
      return await run();
    } catch (error) {
      // Never retain native/database errors: their messages can contain credentials or destination data.
      if (error instanceof PayoutGatewayFailure) throw error;
      throw new PayoutGatewayFailure("UNCERTAIN", true);
    }
  }
  private async request(
    path: string,
    body?: object,
    key?: string,
  ): Promise<unknown> {
    const response = await fetch(`https://api.razorpay.com/v1/${path}`, {
      method: body ? "POST" : "GET",
      redirect: "error",
      signal: AbortSignal.timeout(5000),
      headers: {
        Authorization: `Basic ${Buffer.from(`${this.env.values.RAZORPAYX_KEY_ID}:${this.env.values.RAZORPAYX_KEY_SECRET}`).toString("base64")}`,
        "Content-Type": "application/json",
        ...(key ? { "X-Payout-Idempotency": key } : {}),
      },
      ...(body ? { body: JSON.stringify(body) } : {}),
    });
    if (!response.ok) {
      await response.body?.cancel();
      if (
        response.status === 429 ||
        response.status === 408 ||
        response.status >= 500
      )
        throw new PayoutGatewayFailure("UNCERTAIN", true);
      if (
        response.status === 409 ||
        (response.status >= 300 && response.status < 400)
      )
        throw new PayoutGatewayFailure("UNCERTAIN");
      throw new PayoutGatewayFailure("REJECTED");
    }
    const reader = response.body?.getReader();
    if (!reader) throw new PayoutGatewayFailure("UNCERTAIN", true);
    const chunks: Uint8Array[] = [];
    let length = 0;
    try {
      for (;;) {
        const chunk = await reader.read();
        if (chunk.done) break;
        length += chunk.value.length;
        if (length > 65536) {
          await reader.cancel();
          throw new PayoutGatewayFailure("UNCERTAIN", true);
        }
        chunks.push(chunk.value);
      }
    } finally {
      reader.releaseLock();
    }
    return JSON.parse(
      new TextDecoder("utf-8", { fatal: true }).decode(Buffer.concat(chunks)),
    );
  }
  private async store(
    kind: string,
    key: string,
    request: object,
    payload: object,
    id: string,
  ): Promise<SimulatedRow> {
    const hash = createHmac("sha256", this.env.required("OTP_HMAC_KEY"))
      .update(`payout-simulation:${JSON.stringify(request)}`)
      .digest("hex");
    await this.db
      .$executeRaw`INSERT INTO payout_simulated_objects(id,kind,request_key,request_hash,payload)
      VALUES(${id},${kind},${key},${hash},${JSON.stringify(payload)}::jsonb) ON CONFLICT(request_key) DO NOTHING`;
    const [row] = await this.db.$queryRaw<
      SimulatedRow[]
    >`SELECT id,kind,request_hash,payload FROM payout_simulated_objects WHERE request_key=${key}`;
    if (!row || row.kind !== kind || row.id !== id || row.request_hash !== hash)
      throw new PayoutGatewayFailure(
        "REJECTED",
        false,
        "PAYOUT_PROVIDER_REQUEST_CONFLICT",
      );
    return row;
  }
  private async simulated(id: string, kind: string): Promise<SimulatedRow> {
    const [row] = await this.db.$queryRaw<
      SimulatedRow[]
    >`SELECT id,kind,request_hash,payload FROM payout_simulated_objects WHERE id=${id} AND kind=${kind}`;
    if (!row) throw new PayoutGatewayFailure("REJECTED");
    return row;
  }

  async createContact(input: CreateContactInput): Promise<string> {
    return this.safe(async () => {
      if (!isUUID(input.reference)) throw invalid();
      const body = {
        name: name(input.name, 50),
        type: "vendor",
        reference_id: reference(input.reference),
      };
      if (this.mode === "simulation") {
        const id = `cont_sim${digest(input.reference).slice(0, 24)}`;
        return (
          await this.store(
            "CONTACT",
            `contact:${input.reference}`,
            body,
            { reference: input.reference, name: "Synthetic TEST contact" },
            id,
          )
        ).id;
      }
      const row = object(await this.request("contacts", body));
      if (
        !providerId(row.id, "cont") ||
        row.entity !== "contact" ||
        row.reference_id !== input.reference ||
        row.name !== input.name ||
        row.active !== true
      )
        throw new PayoutGatewayFailure("UNCERTAIN", true);
      return row.id as string;
    });
  }
  async createFundAccount(input: CreateFundAccountInput): Promise<string> {
    return this.safe(async () => {
      if (
        !isUUID(input.reference) ||
        !providerId(input.contactId, "cont") ||
        !this.supportedTypes.includes(input.type)
      )
        throw invalid();
      name(input.holderName, 120);
      let body: object, masked: string;
      if (input.type === "BANK") {
        if (
          typeof input.accountNumber !== "string" ||
          !/^[A-Za-z0-9]{5,35}$/.test(input.accountNumber) ||
          typeof input.ifsc !== "string" ||
          !/^[A-Z]{4}0[A-Z0-9]{6}$/.test(input.ifsc) ||
          input.upiId !== undefined
        )
          throw invalid();
        body = {
          contact_id: input.contactId,
          account_type: "bank_account",
          bank_account: {
            name: input.holderName,
            ifsc: input.ifsc,
            account_number: input.accountNumber,
          },
        };
        masked = `****${input.accountNumber.slice(-4)}`;
      } else {
        if (
          typeof input.upiId !== "string" ||
          input.upiId.length < 3 ||
          input.upiId.length > 100 ||
          !/^[A-Za-z0-9.\-]+@[A-Za-z0-9.\-]+$/.test(input.upiId) ||
          input.accountNumber !== undefined ||
          input.ifsc !== undefined
        )
          throw invalid();
        body = {
          contact_id: input.contactId,
          account_type: "vpa",
          vpa: { address: input.upiId },
        };
        masked = `***@${input.upiId.split("@")[1]}`;
      }
      if (this.mode === "simulation") {
        await this.simulated(input.contactId, "CONTACT");
        const id = `fa_sim${digest(input.reference).slice(0, 24)}`;
        return (
          await this.store(
            "FUND_ACCOUNT",
            `fund:${input.reference}`,
            body,
            {
              reference: input.reference,
              contactId: input.contactId,
              type: input.type,
              maskedDestination: masked,
            },
            id,
          )
        ).id;
      }
      const row = object(await this.request("fund_accounts", body));
      if (
        !providerId(row.id, "fa") ||
        row.entity !== "fund_account" ||
        row.contact_id !== input.contactId ||
        row.active !== true ||
        row.account_type !== (input.type === "BANK" ? "bank_account" : "vpa")
      )
        throw new PayoutGatewayFailure("UNCERTAIN", true);
      const details = object(
        input.type === "BANK" ? row.bank_account : row.vpa,
      );
      if (
        input.type === "BANK"
          ? details.account_number !== input.accountNumber ||
            details.ifsc !== input.ifsc ||
            details.name !== input.holderName
          : details.address !== input.upiId
      )
        throw new PayoutGatewayFailure("UNCERTAIN", true);
      return row.id as string;
    });
  }
  async createPayout(input: CreatePayoutInput): Promise<PayoutEntity> {
    return this.safe(async () => {
      if (
        input.sourceAccount !== undefined &&
        input.sourceAccount !== this.sourceAccount
      )
        throw invalid();
      if (
        !isUUID(input.key, "4") ||
        !providerId(input.fundAccountId, "fa") ||
        (this.mode === "razorpayx_test" && !this.fundAccountUsable(input.fundAccountId)) ||
        !Number.isSafeInteger(input.amountPaise) ||
        input.amountPaise < 100 ||
        !["IMPS", "NEFT", "RTGS", "UPI"].includes(input.mode) ||
        (input.mode === "UPI" && !this.upi)
      )
        throw invalid();
      reference(input.reference);
      const body = {
        account_number: input.sourceAccount ?? this.sourceAccount,
        fund_account_id: input.fundAccountId,
        amount: input.amountPaise,
        currency: "INR",
        mode: input.mode,
        purpose: "payout",
        queue_if_low_balance: false,
        reference_id: input.reference,
      };
      if (this.mode === "simulation") {
        const fund = await this.simulated(input.fundAccountId, "FUND_ACCOUNT");
        if ((fund.payload.type === "UPI") !== (input.mode === "UPI"))
          throw invalid();
        const id = `pout_sim${input.key.replaceAll("-", "")}`;
        const payload: PayoutEntity = {
          id,
          fundAccountId: input.fundAccountId,
          amountPaise: input.amountPaise,
          currency: "INR",
          status: "processing",
          reference: input.reference,
          utr: null,
          feesPaise: 0,
          taxPaise: 0,
        };
        return entity(
          (await this.store("PAYOUT", `payout:${input.key}`, body, payload, id))
            .payload,
          true,
        );
      }
      const result = entity(await this.request("payouts", body, input.key));
      if (
        result.amountPaise !== input.amountPaise ||
        result.fundAccountId !== input.fundAccountId ||
        result.reference !== input.reference
      )
        throw new PayoutGatewayFailure("UNCERTAIN");
      return result;
    });
  }
  async fetchPayout(id: string): Promise<PayoutEntity> {
    return this.safe(async () => {
      if (!providerId(id, "pout")) throw invalid();
      let result: PayoutEntity;
      if (/^pout_sim[a-f0-9]{32}$/.test(id))
        result = entity((await this.simulated(id, "PAYOUT")).payload, true);
      else {
        if (!this.readCredentialsReady)
          throw new PayoutGatewayFailure("REJECTED");
        result = entity(
          await this.request(`payouts/${encodeURIComponent(id)}`),
        );
      }
      if (result.id !== id) throw new PayoutGatewayFailure("UNCERTAIN");
      return result;
    }, false);
  }
  verifyWebhook(raw: Buffer, signature: string): boolean {
    const secret = this.env.values.RAZORPAYX_WEBHOOK_SECRET;
    if (
      !this.testEnvironment ||
      !secret?.trim() ||
      !Buffer.isBuffer(raw) ||
      raw.length > 100000 ||
      typeof signature !== "string" ||
      !/^[a-fA-F0-9]{64}$/.test(signature)
    )
      return false;
    return timingSafeEqual(
      createHmac("sha256", secret).update(raw).digest(),
      Buffer.from(signature, "hex"),
    );
  }
  async simulate(id: string, status: string): Promise<PayoutEntity> {
    return this.safe(async () => {
      if (
        this.mode !== "simulation" ||
        !providerId(id, "pout") ||
        !statuses.has(status)
      )
        throw invalid();
      const utr = `SIM${digest(id).slice(0, 20)}`;
      const [row] = await this.db.$queryRaw<
        { payload: Record<string, unknown> }[]
      >`UPDATE payout_simulated_objects
        SET payload=jsonb_set(jsonb_set(payload,'{status}',to_jsonb(${status}::text)),'{utr}',
          CASE WHEN ${status}='processed' THEN to_jsonb(${utr}::text) ELSE payload->'utr' END)
        WHERE id=${id} AND kind='PAYOUT' RETURNING payload`;
      if (!row) throw new PayoutGatewayFailure("REJECTED");
      return entity(row.payload, true);
    });
  }
}
