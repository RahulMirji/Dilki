import Link from "next/link";
import { Brand } from "./brand";
import { supportEmail } from "../lib/site";

export function Footer() {
  return <footer className="site-footer"><div className="container">
    <div className="footer-main"><div><Brand footer /><p>Real conversations.<br className="mobile-break" /> Meaningful connections.</p></div>
      <nav aria-label="Footer navigation"><Link href="/terms">Terms &amp; Conditions</Link><Link href="/privacy">Privacy Policy</Link><Link href="/support">Support</Link><Link href="/contact">Contact</Link><Link href="/delete-account">Delete account</Link></nav>
    </div>
    <div className="footer-bottom"><span>© {new Date().getFullYear()} Dilki. All rights reserved.</span><a href={`mailto:${supportEmail}`}>{supportEmail}</a><span>Made for meaningful conversations.</span></div>
  </div></footer>;
}
