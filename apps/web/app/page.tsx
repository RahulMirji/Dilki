import type { Metadata } from "next";
import Link from "next/link";
import { DownloadButton } from "../components/download";
import { PhonePreview } from "../components/phone-preview";
import { Icon, type IconName } from "../components/icon";

export const metadata: Metadata = { alternates: { canonical: "/" } };

const features: { icon: IconName; title: string; body: string }[] = [
  { icon: "phone", title: "Voice calls", body: "A friendly voice. A fresh perspective. A conversation that feels like you." },
  { icon: "video", title: "Video calls", body: "See the smile behind the hello. Make your conversations more personal." },
  { icon: "chat", title: "Chat", body: "Start with a message. Take your time and get to know your host." },
];

export default function HomePage() {
  return <>
    <section className="hero container" aria-labelledby="hero-title">
      <div className="hero-copy"><h1 id="hero-title">Talk to someone<br />who <span>gets you.</span></h1><p className="hero-description">Discover verified hosts for one-to-one voice calls, video calls and chat.</p><DownloadButton /><p className="hero-fine-print"><span>18+</span>For adults only<span className="fine-print-dot">·</span>Paid conversations</p></div>
      <PhonePreview />
    </section>
    <section className="features-section container" aria-labelledby="features-title">
      <div className="section-heading"><p className="eyebrow">A little connection. A better day.</p><h2 id="features-title">A conversation, your way.</h2><p>However you like to connect, there’s a place for you here.</p></div>
      <div className="feature-grid">{features.map(feature => <article className="feature-card" key={feature.title}><span className="feature-icon"><Icon name={feature.icon} width={35} height={35} /></span><h3>{feature.title}</h3><p>{feature.body}</p></article>)}</div>
    </section>
    <section id="how-it-works" className="steps-section container" aria-labelledby="steps-title">
      <div className="section-heading"><p className="eyebrow">From hello to a real conversation</p><h2 id="steps-title">Start talking in three steps.</h2></div>
      <ol className="steps-grid">{[
        ["Create your account", "Sign up, set up your profile and make yourself at home."],
        ["Choose a host", "Find someone you’d like to talk to, in a language you’re comfortable with."],
        ["Add diamonds & connect", "Add diamonds in the app, check the rate and start a call or chat."],
      ].map(([title, body], index) => <li key={title}><span className="step-number">0{index + 1}</span><h3>{title}</h3><p>{body}</p></li>)}</ol>
      <p className="billing-note"><Icon name="diamond" width={16} height={16} />Calls are paid. Chat may incur charges. Rates are shown in the app.</p>
    </section>
    <section className="trust-section container" aria-labelledby="trust-title"><div className="trust-panel"><div className="trust-heading"><span className="trust-icon"><Icon name="shield" width={30} height={30} /></span><div><p className="eyebrow">A space built with care</p><h2 id="trust-title">Good conversations start with trust.</h2></div></div><div className="trust-items"><span><Icon name="shield" />Verified hosts</span><span><Icon name="flag" />Report &amp; block</span><span><Icon name="users" />Adults 18+ only</span></div><Link className="text-link" href="/support">Visit Support<Icon name="arrow" width={17} height={17} /></Link></div></section>
    <section className="closing-section container"><h2>Your next conversation<br />starts with a hello.</h2><p>Find your kind of connection on Dilki.</p><DownloadButton /></section>
  </>;
}
