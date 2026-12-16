import "server-only";
import { AdminApiError } from "./api";

export function requiredInteger(form: FormData, name: string) {
  const raw = form.get(name);
  if (
    typeof raw !== "string" ||
    !/^\d+$/.test(raw) ||
    !Number.isSafeInteger(Number(raw))
  )
    throw new Error("INVALID_INPUT");
  return Number(raw);
}
export function publicationError(error: unknown): string {
  if (error instanceof AdminApiError) {
    if (error.status === 403)
      return "Your account does not have permission to publish these changes.";
    if (error.status === 409)
      return "These settings changed after you opened them. Refresh to review the current version before publishing.";
    if ([400, 422].includes(error.status))
      return "These values could not be published. Check the amounts, pack values and offer terms.";
    return "Publication could not be confirmed. Refresh to check the current version before trying again.";
  }
  return "Check every amount and required field before publishing.";
}
