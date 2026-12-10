export type VerificationStatus = "PENDING" | "APPROVED" | "REJECTED";
export interface AdminProfile {
  id: string;
  name: string;
  email: string;
  avatar_url: string | null;
  capabilities: Record<AdminCapability, boolean>;
}
export type AdminCapability =
  | "kyc_review"
  | "payout_review"
  | "finance_read"
  | "pricing_write"
  | "users_read"
  | "users_manage"
  | "users_delete";
export interface VerificationItem {
  id: string;
  user_id: string;
  public_id: string;
  nickname: string | null;
  language: string;
  status: VerificationStatus;
  submitted_at: string;
  sla_due_at: string;
}
export interface VerificationList {
  items: VerificationItem[];
  next_cursor: string | null;
}
export interface Dashboard {
  pending: number;
  overdue: number;
  approved_today: number;
  rejected_today: number;
  oldest_pending: VerificationItem[];
  server_time: string;
  review_activity: ReviewActivity[];
  recent_decisions: {
    id: string;
    public_id: string;
    nickname: string | null;
    status: "APPROVED" | "REJECTED";
    decided_at: string;
  }[];
}
export interface ReviewActivity {
  day: string;
  submitted: number;
  reviewed: number;
}
export interface VerificationVideo {
  kind: "signed" | "local" | "expired" | "missing";
  url: string | null;
  expires_at: string | null;
  deletion_due_at: string | null;
}
export interface Verification extends VerificationItem {
  server_time: string;
  sentences: string[];
  account_status: string;
  reviewer_id: string | null;
  reviewer_name: string | null;
  reason_code: string | null;
  permanent: boolean;
  decided_at: string | null;
  video: VerificationVideo;
}
export interface Challenge {
  challenge_token: string;
  email_hint: string;
  resend_at: string;
  expires_at: string;
}
export interface FormState {
  error?: string;
  notice?: string;
  expired?: boolean;
  conflict?: boolean;
  resendAt?: string;
  expiresAt?: string;
  retryAfter?: number;
}
export const rejectionReasons: Record<string, string> = {
  POOR_LIGHTING: "Poor lighting",
  SCRIPT_MISMATCH: "Script does not match",
  LIVENESS_FAILED: "Liveness check failed",
  FACE_NOT_VISIBLE: "Face is not clearly visible",
  SUSPECTED_MINOR: "Applicant may be under 18",
  DUPLICATE_ACCOUNT: "Duplicate account",
};
export const languages: Record<string, string> = {
  en: "English",
  hi: "Hindi",
  kn: "Kannada",
  ta: "Tamil",
  te: "Telugu",
};
export const basePath = process.env.NEXT_PUBLIC_ADMIN_BASE_PATH ?? "";
export const route = (path: string) => `${basePath}${path}`;
export function dateTime(value: string) {
  return new Intl.DateTimeFormat("en-IN", {
    timeZone: "Asia/Kolkata",
    day: "numeric",
    month: "short",
    year: "numeric",
    hour: "numeric",
    minute: "2-digit",
  }).format(new Date(value));
}
export function initials(name: string) {
  return name
    .trim()
    .split(/\s+/)
    .slice(0, 2)
    .map((word) => word[0])
    .join("")
    .toUpperCase();
}
