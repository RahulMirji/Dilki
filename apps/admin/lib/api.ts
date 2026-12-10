import "server-only";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { cache } from "react";
import {
  type AdminCapability,
  type AdminProfile,
  type Challenge,
  type Dashboard,
} from "./types";

export const sessionCookie =
  process.env.NODE_ENV === "production" ? "__Host-dilki_admin" : "dilki_admin";
export const challengeCookie =
  process.env.NODE_ENV === "production"
    ? "__Host-dilki_admin_pending"
    : "dilki_admin_pending";
export const cookieOptions = {
  httpOnly: true,
  secure: process.env.NODE_ENV === "production",
  sameSite: "strict" as const,
  path: "/",
};

export class AdminApiError extends Error {
  constructor(
    readonly code: string,
    readonly status: number,
    readonly retryAfter?: number,
  ) {
    super(code);
  }
}
export function backendUrl(path: string) {
  const origin = new URL(process.env.ADMIN_API_URL || "http://127.0.0.1:8080");
  if (
    origin.username ||
    origin.password ||
    origin.search ||
    origin.hash ||
    !["http:", "https:"].includes(origin.protocol)
  )
    throw new Error("Invalid ADMIN_API_URL");
  return new URL(`/admin/v1${path}`, origin);
}
export async function backend<T>(
  path: string,
  token?: string,
  body?: object,
): Promise<T> {
  let response: Response;
  try {
    response = await fetch(backendUrl(path), {
      method: body === undefined ? "GET" : "POST",
      cache: "no-store",
      headers: {
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
        ...(body ? { "Content-Type": "application/json" } : {}),
      },
      ...(body ? { body: JSON.stringify(body) } : {}),
      signal: AbortSignal.timeout(10_000),
    });
  } catch {
    throw new AdminApiError("ADMIN_UNAVAILABLE", 503);
  }
  if (!response.ok) {
    const failure = await response.json().catch(() => null);
    throw new AdminApiError(
      failure?.error?.code ?? "ADMIN_UNAVAILABLE",
      response.status,
      failure?.error?.retry_after ?? undefined,
    );
  }
  return response.json() as Promise<T>;
}
export async function adminApi<T>(path: string, body?: object) {
  const token = (await cookies()).get(sessionCookie)?.value;
  if (!token) redirect("/login");
  try {
    return await backend<T>(path, token, body);
  } catch (error) {
    if (error instanceof AdminApiError && error.status === 401)
      redirect("/login?expired=1");
    throw error;
  }
}
export const getProfile = cache(() => adminApi<AdminProfile>("/me"));
export const getDashboard = cache(() => adminApi<Dashboard>("/dashboard"));
export async function requireCapability(capability: AdminCapability) {
  const profile = await getProfile();
  if (profile.capabilities?.[capability] !== true)
    throw new AdminApiError("ADMIN_FORBIDDEN", 403);
  return profile;
}
export async function authorizedApi<T>(
  capability: AdminCapability,
  path: string,
  body?: object,
) {
  await requireCapability(capability);
  return adminApi<T>(path, body);
}
export async function pendingChallenge(): Promise<Challenge | null> {
  try {
    const raw = (await cookies()).get(challengeCookie)?.value;
    if (!raw) return null;
    const value = JSON.parse(raw) as Challenge;
    if (
      !/^[a-f0-9]{64}$/.test(value.challenge_token) ||
      !Number.isFinite(Date.parse(value.expires_at))
    )
      return null;
    return value;
  } catch {
    return null;
  }
}
export function errorMessage(error: unknown): string {
  if (!(error instanceof AdminApiError))
    return "Something went wrong. Please try again.";
  const messages: Record<string, string> = {
    ADMIN_CREDENTIALS_INVALID: "Your email or password is incorrect.",
    ADMIN_OTP_INVALID: "That code is incorrect. Please try again.",
    ADMIN_CHALLENGE_EXPIRED:
      "This sign-in code has expired. Sign in again to request a new one.",
    ADMIN_EMAIL_UNAVAILABLE:
      "We could not send your code. Please try again in a minute.",
    ADMIN_VERIFICATION_ALREADY_DECIDED:
      "This application has already been reviewed. Refresh to see the decision.",
    ADMIN_ACCOUNT_RESTRICTED:
      "This account is restricted and cannot be approved.",
    ADMIN_DECISION_INVALID:
      "Choose a reason before rejecting this application.",
    VALIDATION_FAILED: "Check the fields and try again.",
    ADMIN_FORBIDDEN: "Your account does not have access to this operation.",
    ADMIN_PAYOUT_REVIEW_FORBIDDEN:
      "Your account no longer has financial review access.",
    ADMIN_USERS_FORBIDDEN: "Your account no longer has Users access.",
    ADMIN_USER_NOT_FOUND: "This account was not found.",
    ADMIN_USER_CONFLICT:
      "This account changed. Refresh its details before making another decision.",
    ADMIN_ACTION_UNAVAILABLE:
      "This action is unavailable for the current account state. Refresh its details.",
    ADMIN_OPERATION_CONFLICT:
      "This request key belongs to a different action. Recover the original request first.",
    ADMIN_OPERATION_KEY_CONFLICT:
      "This request key belongs to a different reconciliation. Recover the original request first.",
    ADMIN_RECONCILE_UNAVAILABLE:
      "Reconciliation is unavailable for this transfer. Refresh its details.",
    KYC_NOT_IN_REVIEW:
      "This submission has already changed or been reviewed. Refresh the record.",
    KYC_REVISION_CONFLICT:
      "The submission changed. Refresh before reviewing the new revision.",
    PAYOUT_METHOD_CHANGED:
      "The payout destination changed. Refresh the current revision.",
    PAYOUT_METHOD_UNVERIFIED: "The payout method is not ready for approval.",
    ADMIN_RATE_LIMITED: `Too many attempts. Try again in ${Math.max(1, Math.ceil((error.retryAfter ?? 60) / 60))} minute(s).`,
  };
  return (
    messages[error.code] ??
    "The workspace is temporarily unavailable. Please try again."
  );
}
