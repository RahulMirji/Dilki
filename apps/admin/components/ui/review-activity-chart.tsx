"use client";
import { useEffect, useId, useRef, useState } from "react";
import type { ReviewActivity } from "@/lib/types";

/** Two real, zero-filled daily series; missing history is never invented for presentation. */
export function ReviewActivityChart({ data }: { data: ReviewActivity[] }) {
  const [days, setDays] = useState(14);
  const [active, setActive] = useState<number | null>(null);
  const container = useRef<HTMLDivElement>(null);
  const [width, setWidth] = useState(980);
  useEffect(() => {
    const element = container.current;
    if (!element) return;
    const observer = new ResizeObserver(([entry]) =>
      setWidth(Math.max(280, entry.contentRect.width)),
    );
    observer.observe(element);
    return () => observer.disconnect();
  }, []);
  const gradient = useId().replaceAll(":", "");
  const visible = data.slice(-days);
  const maximum = Math.max(
    4,
    ...visible.flatMap((point) => [point.submitted, point.reviewed]),
  );
  const ceiling = Math.ceil(maximum / 4) * 4;
  const x = (index: number) =>
    46 + (index * (width - 70)) / Math.max(1, visible.length - 1);
  const y = (value: number) => 210 - (value / ceiling) * 180;
  const line = (key: "submitted" | "reviewed") =>
    visible
      .map((point, index) => `${index ? "L" : "M"}${x(index)},${y(point[key])}`)
      .join(" ");
  const selected = active === null ? null : visible[active];
  const date = (day: string) =>
    new Intl.DateTimeFormat("en-IN", {
      day: "numeric",
      month: "short",
      timeZone: "Asia/Kolkata",
    }).format(new Date(`${day}T00:00:00+05:30`));
  return (
    <>
      <div className="chart-toolbar">
        <div className="chart-legend">
          <span>
            <i className="legend-submitted" />
            Submitted
          </span>
          <span>
            <i className="legend-reviewed" />
            Reviewed
          </span>
        </div>
        <div className="period-switch" aria-label="Chart period">
          {[7, 14].map((period) => (
            <button
              key={period}
              type="button"
              aria-pressed={days === period}
              onClick={() => {
                setDays(period);
                setActive(null);
              }}
            >
              Last {period} days
            </button>
          ))}
        </div>
      </div>
      <div className="review-chart" ref={container}>
        <svg
          viewBox={`0 0 ${width} 250`}
          role="group"
          aria-label={`Host verification submissions and decisions over ${visible.length} days. Dates use India time.`}
        >
          <defs>
            <linearGradient id={gradient} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="var(--blue)" stopOpacity=".16" />
              <stop offset="100%" stopColor="var(--blue)" stopOpacity=".015" />
            </linearGradient>
          </defs>
          {[0, 1, 2, 3, 4].map((step) => (
            <g key={step}>
              <line
                x1="46"
                x2={width - 24}
                y1={y((ceiling * step) / 4)}
                y2={y((ceiling * step) / 4)}
                className="chart-grid"
              />
              <text x="30" y={y((ceiling * step) / 4) + 4} textAnchor="end">
                {(ceiling * step) / 4}
              </text>
            </g>
          ))}
          {visible.length > 0 && (
            <>
              <path
                d={`${line("reviewed")} L${x(visible.length - 1)},210 L46,210 Z`}
                fill={`url(#${gradient})`}
              />
              <path d={line("submitted")} className="chart-submitted" />
              <path d={line("reviewed")} className="chart-reviewed" />
            </>
          )}
          {visible.map((point, index) => (
            <g key={point.day}>
              {(index === 0 ||
                index === visible.length - 1 ||
                (width < 500
                  ? index === Math.floor(visible.length / 2)
                  : index % (days === 14 ? 3 : 2) === 0)) && (
                <text
                  x={x(index)}
                  y="240"
                  textAnchor={
                    index === 0
                      ? "start"
                      : index === visible.length - 1
                        ? "end"
                        : "middle"
                  }
                >
                  {date(point.day)}
                </text>
              )}
              <rect
                x={x(index) - Math.max(12, (width - 70) / visible.length) / 2}
                y="20"
                width={Math.max(12, (width - 70) / visible.length)}
                height="194"
                fill="transparent"
                tabIndex={0}
                role="button"
                aria-label={`${date(point.day)}: ${point.submitted} submitted, ${point.reviewed} reviewed`}
                onClick={() => setActive(index)}
                onMouseEnter={() => setActive(index)}
                onMouseLeave={() => setActive(null)}
                onFocus={() => setActive(index)}
                onBlur={() => setActive(null)}
                onKeyDown={(event) => {
                  if (event.key === "Enter" || event.key === " ") {
                    event.preventDefault();
                    setActive(index);
                  }
                }}
              />
            </g>
          ))}
          {selected && active !== null && (
            <>
              <line
                x1={x(active)}
                x2={x(active)}
                y1="24"
                y2="210"
                className="chart-guide"
              />
              <circle
                cx={x(active)}
                cy={y(selected.reviewed)}
                r="4"
                fill="var(--blue)"
              />
            </>
          )}
        </svg>
      </div>
      <p className="chart-readout" aria-live="polite">
        {selected
          ? `${date(selected.day)} · ${selected.submitted} submitted · ${selected.reviewed} reviewed`
          : "Daily host verification activity · India time"}
      </p>
      <details className="chart-data">
        <summary>View chart data</summary>
        <div className="table-scroll">
          <table>
            <caption className="sr-only">
              Daily host verification counts
            </caption>
            <thead>
              <tr>
                <th scope="col">Date (IST)</th>
                <th scope="col">Submitted</th>
                <th scope="col">Reviewed</th>
              </tr>
            </thead>
            <tbody>
              {visible.map((point) => (
                <tr key={point.day}>
                  <th scope="row">{date(point.day)}</th>
                  <td>{point.submitted}</td>
                  <td>{point.reviewed}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </details>
    </>
  );
}
