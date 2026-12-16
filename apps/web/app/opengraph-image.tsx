import { ImageResponse } from "next/og";

export const dynamic = "force-static";
export const alt = "Dilki — Talk to someone who gets you. Voice calls, video calls and chat.";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

export default function OpenGraphImage() {
  return new ImageResponse(<div style={{ display: "flex", width: "100%", height: "100%", flexDirection: "column", justifyContent: "center", padding: "85px", background: "#fff4d6", color: "#10233f", fontFamily: "sans-serif" }}><div style={{ display: "flex", fontSize: 38, fontWeight: 700, marginBottom: 45 }}>Dilki<span style={{ color: "#e94b4b" }}>.</span></div><div style={{ fontSize: 73, fontWeight: 700, letterSpacing: -3, lineHeight: 1.1 }}>Talk to someone</div><div style={{ fontSize: 73, fontWeight: 700, letterSpacing: -3, lineHeight: 1.1, color: "#4665e8" }}>who gets you.</div><div style={{ display: "flex", marginTop: 35, fontSize: 23 }}>Voice calls · Video calls · Chat</div></div>, size);
}
