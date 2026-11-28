"use client";
import { Icon } from "@/components/icons";
export default function ErrorPage({ reset }: { reset: () => void }) {
  return (
    <div className="standalone-state">
      <span className="empty-icon">
        <Icon name="refresh" width="30" height="30" />
      </span>
      <h1>We couldn’t load the workspace.</h1>
      <p>Please check your connection and try again.</p>
      <button className="button primary" onClick={reset}>
        Try again
      </button>
    </div>
  );
}
