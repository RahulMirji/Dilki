"use client";
import Link from "next/link";
import { useRef, useState } from "react";
import { lookupUsers } from "@/app/(workspace)/users/actions";
import { type PageResult, type UserItem, label } from "@/lib/operations";
import { EmptyState, Pagination, StateBadge, Timestamp } from "./console-ui";
import { ReadStatus, RevokedAccess, useLiveRead } from "./live-read";
import { QueueFilters } from "./queue-filters";

function UsersTable({ items, query }: { items: UserItem[]; query: string }) {
  return (
    <>
      <div className="table-scroll">
        <table aria-label="User directory">
          <thead>
            <tr>
              <th>Account</th>
              <th>Role</th>
              <th>Status</th>
              <th>Phone</th>
              <th>Host verification</th>
              <th>Payment</th>
              <th>Last seen</th>
              <th>Joined</th>
              <th>Details</th>
            </tr>
          </thead>
          <tbody>
            {items.map((user) => (
              <tr key={user.id}>
                <td>
                  <strong>
                    {user.nickname ||
                      (user.status === "DELETED"
                        ? "Deleted account"
                        : "Dilki member")}
                  </strong>
                  <small>{user.public_id}</small>
                </td>
                <td>{label(user.role)}</td>
                <td>
                  <StateBadge value={user.status} />
                </td>
                <td>{user.phone_masked ?? "Erased / unavailable"}</td>
                <td>
                  <StateBadge value={user.verification_status} />
                </td>
                <td>
                  {user.has_paid == null
                    ? "Finance access required"
                    : user.has_paid
                      ? "Paid"
                      : "Not paid yet"}
                </td>
                <td>
                  <Timestamp value={user.last_seen_at} />
                </td>
                <td>
                  <Timestamp value={user.created_at} />
                </td>
                <td>
                  <Link
                    className="text-link"
                    href={`/users/${user.id}?return=${encodeURIComponent(query)}`}
                  >
                    Open account
                  </Link>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {items.length === 0 && (
        <EmptyState title="No matching accounts">
          Try another filter or a private exact phone lookup.
        </EmptyState>
      )}
    </>
  );
}
function PhoneLookup() {
  const [result, setResult] = useState<PageResult<UserItem> | null>(null),
    [error, setError] = useState(""),
    [pending, setPending] = useState(false);
  const form = useRef<HTMLFormElement>(null);
  return (
    <section className="card console-panel console-private-lookup">
      <h2>Private phone lookup</h2>
      <p className="console-muted">
        Exact lookup only. The number is sent privately and is never added to
        the page URL.
      </p>
      <form
        ref={form}
        action={async (data) => {
          setPending(true);
          setError("");
          try {
            const next = await lookupUsers(data);
            setResult(next.result ?? null);
            setError(next.error ?? "");
            form.current?.reset();
          } finally {
            setPending(false);
          }
        }}
      >
        <label>
          Phone number
          <input
            type="tel"
            name="phone"
            autoComplete="off"
            required
            maxLength={20}
            placeholder="+91 9876543210"
          />
        </label>
        <button className="button secondary" disabled={pending}>
          {pending ? "Looking up…" : "Find exact phone"}
        </button>
      </form>
      {error && (
        <p className="form-error" role="alert">
          {error}
        </p>
      )}
      {result && (
        <div className="console-lookup-result">
          <UsersTable items={result.items} query="" />
        </div>
      )}
    </section>
  );
}
export function UsersQueue({
  initial,
  query,
  canViewPayments,
}: {
  initial: PageResult<UserItem>;
  query: string;
  canViewPayments: boolean;
}) {
  const resource = useLiveRead(initial, `/users?${query}`),
    params = new URLSearchParams(query);
  if (resource.denied) return <RevokedAccess />;
  return (
    <>
      <p className="page-description">
        Find normal users and hosts, inspect their account state and take
        explicit audited actions.
        {resource.data.total != null && (
          <>
            {" "}
            {resource.data.total.toLocaleString("en-IN")} matching{" "}
            {resource.data.total === 1 ? "account" : "accounts"}.
          </>
        )}
      </p>
      <QueueFilters path="/users" query={query} blockPhone>
        <label>
          Public ID or nickname
          <input
            name="query"
            maxLength={100}
            defaultValue={params.get("query") ?? ""}
          />
        </label>
        {canViewPayments && (
          <label>
            Payment status
            <select name="payment" defaultValue={params.get("payment") ?? ""}>
              <option value="">All accounts</option>
              <option value="PAID">Paid</option>
              <option value="UNPAID">Not paid yet</option>
            </select>
          </label>
        )}
        <label>
          Role
          <select name="role" defaultValue={params.get("role") ?? ""}>
            <option value="">All roles</option>
            <option value="USER">User</option>
            <option value="HOST">Host</option>
          </select>
        </label>
        <label>
          Account state
          <select name="status" defaultValue={params.get("status") ?? ""}>
            <option value="">All states</option>
            {[
              "ACTIVE",
              "SUSPENDED",
              "BANNED",
              "UNDERAGE_BLOCKED",
              "DELETING",
              "DELETED",
            ].map((value) => (
              <option key={value} value={value}>
                {label(value)}
              </option>
            ))}
          </select>
        </label>
      </QueueFilters>
      <ReadStatus {...resource} />
      <section className="card queue-card">
        <UsersTable items={resource.data.items} query={query} />
        <Pagination
          path="/users"
          query={query}
          next={resource.data.next_cursor}
          count={resource.data.items.length}
        />
      </section>
      <PhoneLookup />
    </>
  );
}
