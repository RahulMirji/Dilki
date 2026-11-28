import Link from "next/link";
import {
  dateTime,
  initials,
  languages,
  type VerificationItem,
} from "@/lib/types";
import { Icon } from "./icons";

export function StatusBadge({ status }: { status: string }) {
  return (
    <span className={`status-badge ${status.toLowerCase()}`}>
      <span />
      {status.charAt(0) + status.slice(1).toLowerCase()}
    </span>
  );
}
export function VerificationTable({
  items,
  startIndex = 0,
  now = Date.now(),
  showWaiting = false,
  emptyTitle = "No pending applications",
  emptyCopy = "New host applications will appear here.",
}: {
  items: VerificationItem[];
  startIndex?: number;
  now?: number;
  showWaiting?: boolean;
  emptyTitle?: string;
  emptyCopy?: string;
}) {
  if (!items.length)
    return (
      <div className="empty-state">
        <span className="empty-icon">
          <Icon name="inbox" width="30" height="30" />
        </span>
        <h3>{emptyTitle}</h3>
        <p>{emptyCopy}</p>
      </div>
    );
  return (
    <div
      className="table-scroll"
      role="region"
      aria-label="Verification applications"
      tabIndex={0}
    >
      <table>
        <thead>
          <tr>
            <th scope="col" className="number-cell">
              No.
            </th>
            <th scope="col">Host</th>
            <th scope="col">Language</th>
            <th scope="col">Submitted</th>
            <th scope="col">{showWaiting ? "Waiting" : "Status"}</th>
            <th scope="col">
              <span className="sr-only">Action</span>
            </th>
          </tr>
        </thead>
        <tbody>
          {items.map((item, index) => (
            <tr key={item.id}>
              <td className="number-cell">
                {String(startIndex + index + 1).padStart(2, "0")}.
              </td>
              <td>
                <div className="host-cell">
                  <span className="avatar">
                    {initials(item.nickname || "Host")}
                  </span>
                  <div>
                    <strong>{item.nickname || "Dilki host"}</strong>
                    <span>ID {item.public_id}</span>
                  </div>
                </div>
              </td>
              <td>{languages[item.language] ?? item.language}</td>
              <td className="date-cell">
                <time
                  dateTime={item.submitted_at}
                  title={dateTime(item.submitted_at)}
                >
                  {new Intl.DateTimeFormat("en-IN", {
                    timeZone: "Asia/Kolkata",
                    day: "numeric",
                    month: "short",
                    year: "numeric",
                  }).format(new Date(item.submitted_at))}
                  <small>
                    {new Intl.DateTimeFormat("en-IN", {
                      timeZone: "Asia/Kolkata",
                      hour: "numeric",
                      minute: "2-digit",
                    }).format(new Date(item.submitted_at))}
                  </small>
                </time>
              </td>
              <td>
                {showWaiting ? (
                  <WaitingTime item={item} now={now} />
                ) : (
                  <StatusBadge status={item.status} />
                )}
              </td>
              <td className="table-action">
                <Link
                  className={`review-link ${item.status === "PENDING" ? "review-link-primary" : ""}`}
                  href={`/kyc/${item.id}`}
                >
                  {item.status === "PENDING" ? "Review" : "View"}
                </Link>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function WaitingTime({ item, now }: { item: VerificationItem; now: number }) {
  const minutes = Math.max(
    0,
    Math.floor((now - Date.parse(item.submitted_at)) / 60_000),
  );
  const overdue = now >= Date.parse(item.sla_due_at);
  return (
    <div className="waiting-cell">
      <span>
        {minutes < 1
          ? "Less than 1m"
          : minutes < 60
            ? `${minutes}m`
            : `${Math.floor(minutes / 60)}h ${minutes % 60}m`}
      </span>
      {overdue && <span className="overdue-badge">Overdue</span>}
    </div>
  );
}
