import { authorizedApi } from "@/lib/api";
import {
  filteredQuery,
  type PageResult,
  type Withdrawal,
} from "@/lib/operations";
import { AccessIssue } from "@/components/access-issue";
import { WithdrawalsQueue } from "@/components/withdrawals-queue";

export const metadata = { title: "Withdrawals" };
export default async function WithdrawalsPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  const params = await searchParams;
  const query = filteredQuery({ ...params, tab: params.tab || "ATTENTION" }, [
    "tab",
    "status",
    "funds_status",
    "provider_status",
    "account",
    "q",
    "from",
    "to",
    "cursor",
    "limit",
  ]);
  try {
    return (
      <WithdrawalsQueue
        initial={await authorizedApi<PageResult<Withdrawal>>(
          "payout_review",
          `/payouts/withdrawals?${query}`,
        )}
        query={query}
      />
    );
  } catch (error) {
    return <AccessIssue error={error} />;
  }
}
