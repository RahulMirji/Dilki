"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { performUserAction } from "@/app/(workspace)/users/actions";
import { type UserDetail, type UserReceipt, label } from "@/lib/operations";
import { route } from "@/lib/types";
import { StateBadge } from "./console-ui";
import {
  type RequestReference,
  useRequestReference,
} from "./request-reference";
import { istInput } from "./queue-filters";

const reasons = [
  "INAPPROPRIATE_CONTENT",
  "HARASSMENT",
  "FRAUD",
  "IMPERSONATION",
];
const names: Record<string, string> = {
  SUSPEND: "Suspend",
  RESUME: "Resume account",
  BAN: "Ban",
  UNBAN: "Unban",
  FORCE_LOGOUT: "Force logout",
  SCHEDULE_DELETION: "Schedule deletion",
  CANCEL_DELETION: "Cancel deletion",
  ISSUE_WARNING: "Issue warning",
  REVERSE_WARNING: "Reverse warning",
};
const descriptions: Record<string, string> = {
  SUSPEND:
    "Access and existing sessions are revoked until the entered deadline. Calls end through normal settlement and cleanup.",
  RESUME:
    "Only this suspension is lifted. Old sessions remain revoked and the host stays offline.",
  BAN: "Access is restricted and sessions are revoked. This does not erase identity, approve a refund or forfeit earnings.",
  UNBAN:
    "Only this ban is lifted. Age blocks, warnings, financial KYC and onboarding requirements remain separate.",
  FORCE_LOGOUT:
    "Current sessions are revoked and host presence is cleared. A later eligible login is allowed.",
  SCHEDULE_DELETION:
    "Access is restricted immediately. The existing 14-day erasure lifecycle retains financial evidence and waits for safe call/media cleanup. This is not an immediate permanent delete.",
  CANCEL_DELETION:
    "Cancel the pending erasure and restore its permitted predecessor state. Prior restrictions are re-evaluated; old sessions stay revoked.",
  ISSUE_WARNING:
    "Record a warning for an eligible ended call. Warning counts do not apply automatic numbered penalties.",
  REVERSE_WARNING:
    "Record why this warning should be reversed. It does not change the account's current restriction or financial state.",
};
interface Selection extends Omit<RequestReference, "key"> {
  action: string;
  revision: string;
  publicId: string;
}
export function useUserActionControl({
  target,
  adminId,
  canManage,
  canDelete,
  onChange,
}: {
  target: UserDetail;
  adminId: string;
  canManage: boolean;
  canDelete: boolean;
  onChange: () => Promise<void>;
}) {
  const request = useRequestReference(`${adminId}:user:${target.user.id}`),
    router = useRouter();
  const [selection, setSelection] = useState<Selection | null>(null),
    [pending, setPending] = useState(false),
    [message, setMessage] = useState(""),
    [receipt, setReceipt] = useState<UserReceipt | null>(null);
  const dialog = useRef<HTMLDialogElement>(null),
    generation = useRef(0),
    reading = useRef(false);
  const recover = useCallback(async () => {
    if (!request.reference || reading.current) return;
    const current = generation.current;
    reading.current = true;
    try {
      const response = await fetch(
        route(
          `/api/workspace/users/${target.user.id}/operations/by-key/${request.reference.key}`,
        ),
        { cache: "no-store" },
      );
      if (current !== generation.current) return;
      if (response.status === 401) {
        router.replace("/login?expired=1");
        return;
      }
      if (response.status === 404) {
        setMessage(
          "No receipt is confirmed yet. Keep the same request reference. Check again or retry the original action with its original note.",
        );
        return;
      }
      if (!response.ok) {
        setMessage(
          response.status === 403
            ? "Your account-management access changed."
            : "Receipt recovery is unavailable. Do not submit a replacement action.",
        );
        return;
      }
      const result = (await response.json()) as UserReceipt;
      if (current !== generation.current) return;
      setReceipt(result);
      setMessage("The original action receipt was recovered.");
      request.finish();
      setSelection(null);
      void onChange();
      router.refresh();
    } catch {
      setMessage(
        "Receipt recovery failed. The original action remains unconfirmed.",
      );
    } finally {
      reading.current = false;
    }
  }, [request.reference, request.finish, target.user.id, router, onChange]);
  useEffect(() => {
    if (request.ready && request.reference && !pending) void recover();
  }, [request.ready, request.reference?.key, pending]);
  useEffect(() => {
    if (selection) dialog.current?.showModal();
  }, [selection]);
  const open = (action: string, context: Partial<Selection> = {}) => {
    if (!request.ready || pending) return;
    if (request.reference) {
      setMessage("Recover the earlier action before starting a different one.");
      return;
    }
    setSelection({
      action,
      revision: target.user.admin_revision,
      publicId: target.user.public_id,
      ...context,
    });
    setMessage("");
  };
  const resume = () => {
    if (!request.reference?.action || !request.reference.revision) return;
    setSelection({
      ...request.reference,
      action: request.reference.action,
      revision: request.reference.revision,
      publicId: target.user.public_id,
    });
  };
  const available = target.allowed_actions.filter(
    (action) =>
      names[action] &&
      (["SCHEDULE_DELETION", "CANCEL_DELETION"].includes(action)
        ? canDelete
        : canManage),
  );
  const panel = (
    <section className="card console-panel">
      <h2>Account operations</h2>
      <p className="console-muted">
        Every action is tied to this account revision and an immutable
        administrator audit record.
      </p>
      {receipt && (
        <div className="notice success" role="status">
          <strong>
            {names[receipt.action] ?? label(receipt.action)} recorded.
          </strong>
          <p>
            Account state: {label(receipt.status)} · Sessions revoked:{" "}
            {receipt.revoked_sessions}.{" "}
            {receipt.call_termination_pending
              ? "Call cleanup was pending at acceptance; check current calls below."
              : ""}
          </p>
          <small>Receipt {receipt.operation_id}</small>
        </div>
      )}
      {message && (
        <p className="notice warning" role="status">
          {message}
        </p>
      )}
      {request.storageError && (
        <p className="form-error" role="alert">
          {request.storageError}
        </p>
      )}
      {request.reference ? (
        <div className="console-inline-actions">
          <button
            className="button secondary"
            type="button"
            disabled={pending}
            onClick={() => {
              void recover();
            }}
          >
            Recover original action
          </button>
          <button
            className="button secondary"
            type="button"
            disabled={pending}
            onClick={resume}
          >
            Retry original intent
          </button>
          <span className="review-helper">Request {request.reference.key}</span>
        </div>
      ) : available.length === 0 ? (
        <p className="notice">
          No account actions are available for your permissions and this state.
        </p>
      ) : (
        <div className="console-inline-actions">
          {available.map((action) => (
            <button
              key={action}
              type="button"
              className={`button ${["BAN", "SCHEDULE_DELETION"].includes(action) ? "reject" : "secondary"}`}
              disabled={!request.ready || pending}
              onClick={() => open(action)}
            >
              {names[action]}
            </button>
          ))}
        </div>
      )}
      {selection && (
        <dialog
          ref={dialog}
          className="confirm-dialog"
          aria-labelledby="user-action-title"
          onClose={() => setSelection(null)}
          onCancel={(event) => {
            if (pending) event.preventDefault();
          }}
        >
          <form
            action={async (form) => {
              setPending(true);
              setMessage("");
              generation.current += 1;
              try {
                const localTime = String(
                  form.get("suspended_until_local") ?? "",
                );
                const time = localTime
                  ? new Date(`${localTime}:00+05:30`)
                  : null;
                if (time && !Number.isFinite(time.getTime())) {
                  setMessage("Enter a valid deadline in India time.");
                  return;
                }
                const context = {
                  action: selection.action,
                  revision: selection.revision,
                  reasonCode: String(form.get("reason_code") ?? ""),
                  until: time?.toISOString() ?? selection.until,
                  callId: String(form.get("call_id") ?? selection.callId ?? ""),
                  violation: String(
                    form.get("violation") ?? selection.violation ?? "",
                  ),
                  warningId: selection.warningId,
                };
                const hadReference = request.reference !== null;
                const reference = request.start(context);
                if (reference.reasonCode)
                  form.set("reason_code", reference.reasonCode);
                if (reference.until) {
                  form.set("suspended_until", reference.until);
                  form.set("expires_at", reference.until);
                }
                if (reference.callId) form.set("call_id", reference.callId);
                if (reference.violation)
                  form.set("violation", reference.violation);
                if (reference.warningId)
                  form.set("warning_id", reference.warningId);
                const result = await performUserAction(
                  target.user.id,
                  reference.key,
                  reference.revision!,
                  reference.action!,
                  form,
                );
                generation.current += 1;
                if (result.operation) {
                  setReceipt(result.operation);
                  setSelection(null);
                  request.finish();
                  setMessage("");
                  void onChange();
                  router.refresh();
                } else {
                  setMessage(
                    result.error ?? "The account action is unconfirmed.",
                  );
                  if (!result.uncertain && !hadReference) request.finish();
                }
              } catch {
                setMessage(
                  "The response was lost. Recover the original receipt before starting another action.",
                );
              } finally {
                setPending(false);
              }
            }}
          >
            <h2 id="user-action-title">
              {names[selection.action]} this account?
            </h2>
            <p>
              <strong>{selection.publicId}</strong> · Loaded revision{" "}
              {selection.revision}
            </p>
            <p>{descriptions[selection.action]}</p>
            {["SUSPEND", "BAN"].includes(selection.action) && (
              <label className="reason-field">
                Public restriction reason
                <select
                  name="reason_code"
                  defaultValue={selection.reasonCode ?? ""}
                  required
                  disabled={!!request.reference}
                >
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
            {["SUSPEND", "ISSUE_WARNING"].includes(selection.action) && (
              <label className="reason-field">
                {selection.action === "SUSPEND"
                  ? "Suspension ends (IST)"
                  : "Warning expires (IST)"}
                <input
                  type="datetime-local"
                  name="suspended_until_local"
                  required
                  defaultValue={istInput(selection.until)}
                  disabled={!!request.reference}
                />
              </label>
            )}
            {selection.action === "ISSUE_WARNING" && (
              <>
                <label className="reason-field">
                  Ended call UUID
                  <input
                    name="call_id"
                    required
                    defaultValue={selection.callId ?? ""}
                    disabled={!!request.reference}
                  />
                </label>
                <label className="reason-field">
                  Violation
                  <select
                    name="violation"
                    required
                    defaultValue={selection.violation ?? ""}
                    disabled={!!request.reference}
                  >
                    <option value="" disabled>
                      Choose a violation
                    </option>
                    {reasons.map((reason) => (
                      <option key={reason} value={reason}>
                        {label(reason)}
                      </option>
                    ))}
                  </select>
                </label>
              </>
            )}
            {["BAN", "SCHEDULE_DELETION"].includes(selection.action) && (
              <label className="reason-field">
                Type {selection.publicId} to confirm
                <input name="confirmation" autoComplete="off" required />
              </label>
            )}
            <label className="reason-field">
              Private audit note
              <textarea
                name="private_note"
                rows={4}
                required
                minLength={1}
                maxLength={500}
              />
            </label>
            <p className="review-helper">
              A retry uses the original action, revision and public fields.
              Re-enter its original private note; notes are never saved in
              browser storage.
            </p>
            {message && (
              <p className="form-error" role="alert">
                {message}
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
              <button
                className={`button ${["BAN", "SCHEDULE_DELETION"].includes(selection.action) ? "danger" : "primary"}`}
                disabled={pending}
              >
                {pending ? "Recording action…" : "Confirm action"}
              </button>
            </div>
          </form>
        </dialog>
      )}
    </section>
  );
  return {
    panel,
    open,
    pending: pending || !!request.reference || !request.ready,
  };
}
