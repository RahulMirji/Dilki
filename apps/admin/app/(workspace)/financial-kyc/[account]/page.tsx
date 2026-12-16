import Link from "next/link";
import { notFound } from "next/navigation";
import { authorizedApi, requireCapability } from "@/lib/api";
import {
  filteredQuery,
  type FinancialKyc,
  type FinancialEvent,
  type PageResult,
  uuid,
  label,
} from "@/lib/operations";
import { AccessIssue } from "@/components/access-issue";
import {
  Facts,
  Pagination,
  StateBadge,
  Timestamp,
} from "@/components/console-ui";
import { FinancialReview } from "@/components/financial-review";
import { FinancialHistory } from "@/components/financial-history";

export const metadata = { title: "Review financial KYC" };
export default async function FinancialReviewPage({
  params,
  searchParams,
}: {
  params: Promise<{ account: string }>;
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  const { account } = await params;
  if (!uuid(account)) notFound();
  const search = await searchParams;
  const returnQuery = filteredQuery(
    Object.fromEntries(new URLSearchParams(search.return ?? "")),
    ["status", "q", "account_status", "from", "to", "cursor", "limit"],
  );
  const historyQuery = search.history_cursor
    ? `?cursor=${encodeURIComponent(search.history_cursor)}`
    : "";
  try {
    const admin = await requireCapability("kyc_review");
    const [record, history] = await Promise.all([
      authorizedApi<FinancialKyc>("kyc_review", `/payouts/kyc/${account}`),
      authorizedApi<PageResult<FinancialEvent>>(
        "kyc_review",
        `/payouts/kyc/${account}/history${historyQuery}`,
      ),
    ]);
    return (
      <div className="console-stack">
        <Link className="back-link" href={`/financial-kyc?${returnQuery}`}>
          Back to financial KYC
        </Link>
        <div className="page-heading">
          <div>
            <h2>{record.applicant.nickname || "Dilki host"}</h2>
            <p>
              {record.applicant.public_id} · Revision {record.revision}
            </p>
          </div>
          <StateBadge value={record.status} />
        </div>
        <section className="card console-panel">
          <h2>Applicant and submission</h2>
          <Facts
            items={[
              [
                "Account",
                <StateBadge key="status" value={record.account_status} />,
              ],
              [
                "Submitted",
                <Timestamp key="submitted" value={record.submitted_at} />,
              ],
              [
                "Reviewed",
                <Timestamp key="reviewed" value={record.reviewed_at} />,
              ],
              ["Manual review basis", "Manual checks only"],
            ]}
          />
          {admin.capabilities.users_read && (
            <Link className="text-link" href={`/users/${account}`}>
              Open Users record
            </Link>
          )}
          {record.identity ? (
            <details className="console-identity">
              <summary>Reveal submitted identity for this review</summary>
              <Facts
                items={[
                  ["Submitted name", record.identity.name],
                  ["PAN", record.identity.pan],
                ]}
              />
              <p className="review-helper">
                Private identity access is recorded. Do not copy it into notes
                or external tools.
              </p>
            </details>
          ) : (
            <p className="notice">
              Full identity is unavailable or has been erased. Masked PAN:{" "}
              {record.pan_masked ?? "—"}.
            </p>
          )}
        </section>
        <section className="card console-panel">
          <h2>Payout setup</h2>
          {record.method ? (
            <Facts
              items={[
                ["Type", label(record.method.type)],
                ["Destination", record.method.masked_account],
                ["Method version", record.method.version],
                ["KYC revision", record.method.kyc_revision],
                [
                  "Provisioning",
                  <StateBadge key="method" value={record.method.state} />,
                ],
                ["Verification basis", label(record.method.verification)],
              ]}
            />
          ) : (
            <p>No retained payout destination is available.</p>
          )}
        </section>
        <FinancialReview
          account={account}
          revision={record.revision}
          methodVersion={record.method?.version ?? null}
          documents={record.documents}
          manifest={record.document_manifest}
          allowed={record.allowed_actions}
          blocks={record.block_reasons}
        />
        <section className="card console-panel">
          <h2>Recorded review history</h2>
          <FinancialHistory items={history.items} />
          {history.next_cursor && (
            <Link
              className="text-link"
              href={`/financial-kyc/${account}?return=${encodeURIComponent(returnQuery)}&history_cursor=${encodeURIComponent(history.next_cursor)}`}
            >
              More recorded history
            </Link>
          )}
          {search.history_cursor && (
            <Link
              className="text-link"
              href={`/financial-kyc/${account}?return=${encodeURIComponent(returnQuery)}`}
            >
              Latest history
            </Link>
          )}
        </section>
      </div>
    );
  } catch (error) {
    return <AccessIssue error={error} />;
  }
}
