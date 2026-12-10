import { authorizedApi, requireCapability } from "@/lib/api";
import {
  filteredQuery,
  type PageResult,
  type UserItem,
} from "@/lib/operations";
import { AccessIssue } from "@/components/access-issue";
import { UsersQueue } from "@/components/users-queue";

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
    "from",
    "to",
    "cursor",
    "limit",
  ]);
  try {
    await requireCapability("users_read");
    if (params.query && /^[+\d\s()-]{8,}$/.test(params.query))
      return (
        <p className="notice warning">
          Use private phone lookup rather than a number in the search URL.{" "}
          <a href="./users">Open Users</a>
        </p>
      );
    return (
      <UsersQueue
        initial={await authorizedApi<PageResult<UserItem>>(
          "users_read",
          `/users?${query}`,
        )}
        query={query}
      />
    );
  } catch (error) {
    return <AccessIssue error={error} />;
  }
}
