"use client";
import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import type { AdminProfile } from "@/lib/types";
import { Icon } from "./icons";

export function WorkspaceSearch({ admin }: { admin: AdminProfile }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [query, setQuery] = useState("");
  const links = [
    { title: "Overview", href: "/", show: true },
    { title: "Host verification", href: "/kyc", show: true },
    {
      title: "Financial KYC",
      href: "/financial-kyc",
      show: admin.capabilities.kyc_review,
    },
    {
      title: "Withdrawals",
      href: "/withdrawals",
      show: admin.capabilities.payout_review,
    },
    { title: "Users", href: "/users", show: admin.capabilities.users_read },
    {
      title: "Wallet payments",
      href: "/commerce",
      show: admin.capabilities.finance_read,
    },
  ].filter(
    (link) =>
      link.show &&
      link.title.toLowerCase().includes(query.trim().toLowerCase()),
  );
  useEffect(() => {
    const shortcut = (event: KeyboardEvent) => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k") {
        event.preventDefault();
        setQuery("");
        if (!dialog.current?.open) dialog.current?.showModal();
      }
    };
    document.addEventListener("keydown", shortcut);
    return () => document.removeEventListener("keydown", shortcut);
  }, []);
  return (
    <>
      <button
        className="icon-button workspace-search-button"
        type="button"
        aria-label="Search workspace"
        title="Search workspace (⌘K / Ctrl+K)"
        onClick={() => {
          setQuery("");
          dialog.current?.showModal();
        }}
      >
        <Icon name="search" />
      </button>
      <dialog
        ref={dialog}
        className="workspace-search-dialog"
        aria-labelledby="workspace-search-heading"
      >
        <div className="search-dialog-heading">
          <h2 id="workspace-search-heading">Find a workspace section</h2>
          <button
            className="icon-button"
            type="button"
            aria-label="Close search"
            onClick={() => dialog.current?.close()}
          >
            <Icon name="close" />
          </button>
        </div>
        <label className="sr-only" htmlFor="workspace-search-input">
          Section name
        </label>
        <input
          id="workspace-search-input"
          autoFocus
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder="Search sections…"
          autoComplete="off"
        />
        <nav aria-label="Workspace search results">
          {links.length ? (
            links.map((link) => (
              <Link
                href={link.href}
                key={link.href}
                onClick={() => dialog.current?.close()}
              >
                {link.title}
                <Icon name="forward" />
              </Link>
            ))
          ) : (
            <p>No matching sections.</p>
          )}
        </nav>
        <p className="search-hint">Esc to close · Search workspace sections</p>
      </dialog>
    </>
  );
}
