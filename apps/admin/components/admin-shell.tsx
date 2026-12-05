"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useActionState, useEffect, useRef, useState } from "react";
import { logoutAction } from "@/app/actions";
import {
  basePath,
  initials,
  route,
  type AdminProfile,
  type Dashboard,
  type FormState,
} from "@/lib/types";
import { Brand, Icon } from "./icons";
import { RefreshButton } from "./refresh-button";

function Menu({
  label,
  children,
  className = "",
}: {
  label: React.ReactNode;
  children: React.ReactNode;
  className?: string;
}) {
  const ref = useRef<HTMLDetailsElement>(null);
  useEffect(() => {
    const close = (event: PointerEvent) => {
      if (!ref.current?.contains(event.target as Node) && ref.current)
        ref.current.open = false;
    };
    const escape = (event: KeyboardEvent) => {
      if (event.key === "Escape" && ref.current) ref.current.open = false;
    };
    document.addEventListener("pointerdown", close);
    document.addEventListener("keydown", escape);
    return () => {
      document.removeEventListener("pointerdown", close);
      document.removeEventListener("keydown", escape);
    };
  }, []);
  return (
    <details ref={ref} className={`dropdown ${className}`}>
      <summary>{label}</summary>
      <div className="dropdown-panel">{children}</div>
    </details>
  );
}
function LogoutForm() {
  const [state, action, pending] = useActionState<FormState>(logoutAction, {});
  return (
    <form action={action}>
      <button className="logout-button" disabled={pending}>
        <Icon name="logout" />
        {pending ? "Signing out…" : "Log out"}
      </button>
      {state.error && (
        <p className="form-error" role="alert">
          {state.error}
        </p>
      )}
    </form>
  );
}
export function AdminShell({
  admin,
  initialSummary,
  children,
}: {
  admin: AdminProfile;
  initialSummary: Dashboard;
  children: React.ReactNode;
}) {
  const pathname = usePathname().replace(basePath, "") || "/";
  const isKyc = pathname.startsWith("/kyc");
  const isCommerce=pathname.startsWith('/commerce');
  const isReview = isKyc && pathname !== "/kyc";
  const [summary, setSummary] = useState(initialSummary);
  const [avatarFailed, setAvatarFailed] = useState(false);
  const refreshedAt = new Intl.DateTimeFormat("en-IN", {
    timeZone: "Asia/Kolkata",
    hour: "numeric",
    minute: "2-digit",
  }).format(new Date(summary.server_time));
  const router = useRouter();
  useEffect(() => setSummary(initialSummary), [initialSummary]);
  useEffect(() => {
    const controller = new AbortController();
    const refresh = async () => {
      if (document.visibilityState !== "visible") return;
      try {
        const response = await fetch(route("/api/summary"), {
          cache: "no-store",
          signal: controller.signal,
        });
        if (response.status === 401) {
          router.replace("/login?expired=1");
          return;
        }
        if (response.ok) setSummary(await response.json());
      } catch {
        /* Keep the last confirmed count during a temporary network failure. */
      }
    };
    const timer = setInterval(refresh, 30_000);
    document.addEventListener("visibilitychange", refresh);
    return () => {
      clearInterval(timer);
      controller.abort();
      document.removeEventListener("visibilitychange", refresh);
    };
  }, [router]);
  return (
    <div className="workspace">
      <a className="skip-link" href="#main-content">
        Skip to content
      </a>
      <aside className="sidebar">
        <Link
          href="/"
          aria-label="Dilki admin overview"
          className="sidebar-brand"
        >
          <Brand />
        </Link>
        <nav className="sidebar-nav" aria-label="Main navigation">
          <Link
            href="/"
            title="Overview"
            aria-label="Overview"
            className={`nav-item ${!isKyc&&!isCommerce ? "active" : ""}`}
            aria-current={!isKyc&&!isCommerce ? "page" : undefined}
          >
            <Icon name="overview" />
            <span>Overview</span>
          </Link>
          <Link
            href="/kyc"
            title="KYC verifications"
            aria-label={`KYC verifications, ${summary.pending} pending`}
            className={`nav-item ${isKyc ? "active" : ""}`}
            aria-current={isKyc ? "page" : undefined}
          >
            <Icon name="shield" />
            <span>KYC verifications</span>
            {summary.pending > 0 && (
              <span className="nav-count">{summary.pending}</span>
            )}
          </Link>
        </nav>
        <Link href="/commerce" className={`nav-item ${isCommerce?'active':''}`} aria-current={isCommerce?'page':undefined}><Icon name="overview"/><span>Wallet payments</span></Link>
      </aside>
      <div className="workspace-main">
        <header className="topbar">
          {isReview ? (
            <span className="topbar-title">KYC verifications</span>
          ) : (
            <h1 className="topbar-title">
              {isKyc ? "KYC verifications" : isCommerce?'Wallet payments':"Overview"}
            </h1>
          )}
          <div className="topbar-actions">
            <div className="refresh-controls">
              <span className="update-time" title={`${refreshedAt} IST`}>
                Updated {refreshedAt}
              </span>
              <RefreshButton />
            </div>
            <Menu
              className="notifications"
              label={
                <span
                  className="bell-button"
                  aria-label={`Review notifications: ${summary.pending} pending`}
                >
                  <Icon name="bell" />
                  {summary.pending > 0 && (
                    <span className="bell-count">
                      {summary.pending > 99 ? "99+" : summary.pending}
                    </span>
                  )}
                </span>
              }
            >
              <div className="menu-heading">
                <strong>Review queue</strong>
                <span className="eyebrow">Live updates</span>
              </div>
              <p>
                {summary.pending
                  ? `${summary.pending} application${summary.pending === 1 ? "" : "s"} waiting for review.`
                  : "You’re all caught up."}
              </p>
              {summary.overdue > 0 && (
                <p className="overdue-copy">
                  {summary.overdue} past the two-hour review target.
                </p>
              )}
              <Link className="menu-link" href="/kyc">
                Open KYC verifications
              </Link>
            </Menu>
            <span className="topbar-divider" />
            <Menu
              className="profile-menu"
              label={
                <span className="profile-trigger">
                  <span className="avatar admin-avatar">
                    {admin.avatar_url && !avatarFailed ? (
                      <img
                        src={admin.avatar_url}
                        alt=""
                        referrerPolicy="no-referrer"
                        onError={() => setAvatarFailed(true)}
                      />
                    ) : (
                      initials(admin.name)
                    )}
                  </span>
                  <span className="profile-name">{admin.name}</span>
                  <Icon name="chevron" width="16" />
                </span>
              }
            >
              <div className="profile-details">
                <strong>{admin.name}</strong>
                <span>{admin.email}</span>
                <span>Administrator</span>
              </div>
              <LogoutForm />
            </Menu>
          </div>
        </header>
        <main id="main-content" className="page-content">
          {children}
        </main>
      </div>
    </div>
  );
}
