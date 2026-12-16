import { type FinancialEvent, label } from "@/lib/operations";
import { EmptyState, Timestamp } from "./console-ui";

export function FinancialHistory({ items }: { items: FinancialEvent[] }) {
  return items.length === 0 ? (
    <EmptyState title="No recorded activity">
      Unavailable historical transitions are not inferred.
    </EmptyState>
  ) : (
    <ol className="console-timeline">
      {items.map((event) => (
        <li key={event.id}>
          <strong>{label(event.action)}</strong>
          <span>
            <Timestamp value={event.created_at} /> ·{" "}
            {event.actor_name || event.actor}
          </span>
          {event.kyc_revision != null && (
            <span>
              Revision {event.kyc_revision}
              {event.method_version != null
                ? ` · Method ${event.method_version}`
                : ""}
            </span>
          )}
          {event.public_reason_code && (
            <span>Public reason: {label(event.public_reason_code)}</span>
          )}
          <p>{event.reason}</p>
        </li>
      ))}
    </ol>
  );
}
