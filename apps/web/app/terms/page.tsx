import type { Metadata } from "next";
import { cache } from "react";
import { LegalPage } from "../../components/legal-page";
import { getLegalDocument } from "../../lib/legal";

const document = cache(() => getLegalDocument("terms"));
export async function generateMetadata(): Promise<Metadata> {
  const policy = await document();
  return { title: "Terms & Conditions", description: policy.description, alternates: { canonical: "/terms" }, robots: policy.status === "draft" ? { index: false, follow: true } : undefined };
}
export default async function TermsPage() { return <LegalPage document={await document()} />; }
