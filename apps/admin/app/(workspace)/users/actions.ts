"use server";
import { unstable_rethrow } from "next/navigation";
import {
  AdminApiError,
  authorizedApi,
  errorMessage,
  requireCapability,
} from "@/lib/api";
import {
  type OperationResult,
  type PageResult,
  type UserItem,
  type UserReceipt,
  uuid,
} from "@/lib/operations";

export async function lookupUsers(
  form: FormData,
): Promise<{ result?: PageResult<UserItem>; error?: string }> {
  let phone = String(form.get("phone") ?? "").replace(/[\s()-]/g, "");
  if (/^\d{10}$/.test(phone)) phone = `+91${phone}`;
  if (!/^\+[1-9]\d{7,14}$/.test(phone))
    return { error: "Enter a valid phone number with its country code." };
  try {
    return {
      result: await authorizedApi<PageResult<UserItem>>(
        "users_read",
        "/users/lookup",
        { phone },
      ),
    };
  } catch (error) {
    unstable_rethrow(error);
    return { error: errorMessage(error) };
  }
}
export async function performUserAction(
  account: string,
  requestKey: string,
  revision: string,
  action: string,
  form: FormData,
): Promise<OperationResult<UserReceipt>> {
  const note = String(form.get("private_note") ?? "").trim();
  const actions = [
    "SUSPEND",
    "RESUME",
    "BAN",
    "UNBAN",
    "FORCE_LOGOUT",
    "SCHEDULE_DELETION",
    "CANCEL_DELETION",
    "ISSUE_WARNING",
    "REVERSE_WARNING",
  ];
  if (
    !uuid(account) ||
    !uuid(requestKey) ||
    !/^\d{1,20}$/.test(revision) ||
    !actions.includes(action) ||
    !note ||
    note.length > 500
  )
    return {
      error:
        "Check the action and enter a private audit note (1–500 characters).",
      code: "VALIDATION_FAILED",
    };
  let path = `/users/${account}/actions`;
  let payload: object = {
    request_key: requestKey,
    expected_revision: revision,
    action,
    private_note: note,
    ...(["SUSPEND", "BAN"].includes(action)
      ? { reason_code: String(form.get("reason_code") ?? "") }
      : {}),
    ...(action === "SUSPEND"
      ? { suspended_until: String(form.get("suspended_until") ?? "") }
      : {}),
    ...(["BAN", "SCHEDULE_DELETION"].includes(action)
      ? { confirmation: String(form.get("confirmation") ?? "") }
      : {}),
  };
  if (action === "ISSUE_WARNING") {
    path = `/users/${account}/warnings`;
    payload = {
      request_key: requestKey,
      expected_revision: revision,
      private_note: note,
      call_id: String(form.get("call_id") ?? ""),
      violation: String(form.get("violation") ?? ""),
      expires_at: String(form.get("expires_at") ?? ""),
    };
  }
  if (action === "REVERSE_WARNING") {
    const warning = String(form.get("warning_id") ?? "");
    if (!uuid(warning))
      return { error: "Invalid warning reference.", code: "VALIDATION_FAILED" };
    path = `/users/${account}/warnings/${warning}/reverse`;
    payload = {
      request_key: requestKey,
      expected_revision: revision,
      private_note: note,
    };
  }
  try {
    await requireCapability("users_read");
    const capability = ["SCHEDULE_DELETION", "CANCEL_DELETION"].includes(action)
      ? "users_delete"
      : "users_manage";
    return {
      operation: await authorizedApi<UserReceipt>(capability, path, payload),
    };
  } catch (error) {
    unstable_rethrow(error);
    if (!(error instanceof AdminApiError)) throw error;
    return {
      error:
        error.status >= 500
          ? "The action outcome is unconfirmed. Keep this reference and recover its receipt before taking another action."
          : errorMessage(error),
      code: error.code,
      uncertain:
        error.status >= 500 || error.code === "ADMIN_OPERATION_CONFLICT",
    };
  }
}
