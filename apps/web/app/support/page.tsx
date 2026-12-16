import type { Metadata } from "next";
import Link from "next/link";
import { Icon } from "../../components/icon";
import { emailLink, supportEmail } from "../../lib/site";

export const metadata: Metadata = { title: "Help & Support", description: "Get help with your Dilki account, calls, diamonds, payments and safety.", alternates: { canonical: "/support" } };

const questions = [
  { question: "What is Dilki?", answer: <>Dilki helps adults discover verified hosts for one-to-one voice calls, video calls and chat. You choose who to connect with from the hosts available in the app.</> },
  { question: "Who can use Dilki?", answer: <>Dilki is for adults aged 18 and over. Create an account with a phone number you control and provide accurate profile information.</> },
  { question: "How do I sign in or get help with an OTP?", answer: <>Enter your registered phone number in the app and follow the verification steps. Check that the number is correct and that your phone can receive SMS. If a code has not arrived, wait for the resend option. Never share an OTP with anyone, including support.</> },
  { question: "How do diamonds and call charges work?", answer: <>Diamonds are the credits used for eligible conversations in Dilki. Check the call rate and any chat charge displayed in the app before connecting. Some chat usage may be free before paid usage applies. Package availability, balances and billing details are shown in the app.</> },
  { question: "Why can’t I call a host?", answer: <>The host may be offline, busy or unavailable for that call type. Check your internet connection, app permissions and diamond balance, then choose an available host. A listed profile does not guarantee that a call can connect immediately.</> },
  { question: "What should I do if a payment or balance looks wrong?", answer: <>Email <a href={emailLink("Dilki payment support")}>{supportEmail}</a> with the transaction reference, date and a description of the issue. A screenshot with sensitive details hidden can help. Never send a card PIN, password, bank OTP or full payment credentials.</> },
  { question: "How do I report or block someone?", answer: <>Use the report or block action available on the person’s profile, in the conversation or in the app’s safety tools. Describe what happened so it can be reviewed. You can also email support. If you face immediate danger, contact your local emergency services first.</> },
  { question: "How can I become a host?", answer: <>Follow the host application flow available in the app. Hosts must complete verification and the required onboarding steps. Earnings and withdrawal features depend on eligibility and availability; no income is guaranteed.</> },
  { question: "How do I delete my account?", answer: <>Open your account settings and choose account deletion. Follow the confirmation steps and read the deletion date shown. Uninstalling the app does not delete your account. See our <Link href="/delete-account">account deletion guide</Link>, or email support if you cannot sign in.</> },
];

export default function SupportPage() {
  return <div className="container inner-page"><header className="page-hero"><p className="eyebrow">A little help, right here</p><h1>How can we help?</h1><p>From your first hello to account questions, find answers here. Still stuck? We’re an email away.</p></header>
    <div className="support-layout"><section className="faq-group" aria-labelledby="faq-title"><h2 id="faq-title">Frequently asked questions</h2>{questions.map(({ question, answer }) => <details className="faq" key={question}><summary>{question}<Icon name="chevron" width={18} height={18} /></summary><div className="faq-answer">{answer}</div></details>)}</section>
      <aside className="help-sidebar"><div className="help-card"><span className="feature-icon"><Icon name="mail" /></span><h2>Let’s sort it out.</h2><p>Tell us what happened and which part of the app you need help with.</p><a className="button" href={emailLink("Dilki support")}>Email support<Icon name="arrow" width={16} height={16} /></a><a className="support-address" href={`mailto:${supportEmail}`}>{supportEmail}</a><small>Please don’t send passwords, OTPs or full bank/card details.</small></div><div className="safety-note"><h3><Icon name="shield" width={19} height={19} />Your safety matters</h3><p>You can end a conversation at any time. Report or block someone if they make you uncomfortable. Dilki is not an emergency service.</p></div></aside>
    </div>
  </div>;
}
