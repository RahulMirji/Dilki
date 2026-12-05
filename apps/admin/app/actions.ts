"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { revalidatePath } from "next/cache";
import {
  adminApi,
  AdminApiError,
  backend,
  challengeCookie,
  cookieOptions,
  errorMessage,
  pendingChallenge,
  sessionCookie,
} from "@/lib/api";
import { type Challenge, type FormState } from "@/lib/types";

export async function loginAction(
  _previous: FormState,
  form: FormData,
): Promise<FormState> {
  const email = String(form.get("email") ?? "")
    .trim()
    .toLowerCase();
  const password = String(form.get("password") ?? "");
  if (!email || !password || email.length > 254 || password.length > 256)
    return { error: "Enter your admin email and password." };
  try {
    const challenge = await backend<Challenge>("/auth/login", undefined, {
      email,
      password,
    });
    (await cookies()).set(challengeCookie, JSON.stringify(challenge), {
      ...cookieOptions,
      maxAge: 300,
    });
  } catch (error) {
    return { error: errorMessage(error) };
  }
  redirect("/verify");
}
export async function verifyAction(
  _previous: FormState,
  form: FormData,
): Promise<FormState> {
  const challenge = await pendingChallenge();
  if (!challenge)
    return {
      error: "Your sign-in request expired. Please sign in again.",
      expired: true,
    };
  const token = { challenge_token: challenge.challenge_token };
  try {
    if (form.get("intent") === "resend") {
      const next = await backend<Challenge>(
        "/auth/otp/resend",
        undefined,
        token,
      );
      (await cookies()).set(challengeCookie, JSON.stringify(next), {
        ...cookieOptions,
        maxAge: 300,
      });
      return {
        notice: "A new code has been sent. Use the latest email.",
        resendAt: next.resend_at,
        expiresAt: next.expires_at,
      };
    }
    const code = String(form.get("code") ?? "");
    if (!/^\d{6}$/.test(code))
      return { error: "Enter the six-digit code from your email." };
    const session = await backend<{
      session_token: string;
      expires_at: string;
    }>("/auth/otp/verify", undefined, { ...token, code });
    const jar = await cookies();
    jar.set(sessionCookie, session.session_token, {
      ...cookieOptions,
      expires: new Date(session.expires_at),
    });
    jar.set(challengeCookie, "", { ...cookieOptions, maxAge: 0 });
  } catch (error) {
    return {
      error: errorMessage(error),
      expired: error instanceof AdminApiError && error.status === 410,
      retryAfter: error instanceof AdminApiError ? error.retryAfter : undefined,
    };
  }
  redirect("/");
}
export async function logoutAction(_previous: FormState): Promise<FormState> {
  const jar = await cookies();
  const token = jar.get(sessionCookie)?.value;
  try {
    if (token) await backend("/auth/logout", token, {});
  } catch (error) {
    if (!(error instanceof AdminApiError && error.status === 401))
      return { error: errorMessage(error) };
  }
  jar.set(sessionCookie, "", { ...cookieOptions, maxAge: 0 });
  jar.set(challengeCookie, "", { ...cookieOptions, maxAge: 0 });
  redirect("/login");
}
export async function decideAction(
  id: string,
  _previous: FormState,
  form: FormData,
): Promise<FormState> {
  const decision = String(form.get("decision"));
  if (!["APPROVED", "REJECTED"].includes(decision))
    return { error: "Choose approve or reject." };
  const reason = String(form.get("reason_code") ?? "");
  try {
    await adminApi(`/verifications/${encodeURIComponent(id)}/decision`, {
      decision,
      ...(decision === "REJECTED" ? { reason_code: reason } : {}),
    });
  } catch (error) {
    if (!(error instanceof AdminApiError)) throw error;
    return {
      error: errorMessage(error),
      conflict: error.code === "ADMIN_VERIFICATION_ALREADY_DECIDED",
    };
  }
  revalidatePath("/", "layout");
  redirect(`/kyc?reviewed=${decision.toLowerCase()}`);
}
