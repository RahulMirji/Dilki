import type { Metadata } from "next";
import localFont from "next/font/local";
import logoMark from "../../mobile/assets/art/4.0x/logo_mark.png";
import "./global.css";
import "./workspace.css";

const jakarta = localFont({
  src: [
    {
      path: "../../mobile/assets/fonts/PlusJakartaSans-Regular.ttf",
      weight: "400",
    },
    {
      path: "../../mobile/assets/fonts/PlusJakartaSans-Medium.ttf",
      weight: "500",
    },
    {
      path: "../../mobile/assets/fonts/PlusJakartaSans-SemiBold.ttf",
      weight: "600",
    },
    {
      path: "../../mobile/assets/fonts/PlusJakartaSans-Bold.ttf",
      weight: "700",
    },
  ],
  variable: "--font-jakarta",
  display: "swap",
});
const devanagari = localFont({
  src: "../../mobile/assets/fonts/NotoSansDevanagari-Regular.ttf",
  variable: "--font-hi",
  display: "swap",
  preload: false,
});
const kannada = localFont({
  src: "../../mobile/assets/fonts/NotoSansKannada-Regular.ttf",
  variable: "--font-kn",
  display: "swap",
  preload: false,
});
const tamil = localFont({
  src: "../../mobile/assets/fonts/NotoSansTamil-Regular.ttf",
  variable: "--font-ta",
  display: "swap",
  preload: false,
});
const telugu = localFont({
  src: "../../mobile/assets/fonts/NotoSansTelugu-Regular.ttf",
  variable: "--font-te",
  display: "swap",
  preload: false,
});

export const metadata: Metadata = {
  title: { default: "Dilki · Admin", template: "%s · Dilki Admin" },
  description: "Dilki administration workspace",
  robots: { index: false, follow: false },
  icons: { icon: { url: logoMark.src, type: "image/png" } },
};
export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html
      lang="en"
      className={`${jakarta.variable} ${devanagari.variable} ${kannada.variable} ${tamil.variable} ${telugu.variable}`}
    >
      <body>{children}</body>
    </html>
  );
}
