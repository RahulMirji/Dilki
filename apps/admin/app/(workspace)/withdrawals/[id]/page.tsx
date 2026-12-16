import { notFound } from "next/navigation";
import { authorizedApi, requireCapability } from "@/lib/api";
import {
  filteredQuery,
  type FinancialEvent,
  type PageResult,
  type WithdrawalDetail,
  uuid,
} from "@/lib/operations";
import { AccessIssue } from "@/components/access-issue";
import { WithdrawalConsole } from "@/components/withdrawal-detail";

export const metadata = { title: "Withdrawal detail" };
export default async function WithdrawalPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  const { id } = await params;
  if (!uuid(id)) notFound();
  const search = await searchParams;
  const returnQuery = filteredQuery(
    Object.fromEntries(new URLSearchParams(search.return ?? "")),
    [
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
    ],
  );
  try {
    const admin = await requireCapability("payout_review");
    const [record, events] = await Promise.all([
      authorizedApi<WithdrawalDetail>(
        "payout_review",
        `/payouts/withdrawals/${id}`,
      ),
      authorizedApi<PageResult<FinancialEvent>>(
        "payout_review",
        `/payouts/withdrawals/${id}/events${search.events_cursor ? `?cursor=${encodeURIComponent(search.events_cursor)}` : ""}`,
      ),
    ]);
    return (
      <WithdrawalConsole
        key={`${admin.id}:${id}`}
        initial={record}
        initialEvents={events}
        adminId={admin.id}
        canViewUsers={admin.capabilities.users_read}
        returnQuery={returnQuery}
        eventsCursor={search.events_cursor}
      />
    );
  } catch (error) {
    return <AccessIssue error={error} />;
  }
}
