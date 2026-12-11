"use client";

import { useEffect, useRef, useState } from "react";
import {
  diamondText,
  previewPrice,
  validatePack,
  type Commerce,
  type PackDraft,
} from "@/lib/commerce";
import { Icon } from "../icons";
import { WalletArt } from "./wallet-art";

export function PackEditor({
  pack,
  index,
  data,
  canEdit,
  onApply,
  onClose,
}: {
  pack: PackDraft;
  index: number;
  data: Commerce;
  canEdit: boolean;
  onApply: (pack: PackDraft) => void;
  onClose: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [draft, setDraft] = useState(pack);
  const [error, setError] = useState("");
  useEffect(() => {
    const element = dialog.current;
    element?.showModal();
    return () => element?.close();
  }, []);
  const close = () => {
    dialog.current?.close();
    onClose();
  };
  const edit = (field: "name" | "price" | "diamonds", value: string) => {
    setError("");
    setDraft((current) => ({ ...current, [field]: value }));
  };
  return (
    <dialog
      ref={dialog}
      className="commerce-review-dialog commerce-pack-dialog"
      aria-labelledby="pack-editor-title"
      aria-describedby="pack-editor-hint"
      onCancel={(event) => {
        event.preventDefault();
        close();
      }}
    >
      <form
        onSubmit={(event) => {
          event.preventDefault();
          if (!canEdit) return;
          const problem = validatePack(draft, data);
          setError(problem ?? "");
          if (!problem) {
            dialog.current?.close();
            onApply({ ...draft, name: draft.name.trim() });
          }
        }}
      >
        <div className="commerce-pack-dialog-heading">
          <h2 id="pack-editor-title">
            {canEdit ? "Edit recharge pack" : "Recharge pack details"}
          </h2>
          <button
            className="commerce-pack-close"
            type="button"
            onClick={close}
            aria-label="Close pack editor"
          >
            <Icon name="close" />
          </button>
        </div>
        <div className="commerce-pack-draft-preview">
          <WalletArt index={index} />
          <div>
            <strong>{draft.name || "Untitled pack"}</strong>
            <span>{diamondText(draft.diamonds)} diamonds</span>
          </div>
          <b>{previewPrice(draft.price)}</b>
        </div>
        <fieldset disabled={!canEdit}>
          <legend className="sr-only">Selected pack details</legend>
          <div className="commerce-pack-fields">
            <label>
              Pack name
              <input
                value={draft.name}
                onChange={(event) => edit("name", event.target.value)}
                maxLength={80}
                autoComplete="off"
                required
                autoFocus={canEdit}
              />
            </label>
            <label>
              Diamonds
              <input
                inputMode="decimal"
                value={draft.diamonds}
                onChange={(event) => edit("diamonds", event.target.value)}
                maxLength={40}
                autoComplete="off"
                required
              />
            </label>
            <label>
              Customer pays (₹)
              <span className="commerce-money-input">
                <span aria-hidden="true">₹</span>
                <input
                  inputMode="decimal"
                  value={draft.price}
                  onChange={(event) => edit("price", event.target.value)}
                  maxLength={40}
                  autoComplete="off"
                  required
                />
              </span>
            </label>
          </div>
        </fieldset>
        {error && (
          <p className="commerce-error" role="alert">
            {error}
          </p>
        )}
        <p id="pack-editor-hint" className="commerce-pack-edit-hint">
          {canEdit
            ? "Apply changes to your draft, then review and publish when ready."
            : "This pack is available to view with your current permissions."}
        </p>
        <div className="dialog-actions">
          <button className="button secondary" type="button" onClick={close}>
            {canEdit ? "Cancel" : "Done"}
          </button>
          {canEdit && (
            <button className="button primary" type="submit">
              Apply to draft
            </button>
          )}
        </div>
      </form>
    </dialog>
  );
}
