"use client";
import Link from "next/link";
import { FinancialKycItem, PageResult, label } from "@/lib/operations";
import { EmptyState, Pagination, StateBadge, Timestamp } from "./console-ui";
import { ReadStatus, RevokedAccess, useLiveRead } from "./live-read";
import { QueueFilters } from "./queue-filters";

export function FinancialKycQueue({
  initial,
  query,
}: {
  initial: PageResult<FinancialKycItem>;
  query: string;
}) {
  const resource = useLiveRead(initial, `/payouts/kyc?${query}`);
  const params = new URLSearchParams(query),
    status = params.get("status") ?? "IN_REVIEW";
  if (resource.denied) return <RevokedAccess />;
  const link = (value: string) => {
    const next = new URLSearchParams(query);
    next.delete("cursor");
    next.set("status", value);
    return `/financial-kyc?${next}`;
  };
  return (
    <>
      <p className="page-description">
        Review financial identity and payout setup. Host video verification is a
        separate review.
      </p>
      <div className="tabs console-tabs" aria-label="Financial KYC status">
        {["IN_REVIEW", "VERIFIED", "REJECTED"].map((value) => (
          <Link
            key={value}
            href={link(value)}
            className={status === value ? "selected" : ""}
            aria-current={status === value ? "page" : undefined}
          >
            {label(value)}
          </Link>
        ))}
      </div>
      <QueueFilters path="/financial-kyc" query={query}>
        <input type="hidden" name="status" value={status} />
        <label>
          Public ID or nickname
          <input
            name="q"
            maxLength={100}
            defaultValue={params.get("q") ?? ""}
          />
        </label>
        <label>
          Account status
          <select
            name="account_status"
            defaultValue={params.get("account_status") ?? ""}
          >
            <option value="">All accounts</option>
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
        <div className="table-scroll">
          <table>
            <thead>
              <tr>
                <th>Applicant</th>
                <th>Account</th>
                <th>Financial KYC</th>
                <th>Submitted</th>
                <th>Destination</th>
                <th>Beneficiary</th>
                <th>Review</th>
              </tr>
            </thead>
            <tbody>
              {resource.data.items.map((item) => (
                <tr key={item.account_id}>
                  <td>
                    <strong>{item.applicant.nickname || "Dilki host"}</strong>
                    <small>{item.applicant.public_id}</small>
                  </td>
                  <td>
                    <StateBadge value={item.account_status} />
                  </td>
                  <td>
                    <StateBadge value={item.status} />
                    <small>Revision {item.revision}</small>
                  </td>
                  <td>
                    <Timestamp value={item.submitted_at} />
                  </td>
                  <td>{item.method?.masked_account ?? "Not configured"}</td>
                  <td>
                    <StateBadge value={item.method?.state} />
                  </td>
                  <td>
                    <Link
                      className="text-link"
                      href={`/financial-kyc/${item.account_id}?return=${encodeURIComponent(query)}`}
                    >
                      Open review
                    </Link>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {resource.data.items.length === 0 && (
          <EmptyState title="No financial KYC records">
            Try another status or filter.
          </EmptyState>
        )}
        <Pagination
          path="/financial-kyc"
          query={query}
          next={resource.data.next_cursor}
          count={resource.data.items.length}
        />
      </section>
    </>
  );
}
