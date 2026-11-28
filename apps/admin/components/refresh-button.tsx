"use client";
import { useRouter } from "next/navigation";
import { useTransition } from "react";
import { Icon } from "./icons";
export function RefreshButton() {
  const router = useRouter();
  const [pending, start] = useTransition();
  return (
    <button
      className="button secondary compact"
      aria-label={pending ? "Refreshing workspace" : "Refresh workspace"}
      disabled={pending}
      onClick={() => start(() => router.refresh())}
    >
      <Icon name="refresh" className={pending ? "spinning" : ""} />
      <span>{pending ? "Refreshing…" : "Refresh"}</span>
    </button>
  );
}
