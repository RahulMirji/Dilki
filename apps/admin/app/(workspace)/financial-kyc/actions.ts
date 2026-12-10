"use server";
import { revalidatePath } from "next/cache";
import { unstable_rethrow } from "next/navigation";
import { AdminApiError, authorizedApi, errorMessage } from "@/lib/api";
import { uuid } from "@/lib/operations";

export async function financialDecision(
  account: string,
  form: FormData,
): Promise<{
  confirmed?: boolean;
  error?: string;
  uncertain?: boolean;
  conflict?: boolean;
}> {
  if (!uuid(account)) return { error: "Invalid account reference." };
  const decision = String(form.get("decision")),
    reason = String(form.get("reason") ?? "").trim();
  const revision = Number(form.get("revision")),
    method_version = Number(form.get("method_version"));
  if (
    !["APPROVED", "REJECTED"].includes(decision) ||
    !Number.isSafeInteger(revision) ||
    revision < 1 ||
    !Number.isSafeInteger(method_version) ||
    method_version < 1 ||
    !reason ||
    reason.length > 350
  )
    return {
      error: "Check the revision and enter an audit note (1–350 characters).",
    };
  try {
    await authorizedApi("kyc_review", `/payouts/kyc/${account}/decision`, {
      revision,
      method_version,
      decision,
      reason,
      ...(decision === "REJECTED"
        ? { reason_code: String(form.get("reason_code") ?? "") }
        : {
            manifest_token: String(form.get("manifest_token") ?? ""),
            reviewed_document_ids: form
              .getAll("reviewed_document_ids")
              .map(String),
          }),
    });
  } catch (error) {
    unstable_rethrow(error);
    if (!(error instanceof AdminApiError)) throw error;
    return {
      error:
        error.status >= 500
          ? "The decision is unconfirmed. Refresh this record and its history before retrying."
          : errorMessage(error),
      uncertain: error.status >= 500,
      conflict: error.status === 409,
    };
  }
  revalidatePath("/financial-kyc");
  revalidatePath(`/financial-kyc/${account}`);
  return { confirmed: true };
}
