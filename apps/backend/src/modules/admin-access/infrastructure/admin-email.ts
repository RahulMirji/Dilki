import { Inject, Injectable } from "@nestjs/common";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

@Injectable()
export class AdminEmail {
  constructor(@Inject(Environment) private readonly env: Environment) {}
  async send(email: string, code: string, deliveryId: string): Promise<void> {
    const key = this.env.values.RESEND_API_KEY;
    const from = this.env.values.ADMIN_EMAIL_FROM;
    if (!key || !from) throw new ApiError("ADMIN_EMAIL_UNAVAILABLE", 503);
    try {
      const response = await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${key}`,
          "Content-Type": "application/json",
          "Idempotency-Key": `admin-otp/${deliveryId}`,
        },
        body: JSON.stringify({
          from,
          to: [email],
          subject: "Your Dilki admin verification code",
          text: `${code} is your Dilki admin verification code. It expires in 5 minutes.\n\nDo not share this code. If you did not try to sign in, secure your admin password.`,
        }),
        signal: AbortSignal.timeout(5000),
      });
      if (!response.ok) throw new Error("Delivery rejected");
    } catch {
      // Provider responses and native errors can contain credentials or the code.
      throw new ApiError("ADMIN_EMAIL_UNAVAILABLE", 503, null, 60);
    }
  }
}
