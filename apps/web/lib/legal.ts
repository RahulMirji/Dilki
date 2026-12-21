import "server-only";
import { drafts, type LegalDocument } from "./legal-drafts";

export async function getLegalDocument(type: "terms" | "privacy"): Promise<LegalDocument> {
  // Policies are bundled at build time. Review edits, rebuild and deploy to update them.
  return drafts[type];
}
