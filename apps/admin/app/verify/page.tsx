import { redirect } from "next/navigation";
import { pendingChallenge } from "@/lib/api";
import { Brand, Icon } from "@/components/icons";
import { VerifyForm } from "@/components/auth-form";

export const metadata = { title: "Check your email" };
export default async function VerifyPage() {
  const challenge = await pendingChallenge();
  if (!challenge || Date.parse(challenge.expires_at) <= Date.now())
    redirect("/login?expired=1");
  return (
    <main className="auth-page">
      <div className="auth-brand">
        <Brand />
        <span className="workspace-label">Admin workspace</span>
      </div>
      <section className="auth-card">
        <h1>Verify your email</h1>
        <p className="auth-intro">
          Enter the 6-digit code sent to <strong>{challenge.email_hint}</strong>
          .<br />
          It is valid for five minutes.
        </p>
        <VerifyForm
          resendAt={challenge.resend_at}
          expiresAt={challenge.expires_at}
          serverTime={Date.now()}
        />
      </section>
      <p className="auth-footer">
        <Icon name="lock" width="15" height="15" />
        Keep your verification code private
      </p>
    </main>
  );
}
