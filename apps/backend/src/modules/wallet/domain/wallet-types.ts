export interface WalletPricing {
  billing_policy: "LEGACY_SECONDS" | "WHOLE_DIAMOND_SECONDS";
  messages_per_block: number;
  id: string;
  version: number;
  subunits_per_diamond: bigint;
  voice_subunits_per_minute: bigint;
  video_subunits_per_minute: bigint;
  voice_host_paise_per_minute: bigint;
  video_host_paise_per_minute: bigint;
  message_subunits: bigint;
  message_host_paise: bigint;
  free_messages: number;
  introductions: number;
}
export interface WalletBalance {
  legacy_balance_subunits?: number;
  new_balance_subunits?: number;
  balance_subunits: number;
  reserved_subunits: number;
  spendable_subunits: number;
  subunits_per_diamond: number;
  revision: number;
  frozen: boolean;
}
export interface WalletOrder {
  id: string;
  user_id: string;
  pricing_version_id: string;
  bundle_id: string;
  realm: string;
  idempotency_key: string;
  request_hash: string;
  amount_paise: bigint;
  credited_subunits: bigint;
  currency: string;
  bundle_name: string;
  provider_order_id: string | null;
  provider_payment_id: string | null;
  state: string;
  review_reason?: string | null;
  checkout_expires_at: Date;
  create_started_at: Date | null;
  fulfilled_at: Date | null;
  created_at: Date;
}
