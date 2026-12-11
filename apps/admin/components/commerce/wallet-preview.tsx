"use client";
import { useLayoutEffect, useRef, useState, type ReactNode } from "react";
import { diamondText, previewPrice, type PackDraft } from "@/lib/commerce";
import { WalletArt, WalletBalanceArt } from "./wallet-art";

const PHONE_WIDTH = 300;
const PHONE_HEIGHT = 640;

/** The campaign builder's 300×640 frame, sized to this admin panel rather than the whole window. */
function PhoneFrame({ children }: { children: ReactNode }) {
  const stage = useRef<HTMLDivElement>(null);
  const [scale, setScale] = useState(1);
  useLayoutEffect(() => {
    const element = stage.current;
    if (!element) return;
    const measure = () =>
      setScale(
        Math.max(
          0.1,
          Math.min(
            1,
            element.clientWidth / PHONE_WIDTH,
            element.clientHeight / PHONE_HEIGHT,
          ),
        ),
      );
    const observer = new ResizeObserver(measure);
    observer.observe(element);
    measure();
    return () => observer.disconnect();
  }, []);
  return (
    <div className="wallet-phone-stage" ref={stage}>
      <div
        className="wallet-phone-size"
        style={{ width: PHONE_WIDTH * scale, height: PHONE_HEIGHT * scale }}
      >
        <div className="wallet-phone" style={{ transform: `scale(${scale})` }}>
          <div className="wallet-phone-viewport">
            <div className="wallet-phone-camera" aria-hidden="true" />
            {children}
          </div>
        </div>
      </div>
    </div>
  );
}

function StatusBar() {
  return (
    <div className="wallet-phone-status">
      <span>9:41</span>
      <span className="wallet-phone-status-icons" aria-hidden="true">
        <span className="wallet-phone-signal">
          {[4, 6, 8, 10].map((height) => (
            <span key={height} style={{ height }} />
          ))}
        </span>
        <svg viewBox="0 0 20 16" fill="none">
          <path
            d="M2 5a12 12 0 0 1 16 0M5 8a7 7 0 0 1 10 0M8 11a3 3 0 0 1 4 0"
            stroke="currentColor"
            strokeWidth="1.8"
            strokeLinecap="round"
          />
          <circle cx="10" cy="14" r="1" fill="currentColor" />
        </svg>
        <span className="wallet-phone-battery">
          <span />
        </span>
      </span>
    </div>
  );
}

function PricePill({ value }: { value: string }) {
  const label = previewPrice(value);
  return (
    <b className="wallet-phone-price">
      <span style={{ fontSize: label.length > 7 ? 9 : 13 }}>{label}</span>
    </b>
  );
}

/** Admin-only preview. No mobile routes or customer wallet balances are changed here. */
export function WalletPreview({
  packs,
  selected,
}: {
  packs: PackDraft[];
  selected: string;
}) {
  return (
    <aside className="card commerce-preview" aria-label="Wallet emulator">
      <PhoneFrame>
        <div className="wallet-phone-screen">
          <StatusBar />
          <div className="wallet-phone-heading">
            <span aria-hidden="true">←</span>
            <strong>Wallet</strong>
            <span>History</span>
          </div>
          <div
            className="wallet-phone-content"
            role="region"
            aria-label="Wallet contents"
            tabIndex={0}
          >
            <div className="wallet-phone-balance">
              <WalletBalanceArt />
              <span>Your Balance</span>
              <strong>
                <WalletArt />0 <small>Diamonds</small>
              </strong>
            </div>
            <h3>Add Diamonds</h3>
            <div className="wallet-phone-grid">
              {packs.map((pack, index) => (
                <div
                  key={pack.code}
                  className={`wallet-phone-pack ${index === 4 ? "popular" : ""} ${pack.code === selected ? "preview-selected" : ""}`}
                >
                  {index === 4 && (
                    <span className="wallet-phone-popular">♛ Popular</span>
                  )}
                  <WalletArt index={index} />
                  <strong>{diamondText(pack.diamonds)}</strong>
                  <span>Diamonds</span>
                  <PricePill value={pack.price} />
                </div>
              ))}
            </div>
          </div>
          <div className="wallet-phone-home" aria-hidden="true">
            <span />
          </div>
        </div>
      </PhoneFrame>
    </aside>
  );
}
