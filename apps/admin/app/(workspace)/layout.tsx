import { getDashboard, getProfile } from "@/lib/api";
import { AdminShell } from "@/components/admin-shell";

export default async function WorkspaceLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const [admin, summary] = await Promise.all([getProfile(), getDashboard()]);
  return (
    <AdminShell admin={admin} initialSummary={summary}>
      {children}
    </AdminShell>
  );
}
