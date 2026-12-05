"use client";

import Link from "next/link";
import { useActionState, useEffect, useState } from "react";
import { loginAction, verifyAction } from "@/app/actions";
import type { FormState } from "@/lib/types";
import { Icon } from "./icons";

export function LoginForm({ expired }: { expired: boolean }) {
  const [state, action, pending] = useActionState<FormState, FormData>(
    loginAction,
    {},
  );
  return (
    <form action={action} className="auth-form">
      {expired && !state.error && (
        <p className="notice">Your session ended. Please sign in again.</p>
      )}
      <label htmlFor="email">Admin email</label>
      <div className="input-wrap">
        <Icon name="mail" />
        <input
          id="email"
          name="email"
          type="email"
          placeholder="you@example.com"
          autoComplete="username"
          maxLength={254}
          required
          autoFocus
        />
      </div>
      <label htmlFor="password">Password</label>
      <div className="input-wrap">
        <Icon name="lock" />
        <input
          id="password"
          name="password"
          type="password"
          placeholder="Enter your password"
          autoComplete="current-password"
          maxLength={256}
          required
        />
      </div>
      {state.error && (
        <p className="form-error" role="alert">
          {state.error}
        </p>
      )}
      <button className="button primary full" disabled={pending}>
        {pending ? (
          <>
            <span className="spinner" />
            Signing in…
          </>
        ) : (
          "Continue"
        )}
      </button>
      <p className="form-footnote">
        A verification code will be sent to your email.
      </p>
    </form>
  );
}

export function VerifyForm({
  resendAt,
  expiresAt,
  serverTime,
}: {
  resendAt: string;
  expiresAt: string;
  serverTime: number;
}) {
  const [state, action, pending] = useActionState<FormState, FormData>(
    verifyAction,
    {},
  );
  const [offset] = useState(() => serverTime - Date.now());
  const [now, setNow] = useState(serverTime);
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now() + offset), 1000);
    return () => clearInterval(timer);
  }, [offset]);
  const cooldown = Math.max(
    0,
    Math.ceil((Date.parse(state.resendAt ?? resendAt) - now) / 1000),
  );
  const expired =
    state.expired || Date.parse(state.expiresAt ?? expiresAt) <= now;
  return (
    <form action={action} className="auth-form">
      <label htmlFor="code">6-digit verification code</label>
      <input
        className="otp-input"
        id="code"
        name="code"
        type="text"
        inputMode="numeric"
        pattern="[0-9]{6}"
        maxLength={6}
        minLength={6}
        autoComplete="one-time-code"
        placeholder="000000"
        required
        autoFocus
        disabled={expired}
      />
      {state.error && (
        <p className="form-error" role="alert">
          {state.error}
        </p>
      )}
      {state.notice && (
        <p className="notice success" role="status">
          {state.notice}
        </p>
      )}
      {expired && (
        <p className="notice">
          This code has expired. Sign in again to get a new code.
        </p>
      )}
      <button
        className="button primary full"
        name="intent"
        value="verify"
        disabled={pending || expired}
      >
        {pending ? (
          <>
            <span className="spinner" />
            Please wait…
          </>
        ) : (
          "Verify and sign in"
        )}
      </button>
      {!expired && (
        <button
          className="text-button resend"
          name="intent"
          value="resend"
          formNoValidate
          disabled={pending || cooldown > 0}
        >
          {cooldown > 0 ? `Resend code in ${cooldown}s` : "Resend code"}
        </button>
      )}
      <Link className="subtle-link center" href="/login">
        Back to sign in
      </Link>
    </form>
  );
}
