import Link from "next/link";
import { getDashboard } from "@/lib/api";
import { VerificationTable } from "@/components/verification-table";

export default async function OverviewPage() {
  const summary = await getDashboard();
  const date = new Intl.DateTimeFormat("en-IN", {
    timeZone: "Asia/Kolkata",
    weekday: "long",
    day: "numeric",
    month: "long",
    year: "numeric",
  }).format(new Date(summary.server_time));
  const metrics = [
    {
      label: "Pending review",
      value: summary.pending,
    },
    {
      label: "Overdue",
      value: summary.overdue,
      overdue: summary.overdue > 0,
    },
    {
      label: "Approved today",
      value: summary.approved_today,
    },
    {
      label: "Rejected today",
      value: summary.rejected_today,
    },
  ] as const;
  return (
    <>
      <p className="overview-date">{date}</p>
      <dl className="summary-strip" aria-label="Verification summary">
        {metrics.map((metric) => (
          <div className="summary-item" key={metric.label}>
            <dt>{metric.label}</dt>
            <dd
              className={
                "overdue" in metric && metric.overdue
                  ? "overdue-copy"
                  : undefined
              }
            >
              {metric.value.toLocaleString("en-IN")}
            </dd>
          </div>
        ))}
      </dl>
      <section className="overview-queue" aria-labelledby="pending-heading">
        <div className="queue-heading">
          <div>
            <h2 id="pending-heading">Pending verifications</h2>
            <p>Oldest first · Review target: 2 hours</p>
          </div>
          <Link className="text-link" href="/kyc">
            View all
          </Link>
        </div>
        <div className="card queue-card">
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
          </div>
        </div>
      </section>
    </>
  );
}
