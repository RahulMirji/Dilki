import type { Metadata } from "next";
import { cache } from "react";
import { LegalPage } from "../../components/legal-page";
import { getLegalDocument } from "../../lib/legal";

const document = cache(() => getLegalDocument("privacy"));
export async function generateMetadata(): Promise<Metadata> {
  const policy = await document();
  return { title: "Privacy Policy", description: policy.description, alternates: { canonical: "/privacy" }, robots: policy.status === "draft" ? { index: false, follow: true } : undefined };
}
export default async function PrivacyPage() { return <LegalPage document={await document()} />; }
