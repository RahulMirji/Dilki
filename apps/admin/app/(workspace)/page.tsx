import { AdminApiError, adminApi, getDashboard, getProfile } from "@/lib/api";
import { App1, type OperationsSummary } from "@/components/ui/app-1";
import { UserInsightsPanel } from "@/components/user-insights";
import type { UserInsights } from "@/lib/operations";

export default async function OverviewPage() {
  const [summary, admin] = await Promise.all([getDashboard(), getProfile()]);
  let operations: OperationsSummary | null = null;
  let userInsights;
  if (admin.capabilities.users_read) {
    try {
      userInsights = (
        <UserInsightsPanel
          initial={await adminApi<UserInsights>("/users/insights")}
        />
      );
    } catch (error) {
      if (
        !(error instanceof AdminApiError) ||
        ![403, 503].includes(error.status)
      )
        throw error;
      userInsights = (
        <p className="notice warning">
          Registration insights are unavailable. Refresh to retry.
        </p>
      );
    }
  }
  if (admin.capabilities.kyc_review || admin.capabilities.payout_review) {
    // Keep authorized workspace links available when an optional queue count is unavailable.
    try {
      operations = await adminApi<OperationsSummary>("/payouts/summary");
    } catch (error) {
      if (
        !(error instanceof AdminApiError) ||
        ![403, 503].includes(error.status)
      )
        throw error;
    }
  }
  return (
    <App1
      admin={admin}
      summary={summary}
      operations={operations}
      userInsights={userInsights}
    />
  );
}
