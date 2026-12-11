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
  return (
    <aside className="card commerce-preview" aria-label="Customer app preview">
      <div className="commerce-panel-heading">
        <h2>Customer app preview</h2>
        <span className="commerce-pill">Preview only</span>
      </div>
      <div className="wallet-phone">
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
      <p className="commerce-muted">Preview updates as you edit.</p>
      <small className="commerce-preview-disclaimer">
        Example balance. No customer wallet is being edited.
      </small>
    </aside>
  );
}
