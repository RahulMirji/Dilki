"use client";
import { useCallback, useEffect, useRef, useState } from "react";

export interface RequestReference {
  key: string;
  action?: string;
  revision?: string;
  reasonCode?: string;
  until?: string;
  callId?: string;
  violation?: string;
  warningId?: string;
}
/** Only a random operation reference and non-sensitive concurrency context survive reloads. */
export function useRequestReference(scope: string) {
  const storageKey = `dilki-admin-operation:${scope}`;
  const [reference, setReference] = useState<RequestReference | null>(null),
    [ready, setReady] = useState(false),
    [storageError, setStorageError] = useState("");
  const current = useRef<RequestReference | null>(null);
  useEffect(() => {
    setReady(false);
    setReference(null);
    current.current = null;
    setStorageError("");
    try {
      const raw = sessionStorage.getItem(storageKey);
      if (raw) {
        const saved = JSON.parse(raw) as RequestReference;
        if (!/^[a-f0-9-]{36}$/i.test(saved.key))
          throw new Error("Invalid reference");
        setReference(saved);
        current.current = saved;
      }
      const probe = `${storageKey}:probe`;
      sessionStorage.setItem(probe, "1");
      sessionStorage.removeItem(probe);
      setReady(true);
    } catch {
      setStorageError(
        "This browser cannot preserve the request reference. Use another browser before submitting an operation.",
      );
    }
  }, [storageKey]);
  const start = useCallback(
    (context: Omit<RequestReference, "key"> = {}) => {
      const next = current.current ?? { key: crypto.randomUUID(), ...context };
      sessionStorage.setItem(storageKey, JSON.stringify(next));
      current.current = next;
      setReference(next);
      return next;
    },
    [storageKey],
  );
  const finish = useCallback(() => {
    sessionStorage.removeItem(storageKey);
    current.current = null;
    setReference(null);
  }, [storageKey]);
  return { reference, ready, storageError, start, finish };
}
