"use client";
import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { type UserCohort, type UserInsights, inr } from "@/lib/operations";
import { useLiveRead, RevokedAccess } from "./live-read";
import styles from "./user-insights.module.css";

const cohortLabels: Record<UserCohort["key"], string> = {
  TODAY: "Today",
  YESTERDAY: "Yesterday",
  LAST_3_DAYS: "Last 3 days",
  LAST_7_DAYS: "Last 7 days",
  ALL: "All time",
};
function cohortLink(cohort: Pick<UserCohort, "from" | "to">, payment?: string) {
  const params = new URLSearchParams();
  if (cohort.from) params.set("from", cohort.from);
  if (cohort.to) params.set("to", cohort.to);
  if (payment) params.set("payment", payment);
  return `/users?${params}`;
}
const dateLabel = (day: string, compact = false) =>
  new Intl.DateTimeFormat("en-IN", {
    timeZone: "Asia/Kolkata",
    day: "numeric",
    ...(compact ? {} : { month: "short" as const }),
  }).format(new Date(`${day}T00:00:00+05:30`));
const series = [
  { key: "registered", label: "Registered", color: "#6065ef" },
  { key: "paid", label: "Paid", color: "#22a681" },
  { key: "unpaid", label: "Not paid yet", color: "#f1ad43" },
] as const;

export function UserInsightsPanel({ initial }: { initial: UserInsights }) {
  const resource = useLiveRead(initial, "/users/insights", 60_000);
  const [period, setPeriod] = useState<UserCohort["key"]>("LAST_7_DAYS");
  const [active, setActive] = useState<number | null>(null);
  const container = useRef<HTMLDivElement>(null);
  const [width, setWidth] = useState(900);
  useEffect(() => {
    const element = container.current;
    if (!element) return;
    const observer = new ResizeObserver(([entry]) =>
      setWidth(Math.max(280, entry.contentRect.width)),
    );
    observer.observe(element);
    return () => observer.disconnect();
  }, []);
  if (resource.denied) return <RevokedAccess />;
  const report = resource.data;
  const selected = report.periods.find((item) => item.key === period)!;
  const daily = report.daily ?? [];
  const days =
    period === "TODAY"
      ? daily.slice(-1)
      : period === "YESTERDAY"
        ? daily.slice(-2, -1)
        : period === "LAST_3_DAYS"
          ? daily.slice(-3)
          : daily;
  const visibleSeries = report.can_view_payments ? series : series.slice(0, 1);
  const ceiling =
    Math.ceil(Math.max(4, ...days.map((day) => day.registered)) / 4) * 4;
  const plotWidth = width - 64;
  const groupWidth = plotWidth / Math.max(1, days.length);
  const barWidth = Math.min(24, groupWidth * 0.19);
  const barGap = Math.max(2, barWidth * 0.22);
  const groupBarsWidth =
    visibleSeries.length * barWidth + (visibleSeries.length - 1) * barGap;
  const y = (value: number) => 242 - (value / ceiling) * 210;
  const current = active === null ? null : days[active];
  return (
    <section
      className={`card ${styles.panel}`}
      aria-label="Registration and payment insights"
    >
      <div className={styles.heading}>
        <div>
          <h2>Registrations &amp; payments</h2>
          <p>Daily sign-ups and payment conversion</p>
        </div>
        <div className={styles.controls}>
          <label>
            <span className="sr-only">Registration period</span>
            <select
              value={period}
              onChange={(event) => {
                setPeriod(event.target.value as UserCohort["key"]);
                setActive(null);
              }}
            >
              {["LAST_7_DAYS", "LAST_3_DAYS", "YESTERDAY", "TODAY"].map(
                (key) => (
                  <option key={key} value={key}>
                    {cohortLabels[key as UserCohort["key"]]}
                  </option>
                ),
              )}
            </select>
          </label>
          <button
            className="button secondary compact"
            disabled={resource.refreshing}
            onClick={() => void resource.refresh()}
          >
            {resource.refreshing ? "Refreshing…" : "Refresh insights"}
          </button>
        </div>
      </div>
      {resource.error && (
        <p role="status" className="form-error">
          {resource.error}
        </p>
      )}
      <div
        className={styles.metrics}
        aria-label={`${cohortLabels[period]} account totals`}
      >
        {series.map((item) => {
          const count = selected[item.key];
          return (
            <div key={item.key}>
              <span>
                <i style={{ background: item.color }} />
                {item.label}
              </span>
              {count == null ? (
                <strong>—</strong>
              ) : (
                <Link
                  href={cohortLink(
                    selected,
                    item.key === "registered"
                      ? undefined
                      : item.key === "paid"
                        ? "PAID"
                        : "UNPAID",
                  )}
                  aria-label={`${cohortLabels[period]} ${item.key === "unpaid" ? "not paid" : item.key}: ${count}`}
                >
                  {count.toLocaleString("en-IN")}
                </Link>
              )}
            </div>
          );
        })}
      </div>
      <div className={styles.chart} ref={container}>
        <svg
          viewBox={`0 0 ${width} 285`}
          role="group"
          aria-label={`Daily registrations and payments over ${days.length} days. Dates use India time.`}
        >
          {[0, 1, 2, 3, 4].map((step) => (
            <g key={step}>
              <line
                x1="42"
                x2={width - 22}
                y1={y((ceiling * step) / 4)}
                y2={y((ceiling * step) / 4)}
                stroke="#eceef5"
              />
              <text x="30" y={y((ceiling * step) / 4) + 4} textAnchor="end">
                {(ceiling * step) / 4}
              </text>
            </g>
          ))}
          {days.map((day, index) => {
            const center = 42 + groupWidth * (index + 0.5);
            return (
              <g key={day.day}>
                {visibleSeries.map((item, seriesIndex) => {
                  const value = day[item.key]!;
                  return (
                    <rect
                      key={item.key}
                      data-series={item.key}
                      data-value={value}
                      x={
                        center -
                        groupBarsWidth / 2 +
                        seriesIndex * (barWidth + barGap)
                      }
                      y={y(value)}
                      width={barWidth}
                      height={242 - y(value)}
                      rx={Math.min(5, barWidth / 3)}
                      fill={item.color}
                    >
                      <title>
                        {dateLabel(day.day)}: {value} {item.label.toLowerCase()}
                      </title>
                    </rect>
                  );
                })}
                <text x={center} y="268" textAnchor="middle">
                  {dateLabel(day.day, width < 500)}
                </text>
                <rect
                  className={styles.hit}
                  x={42 + groupWidth * index}
                  y="20"
                  width={groupWidth}
                  height="225"
                  fill="transparent"
                  role="button"
                  tabIndex={0}
                  aria-label={`${dateLabel(day.day)}: ${day.registered} registered${report.can_view_payments ? `, ${day.paid} paid, ${day.unpaid} not paid` : ""}`}
                  onFocus={() => setActive(index)}
                  onBlur={() => setActive(null)}
                  onMouseEnter={() => setActive(index)}
                  onMouseLeave={() => setActive(null)}
                  onClick={() => setActive(index)}
                  onKeyDown={(event) => {
                    if (["Enter", " "].includes(event.key)) {
                      event.preventDefault();
                      setActive(index);
                    }
                  }}
                />
              </g>
            );
          })}
        </svg>
      </div>
      <div className={styles.readout} aria-live="polite">
        {current ? (
          <>
            {dateLabel(current.day)} · {current.registered} registered
            {report.can_view_payments && (
              <>
                {" "}
                · {current.paid} paid · {current.unpaid} not paid
              </>
            )}
          </>
        ) : days.length > 0 ? (
          `${dateLabel(days[0].day)} – ${dateLabel(days.at(-1)!.day)} · India time`
        ) : (
          "Daily registration data is unavailable. Refresh to retry."
        )}
      </div>
      <div className={styles.footer}>
        <span>
          {selected.paid == null ? (
            "Payment figures require finance access."
          ) : (
            <>
              Paid conversion:{" "}
              {selected.registered
                ? ((selected.paid / selected.registered) * 100).toFixed(1)
                : "0.0"}
              % · Recharged: {inr(selected.recharged_paise)}
            </>
          )}
        </span>
        <Link href="/users" className="text-link">
          View all accounts
        </Link>
      </div>
      <details className={styles.data}>
        <summary>View registration data</summary>
        <div className="table-scroll">
          <table aria-label="Daily registration and payment counts">
            <thead>
              <tr>
                <th>Date (IST)</th>
                <th>Registered</th>
                <th>Paid</th>
                <th>Not paid yet</th>
              </tr>
            </thead>
            <tbody>
              {days.map((day) => (
                <tr key={day.day}>
                  <th scope="row">{dateLabel(day.day)}</th>
                  <td>
                    <Link href={cohortLink(day)}>{day.registered}</Link>
                  </td>
                  <td>
                    {day.paid == null ? (
                      "—"
                    ) : (
                      <Link href={cohortLink(day, "PAID")}>{day.paid}</Link>
                    )}
                  </td>
                  <td>
                    {day.unpaid == null ? (
                      "—"
                    ) : (
                      <Link href={cohortLink(day, "UNPAID")}>{day.unpaid}</Link>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </details>
      <p className={styles.note}>
        Paid means a successful recharge by accounts registered that day. Counts
        include users and hosts.{" "}
        {report.can_view_payments
          ? "Payment figures use TEST records; live payments remain disabled."
          : "Payment counts and amounts require finance access."}
      </p>
    </section>
  );
}
