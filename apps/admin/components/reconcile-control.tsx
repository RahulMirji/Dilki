"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { requestReconciliation } from "@/app/(workspace)/withdrawals/actions";
import { type ReconcileOperation, label } from "@/lib/operations";
import { route } from "@/lib/types";
import { StateBadge, Timestamp } from "./console-ui";
import { useRequestReference } from "./request-reference";

const terminal = (operation: ReconcileOperation) =>
  ["SUCCEEDED", "CANCELLED", "FAILED"].includes(operation.state);
export function ReconcileControl({
  id,
  adminId,
  allowed,
  activeId,
  onChange,
}: {
  id: string;
  adminId: string;
  allowed: boolean;
  activeId?: string | null;
  onChange: () => Promise<void>;
}) {
  const request = useRequestReference(`${adminId}:withdrawal:${id}`);
  const [operation, setOperation] = useState<ReconcileOperation | null>(null),
    [message, setMessage] = useState(""),
    [pending, setPending] = useState(false),
    [open, setOpen] = useState(false);
  const [pollDelay, setPollDelay] = useState(5_000);
  const reading = useRef(false);
  const router = useRouter(),
    dialog = useRef<HTMLDialogElement>(null);
  const read = useCallback(
    async (key?: string) => {
      if (reading.current || document.visibilityState !== "visible") return;
      const path = key
        ? `/payouts/withdrawals/${id}/reconcile-requests/by-key/${key}`
        : operation?.id || activeId
          ? `/payouts/withdrawals/operations/${operation?.id || activeId}`
          : null;
      if (!path) return;
      reading.current = true;
      try {
        const response = await fetch(route(`/api/workspace${path}`), {
          cache: "no-store",
        });
        if (response.status === 401) {
          router.replace("/login?expired=1");
          return;
        }
        if (response.status === 404) {
          setMessage(
            "No receipt is confirmed yet. Keep this request reference; check again or retry the same intent with its original audit note.",
          );
          return;
        }
        if (!response.ok) {
          setMessage(
            response.status === 403
              ? "Your financial review access changed."
              : "The operation read failed. Its payout outcome remains unconfirmed.",
          );
          setPollDelay((delay) => Math.min(delay * 2, 60_000));
          return;
        }
        const next = (await response.json()) as ReconcileOperation;
        setOperation(next);
        setMessage("");
        setPollDelay(5_000);
        if (terminal(next)) {
          request.finish();
          void onChange();
        }
      } catch {
        setMessage(
          "Operation refresh unavailable. The last confirmed state is shown.",
        );
        setPollDelay((delay) => Math.min(delay * 2, 60_000));
      } finally {
        reading.current = false;
      }
    },
    [id, operation?.id, activeId, router, request.finish, onChange],
  );
  useEffect(() => {
    if (!pending && request.ready && request.reference)
      void read(request.reference.key);
    else if (!pending && request.ready && activeId) void read();
  }, [request.ready, request.reference?.key, activeId, pending]);
  useEffect(() => {
    if (!operation || terminal(operation)) return;
    const timer = setInterval(() => {
      if (document.visibilityState === "visible") void read();
    }, pollDelay);
    return () => clearInterval(timer);
  }, [operation, read, pollDelay]);
  useEffect(() => {
    if (open) dialog.current?.showModal();
  }, [open]);
  return (
    <section className="card console-panel">
      <h2>Reconciliation</h2>
      <p className="console-muted">
        Check the existing transfer through the payout service. A
        never-attempted request can resume only under current dispatch rules.
        This does not approve a new withdrawal or mark it paid.
      </p>
      {request.storageError && (
        <p role="alert" className="form-error">
          {request.storageError}
        </p>
      )}
      {operation && (
        <div className="console-operation" role="status">
          <StateBadge value={operation.state} />
          <p>
            {operation.outcome
              ? `Reconciliation result: ${label(operation.outcome)}.`
              : "Reconciliation is queued or running."}{" "}
            This is the operation state, not the payout result.
          </p>
          <small>
            Recorded <Timestamp value={operation.updated_at} />
          </small>
        </div>
      )}
      {message && (
        <p className="notice warning" role="status">
          {message}
        </p>
      )}
      {request.reference && (
        <p className="review-helper">
          Request reference: {request.reference.key}. An unconfirmed request
          keeps the same reference.
        </p>
      )}
      <div className="console-inline-actions">
        <button
          type="button"
          className="button primary"
          disabled={
            !request.ready ||
            !allowed ||
            pending ||
            (!!operation && !terminal(operation))
          }
          onClick={() => setOpen(true)}
        >
          {request.reference
            ? "Retry same reconciliation"
            : "Run reconciliation"}
        </button>
        {(request.reference || operation || activeId) && (
          <button
            type="button"
            className="button secondary"
            disabled={pending}
            onClick={() => {
              void read(request.reference?.key);
            }}
          >
            Check recorded request
          </button>
        )}
      </div>
      {open && (
        <dialog
          ref={dialog}
          className="confirm-dialog"
          aria-labelledby="reconcile-title"
          onClose={() => setOpen(false)}
          onCancel={(event) => {
            if (pending) event.preventDefault();
          }}
        >
          <form
            action={async (form) => {
              setPending(true);
              setMessage("");
              try {
                const hadReference = request.reference !== null;
                const reference = request.start();
                const result = await requestReconciliation(
                  id,
                  reference.key,
                  form,
                );
                if (result.operation) {
                  setOperation(result.operation);
                  setOpen(false);
                  if (terminal(result.operation)) {
                    request.finish();
                    void onChange();
                  }
                } else {
                  setMessage(result.error ?? "The operation is unconfirmed.");
                  if (!result.uncertain && !hadReference) request.finish();
                }
              } catch {
                setMessage(
                  "The response was lost. Keep the same request reference and check its recorded outcome.",
                );
              } finally {
                setPending(false);
              }
            }}
          >
            <h2 id="reconcile-title">Run payout reconciliation?</h2>
            <p>
              The original transfer and reservation are preserved. An unknown
              provider outcome cannot be resent or released manually.
            </p>
            <label className="reason-field">
              Private audit reason
              <textarea
                name="reason"
                rows={4}
                required
                minLength={1}
                maxLength={350}
              />
            </label>
            {message && (
              <p role="alert" className="form-error">
                {message}
              </p>
            )}
            <div className="dialog-actions">
              <button
                className="button secondary"
                type="button"
                disabled={pending}
                onClick={() => dialog.current?.close()}
              >
                Cancel
              </button>
              <button className="button primary" disabled={pending}>
                {pending ? "Recording request…" : "Confirm reconciliation"}
              </button>
            </div>
          </form>
        </dialog>
      )}
    </section>
  );
}
