import Link from "next/link";
import { adminApi, getDashboard } from "@/lib/api";
import type { VerificationList, VerificationStatus } from "@/lib/types";
import { VerificationTable } from "@/components/verification-table";
import { Icon } from "@/components/icons";

export const metadata = { title: "KYC verifications" };
export default async function KycPage({
  searchParams,
}: {
  searchParams: Promise<{
    status?: string;
    cursor?: string;
    reviewed?: string;
    start?: string;
  }>;
}) {
  const params = await searchParams;
  const status = (
    ["PENDING", "APPROVED", "REJECTED"].includes(params.status ?? "")
      ? params.status
      : "PENDING"
  ) as VerificationStatus;
  const cursor =
    params.cursor && /^[a-f0-9-]{36}$/i.test(params.cursor)
      ? params.cursor
      : undefined;
  const query = new URLSearchParams({ status, ...(cursor ? { cursor } : {}) });
  const [queue, summary] = await Promise.all([
    adminApi<VerificationList>(`/verifications?${query}`),
    getDashboard(),
  ]);
  const startIndex =
    cursor && /^\d{1,9}$/.test(params.start ?? "") ? Number(params.start) : 0;
  return (
    <>
      <p className="page-description">
        Review host recordings and verification details.
      </p>
      {["approved", "rejected"].includes(params.reviewed ?? "") && (
        <p className="notice success decision-notice" role="status">
          <Icon name="check" />
          Application {params.reviewed}. The review has been saved.
        </p>
      )}
      <section className="card queue-card">
        <div className="queue-toolbar">
          <nav className="tabs" aria-label="Filter verifications">
            {(["PENDING", "APPROVED", "REJECTED"] as const).map((tab) => (
              <Link
                key={tab}
                href={`/kyc?status=${tab}`}
                aria-current={status === tab ? "page" : undefined}
                className={status === tab ? "selected" : ""}
              >
                {tab.charAt(0) + tab.slice(1).toLowerCase()}
              </Link>
            ))}
          </nav>
          <span className="queue-sort">
            {status === "PENDING" ? "Oldest first" : "Newest submitted first"}
          </span>
        </div>
        <VerificationTable
          items={queue.items}
          startIndex={startIndex}
          now={Date.parse(summary.server_time)}
          showWaiting={status === "PENDING"}
          emptyTitle={
            status === "PENDING"
              ? "No pending applications"
              : `No ${status.toLowerCase()} applications yet.`
          }
          emptyCopy={
            status === "PENDING"
              ? "New host applications will appear here."
              : "Reviewed applications will appear here."
          }
        />
        <div className="pagination">
          <span>
            {queue.items.length} application
            {queue.items.length === 1 ? "" : "s"} on this page
          </span>
          <div>
            {cursor && (
              <Link
                className="button secondary compact"
                href={`/kyc?status=${status}`}
              >
                First page
              </Link>
            )}
            {queue.next_cursor && (
              <Link
                className="button secondary compact"
                href={`/kyc?status=${status}&cursor=${queue.next_cursor}&start=${startIndex + queue.items.length}`}
              >
                Next page
              </Link>
            )}
          </div>
        </div>
      </section>
      <p className="table-footnote">
        <Icon name="lock" width="15" height="15" />
        Verification videos are private. Access and decisions are recorded.
      </p>
    </>
  );
}
