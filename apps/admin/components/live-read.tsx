"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { route } from "@/lib/types";

/** Poll reads only. A failed response never replaces confirmed data with an invented value. */
export function useLiveRead<T>(initial: T, path: string, interval = 30_000) {
  const [data, setData] = useState(initial);
  const [error, setError] = useState("");
  const [denied, setDenied] = useState(false);
  const [refreshing, setRefreshing] = useState(false);
  const router = useRouter();
  const inFlight = useRef<AbortController | null>(null);
  const generation = useRef(0);
  useEffect(() => {
    generation.current += 1;
    inFlight.current?.abort();
    inFlight.current = null;
    setData(initial);
    setError("");
    setDenied(false);
  }, [initial, path]);
  const refresh = useCallback(async () => {
    if (inFlight.current || document.visibilityState !== "visible") return;
    const controller = new AbortController();
    const current = generation.current;
    inFlight.current = controller;
    setRefreshing(true);
    try {
      const response = await fetch(route(`/api/workspace${path}`), {
        cache: "no-store",
        signal: controller.signal,
      });
      if (controller.signal.aborted || current !== generation.current) return;
      if (response.status === 401) {
        router.replace("/login?expired=1");
        return;
      }
      if (response.status === 403) {
        setDenied(true);
        return;
      }
      if (!response.ok) throw new Error("Read unavailable");
      const next = (await response.json()) as T;
      if (controller.signal.aborted || current !== generation.current) return;
      setData(next);
      setError("");
    } catch {
      if (!controller.signal.aborted && current === generation.current)
        setError("Refresh unavailable. Showing the last confirmed data.");
    } finally {
      if (inFlight.current === controller) {
        inFlight.current = null;
        setRefreshing(false);
      }
    }
  }, [path, router]);
  useEffect(() => {
    const timer =
      interval > 0
        ? setInterval(() => {
            void refresh();
          }, interval)
        : undefined;
    const visible = () => {
      if (interval > 0) void refresh();
    };
    document.addEventListener("visibilitychange", visible);
    return () => {
      generation.current += 1;
      if (timer) clearInterval(timer);
      inFlight.current?.abort();
      inFlight.current = null;
      document.removeEventListener("visibilitychange", visible);
    };
  }, [refresh, interval]);
  return { data, error, denied, refreshing, refresh };
}
export function ReadStatus({
  error,
  refreshing,
  refresh,
}: {
  error: string;
  refreshing: boolean;
  refresh: () => Promise<void>;
}) {
  return (
    <div className="console-read-status">
      <span role="status">{error}</span>
      <button
        type="button"
        className="button secondary compact"
        disabled={refreshing}
        onClick={() => {
          void refresh();
        }}
      >
        {refreshing ? "Refreshing…" : "Refresh records"}
      </button>
    </div>
  );
}
export function RevokedAccess() {
  return (
    <section className="card console-panel" role="alert">
      <h2>Access changed</h2>
      <p>
        Your account no longer has permission to view these records. Contact the
        workspace owner.
      </p>
    </section>
  );
}
