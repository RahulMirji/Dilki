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
import { WorkspaceSearch } from "./workspace-search";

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
  const isCommerce = pathname.startsWith("/commerce");
  const isFinancialKyc = pathname.startsWith("/financial-kyc");
  const isWithdrawals = pathname.startsWith("/withdrawals");
  const isUsers = pathname.startsWith("/users");
  const isOverview =
    !isKyc && !isCommerce && !isFinancialKyc && !isWithdrawals && !isUsers;
  const isReview = isKyc && pathname !== "/kyc";
  const [summary, setSummary] = useState(initialSummary);
  const [avatarFailed, setAvatarFailed] = useState(false);
  const [collapsed, setCollapsed] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [narrow, setNarrow] = useState(false);
  const navigation = useRef<HTMLElement>(null);
  const navigationTrigger = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    const media = window.matchMedia("(max-width: 760px)");
    const update = () => {
      setNarrow(media.matches);
      setMobileOpen(false);
    };
    update();
    media.addEventListener("change", update);
    return () => media.removeEventListener("change", update);
  }, []);
  useEffect(() => {
    if (!narrow || !mobileOpen) return;
    const previous = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    navigation.current?.querySelector<HTMLElement>("button,a")?.focus();
    return () => {
      document.body.style.overflow = previous;
    };
  }, [narrow, mobileOpen]);
  const closeNavigation = () => {
    setMobileOpen(false);
    navigationTrigger.current?.focus();
  };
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
    <div
      className={`workspace ${collapsed ? "navigation-collapsed" : ""} ${mobileOpen ? "navigation-open" : ""}`}
      onKeyDown={(event) => {
        if (event.key === "Escape" && narrow && mobileOpen) closeNavigation();
      }}
    >
      <a className="skip-link" href="#main-content">
        Skip to content
      </a>
      {mobileOpen && narrow && (
        <button
          className="navigation-overlay"
          type="button"
          aria-label="Close navigation"
          onClick={closeNavigation}
        />
      )}
      <aside
        className="sidebar"
        id="admin-navigation"
        ref={navigation}
        inert={narrow && !mobileOpen}
        onKeyDown={(event) => {
          if (!narrow || !mobileOpen) return;
          if (event.key === "Tab") {
            const items = Array.from(
              navigation.current?.querySelectorAll<HTMLElement>(
                "a,button:not([disabled])",
              ) ?? [],
            ).filter((item) => item.getClientRects().length);
            const first = items[0],
              last = items.at(-1);
            if (event.shiftKey && document.activeElement === first) {
              event.preventDefault();
              last?.focus();
            } else if (!event.shiftKey && document.activeElement === last) {
              event.preventDefault();
              first?.focus();
            }
          }
        }}
      >
        <div className="sidebar-brand-row">
          <Link
            href="/"
            aria-label="Dilki admin overview"
            className="sidebar-title"
          >
            <Brand />
          </Link>
          <button
            className="icon-button sidebar-toggle"
            type="button"
            aria-label="Toggle navigation"
            aria-controls="admin-navigation"
            aria-expanded={!collapsed}
            onClick={() => setCollapsed((current) => !current)}
          >
            <Icon name="panel" />
          </button>
          <button
            className="icon-button sidebar-close"
            type="button"
            aria-label="Close navigation panel"
            onClick={closeNavigation}
          >
            <Icon name="close" />
          </button>
        </div>
        <p className="sidebar-section-label">Workspace</p>
        <nav
          className="sidebar-nav"
          aria-label="Main navigation"
          onClick={(event) => {
            if (narrow && (event.target as Element).closest("a"))
              closeNavigation();
          }}
        >
          <Link
            href="/"
            title="Overview"
            aria-label="Overview"
            className={`nav-item ${isOverview ? "active" : ""}`}
            aria-current={isOverview ? "page" : undefined}
          >
            <Icon name="overview" />
            <span>Overview</span>
          </Link>
          <Link
            href="/kyc"
            title="Host verification"
            aria-label={`Host verification, ${summary.pending} pending`}
            className={`nav-item ${isKyc ? "active" : ""}`}
            aria-current={isKyc ? "page" : undefined}
          >
            <Icon name="shield" />
            <span>Host verification</span>
            {summary.pending > 0 && (
              <span className="nav-count">{summary.pending}</span>
            )}
          </Link>
          {admin.capabilities?.kyc_review && (
            <Link
              href="/financial-kyc"
              title="Financial KYC"
              className={`nav-item ${isFinancialKyc ? "active" : ""}`}
              aria-current={isFinancialKyc ? "page" : undefined}
            >
              <Icon name="shield" />
              <span>Financial KYC</span>
            </Link>
          )}
          {admin.capabilities?.payout_review && (
            <Link
              href="/withdrawals"
              title="Withdrawals"
              className={`nav-item ${isWithdrawals ? "active" : ""}`}
              aria-current={isWithdrawals ? "page" : undefined}
            >
              <Icon name="wallet" />
              <span>Withdrawals</span>
            </Link>
          )}
          {admin.capabilities?.users_read && (
            <Link
              href="/users"
              title="Users"
              className={`nav-item ${isUsers ? "active" : ""}`}
              aria-current={isUsers ? "page" : undefined}
            >
              <Icon name="users" />
              <span>Users</span>
            </Link>
          )}
          {admin.capabilities?.finance_read && (
            <Link
              href="/commerce"
              title="Wallet payments"
              className={`nav-item ${isCommerce ? "active" : ""}`}
              aria-current={isCommerce ? "page" : undefined}
            >
              <Icon name="wallet" />
              <span>Wallet payments</span>
            </Link>
          )}
        </nav>
        <div className="sidebar-footer">
          <span className="sidebar-footer-mark">
            <Icon name="lock" />
          </span>
          <div>
            <strong>Secure workspace</strong>
            <p>Administrator access only</p>
          </div>
        </div>
      </aside>
      <div className="workspace-main">
        <header className="topbar">
          <div className="topbar-heading">
            <button
              ref={navigationTrigger}
              type="button"
              className="icon-button navigation-trigger"
              aria-label="Toggle navigation"
              aria-controls="admin-navigation"
              aria-expanded={mobileOpen}
              onClick={() => setMobileOpen((current) => !current)}
            >
              <Icon name="panel" />
            </button>
            {isReview ? (
              <span className="topbar-title">Host verification</span>
            ) : (
              <h1 className="topbar-title">
                {isKyc
                  ? "Host verification"
                  : isFinancialKyc
                    ? "Financial KYC"
                    : isWithdrawals
                      ? "Withdrawals"
                      : isUsers
                        ? "Users"
                        : isCommerce
                          ? "Wallet payments"
                          : "Overview"}
              </h1>
            )}
          </div>
          <div className="topbar-actions">
            <WorkspaceSearch admin={admin} />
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
                Open host verification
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
