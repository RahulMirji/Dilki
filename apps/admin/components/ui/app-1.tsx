import Link from "next/link";
import {
  dateTime,
  initials,
  type AdminProfile,
  type Dashboard,
} from "@/lib/types";
import { Icon } from "@/components/icons";
import { VerificationTable } from "@/components/verification-table";
import { Card, CardContent, CardHeader } from "./card";
import { ReviewActivityChart } from "./review-activity-chart";
import type { ReactNode } from "react";

export interface OperationsSummary {
  kyc_pending: number | null;
  withdrawals_attention: number | null;
}

/** The supplied App1 composition, bound to Dilki's permission-scoped operating data. */
export function App1({
  admin,
  summary,
  operations,
  userInsights,
}: {
  admin: AdminProfile;
  summary: Dashboard;
  operations: OperationsSummary | null;
  userInsights?: ReactNode;
}) {
  const metrics = [
    {
      label: "Pending review",
      value: summary.pending,
      hint: "Host applications in the queue",
      icon: "inbox",
    },
    {
      label: "Past review target",
      value: summary.overdue,
      hint: "Waiting longer than 2 hours",
      icon: "clock",
    },
    {
      label: "Approved today",
      value: summary.approved_today,
      hint: "Host verifications approved",
      icon: "check",
    },
    {
      label: "Rejected today",
      value: summary.rejected_today,
      hint: "Host verifications rejected",
      icon: "shield",
    },
  ] as const;
  const sections = [
    {
      href: "/kyc",
      icon: "video",
      title: "Host verification",
      hint: "Review submitted identity videos",
      count: summary.pending,
      label: "pending",
      show: true,
    },
    {
      href: "/financial-kyc",
      icon: "shield",
      title: "Financial KYC",
      hint: "Review identity and payout readiness",
      count: operations?.kyc_pending,
      label: "in review",
      show: admin.capabilities.kyc_review,
    },
    {
      href: "/withdrawals?tab=ATTENTION",
      icon: "wallet",
      title: "Withdrawals",
      hint: "Inspect transfer and settlement exceptions",
      count: operations?.withdrawals_attention,
      label: "need attention",
      show: admin.capabilities.payout_review,
    },
    {
      href: "/users",
      icon: "users",
      title: "Users & hosts",
      hint: "Manage accounts, access and restrictions",
      label: "Open",
      show: admin.capabilities.users_read,
    },
  ] as const;
  const withinTarget = Math.max(0, summary.pending - summary.overdue);
  return (
    <div className="dashboard-layout">
      <div className="dashboard-welcome">
        <div>
          <p className="eyebrow">YOUR WORKSPACE</p>
          <h2>Welcome back, {admin.name.trim().split(/\s+/)[0]}</h2>
          <p>Here’s what needs your attention today.</p>
        </div>
        <span className="dashboard-date">
          <Icon name="calendar" />
          {new Intl.DateTimeFormat("en-IN", {
            timeZone: "Asia/Kolkata",
            day: "numeric",
            month: "short",
            year: "numeric",
          }).format(new Date(summary.server_time))}
        </span>
      </div>
      {userInsights}
      <div className="dashboard-stats" aria-label="Verification summary">
        {metrics.map((metric) => (
          <Card key={metric.label} className="dashboard-stat">
            <CardHeader>
              <h2>{metric.label}</h2>
              <Icon name={metric.icon} />
            </CardHeader>
            <CardContent>
              <p className="stat-value">
                {metric.value.toLocaleString("en-IN")}
              </p>
              <p className="stat-hint">{metric.hint}</p>
            </CardContent>
          </Card>
        ))}
      </div>
      <Card>
        <CardHeader>
          <div>
            <h2>Review activity</h2>
            <p>Host applications submitted and decisions recorded</p>
          </div>
          <span className="neutral-badge">
            <span className="live-dot" />
            Live records
          </span>
        </CardHeader>
        <CardContent>
          <ReviewActivityChart data={summary.review_activity} />
        </CardContent>
      </Card>
      <div className="dashboard-lower">
        <Card>
          <CardHeader>
            <div>
              <h2>Operations</h2>
              <p>Your queues and account tools</p>
            </div>
            <Icon name="overview" />
          </CardHeader>
          <CardContent>
            <div className="operation-links">
              {sections
                .filter((section) => section.show)
                .map((section) => (
                  <Link
                    href={section.href}
                    key={section.title}
                    className="operation-link"
                  >
                    <span className="operation-icon">
                      <Icon name={section.icon} />
                    </span>
                    <span className="operation-copy">
                      <strong>{section.title}</strong>
                      <small>{section.hint}</small>
                    </span>
                    <span className="neutral-badge">
                      {"count" in section
                        ? section.count == null
                          ? "Unavailable"
                          : `${section.count} ${section.label}`
                        : section.label}
                    </span>
                    <Icon name="forward" />
                  </Link>
                ))}
            </div>
            <div className="review-progress">
              <div>
                <span>Within review target</span>
                <strong>
                  {withinTarget} / {summary.pending}
                </strong>
              </div>
              <progress
                max={Math.max(1, summary.pending)}
                value={withinTarget}
                aria-label="Pending host applications within two-hour review target"
              />
              <p>
                {summary.pending
                  ? "Pending host applications waiting less than 2 hours."
                  : "No host applications waiting for review."}
              </p>
            </div>
          </CardContent>
        </Card>
        <Card>
          <CardHeader>
            <div>
              <h2>Recent activity</h2>
              <p>Latest host verification decisions</p>
            </div>
            <Link href="/kyc?status=APPROVED" className="text-link">
              View records <Icon name="forward" />
            </Link>
          </CardHeader>
          <CardContent>
            {summary.recent_decisions.length ? (
              <ol className="dashboard-activity">
                {summary.recent_decisions.map((entry) => (
                  <li key={entry.id}>
                    <span className="avatar">
                      {initials(entry.nickname || entry.public_id)}
                    </span>
                    <div>
                      <p>
                        <strong>{entry.nickname || entry.public_id}</strong>{" "}
                        <span>
                          was{" "}
                          {entry.status === "APPROVED"
                            ? "approved"
                            : "rejected"}
                        </span>
                      </p>
                      <time dateTime={entry.decided_at}>
                        {dateTime(entry.decided_at)} IST
                      </time>
                    </div>
                    <Link
                      href={`/kyc/${entry.id}`}
                      aria-label={`Open ${entry.public_id} review`}
                    >
                      <Icon name="forward" />
                    </Link>
                  </li>
                ))}
              </ol>
            ) : (
              <div className="dashboard-empty">
                <span className="operation-icon">
                  <Icon name="check" />
                </span>
                <h3>No review decisions yet</h3>
                <p>Recorded host reviews will appear here.</p>
              </div>
            )}
          </CardContent>
        </Card>
      </div>
      <Card className="queue-card">
        <CardHeader>
          <div>
            <h2 id="pending-heading">Pending verifications</h2>
            <p>Oldest first · Review target: 2 hours</p>
          </div>
          <Link className="button secondary compact" href="/kyc">
            View queue <Icon name="forward" />
          </Link>
        </CardHeader>
        <VerificationTable
          items={summary.oldest_pending}
          now={Date.parse(summary.server_time)}
          showWaiting
        />
        <div className="pagination">
          <span>
            {summary.pending} pending application
            {summary.pending === 1 ? "" : "s"}
          </span>
          <span>Times shown in IST</span>
        </div>
      </Card>
    </div>
  );
}

export default App1;
