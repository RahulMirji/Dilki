import { Inject, Injectable, Optional } from "@nestjs/common";
import { WalletService } from "../../wallet/application/wallet.service.js";
import { isUUID } from "class-validator";
import { readFileSync } from "node:fs";
import { Environment } from "../../../platform/config/environment.js";

@Injectable()
export class CallConfig {
  readonly enabled: boolean;
  readonly pushEnabled: boolean;
  readonly accounts: Set<string>;
  readonly rtc?: {
    apiUrl: string;
    publicUrl: string;
    apiKey: string;
    apiSecret: string;
  };
  constructor(@Inject(Environment) env: Environment,
    @Optional() @Inject(WalletService) private readonly wallet?: WalletService) {
    this.pushEnabled = env.values.CALL_PUSH_ENABLED === "true";
    this.enabled = env.values.LOCAL_VOICE_CALLS_ENABLED === "true";
    this.accounts = new Set(
      (env.values.LOCAL_VOICE_ACCOUNT_IDS ?? "")
        .split(",")
        .map((v) => v.trim().toLowerCase())
        .filter(Boolean),
    );
    if (this.enabled && !["local", "test"].includes(env.appEnv))
      throw new Error("Non-billable voice calls require APP_ENV local/test");
    if ([...this.accounts].some((id) => !isUUID(id)))
      throw new Error("Invalid LOCAL_VOICE_ACCOUNT_IDS");
    if (this.enabled) {
      if (!this.accounts.size)
        throw new Error(
          "Local voice calls require an explicit account allowlist",
        );
    }
    // Disabling admission must not remove credentials needed to drain existing rooms.
    // Retain this path until all old calls and cleanup tombstones have drained.
    if (this.enabled || env.values.LOCAL_VOICE_RTC_CONFIG_PATH?.trim()) {
      this.rtc = JSON.parse(
        readFileSync(env.path("LOCAL_VOICE_RTC_CONFIG_PATH"), "utf8"),
      );
      if (
        !this.rtc?.apiKey ||
        !this.rtc.apiSecret ||
        !["http:", "https:"].includes(new URL(this.rtc.apiUrl).protocol) ||
        !["ws:", "wss:"].includes(new URL(this.rtc.publicUrl).protocol)
      )
        throw new Error("Invalid local voice RTC configuration");
    }
  }
  samePool(a: string, b: string) {
    return this.allows(a) && this.allows(b) && (this.wallet?.admits(a) === true) === (this.wallet?.admits(b) === true);
  }
  allows(userId: string) {
    return (this.enabled && this.accounts.has(userId.toLowerCase())) ||
      (Boolean(this.rtc) && this.wallet?.admits(userId) === true);
  }
}
