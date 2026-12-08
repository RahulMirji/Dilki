"use client";

import Link from "next/link";
import { useActionState, useEffect, useRef, useState } from "react";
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
    <form action={action} className="auth-form verification-form">
      <label htmlFor="code">6-digit verification code</label>
      <VerificationCodeInput
        key={state.resendAt ?? resendAt}
        disabled={expired}
        invalid={Boolean(state.error)}
      />
      {state.error && (
        <p className="form-error" id="code-error" role="alert">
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

/** One native input preserves autofill, paste, keyboard editing and form validation. */
function VerificationCodeInput({
  disabled,
  invalid,
}: {
  disabled: boolean;
  invalid: boolean;
}) {
  const input = useRef<HTMLInputElement>(null);
  const [code, setCode] = useState("");
  const [active, setActive] = useState(0);
  const [focused, setFocused] = useState(false);

  useEffect(() => {
    if (!disabled) input.current?.focus();
    setFocused(!disabled && document.activeElement === input.current);
  }, [disabled]);

  return (
    <div
      className="otp-field"
      data-disabled={disabled || undefined}
      data-invalid={invalid || undefined}
    >
      <input
        ref={input}
        className="otp-input"
        id="code"
        name="code"
        type="text"
        inputMode="numeric"
        pattern="[0-9]{6}"
        maxLength={6}
        minLength={6}
        autoComplete="one-time-code"
        aria-invalid={invalid || undefined}
        aria-describedby={invalid ? "code-error" : undefined}
        required
        autoFocus
        disabled={disabled}
        value={code}
        onChange={(event) =>
          setCode(event.target.value.replace(/[^0-9]/g, "").slice(0, 6))
        }
        onPaste={(event) => {
          const digits = event.clipboardData
            .getData("text")
            .replace(/[^0-9]/g, "")
            .slice(0, 6);
          if (!digits) return;
          event.preventDefault();
          setCode(digits);
          requestAnimationFrame(() =>
            input.current?.setSelectionRange(digits.length, digits.length),
          );
        }}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        onSelect={(event) =>
          setActive(
            Math.min(event.currentTarget.selectionStart ?? code.length, 5),
          )
        }
        onPointerDown={(event) => {
          if (disabled) return;
          event.preventDefault();
          const bounds = event.currentTarget.getBoundingClientRect();
          const position = Math.min(
            code.length,
            Math.max(
              0,
              Math.floor((event.clientX - bounds.left) / (bounds.width / 6)),
            ),
          );
          input.current?.focus();
          input.current?.setSelectionRange(
            position,
            Math.min(position + 1, code.length),
          );
          setActive(Math.min(position, 5));
        }}
      />
      <div className="otp-slots" aria-hidden="true">
        {Array.from({ length: 6 }, (_, index) => (
          <span
            className={`otp-slot${focused && active === index ? " active" : ""}`}
            key={index}
          >
            {code[index] ?? ""}
          </span>
        ))}
      </div>
    </div>
  );
}
