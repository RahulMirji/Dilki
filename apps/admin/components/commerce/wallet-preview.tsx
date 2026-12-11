"use client";
import { useEffect, useRef, useState } from "react";
import { diamondText, previewPrice, type PackDraft } from "@/lib/commerce";
import { WalletArt, WalletBalanceArt } from "./wallet-art";

/** Admin-only preview. No mobile routes or customer wallet balances are changed here. */
export function WalletPreview({
  packs,
  selected,
}: {
  packs: PackDraft[];
  selected: string;
}) {
  const stage = useRef<HTMLDivElement>(null);
  const [scale, setScale] = useState(1);
  useEffect(() => {
    const element = stage.current;
    if (!element) return;
    const measure = () =>
      setScale(
        Math.max(
          0.1,
          Math.min(1, element.clientWidth / 278, element.clientHeight / 622),
        ),
      );
    const observer = new ResizeObserver(measure);
    observer.observe(element);
    measure();
    return () => observer.disconnect();
  }, []);
  return (
    <aside className="card commerce-preview" aria-label="Customer app preview">
      <div className="commerce-panel-heading">
        <h2>Customer app preview</h2>
        <span className="commerce-pill">Preview only</span>
      </div>
      <div className="wallet-phone-stage" ref={stage}>
        <div className="wallet-phone" style={{ zoom: scale }}>
          <div className="wallet-phone-screen">
            <div className="wallet-phone-status">
              <span>9:41</span>
              <span aria-hidden="true">▮▮▮ ▰</span>
            </div>
            <div className="wallet-phone-heading">
              <span aria-hidden="true">←</span>
              <strong>Wallet</strong>
              <span>History</span>
            </div>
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
                  <b>{previewPrice(pack.price)}</b>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
      <p className="commerce-muted">Preview updates as you edit.</p>
      <small className="commerce-preview-disclaimer">
        Example balance. No customer wallet is being edited.
      </small>
    </aside>
  );
}
