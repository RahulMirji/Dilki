"use client";

import { createContext, useContext, useRef, type ReactNode } from "react";
import { Icon } from "./icon";

const DownloadContext = createContext<(() => void) | null>(null);

export function DownloadProvider({ children }: { children: ReactNode }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const close = () => dialog.current?.close();
  return <DownloadContext.Provider value={() => dialog.current?.showModal()}>
    {children}
    <dialog ref={dialog} className="download-dialog" aria-labelledby="download-title" aria-describedby="download-description" onClick={event => {
      if (event.target !== event.currentTarget) return;
      const bounds = event.currentTarget.getBoundingClientRect();
      if (event.clientX < bounds.left || event.clientX > bounds.right || event.clientY < bounds.top || event.clientY > bounds.bottom) close();
    }}>
      <button type="button" className="dialog-close icon-button" aria-label="Close download message" onClick={close}><Icon name="close" /></button>
      <span className="dialog-icon"><Icon name="download" width={32} height={32} /></span>
      <p className="eyebrow">A good conversation is worth the wait</p>
      <h2 id="download-title">Coming soon</h2>
      <p id="download-description">We’re getting Dilki ready for you. Check back here for the app download.</p>
      <button type="button" className="button" onClick={close}>Got it <Icon name="check" width={19} height={19} /></button>
    </dialog>
  </DownloadContext.Provider>;
}

export function DownloadButton({ compact = false }: { compact?: boolean }) {
  const open = useContext(DownloadContext);
  return <button type="button" className={`button download-button${compact ? " button-compact" : ""}`} aria-haspopup="dialog" onClick={() => open?.()}>
    <Icon name="download" width={20} height={20} /><span>Download app</span>
  </button>;
}
