import { Inject, Injectable } from "@nestjs/common";
import { createHmac, timingSafeEqual } from "node:crypto";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

export interface GatewayOrder {
  id: string;
  amount: number;
  currency: string;
  receipt: string;
  status: string;
}

export interface GatewayPayment {
  id: string;
  order_id: string;
  amount: number;
  currency: string;
  status: string;
  captured: boolean;
  amount_refunded: number;
  refund_status: string | null;
  method: string | null;
}

export class WalletGatewayError extends ApiError {
  constructor(readonly outcome: "REJECTED" | "UNCERTAIN") {
    super("PAYMENT_PROVIDER_UNAVAILABLE", 503, null, 5);
  }
}

/** Replace this boundary in tests; financial persistence and locks remain real. */
export interface WalletGateway {
  readonly ready: boolean;
  readonly publicKey: string;
  createOrder(
    amount: number,
    currency: string,
    receipt: string,
  ): Promise<GatewayOrder>;
  findOrder(receipt: string): Promise<GatewayOrder | null>;
  getPayment(id: string): Promise<GatewayPayment>;
  getOrderPayments(id: string): Promise<GatewayPayment[]>;
  capturePayment(
    id: string,
    amount: number,
    currency: string,
  ): Promise<GatewayPayment>;
  verifySignature(
    orderId: string,
    paymentId: string,
    signature: string,
  ): boolean;
  verifyWebhook(body: Buffer, signature: string): boolean;
}

function object(value: unknown): Record<string, unknown> {
  if (!value || typeof value !== "object" || Array.isArray(value))
    throw new WalletGatewayError("UNCERTAIN");
  return value as Record<string, unknown>;
}

function amount(value: unknown): number {
  if (!Number.isSafeInteger(value) || (value as number) < 0)
    throw new WalletGatewayError("UNCERTAIN");
  return value as number;
}

function order(value: unknown): GatewayOrder {
  const row = object(value);
  if (
    typeof row.id !== "string" ||
    !/^order_[A-Za-z0-9]+$/.test(row.id) ||
    typeof row.receipt !== "string" ||
    typeof row.currency !== "string" ||
    typeof row.status !== "string"
  )
    throw new WalletGatewayError("UNCERTAIN");
  return {
    id: row.id,
    amount: amount(row.amount),
    currency: row.currency,
    receipt: row.receipt,
    status: row.status,
  };
}

function payment(value: unknown): GatewayPayment {
  const row = object(value);
  if (
    typeof row.id !== "string" ||
    !/^pay_[A-Za-z0-9]+$/.test(row.id) ||
    typeof row.order_id !== "string" ||
    !/^order_[A-Za-z0-9]+$/.test(row.order_id) ||
    typeof row.currency !== "string" ||
    typeof row.status !== "string" ||
    typeof row.captured !== "boolean"
  )
    throw new WalletGatewayError("UNCERTAIN");
  return {
    id: row.id,
    order_id: row.order_id,
    amount: amount(row.amount),
    currency: row.currency,
    status: row.status,
    captured: row.captured,
    amount_refunded: amount(row.amount_refunded),
    refund_status:
      typeof row.refund_status === "string" ? row.refund_status : null,
    method: typeof row.method === "string" ? row.method : null,
  };
}

function matchesHmac(
  secret: string,
  body: string | Buffer,
  signature: string,
): boolean {
  if (!/^[a-fA-F0-9]{64}$/.test(signature)) return false;
  const expected = createHmac("sha256", secret).update(body).digest();
  return timingSafeEqual(expected, Buffer.from(signature, "hex"));
}

/** Fixed HTTPS endpoint and test credentials prevent this development slice creating live charges. */
@Injectable()
export class RazorpayGateway implements WalletGateway {
  constructor(@Inject(Environment) private readonly env: Environment) {}

  get ready(): boolean {
    return (
      ["local", "test"].includes(this.env.appEnv) &&
      /^rzp_test_[A-Za-z0-9]+$/.test(this.env.values.RAZORPAY_KEY_ID ?? "") &&
      Boolean(this.env.values.RAZORPAY_KEY_SECRET?.trim())
    );
  }

  get publicKey(): string {
    this.assertReady();
    return this.env.values.RAZORPAY_KEY_ID!;
  }

  private assertReady() {
    if (!this.ready)
      throw new ApiError("PAYMENT_TEST_CONFIGURATION_REQUIRED", 503);
  }

  private async request(path: string, body?: object): Promise<unknown> {
    this.assertReady();
    try {
      const response = await fetch(`https://api.razorpay.com/v1/${path}`, {
        method: body === undefined ? "GET" : "POST",
        headers: {
          authorization: `Basic ${Buffer.from(`${this.env.values.RAZORPAY_KEY_ID}:${this.env.values.RAZORPAY_KEY_SECRET}`).toString("base64")}`,
          "content-type": "application/json",
        },
        ...(body === undefined ? {} : { body: JSON.stringify(body) }),
        signal: AbortSignal.timeout(7000),
        redirect: "error",
      });
      if (!response.ok) {
        await response.body?.cancel();
        throw new WalletGatewayError(
          response.status >= 500 ||
          response.status === 408 ||
          response.status === 429
            ? "UNCERTAIN"
            : "REJECTED",
        );
      }
      const text = await response.text();
      if (text.length > 1_000_000) throw new WalletGatewayError("UNCERTAIN");
      return JSON.parse(text) as unknown;
    } catch (error) {
      if (error instanceof WalletGatewayError) throw error;
      throw new WalletGatewayError("UNCERTAIN");
    }
  }

  async createOrder(
    value: number,
    currency: string,
    receipt: string,
  ): Promise<GatewayOrder> {
    if (
      !Number.isSafeInteger(value) ||
      value <= 0 ||
      currency !== "INR" ||
      !/^[A-Za-z0-9_-]{1,40}$/.test(receipt)
    )
      throw new ApiError("PAYMENT_ORDER_INVALID", 422);
    return order(
      await this.request("orders", {
        amount: value,
        currency,
        receipt,
        partial_payment: false,
      }),
    );
  }

  async findOrder(receipt: string): Promise<GatewayOrder | null> {
    if (!/^[A-Za-z0-9_-]{1,40}$/.test(receipt))
      throw new ApiError("PAYMENT_ORDER_INVALID");
    const result = object(
      await this.request(
        `orders?receipt=${encodeURIComponent(receipt)}&count=100`,
      ),
    );
    if (!Array.isArray(result.items)) throw new WalletGatewayError("UNCERTAIN");
    const matches = result.items
      .map(order)
      .filter((candidate) => candidate.receipt === receipt);
    if (matches.length > 1)
      throw new ApiError("PAYMENT_ORDER_REVIEW_REQUIRED", 409);
    return matches[0] ?? null;
  }

  async getPayment(id: string): Promise<GatewayPayment> {
    if (!/^pay_[A-Za-z0-9]+$/.test(id))
      throw new ApiError("PAYMENT_EVIDENCE_INVALID");
    return payment(await this.request(`payments/${encodeURIComponent(id)}`));
  }

  async getOrderPayments(id: string): Promise<GatewayPayment[]> {
    if (!/^order_[A-Za-z0-9]+$/.test(id))
      throw new ApiError("PAYMENT_EVIDENCE_INVALID");
    const result = object(
      await this.request(`orders/${encodeURIComponent(id)}/payments`),
    );
    if (!Array.isArray(result.items)) throw new WalletGatewayError("UNCERTAIN");
    return result.items.map(payment);
  }

  async capturePayment(
    id: string,
    value: number,
    currency: string,
  ): Promise<GatewayPayment> {
    if (
      !/^pay_[A-Za-z0-9]+$/.test(id) ||
      !Number.isSafeInteger(value) ||
      value <= 0 ||
      currency !== "INR"
    )
      throw new ApiError("PAYMENT_EVIDENCE_INVALID");
    return payment(
      await this.request(`payments/${encodeURIComponent(id)}/capture`, {
        amount: value,
        currency,
      }),
    );
  }

  verifySignature(
    orderId: string,
    paymentId: string,
    signature: string,
  ): boolean {
    this.assertReady();
    return matchesHmac(
      this.env.values.RAZORPAY_KEY_SECRET!,
      `${orderId}|${paymentId}`,
      signature,
    );
  }

  verifyWebhook(body: Buffer, signature: string): boolean {
    this.assertReady();
    const secret = this.env.values.RAZORPAY_WEBHOOK_SECRET;
    if (!secret?.trim())
      throw new ApiError("PAYMENT_WEBHOOK_UNCONFIGURED", 503);
    return matchesHmac(secret, body, signature);
  }
}
