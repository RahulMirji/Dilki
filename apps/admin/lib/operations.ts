import type { AdminCapability } from "./types";

export interface PageResult<T> {
  items: T[];
  next_cursor: string | null;
  server_time?: string;
  total?: number;
}
export interface Applicant {
  id: string;
  public_id: string;
  nickname: string | null;
  role: string;
  account_status: string;
}
export interface PayoutMethod {
  id: string;
  version: number;
  kyc_revision: number;
  type: string;
  masked_account: string;
  state: string;
  verification: string;
}
export interface FinancialKycItem {
  account_id: string;
  revision: number;
  status: string;
  submitted_at: string | null;
  applicant: Applicant;
  account_status: string;
  method: PayoutMethod | null;
  reviewed_at: string | null;
  reviewer_name: string | null;
}
export interface KycDocument {
  id: string;
  revision: number;
  content_type: "image/webp";
  read_path: string | null;
  state: "AVAILABLE" | "UNAVAILABLE";
}
export interface FinancialKyc extends FinancialKycItem {
  identity: { name: string; pan: string } | null;
  pan_masked: string | null;
  reason: string | null;
  documents: KycDocument[];
  allowed_actions: string[];
  block_reasons: string[];
  document_manifest: {
    token: string;
    total: number;
    limit: number;
    available: boolean;
  };
}
export interface FinancialEvent {
  id: string;
  action: string;
  actor: string;
  actor_name: string | null;
  reason: string;
  created_at: string;
  kyc_revision: number | null;
  method_version: number | null;
  public_reason_code: string | null;
}
export interface Withdrawal {
  id: string;
  account_id: string;
  applicant: Applicant;
  account_status: string;
  realm: "TEST";
  amount_paise: string;
  net_paise: string;
  fee_paise: string;
  tds_paise: string;
  gst_paise: string;
  provider_fees_paise: string;
  provider_tax_paise: string;
  status: string;
  funds_status: string;
  destination: {
    method_type: string;
    masked_account: string;
    method_id: string;
    version: number;
  };
  payout_mode: string;
  provider_id: string | null;
  provider_status: string | null;
  utr: string | null;
  failure_code: string | null;
  uncertain: boolean;
  attempts: number;
  accepted_at: string;
  updated_at: string;
  completed_at: string | null;
  next_withdrawal_at: string;
  attention: boolean;
  attention_reasons: string[];
  allowed_actions: string[];
  block_reasons: string[];
  active_operation_id?: string | null;
}
export interface WithdrawalDetail extends Withdrawal {
  hold: { amount_paise: string; state: string } | null;
  journals: {
    id: string;
    source: string;
    source_id: string;
    created_at: string;
  }[];
}
export interface ReconcileOperation {
  id: string;
  withdrawal_id: string;
  request_key: string;
  state: string;
  outcome: string | null;
  attempts: number;
  accepted_at: string;
  updated_at: string;
  completed_at: string | null;
  next_attempt_at: string | null;
  deadline_at: string;
}
export interface UserItem {
  id: string;
  public_id: string;
  nickname: string | null;
  role: string;
  status: string;
  created_at: string;
  phone_masked: string | null;
  verification_status: string | null;
  admin_revision: string;
  has_paid: boolean | null;
  last_seen_at: string | null;
}
export interface UserCohort {
  key: "TODAY" | "YESTERDAY" | "LAST_3_DAYS" | "LAST_7_DAYS" | "ALL";
  from: string | null;
  to: string | null;
  registered: number;
  normal_users: number;
  hosts: number;
  paid: number | null;
  unpaid: number | null;
  recharged_paise: string | null;
}
export interface UserInsights {
  daily: {
    day: string;
    from: string;
    to: string;
    registered: number;
    paid: number | null;
    unpaid: number | null;
  }[];
  periods: UserCohort[];
  payment_realm: "TEST";
  can_view_payments: boolean;
  server_time: string;
}
export interface UserPaymentSummary {
  realm: "TEST";
  successful_count: number;
  total_paise: string;
  first_paid_at: string | null;
  last_paid_at: string | null;
  pending_count: number;
  failed_count: number;
  review_count: number;
}
export interface UserPurchase {
  id: string;
  realm: "TEST";
  created_at: string;
  fulfilled_at: string | null;
  bundle_name: string;
  amount_paise: string;
  state: string;
}
export interface UserDetail {
  user: UserItem & {
    onboarding_step: string;
    gender: string | null;
    state: string | null;
    languages: string[];
    restriction: {
      reason: string | null;
      reference_id: string | null;
      restricted_at: string | null;
      suspended_until: string | null;
    } | null;
  };
  deletion: {
    id: string;
    origin: "USER" | "ADMIN";
    delete_at: string;
    blocked_reason: string | null;
    completed_at: string | null;
    restored_at: string | null;
    can_cancel: boolean;
  } | null;
  active_calls: number;
  active_sessions: number;
  activity: {
    total_calls: number;
    completed_calls: number;
    messages_sent: number;
  };
  allowed_actions: string[];
  server_time: string;
}
export type UserAction =
  | "SUSPEND"
  | "RESUME"
  | "BAN"
  | "UNBAN"
  | "FORCE_LOGOUT"
  | "SCHEDULE_DELETION"
  | "CANCEL_DELETION";
export interface UserReceipt {
  operation_id: string;
  request_key: string;
  account_id: string;
  action: string;
  status: string;
  revision: string;
  completed_at: string;
  revoked_sessions: number;
  call_termination_pending: boolean;
  warning_id?: string;
}
export interface UserCall {
  id: string;
  created_at: string;
  kind: string;
  status: string;
  peer_id: string;
  connected_at: string | null;
  ended_at: string | null;
  end_reason: string | null;
  billing_mode: string;
}
export interface UserWarning {
  id: string;
  created_at: string;
  call_id: string;
  violation: string;
  level: string;
  consequence: string;
  expires_at: string;
  acknowledged_at: string | null;
  reversed_at: string | null;
}
export interface UserSession {
  id: string;
  created_at: string;
  expires_at: string;
  revoked_at: string | null;
  platform: string;
  app_version: string;
  last_seen_at: string | null;
}
export interface UserEvent {
  id: string;
  created_at: string;
  action: string;
  actor_name: string | null;
  operation_id: string | null;
  reason_code: string | null;
  private_note: string | null;
  before_status: string | null;
  after_status: string | null;
}
export interface UserFinancialSummary {
  payments: UserPaymentSummary;
  accounts: {
    realm: string;
    kind: string;
    unit: string;
    balance: string;
    reserved: string;
    frozen: boolean;
  }[];
  pending_withdrawals: number;
  server_time: string;
}
export interface OperationResult<T> {
  operation?: T;
  error?: string;
  code?: string;
  uncertain?: boolean;
}

/** Paise are strings at the API boundary. Never round a financial value through Number. */
export function inr(value: string | null | undefined): string {
  if (value == null || !/^-?\d+$/.test(value)) return "—";
  const paise = BigInt(value),
    absolute = paise < 0n ? -paise : paise;
  return `${paise < 0n ? "−" : ""}₹${new Intl.NumberFormat("en-IN").format(absolute / 100n)}.${(absolute % 100n).toString().padStart(2, "0")}`;
}
export const uuid = (value: string) =>
  /^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(value);
export function label(value: string | null | undefined): string {
  if (!value) return "—";
  return value
    .toLowerCase()
    .replaceAll("_", " ")
    .replace(/^./, (letter) => letter.toUpperCase());
}
export function filteredQuery(
  params: Record<string, string | undefined>,
  allowed: string[],
): string {
  const query = new URLSearchParams();
  for (const key of allowed)
    if (params[key])
      query.set(key, params[key]!.slice(0, key === "cursor" ? 1601 : 351));
  return query.toString();
}
export function capabilityForRead(path: string): AdminCapability | null {
  if (/^\/payouts\/kyc(?:\?.*)?$/.test(path)) return "kyc_review";
  if (/^\/payouts\/withdrawals(?:\?.*)?$/.test(path)) return "payout_review";
  if (/^\/payouts\/withdrawals\/operations\/[a-f0-9-]{36}$/.test(path))
    return "payout_review";
  if (
    /^\/payouts\/withdrawals\/[a-f0-9-]{36}(?:\/events(?:\?.*)?|\/reconcile-requests\/by-key\/[a-f0-9-]{36})?$/.test(
      path,
    )
  )
    return "payout_review";
  if (/^\/users(?:\?.*)?$/.test(path)) return "users_read";
  if (path === "/users/insights") return "users_read";
  if (
    /^\/users\/[a-f0-9-]{36}\/(?:purchases|financial-summary)(?:\?.*)?$/.test(
      path,
    )
  )
    return "finance_read";
  if (
    /^\/users\/[a-f0-9-]{36}(?:\/(?:calls|warnings|sessions|events)(?:\?.*)?|\/operations\/(?:by-key\/)?[a-f0-9-]{36})?$/.test(
      path,
    )
  )
    return "users_read";
  return null;
}
