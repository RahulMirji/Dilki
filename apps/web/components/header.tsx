"use client";

import Link from "next/link";
import { useState } from "react";
import { usePathname } from "next/navigation";
import { Brand } from "./brand";
import { DownloadButton } from "./download";
import { Icon } from "./icon";

export function Header() {
  const [expanded, setExpanded] = useState(false);
  const pathname = usePathname();
  const links = [{ href: "/#how-it-works", label: "How it works" }, { href: "/support", label: "Support" }, { href: "/contact", label: "Contact" }];
  return <header className="site-header">
    <div className="container header-inner">
      <Brand />
      <nav className="desktop-nav" aria-label="Main navigation">{links.map(link => <Link key={link.href} href={link.href} aria-current={pathname === link.href ? "page" : undefined}>{link.label}</Link>)}</nav>
      <div className="header-actions"><DownloadButton compact /><button type="button" className="icon-button menu-toggle" aria-label={expanded ? "Close navigation" : "Open navigation"} aria-expanded={expanded} aria-controls="mobile-navigation" onClick={() => setExpanded(!expanded)}><Icon name={expanded ? "close" : "menu"} /></button></div>
    </div>
    <nav id="mobile-navigation" className="mobile-nav" aria-label="Mobile navigation" hidden={!expanded}>
      {links.map(link => <Link key={link.href} href={link.href} onClick={() => setExpanded(false)} aria-current={pathname === link.href ? "page" : undefined}>{link.label}<Icon name="arrow" width={18} height={18} /></Link>)}
      <Link href="/terms" onClick={() => setExpanded(false)}>Terms &amp; Conditions</Link><Link href="/privacy" onClick={() => setExpanded(false)}>Privacy Policy</Link>
    </nav>
  </header>;
}
