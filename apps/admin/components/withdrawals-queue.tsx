"use client";
import Link from "next/link";
import { type Withdrawal, type PageResult, inr, label } from "@/lib/operations";
import { EmptyState, Pagination, StateBadge, Timestamp } from "./console-ui";
import { ReadStatus, RevokedAccess, useLiveRead } from "./live-read";
import { QueueFilters } from "./queue-filters";

export function WithdrawalsQueue({
  initial,
  query,
}: {
  initial: PageResult<Withdrawal>;
  query: string;
}) {
  const resource = useLiveRead(initial, `/payouts/withdrawals?${query}`),
    params = new URLSearchParams(query);
  const tab = params.get("tab") ?? "ATTENTION";
  if (resource.denied) return <RevokedAccess />;
  const tabs = [
    ["ATTENTION", "Needs attention"],
    ["IN_PROGRESS", "In progress"],
    ["COMPLETED", "Completed"],
    ["FAILED", "Failed / reversed"],
    ["ALL", "All"],
  ];
  return (
    <>
      <p className="page-description">
        Inspect host withdrawals and recorded funds. Provider approval is
        separate from Dilki financial KYC review.
      </p>
      <nav className="tabs console-tabs" aria-label="Withdrawal queue">
        {tabs.map(([value, text]) => {
          const next = new URLSearchParams(query);
          next.set("tab", value);
          next.delete("cursor");
          return (
            <Link
              key={value}
              href={`/withdrawals?${next}`}
              className={tab === value ? "selected" : ""}
              aria-current={tab === value ? "page" : undefined}
            >
              {text}
            </Link>
          );
        })}
      </nav>
      <QueueFilters path="/withdrawals" query={query}>
        <input type="hidden" name="tab" value={tab} />
        <label>
          Withdrawal, provider or UTR reference
          <input
            name="q"
            maxLength={100}
            defaultValue={params.get("q") ?? ""}
          />
        </label>
        <label>
          Account UUID or public ID
          <input
            name="account"
            maxLength={100}
            defaultValue={params.get("account") ?? ""}
          />
        </label>
        <label>
          Payout state
          <select name="status" defaultValue={params.get("status") ?? ""}>
            <option value="">All states</option>
            {[
              "REQUESTED",
              "SUBMITTING",
              "PENDING_APPROVAL",
              "QUEUED",
              "PROCESSING",
              "COMPLETED",
              "REVIEW",
              "FAILED",
              "CANCELLED",
              "REVERSED",
            ].map((value) => (
              <option key={value} value={value}>
                {value === "PENDING_APPROVAL"
                  ? "Provider approval pending"
                  : label(value)}
              </option>
            ))}
          </select>
        </label>
        <label>
          Funds state
          <select
            name="funds_status"
            defaultValue={params.get("funds_status") ?? ""}
          >
            <option value="">All funds states</option>
            {["RESERVED", "DEBITED", "RELEASED", "RESTORED"].map((value) => (
              <option key={value} value={value}>
                {label(value)}
              </option>
            ))}
          </select>
        </label>
        <label>
          Provider state
          <select
            name="provider_status"
            defaultValue={params.get("provider_status") ?? ""}
          >
            <option value="">All provider states</option>
            {[
              "pending",
              "queued",
              "processing",
              "processed",
              "failed",
              "rejected",
              "cancelled",
              "reversed",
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
        <div className="table-scroll">
          <table>
            <thead>
              <tr>
                <th>Reference / host</th>
                <th>Gross / net</th>
                <th>Payout</th>
                <th>Funds</th>
                <th>Destination</th>
                <th>Accepted</th>
                <th>Details</th>
              </tr>
            </thead>
            <tbody>
              {resource.data.items.map((item) => (
                <tr key={item.id}>
                  <td>
                    <span className="console-reference">{item.id}</span>
                    <small>
                      {item.applicant.nickname || "Dilki host"} ·{" "}
                      {item.applicant.public_id}
                    </small>
                    {item.attention && (
                      <span className="overdue-badge">Needs attention</span>
                    )}
                  </td>
                  <td>
                    <strong>{inr(item.amount_paise)}</strong>
                    <small>Net {inr(item.net_paise)}</small>
                  </td>
                  <td>
                    <StateBadge value={item.status} />
                    {item.status === "PENDING_APPROVAL" && (
                      <small>Provider approval</small>
                    )}
                  </td>
                  <td>
                    <StateBadge value={item.funds_status} />
                  </td>
                  <td>{item.destination?.masked_account ?? "Unavailable"}</td>
                  <td>
                    <Timestamp value={item.accepted_at} />
                  </td>
                  <td>
                    <Link
                      className="text-link"
                      href={`/withdrawals/${item.id}?return=${encodeURIComponent(query)}`}
                    >
                      Inspect withdrawal
                    </Link>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {resource.data.items.length === 0 && (
          <EmptyState title="No matching withdrawals">
            Try another queue or date range.
          </EmptyState>
        )}
        <Pagination
          path="/withdrawals"
          query={query}
          next={resource.data.next_cursor}
          count={resource.data.items.length}
        />
      </section>
    </>
  );
}
