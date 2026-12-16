import { notFound } from "next/navigation";
import { authorizedApi, requireCapability } from "@/lib/api";
import {
  type UserDetail,
  type UserFinancialSummary,
  filteredQuery,
  uuid,
} from "@/lib/operations";
import { AccessIssue } from "@/components/access-issue";
import { UserConsole, type UserTabRows } from "@/components/user-detail";

export const metadata = { title: "User account" };
export default async function UserPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  const { id } = await params;
  if (!uuid(id)) notFound();
  const search = await searchParams;
  const tab = [
    "overview",
    "calls",
    "warnings",
    "sessions",
    "events",
    "financial",
    "purchases",
  ].includes(search.tab ?? "")
    ? search.tab!
    : "overview";
  const returnQuery = filteredQuery(
    Object.fromEntries(new URLSearchParams(search.return ?? "")),
    ["query", "role", "status", "payment", "from", "to", "cursor", "limit"],
  );
  try {
    const admin = await requireCapability("users_read");
    const record = await authorizedApi<UserDetail>(
      "users_read",
      `/users/${id}`,
    );
    let rows: UserTabRows | undefined,
      financial: UserFinancialSummary | undefined;
    if (["calls", "warnings", "sessions", "events", "purchases"].includes(tab))
      rows = await authorizedApi<UserTabRows>(
        tab === "purchases" ? "finance_read" : "users_read",
        `/users/${id}/${tab}${search.cursor ? `?cursor=${encodeURIComponent(search.cursor)}` : ""}`,
      );
    if (tab === "financial")
      financial = await authorizedApi<UserFinancialSummary>(
        "finance_read",
        `/users/${id}/financial-summary`,
      );
    return (
      <UserConsole
        key={`${admin.id}:${id}`}
        initial={record}
        admin={admin}
        tab={tab}
        rows={rows}
        financial={financial}
        returnQuery={returnQuery}
        cursor={search.cursor}
      />
    );
  } catch (error) {
    return <AccessIssue error={error} />;
  }
}
