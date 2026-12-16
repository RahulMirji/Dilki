"use server";
import { unstable_rethrow } from "next/navigation";
import { AdminApiError, authorizedApi, errorMessage } from "@/lib/api";
import {
  type OperationResult,
  type ReconcileOperation,
  uuid,
} from "@/lib/operations";

export async function requestReconciliation(
  id: string,
  requestKey: string,
  form: FormData,
): Promise<OperationResult<ReconcileOperation>> {
  const reason = String(form.get("reason") ?? "").trim();
  if (!uuid(id) || !uuid(requestKey) || !reason || reason.length > 350)
    return {
      error: "Enter a private audit reason (1–350 characters).",
      code: "VALIDATION_FAILED",
    };
  try {
    return {
      operation: await authorizedApi<ReconcileOperation>(
        "payout_review",
        `/payouts/withdrawals/${id}/reconcile-requests`,
        { request_key: requestKey, reason },
      ),
    };
  } catch (error) {
    unstable_rethrow(error);
    if (!(error instanceof AdminApiError)) throw error;
    return {
      error:
        error.status >= 500
          ? "Acceptance is unconfirmed. Keep this request reference and check its recorded outcome."
          : error.code === "ADMIN_RECONCILE_BUSY"
            ? "Another reconciliation is active. Refresh this transfer to inspect that operation."
            : errorMessage(error),
      code: error.code,
      uncertain:
        error.status >= 500 || error.code === "ADMIN_OPERATION_KEY_CONFLICT",
    };
  }
}
