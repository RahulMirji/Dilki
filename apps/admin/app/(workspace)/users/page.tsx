import { authorizedApi, requireCapability } from "@/lib/api";
import {
  filteredQuery,
  type PageResult,
  type UserItem,
  type UserInsights,
} from "@/lib/operations";
import { AccessIssue } from "@/components/access-issue";
import { UsersQueue } from "@/components/users-queue";
import { UserInsightsPanel } from "@/components/user-insights";

export const metadata = { title: "Users" };
export default async function UsersPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  const params = await searchParams;
  const query = filteredQuery(params, [
    "query",
    "role",
    "status",
    "payment",
    "from",
    "to",
    "cursor",
    "limit",
  ]);
  try {
    const admin = await requireCapability("users_read");
    if (params.query && /^[+\d\s()-]{8,}$/.test(params.query))
      return (
        <p className="notice warning">
          Use private phone lookup rather than a number in the search URL.{" "}
          <a href="./users">Open Users</a>
        </p>
      );
    const [initial, insights] = await Promise.all([
      authorizedApi<PageResult<UserItem>>("users_read", `/users?${query}`),
      authorizedApi<UserInsights>("users_read", "/users/insights"),
    ]);
    return (
      <>
        <UserInsightsPanel initial={insights} />
        <UsersQueue
          key={query}
          initial={initial}
          query={query}
          canViewPayments={admin.capabilities.finance_read}
        />
      </>
    );
  } catch (error) {
    return <AccessIssue error={error} />;
  }
}
