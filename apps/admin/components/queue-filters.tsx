"use client";
import { useRouter } from "next/navigation";
import { useState } from "react";

export function istInput(value: string | null | undefined): string {
  if (!value || !Number.isFinite(Date.parse(value))) return "";
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Kolkata",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(new Date(value));
  const part = (key: string) =>
    parts.find((entry) => entry.type === key)?.value ?? "";
  return `${part("year")}-${part("month")}-${part("day")}T${part("hour")}:${part("minute")}`;
}
export function QueueFilters({
  path,
  query,
  children,
  blockPhone = false,
}: {
  path: string;
  query: string;
  children: React.ReactNode;
  blockPhone?: boolean;
}) {
  const router = useRouter();
  const [error, setError] = useState("");
  const current = new URLSearchParams(query);
  return (
    <form
      className="console-filters"
      onSubmit={(event) => {
        event.preventDefault();
        setError("");
        const params = new URLSearchParams();
        for (const [key, entry] of new FormData(event.currentTarget)) {
          const value = String(entry).trim();
          if (!value) continue;
          if (blockPhone && key === "query" && /^[+\d\s()-]{8,}$/.test(value)) {
            setError(
              "Use private phone lookup below. Phone numbers are never added to search URLs.",
            );
            return;
          }
          if (key === "from" || key === "to") {
            const date = new Date(`${value}:00+05:30`);
            if (!Number.isFinite(date.getTime())) {
              setError("Choose valid dates in India time.");
              return;
            }
            params.set(key, date.toISOString());
          } else params.set(key, value);
        }
        router.push(`${path}?${params}`);
      }}
    >
      {children}
      <label>
        From (IST)
        <input
          type="datetime-local"
          name="from"
          defaultValue={istInput(current.get("from"))}
        />
      </label>
      <label>
        To (IST)
        <input
          type="datetime-local"
          name="to"
          defaultValue={istInput(current.get("to"))}
        />
      </label>
      <button className="button secondary" type="submit">
        Apply filters
      </button>
      {error && (
        <p role="alert" className="form-error">
          {error}
        </p>
      )}
    </form>
  );
}
