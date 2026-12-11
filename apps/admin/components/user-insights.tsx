"use client";
import Link from "next/link";
import { type UserCohort, type UserInsights, inr } from "@/lib/operations";
import { useLiveRead, RevokedAccess } from "./live-read";
import styles from "./user-insights.module.css";

export const cohortLabels: Record<UserCohort["key"], string> = {
  TODAY: "Today",
  YESTERDAY: "Yesterday",
  LAST_3_DAYS: "Last 3 days",
  LAST_7_DAYS: "Last 7 days",
  ALL: "All time",
};
export function cohortLink(cohort: UserCohort, payment?: string) {
  const params = new URLSearchParams();
  if (cohort.from) params.set("from", cohort.from);
  if (cohort.to) params.set("to", cohort.to);
  if (payment) params.set("payment", payment);
  return `/users?${params}`;
}
export function UserInsightsPanel({ initial }: { initial: UserInsights }) {
  const resource = useLiveRead(initial, "/users/insights", 60_000);
  if (resource.denied) return <RevokedAccess />;
  const report = resource.data;
  return (
    <section
      className={`card ${styles.panel}`}
      aria-label="Registration and payment insights"
    >
      <div className={styles.heading}>
        <div>
          <h2>Registrations &amp; payments</h2>
          <p>See who joined, who paid and who has yet to recharge.</p>
        </div>
        <button
          className="button secondary compact"
          disabled={resource.refreshing}
          onClick={() => void resource.refresh()}
        >
          {resource.refreshing ? "Refreshing…" : "Refresh insights"}
        </button>
      </div>
      {resource.error && (
        <p role="status" className="form-error">
          {resource.error}
        </p>
      )}
      <div className="table-scroll">
        <table aria-label="Registration and payment counts">
          <thead>
            <tr>
              <th>Registered in</th>
              <th>Registered</th>
              <th>Paid</th>
              <th>Not paid yet</th>
              <th>Paid conversion</th>
              <th>Total recharged</th>
            </tr>
          </thead>
          <tbody>
            {report.periods.map((cohort) => (
              <tr key={cohort.key}>
                <th scope="row">{cohortLabels[cohort.key]}</th>
                <td>
                  <Link
                    className={styles.count}
                    href={cohortLink(cohort)}
                    aria-label={`${cohortLabels[cohort.key]} registered: ${cohort.registered}`}
                  >
                    {cohort.registered.toLocaleString("en-IN")}
                  </Link>
                  <small>
                    {cohort.normal_users}{" "}
                    {cohort.normal_users === 1 ? "user" : "users"} ·{" "}
                    {cohort.hosts} {cohort.hosts === 1 ? "host" : "hosts"}
                  </small>
                </td>
                <td>
                  {cohort.paid == null ? (
                    "—"
                  ) : (
                    <Link
                      className={styles.paid}
                      href={cohortLink(cohort, "PAID")}
                      aria-label={`${cohortLabels[cohort.key]} paid: ${cohort.paid}`}
                    >
                      {cohort.paid.toLocaleString("en-IN")}
                    </Link>
                  )}
                </td>
                <td>
                  {cohort.unpaid == null ? (
                    "—"
                  ) : (
                    <Link
                      className={styles.unpaid}
                      href={cohortLink(cohort, "UNPAID")}
                      aria-label={`${cohortLabels[cohort.key]} not paid: ${cohort.unpaid}`}
                    >
                      {cohort.unpaid.toLocaleString("en-IN")}
                    </Link>
                  )}
                </td>
                <td>
                  {cohort.paid == null
                    ? "—"
                    : `${cohort.registered ? ((cohort.paid / cohort.registered) * 100).toFixed(1) : "0.0"}%`}
                </td>
                <td>{inr(cohort.recharged_paise)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <p className={styles.note}>
        India time. Last 3/7 days include today. Paid means a successful
        recharge at any time by accounts registered in that row. Counts include
        users and hosts, including retained deleted accounts.
      </p>
      <p className={styles.note}>
        {report.can_view_payments
          ? "Payment figures use TEST wallet records. Live payments remain disabled."
          : "Payment counts and amounts require finance access."}
      </p>
    </section>
  );
}
