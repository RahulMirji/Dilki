import { Inject, Injectable } from "@nestjs/common";
import {
  createCipheriv,
  createDecipheriv,
  createHash,
  createHmac,
  randomBytes,
} from "node:crypto";
import { Environment } from "../../../platform/config/environment.js";

export const payoutHash = (value: unknown) =>
  createHash("sha256").update(JSON.stringify(value)).digest("hex");

/** Separate financial-data key; no authentication key is repurposed for identity storage. */
@Injectable()
export class PayoutCrypto {
  constructor(@Inject(Environment) private readonly env: Environment) {
    if (env.values.PAYOUTS_MODE && env.values.PAYOUTS_MODE !== "disabled")
      this.key();
  }
  private key() {
    const raw = this.env.values.PAYOUTS_DATA_KEY ?? "";
    if (
      !/^[a-f0-9]{64}$/i.test(raw) ||
      ["OTP_HMAC_KEY", "PHONE_HASH_KEY", "IP_HASH_KEY"].some(
        (k) => raw.toLowerCase() === this.env.values[k]?.toLowerCase(),
      )
    )
      throw new Error(
        "PAYOUTS_DATA_KEY must be a separate 256-bit encryption key",
      );
    return Buffer.from(raw, "hex");
  }
  fingerprint(value: unknown) {
    return createHmac("sha256", this.key())
      .update("dilki:payout:fingerprint:v1:")
      .update(JSON.stringify(value))
      .digest("hex");
  }
  seal(value: unknown) {
    const nonce = randomBytes(12),
      cipher = createCipheriv("aes-256-gcm", this.key(), nonce);
    cipher.setAAD(Buffer.from("dilki:payout:v1"));
    const body = Buffer.concat([
      cipher.update(JSON.stringify(value)),
      cipher.final(),
    ]);
    return [
      "v1",
      nonce.toString("base64url"),
      cipher.getAuthTag().toString("base64url"),
      body.toString("base64url"),
    ].join(":");
  }
  open<T>(value: string): T {
    const [version, nonce, tag, body, extra] = value.split(":");
    if (version !== "v1" || !nonce || !tag || !body || extra)
      throw new Error("Invalid financial ciphertext");
    const cipher = createDecipheriv(
      "aes-256-gcm",
      this.key(),
      Buffer.from(nonce, "base64url"),
    );
    cipher.setAAD(Buffer.from("dilki:payout:v1"));
    cipher.setAuthTag(Buffer.from(tag, "base64url"));
    return JSON.parse(
      Buffer.concat([
        cipher.update(Buffer.from(body, "base64url")),
        cipher.final(),
      ]).toString(),
    ) as T;
  }
}
