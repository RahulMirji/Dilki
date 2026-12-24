import { Inject, Injectable, Optional } from "@nestjs/common";
import { WalletService } from "../../wallet/application/wallet.service.js";
import { isUUID } from "class-validator";
import { Environment } from "../../../platform/config/environment.js";

/** Free chat is an explicit local/test capability, never a production pricing fallback. */
@Injectable()
export class ChatConfig {
  private readonly freeEnabled: boolean;
  readonly accounts: Set<string>;
  constructor(@Inject(Environment) env: Environment,
    @Optional() @Inject(WalletService) private readonly wallet?: WalletService) {
    this.freeEnabled = env.values.LOCAL_CHAT_ENABLED === "true";
    this.accounts = new Set(
      (env.values.LOCAL_CHAT_ACCOUNT_IDS ?? "")
        .split(",")
        .map((x) => x.trim().toLowerCase())
        .filter(Boolean),
    );
    if (this.freeEnabled && !["local", "test"].includes(env.appEnv))
      throw new Error("Free chat requires APP_ENV local/test");
    if (
      [...this.accounts].some((id) => !isUUID(id)) ||
      (this.freeEnabled && !this.accounts.size)
    )
      throw new Error(
        "Free chat requires an explicit LOCAL_CHAT_ACCOUNT_IDS allowlist",
      );
  }
  get enabled() { return this.freeEnabled || this.wallet?.enabled === true; }
  allows(id: string) {
    return (this.freeEnabled && this.accounts.has(id.toLowerCase())) || this.wallet?.admits(id) === true;
  }
  samePool(a: string, b: string) {
    return this.allows(a) && this.allows(b) &&
      (this.wallet?.admits(a) === true) === (this.wallet?.admits(b) === true);
  }
  /** null selects the public TEST paid pool; thread ownership still bounds every query. */
  peers(id: string): string[] | null {
    if (this.wallet?.allTestAccounts && this.wallet.admits(id)) return null;
    return [...new Set([...this.accounts, ...(this.wallet?.accounts ?? [])])].filter(peer => this.samePool(id, peer));
  }
}
