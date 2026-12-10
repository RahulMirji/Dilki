"use client";
import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { financialDecision } from "@/app/(workspace)/financial-kyc/actions";
import { type KycDocument, label } from "@/lib/operations";
import { route } from "@/lib/types";

const reasons = [
  "DOCUMENT_UNCLEAR",
  "NAME_MISMATCH",
  "INVALID_PAN",
  "PENNY_DROP_FAILED",
  "UNDER_18",
  "MANUAL_REVIEW_REJECTED",
];
interface Snapshot {
  decision: "APPROVED" | "REJECTED";
  revision: number;
  method: number;
  manifest: string;
  reviewed: string[];
}
interface FinancialReviewProps {
  account: string;
  revision: number;
  methodVersion: number | null;
  documents: KycDocument[];
  manifest: { token: string; total: number; available: boolean };
  allowed: string[];
  blocks: string[];
}
export function FinancialReview(props: FinancialReviewProps) {
  // Reset acknowledgements before rendering a different revision; an effect can erase an early image load.
  return (
    <FinancialReviewSession
      key={`${props.account}:${props.revision}:${props.manifest.token}`}
      {...props}
    />
  );
}
function FinancialReviewSession({
  account,
  revision,
  methodVersion,
  documents,
  manifest,
  allowed,
  blocks,
}: FinancialReviewProps) {
  const [loaded, setLoaded] = useState<string[]>([]),
    [reviewed, setReviewed] = useState<string[]>([]);
  const [failures, setFailures] = useState<string[]>([]),
    [reload, setReload] = useState(0);
  const [zoom, setZoom] = useState<string | null>(null),
    [snapshot, setSnapshot] = useState<Snapshot | null>(null);
  const [notice, setNotice] = useState("");
  const canApprove =
    allowed.includes("APPROVE") &&
    manifest.available &&
    manifest.total > 0 &&
    documents.length === manifest.total &&
    documents.every(
      (document) =>
        document.state === "AVAILABLE" &&
        loaded.includes(document.id) &&
        reviewed.includes(document.id),
    );
  const open = (decision: Snapshot["decision"]) => {
    setSnapshot({
      decision,
      revision,
      method: methodVersion ?? 0,
      manifest: manifest.token,
      reviewed: [...reviewed],
    });
  };
  return (
    <>
      <section className="card console-panel">
        <h2>Private identity documents</h2>
        <p className="console-muted">
          Review each current document before approving. Private images are
          never published to a public image service.
        </p>
        {documents.length === 0 && (
          <p className="notice warning">
            No retained document is available for this revision.
          </p>
        )}
        <div className="console-documents">
          {documents.map((document, index) => (
            <article
              key={`${account}:${revision}:${document.id}`}
              className="console-document"
            >
              <h3>Document {index + 1}</h3>
              {document.state === "AVAILABLE" ? (
                <>
                  {!failures.includes(document.id) && (
                    <div
                      className={`console-document-stage ${zoom === document.id ? "zoomed" : ""}`}
                    >
                      <img
                        ref={(image) => {
                          // A fast private image may finish before React attaches its load listener.
                          if (image?.complete && image.naturalWidth > 0)
                            setLoaded((current) =>
                              current.includes(document.id)
                                ? current
                                : [...current, document.id],
                            );
                        }}
                        loading="eager"
                        key={reload}
                        src={route(
                          `/api/financial-kyc/${account}/documents/${document.id}?revision=${revision}&reload=${reload}`,
                        )}
                        alt={`Private KYC document ${index + 1}`}
                        onLoad={() =>
                          setLoaded((current) => [
                            ...new Set([...current, document.id]),
                          ])
                        }
                        onError={() => {
                          setFailures((current) => [
                            ...new Set([...current, document.id]),
                          ]);
                          setLoaded((current) =>
                            current.filter((id) => id !== document.id),
                          );
                          setReviewed((current) =>
                            current.filter((id) => id !== document.id),
                          );
                        }}
                      />
                    </div>
                  )}
                  {failures.includes(document.id) && (
                    <p role="alert" className="form-error">
                      The document could not be confirmed. Approval stays
                      unavailable.
                    </p>
                  )}
                  <div className="console-inline-actions">
                    <button
                      type="button"
                      className="button secondary compact"
                      onClick={() =>
                        setZoom(zoom === document.id ? null : document.id)
                      }
                      disabled={!loaded.includes(document.id)}
                    >
                      {zoom === document.id ? "Fit document" : "Zoom document"}
                    </button>
                    <button
                      type="button"
                      className="button secondary compact"
                      onClick={() => {
                        setFailures([]);
                        setLoaded([]);
                        setReviewed([]);
                        setReload((current) => current + 1);
                      }}
                    >
                      Reload documents
                    </button>
                  </div>
                  <label className="console-checkbox">
                    <input
                      type="checkbox"
                      checked={reviewed.includes(document.id)}
                      disabled={!loaded.includes(document.id)}
                      onChange={(event) =>
                        setReviewed((current) =>
                          event.target.checked
                            ? [...new Set([...current, document.id])]
                            : current.filter((id) => id !== document.id),
                        )
                      }
                    />
                    I reviewed this document
                  </label>
                </>
              ) : (
                <p className="notice warning">
                  This document is unavailable, retired or erased.
                </p>
              )}
            </article>
          ))}
        </div>
      </section>
      <section className="card console-panel">
        <h2>Review decision</h2>
        <p className="console-muted">
          Manual review confirms only the checks actually performed. Choose a
          supported public correction reason; keep evidence in the private audit
          note.
        </p>
        {notice && (
          <p className="notice success" role="status">
            {notice}
          </p>
        )}
        {blocks.length > 0 && (
          <ul className="console-blocks">
            {blocks.map((reason) => (
              <li key={reason}>{label(reason)}</li>
            ))}
          </ul>
        )}
        {allowed.length === 0 ? (
          <p className="notice">
            This record is read-only. Refresh to inspect a newer revision.
          </p>
        ) : (
          <div className="console-inline-actions">
            <button
              type="button"
              className="button primary"
              disabled={!canApprove}
              onClick={() => open("APPROVED")}
            >
              Approve financial KYC
            </button>
            <button
              type="button"
              className="button reject"
              disabled={!allowed.includes("REJECT") || methodVersion == null}
              onClick={() => open("REJECTED")}
            >
              Reject / Request correction
            </button>
          </div>
        )}
        {!canApprove && allowed.includes("APPROVE") && (
          <p className="review-helper">
            Approval requires every document to load and be reviewed for this
            revision.
          </p>
        )}
      </section>
      {snapshot && (
        <Decision
          account={account}
          snapshot={snapshot}
          onClose={() => setSnapshot(null)}
          onConfirmed={() => {
            setNotice("The review decision was recorded.");
            setSnapshot(null);
          }}
        />
      )}
    </>
  );
}
function Decision({
  account,
  snapshot,
  onClose,
  onConfirmed,
}: {
  account: string;
  snapshot: Snapshot;
  onClose: () => void;
  onConfirmed: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null),
    router = useRouter();
  const [pending, setPending] = useState(false),
    [result, setResult] = useState<{
      error?: string;
      uncertain?: boolean;
      conflict?: boolean;
    }>({});
  useEffect(() => {
    dialog.current?.showModal();
  }, []);
  return (
    <dialog
      ref={dialog}
      className="confirm-dialog"
      aria-labelledby="financial-decision-title"
      onClose={onClose}
      onCancel={(event) => {
        if (pending) event.preventDefault();
      }}
    >
      <form
        action={async (form) => {
          setPending(true);
          try {
            const next = await financialDecision(account, form);
            setResult(next);
            if (next.confirmed) {
              onConfirmed();
              router.refresh();
            }
          } finally {
            setPending(false);
          }
        }}
      >
        <h2 id="financial-decision-title">
          {snapshot.decision === "APPROVED"
            ? "Approve this financial KYC?"
            : "Request a correction?"}
        </h2>
        <p>
          Revision {snapshot.revision} · Payout method version {snapshot.method}
          . A changed submission requires a fresh review.
        </p>
        <input type="hidden" name="decision" value={snapshot.decision} />
        <input type="hidden" name="revision" value={snapshot.revision} />
        <input type="hidden" name="method_version" value={snapshot.method} />
        <input type="hidden" name="manifest_token" value={snapshot.manifest} />
        {snapshot.reviewed.map((id) => (
          <input
            type="hidden"
            key={id}
            name="reviewed_document_ids"
            value={id}
          />
        ))}
        {snapshot.decision === "REJECTED" && (
          <label className="reason-field">
            Public correction reason
            <select name="reason_code" required defaultValue="">
              <option value="" disabled>
                Choose a reason
              </option>
              {reasons.map((reason) => (
                <option key={reason} value={reason}>
                  {label(reason)}
                </option>
              ))}
            </select>
          </label>
        )}
        <label className="reason-field">
          Private audit note
          <textarea
            name="reason"
            required
            minLength={1}
            maxLength={350}
            rows={4}
          />
        </label>
        <p className="review-helper">
          The host receives the localized public reason, never this private
          note.
        </p>
        {result.error && (
          <p className="form-error" role="alert">
            {result.error}
          </p>
        )}
        <div className="dialog-actions">
          <button
            type="button"
            className="button secondary"
            disabled={pending}
            onClick={() => dialog.current?.close()}
          >
            Cancel
          </button>
          {result.uncertain || result.conflict ? (
            <button
              type="button"
              className="button primary"
              onClick={() => {
                onClose();
                router.refresh();
              }}
            >
              Refresh record and history
            </button>
          ) : (
            <button
              className={`button ${snapshot.decision === "APPROVED" ? "primary" : "danger"}`}
              disabled={pending}
            >
              {pending ? "Recording…" : "Confirm decision"}
            </button>
          )}
        </div>
      </form>
    </dialog>
  );
}
