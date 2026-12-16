import Link from "next/link";
import { dateTime } from "@/lib/types";
import { label } from "@/lib/operations";

export function StateBadge({ value }: { value: string | null | undefined }) {
  const good = [
    "ACTIVE",
    "VERIFIED",
    "COMPLETED",
    "RESTORED",
    "SUCCEEDED",
    "READY",
    "ACKNOWLEDGED",
  ].includes(value ?? "");
  const bad = [
    "BANNED",
    "REJECTED",
    "FAILED",
    "CANCELLED",
    "DELETED",
    "UNDERAGE_BLOCKED",
  ].includes(value ?? "");
  return (
    <span
      className={`status-badge ${good ? "approved" : bad ? "rejected" : "pending"}`}
    >
      <span />
      {label(value)}
    </span>
  );
}
export function Facts({ items }: { items: [string, React.ReactNode][] }) {
  return (
    <dl className="console-facts">
      {items.map(([key, value]) => (
        <div key={key}>
          <dt>{key}</dt>
          <dd>{value ?? "—"}</dd>
        </div>
      ))}
    </dl>
  );
}
export function Timestamp({ value }: { value: string | null | undefined }) {
  return value && Number.isFinite(Date.parse(value)) ? (
    <time dateTime={value}>{dateTime(value)} IST</time>
  ) : (
    <>—</>
  );
}
export function EmptyState({
  title,
  children,
}: {
  title: string;
  children?: React.ReactNode;
}) {
  return (
    <div className="console-empty">
      <h3>{title}</h3>
      {children && <p>{children}</p>}
    </div>
  );
}
export function Pagination({
  path,
  query,
  next,
  count,
}: {
  path: string;
  query: string;
  next: string | null;
  count: number;
}) {
  const params = new URLSearchParams(query);
  const hasCursor = params.has("cursor");
  const first = new URLSearchParams(params);
  first.delete("cursor");
  if (next) params.set("cursor", next);
  return (
    <div className="pagination">
      <span>
        {count} record{count === 1 ? "" : "s"} on this page
      </span>
      <div>
        {hasCursor && (
          <Link className="button secondary compact" href={`${path}?${first}`}>
            First page
          </Link>
        )}
        {next && (
          <Link className="button secondary compact" href={`${path}?${params}`}>
            Next page
          </Link>
        )}
      </div>
    </div>
  );
}
