import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { backend, sessionCookie, AdminApiError } from "@/lib/api";
import { Brand, Icon } from "@/components/icons";
import { LoginForm } from "@/components/auth-form";

export const metadata = { title: "Sign in" };
export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ expired?: string }>;
}) {
  const token = (await cookies()).get(sessionCookie)?.value;
  let signedIn = false;
  if (token) {
    try {
      await backend("/me", token);
      signedIn = true;
    } catch (error) {
      if (!(error instanceof AdminApiError)) throw error;
    }
  }
  if (signedIn) redirect("/");
  const params = await searchParams;
  return (
    <main className="auth-page">
      <div className="auth-brand">
        <Brand />
        <span className="workspace-label">Admin workspace</span>
      </div>
      <section className="auth-card">
        <h1>Admin sign in</h1>
        <p className="auth-intro">Enter your email and password to continue.</p>
        <LoginForm expired={params.expired === "1"} />
      </section>
      <p className="auth-footer">
        <Icon name="lock" width="15" height="15" />
        For approved Dilki administrators only
      </p>
    </main>
  );
}
