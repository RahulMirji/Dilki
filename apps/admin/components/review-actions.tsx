"use client";

import { useActionState, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { decideAction } from "@/app/actions";
import { rejectionReasons, type FormState } from "@/lib/types";
import { Icon } from "./icons";

export function ReviewActions({
  id,
  canApprove,
}: {
  id: string;
  canApprove: boolean;
}) {
  const [state, action, pending] = useActionState<FormState, FormData>(
    decideAction.bind(null, id),
    {},
  );
  const [decision, setDecision] = useState<"APPROVED" | "REJECTED">("APPROVED");
  const dialog = useRef<HTMLDialogElement>(null);
  const router = useRouter();
  function open(value: typeof decision) {
    setDecision(value);
    dialog.current?.showModal();
  }
  return (
    <>
      <div className="review-actions">
        <button
          className="button primary"
          disabled={!canApprove}
          onClick={() => open("APPROVED")}
        >
          <Icon name="check" />
          Approve host
        </button>
        <button className="button reject" onClick={() => open("REJECTED")}>
          <Icon name="close" />
          Reject
        </button>
      </div>
      <p className="review-helper">
        Review the video and script before making a decision.
      </p>
      <dialog
        className="confirm-dialog"
        ref={dialog}
        onCancel={(event) => {
          if (pending) event.preventDefault();
        }}
      >
        <form action={action}>
          <div className="dialog-heading">
            <span
              className={`dialog-icon ${decision === "APPROVED" ? "green" : "coral"}`}
            >
              <Icon
                name={decision === "APPROVED" ? "check" : "close"}
                width="25"
                height="25"
              />
            </span>
            <button
              type="button"
              className="icon-button"
              aria-label="Close confirmation"
              disabled={pending}
              onClick={() => dialog.current?.close()}
            >
              <Icon name="close" />
            </button>
          </div>
          <h2>
            {decision === "APPROVED"
              ? "Approve this host?"
              : "Reject this application?"}
          </h2>
          <p>
            {decision === "APPROVED"
              ? "This confirms the video verification and lets the host continue account setup."
              : "Choose the reason that best explains your decision. The host will see this reason."}
          </p>
          <input type="hidden" name="decision" value={decision} />
          {decision === "REJECTED" && (
            <div className="reason-field">
              <label htmlFor="reason_code">Rejection reason</label>
              <select
                id="reason_code"
                name="reason_code"
                defaultValue=""
                required
              >
                <option value="" disabled>
                  Select a reason
                </option>
                {Object.entries(rejectionReasons).map(([value, label]) => (
                  <option key={value} value={value}>
                    {label}
                  </option>
                ))}
              </select>
            </div>
          )}
          <p className="decision-final">
            This review cannot be changed from the dashboard.
          </p>
          {state.error && (
            <p className="form-error" role="alert">
              {state.error}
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
            {state.conflict ? (
              <button
                type="button"
                className="button primary"
                onClick={() => router.refresh()}
              >
                Refresh review
              </button>
            ) : (
              <button
                className={`button ${decision === "APPROVED" ? "primary" : "danger"}`}
                disabled={pending}
              >
                {pending ? (
                  <>
                    <span className="spinner" />
                    Saving…
                  </>
                ) : decision === "APPROVED" ? (
                  "Confirm approval"
                ) : (
                  "Confirm rejection"
                )}
              </button>
            )}
          </div>
        </form>
      </dialog>
    </>
  );
}
