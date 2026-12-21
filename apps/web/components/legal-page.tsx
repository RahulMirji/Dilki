import Link from "next/link";
import { Icon } from "./icon";
import type { LegalDocument } from "../lib/legal-drafts";
import { supportEmail } from "../lib/site";

export function LegalPage({ document }: { document: LegalDocument }) {
  const draft = document.status === "draft";
  const date = new Intl.DateTimeFormat("en-IN", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" }).format(new Date(`${document.date}T00:00:00Z`));
  return <div className="container inner-page">
    <header className="page-hero"><p className="eyebrow">The details that matter</p><h1>{document.title}</h1><p>{document.description}</p><div className="legal-topline">{draft && <span className="review-badge">Draft · Pending legal review</span>}<span>{draft ? "Draft updated" : "Effective"}: {date}</span><span>{document.version}</span></div></header>
    <div className="legal-layout"><nav className="legal-toc" aria-label="On this page"><p>On this page</p><ol>{document.sections.filter(section => section.title).map(section => <li key={section.id}><a href={`#${section.id}`}>{section.title}</a></li>)}</ol></nav>
      <article className="legal-article">{draft && <p className="legal-review-note">This is draft text for review. It is not an approved or effective policy. The final version will be published after legal review.</p>}{document.sections.map(section => <section key={section.id} id={section.id} className="legal-section">{section.title && <h2>{section.title}</h2>}{section.paragraphs.map((text, index) => <p key={index}>{text}</p>)}{section.items && <ul>{section.items.map((item, index) => <li key={index}>{item}</li>)}</ul>}</section>)}
        <section className="legal-section"><h2>Get in touch</h2><p>Email <a href={`mailto:${supportEmail}`}>{supportEmail}</a> for help with your account or questions about this document.</p></section>
        <div className="legal-related"><Link className="text-link" href={document.type === "terms" ? "/privacy" : "/terms"}>{document.type === "terms" ? "Privacy Policy" : "Terms & Conditions"}<Icon name="arrow" width={15} height={15} /></Link><Link className="text-link" href="/delete-account">Account deletion<Icon name="arrow" width={15} height={15} /></Link><Link className="text-link" href="/contact">Contact us<Icon name="arrow" width={15} height={15} /></Link></div>
      </article>
    </div>
  </div>;
}
