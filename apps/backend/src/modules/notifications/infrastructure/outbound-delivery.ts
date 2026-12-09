import { Inject, Injectable } from "@nestjs/common";
import { Environment } from "../../../platform/config/environment.js";

export class OutboundFailure extends Error {
  constructor(
    readonly code: string,
    readonly retryable = false,
    readonly ambiguous = false,
  ) {
    super(code);
  }
}
type Email = {
  to: string;
  subject: string;
  text: string;
  attachment?: { filename: string; content: string };
};

/** Capture is explicit and local-only. It never reports a network delivery. */
@Injectable()
export class OutboundDelivery {
  readonly captured = new Map<
    string,
    { channel: "EMAIL" | "SMS"; destination: string; body: unknown }
  >();
  constructor(@Inject(Environment) private readonly env: Environment) {
    if (
      !["disabled", "capture", "provider"].includes(
        env.values.OUTBOUND_DELIVERY_MODE || "disabled",
      )
    )
      throw new Error("Invalid OUTBOUND_DELIVERY_MODE");
    if (
      env.values.OUTBOUND_DELIVERY_MODE === "capture" &&
      !["local", "test"].includes(env.appEnv)
    )
      throw new Error("Capture delivery requires local or test environment");
  }
  get capture() {
    return this.env.values.OUTBOUND_DELIVERY_MODE === "capture";
  }
  assertEmail() {
    if (
      !this.capture &&
      (this.env.values.OUTBOUND_DELIVERY_MODE !== "provider" ||
        !this.env.values.RESEND_API_KEY ||
        !this.env.values.RECEIPT_EMAIL_FROM)
    )
      throw new OutboundFailure("RECEIPT_EMAIL_UNAVAILABLE");
  }
  async email(message: Email, key: string): Promise<string> {
    this.assertEmail();
    if (this.capture) {
      this.captured.set(key, {
        channel: "EMAIL",
        destination: message.to,
        body: message,
      });
      return `capture:${key}`;
    }
    return this.request(
      "https://api.resend.com/emails",
      this.env.required("RESEND_API_KEY"),
      key,
      {
        from: this.env.required("RECEIPT_EMAIL_FROM"),
        to: [message.to],
        subject: message.subject,
        text: message.text,
        ...(message.attachment ? { attachments: [message.attachment] } : {}),
      },
    );
  }
  async sms(phone: string, deleteAt: string, key: string): Promise<string> {
    if (this.capture) {
      this.captured.set(key, {
        channel: "SMS",
        destination: phone,
        body: { delete_at: deleteAt },
      });
      return `capture:${key}`;
    }
    const values = this.env.values,
      url = values.TRANSACTIONAL_SMS_URL;
    if (
      values.OUTBOUND_DELIVERY_MODE !== "provider" ||
      !url ||
      !values.TRANSACTIONAL_SMS_KEY ||
      !values.DELETION_SMS_TEMPLATE_ID ||
      !values.TRANSACTIONAL_SMS_ENTITY_ID
    )
      throw new OutboundFailure("DELETION_SMS_UNAVAILABLE");
    if (
      !URL.canParse(url) ||
      new URL(url).protocol !== "https:" ||
      new URL(url).username ||
      new URL(url).password
    )
      throw new OutboundFailure("DELETION_SMS_UNAVAILABLE");
    // Approved transactional gateway contract; never use the login OTP endpoint/template.
    return this.request(url, values.TRANSACTIONAL_SMS_KEY, key, {
      to: phone,
      template_id: values.DELETION_SMS_TEMPLATE_ID,
      entity_id: values.TRANSACTIONAL_SMS_ENTITY_ID,
      purpose: "ACCOUNT_DELETION_REMINDER",
      variables: { delete_at: deleteAt },
    });
  }
  private async request(
    url: string,
    key: string,
    id: string,
    body: unknown,
  ): Promise<string> {
    try {
      const response = await fetch(url, {
        method: "POST",
        redirect: "error",
        signal: AbortSignal.timeout(5000),
        headers: {
          Authorization: `Bearer ${key}`,
          "Content-Type": "application/json",
          "Idempotency-Key": id,
        },
        body: JSON.stringify(body),
      });
      if (response.status === 429)
        throw new OutboundFailure("OUTBOUND_RATE_LIMITED", true);
      if (response.status >= 500)
        throw new OutboundFailure("OUTBOUND_PROVIDER_UNCERTAIN", true, true);
      if (!response.ok) throw new OutboundFailure("OUTBOUND_REJECTED");
      const payload = (await response.json()) as { id?: unknown };
      if (
        typeof payload.id !== "string" ||
        !payload.id ||
        payload.id.length > 200
      )
        throw new OutboundFailure("OUTBOUND_PROVIDER_UNCERTAIN", true, true);
      return payload.id;
    } catch (error) {
      // Native errors and provider responses can contain credentials, phone numbers or codes.
      if (error instanceof OutboundFailure) throw error;
      throw new OutboundFailure("OUTBOUND_PROVIDER_UNCERTAIN", true, true);
    }
  }
}
