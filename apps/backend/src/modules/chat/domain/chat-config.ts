import { Inject, Injectable } from "@nestjs/common";
import { isUUID } from "class-validator";
import { Environment } from "../../../platform/config/environment.js";

/** Free chat is an explicit local/test capability, never a production pricing fallback. */
@Injectable()
export class ChatConfig {
  readonly enabled: boolean;
  readonly accounts: Set<string>;
  constructor(@Inject(Environment) env: Environment) {
    this.enabled = env.values.LOCAL_CHAT_ENABLED === "true";
    this.accounts = new Set(
      (env.values.LOCAL_CHAT_ACCOUNT_IDS ?? "")
        .split(",")
        .map((x) => x.trim().toLowerCase())
        .filter(Boolean),
    );
    if (this.enabled && !["local", "test"].includes(env.appEnv))
      throw new Error("Free chat requires APP_ENV local/test");
    if (
      [...this.accounts].some((id) => !isUUID(id)) ||
      (this.enabled && !this.accounts.size)
    )
      throw new Error(
        "Free chat requires an explicit LOCAL_CHAT_ACCOUNT_IDS allowlist",
      );
  }
  allows(id: string) {
    return this.enabled && this.accounts.has(id.toLowerCase());
  }
}
