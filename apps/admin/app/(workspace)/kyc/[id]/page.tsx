import Link from "next/link";
import { notFound } from "next/navigation";
import { adminApi, AdminApiError } from "@/lib/api";
import {
  dateTime,
  initials,
  languages,
  rejectionReasons,
  type Verification,
} from "@/lib/types";
import { Icon } from "@/components/icons";
import { StatusBadge } from "@/components/verification-table";
import { VerificationPlayer } from "@/components/verification-player";
import { ReviewActions } from "@/components/review-actions";

export const metadata = { title: "Review verification" };
export default async function ReviewPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  if (
    !/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(id)
  )
    notFound();
  let application: Verification;
  try {
    application = await adminApi<Verification>(`/verifications/${id}`);
  } catch (error) {
    if (error instanceof AdminApiError && error.status === 404) notFound();
    throw error;
  }
  const overdue =
    application.status === "PENDING" &&
    Date.parse(application.sla_due_at) <= Date.parse(application.server_time);
  return (
    <>
      <Link className="back-link" href="/kyc">
        <Icon name="back" width="17" height="17" />
        Back to verifications
      </Link>
      <div className="page-heading review-page-heading">
        <div>
          <h1>Review verification</h1>
          <p>
            Check the recording against the script before making a decision.
          </p>
        </div>
        <StatusBadge status={application.status} />
      </div>
      <section className="card host-details" aria-label="Applicant details">
        <div className="host-profile">
          <span className="avatar large">
            {initials(application.nickname || "Host")}
          </span>
          <div>
            <h2>{application.nickname || "Dilki host"}</h2>
            <p>ID {application.public_id}</p>
          </div>
        </div>
        <dl>
          <div>
            <dt>Submitted</dt>
            <dd>{dateTime(application.submitted_at)}</dd>
          </div>
          <div>
            <dt>Recording language</dt>
            <dd>{languages[application.language] ?? application.language}</dd>
          </div>
          <div>
            <dt>Review target</dt>
            <dd className={overdue ? "overdue-copy" : ""}>
              {dateTime(application.sla_due_at)}
              {overdue && <span className="overdue-label">Overdue</span>}
            </dd>
          </div>
        </dl>
        {application.account_status !== "ACTIVE" && (
          <p className="notice warning">
            This account is restricted. Approval is unavailable.
          </p>
        )}
      </section>
      <div className="review-grid" aria-label="Verification review">
        <VerificationPlayer id={id} initialVideo={application.video} />
        <div className="review-sidebar">
          <section className="script-card">
            <div className="section-heading">
              <div>
                <h2>Recording script</h2>
                <p>Check that the host reads these exact lines.</p>
              </div>
              <span className="language-pill">
                {languages[application.language] ?? application.language}
              </span>
            </div>
            <ol className="script-list" lang={application.language}>
              {application.sentences.map((sentence, index) => (
                <li key={index}>
                  <span>{index + 1}</span>
                  <p>{sentence}</p>
                </li>
              ))}
            </ol>
          </section>
          <section className="decision-card">
            <h2>
              {application.status === "PENDING"
                ? "Your decision"
                : "Review completed"}
            </h2>
            {application.status === "PENDING" ? (
              <>
                <p>
                  Does this recording meet the host verification requirements?
                </p>
                <ReviewActions
                  id={id}
                  canApprove={
                    application.account_status === "ACTIVE" &&
                    ["signed", "local"].includes(application.video.kind)
                  }
                />
              </>
            ) : (
              <>
                <StatusBadge status={application.status} />
                <dl>
                  <div>
                    <dt>Reviewed by</dt>
                    <dd>
                      {application.reviewer_name ||
                        application.reviewer_id ||
                        "Administrator"}
                    </dd>
                  </div>
                  {application.decided_at && (
                    <div>
                      <dt>Reviewed on</dt>
                      <dd>{dateTime(application.decided_at)}</dd>
                    </div>
                  )}
                  {application.reason_code && (
                    <div>
                      <dt>Reason</dt>
                      <dd>
                        {rejectionReasons[application.reason_code] ??
                          application.reason_code}
                      </dd>
                    </div>
                  )}
                </dl>
                {application.permanent && (
                  <p className="notice warning">
                    This application was permanently rejected.
                  </p>
                )}
              </>
            )}
          </section>
        </div>
        <p className="review-privacy">
          <Icon name="lock" />
          Private recording · Removed seven days after review. Use only for
          identity verification. Opening or reloading a review is recorded.
        </p>
      </div>
    </>
  );
}
