import type { Metadata } from "next";
import localFont from "next/font/local";
import mark from "../assets/dilki-brand-mark.webp";
import { Header } from "../components/header";
import { Footer } from "../components/footer";
import { DownloadProvider } from "../components/download";
import { siteUrl } from "../lib/site";
import "./globals.css";

const jakarta = localFont({ src: [
  { path: "../assets/fonts/PlusJakartaSans-Regular.ttf", weight: "400" },
  { path: "../assets/fonts/PlusJakartaSans-Medium.ttf", weight: "500" },
  { path: "../assets/fonts/PlusJakartaSans-SemiBold.ttf", weight: "600" },
  { path: "../assets/fonts/PlusJakartaSans-Bold.ttf", weight: "700" },
], variable: "--font-jakarta", display: "swap" });

export const metadata: Metadata = {
  ...(siteUrl ? { metadataBase: siteUrl } : {}),
  title: { default: "Dilki — Talk to someone who gets you", template: "%s · Dilki" },
  description: "Discover verified hosts for one-to-one voice calls, video calls and chat on Dilki. Real conversations. Meaningful connections. For adults 18+.",
  icons: { icon: { url: mark.src, type: "image/webp" } },
  openGraph: { type: "website", siteName: "Dilki", locale: "en_IN" },
  twitter: { card: "summary_large_image" },
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return <html lang="en" className={jakarta.variable}><body><DownloadProvider>
    <a className="skip-link" href="#main-content">Skip to content</a>
    <Header /><main id="main-content">{children}</main><Footer />
  </DownloadProvider></body></html>;
}
