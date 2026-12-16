import type { Metadata } from "next";
import Link from "next/link";
import { Icon } from "../../components/icon";
import { emailLink, grievanceEmail, operatorName, supportEmail } from "../../lib/site";

export const metadata: Metadata = { title: "Contact us", description: "Contact Dilki for account help, payment questions, safety concerns and privacy requests.", alternates: { canonical: "/contact" } };

export default function ContactPage() {
  return <div className="container inner-page"><header className="page-hero"><p className="eyebrow">We’re here to listen</p><h1>A question? Say hello.</h1><p>Need a hand with Dilki, have feedback, or want to raise a concern? Reach out and tell us a little about it.</p></header>
    <div className="contact-grid"><section className="contact-card"><span className="feature-icon"><Icon name="mail" width={29} height={29} /></span><h2>Talk to our support team</h2><p>For account access, calls, payments, safety concerns and privacy requests.</p><a className="contact-email" href={`mailto:${supportEmail}`}>{supportEmail}</a><a className="button" href={emailLink("Hello Dilki")}>Send an email<Icon name="arrow" width={18} height={18} /></a>{operatorName && <p>Operated by {operatorName}.</p>}{grievanceEmail && <p>For formal grievances: <a href={`mailto:${grievanceEmail}`}>{grievanceEmail}</a>.</p>}</section>
      <section className="contact-card"><span className="feature-icon"><Icon name="chat" width={29} height={29} /></span><h2>A few details help us help.</h2><p>To make it easier to understand your request, include:</p><ul><li>A short description of what happened.</li><li>The app screen or feature involved.</li><li>The approximate date and time.</li><li>A transaction reference, if it’s a payment question.</li><li>A screenshot, with private details hidden.</li></ul><p>Never send passwords, OTPs, full card numbers or unrequested identity documents.</p></section></div>
    <div className="contact-bottom"><p>You might find your answer in our help centre.</p><Link className="text-link" href="/support">Browse common questions<Icon name="arrow" width={16} height={16} /></Link></div>
  </div>;
}
