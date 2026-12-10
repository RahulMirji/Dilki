"use client";
import Link from "next/link";
import {
  type FinancialEvent,
  type PageResult,
  type WithdrawalDetail,
  inr,
  label,
} from "@/lib/operations";
import { Facts, StateBadge, Timestamp } from "./console-ui";
import { ReadStatus, RevokedAccess, useLiveRead } from "./live-read";
import { ReconcileControl } from "./reconcile-control";
import { FinancialHistory } from "./financial-history";

export function WithdrawalConsole({
  initial,
  initialEvents,
  adminId,
  canViewUsers,
  returnQuery,
  eventsCursor,
}: {
  initial: WithdrawalDetail;
  initialEvents: PageResult<FinancialEvent>;
  adminId: string;
  canViewUsers: boolean;
  returnQuery: string;
  eventsCursor?: string;
}) {
  const resource = useLiveRead(
    initial,
    `/payouts/withdrawals/${initial.id}`,
    10_000,
  );
  const eventResource = useLiveRead(
    initialEvents,
    `/payouts/withdrawals/${initial.id}/events${eventsCursor ? `?cursor=${encodeURIComponent(eventsCursor)}` : ""}`,
    30_000,
  );
  if (resource.denied || eventResource.denied) return <RevokedAccess />;
  const record = resource.data;
  return (
    <div className="console-stack">
      <Link className="back-link" href={`/withdrawals?${returnQuery}`}>
        Back to withdrawals
      </Link>
      <div className="page-heading">
        <div>
          <h2>{record.applicant.nickname || "Dilki host"}</h2>
          <p className="console-reference">{record.id}</p>
        </div>
        <StateBadge value={record.status} />
      </div>
      <ReadStatus {...resource} />
      {record.attention && (
        <div className="notice warning" role="status">
          <strong>Needs attention</strong>
          <ul>
            {record.attention_reasons.map((reason) => (
              <li key={reason}>{label(reason)}</li>
            ))}
          </ul>
        </div>
      )}
      {record.uncertain && !record.provider_id && (
        <p className="notice warning">
          The provider outcome is unknown. The original reservation stays
          protected. A replacement transfer or manual release is unavailable.
        </p>
      )}
      <div className="console-two-columns">
        <section className="card console-panel">
          <h2>Payout breakdown</h2>
          <dl className="console-breakdown">
            {[
              ["Gross withdrawal", record.amount_paise],
              ["Platform fee", record.fee_paise],
              ["TDS deduction", record.tds_paise],
              ["GST deduction", record.gst_paise],
              ["Net payout", record.net_paise],
            ].map(([name, amount]) => (
              <div key={name}>
                <dt>{name}</dt>
                <dd>{inr(amount)}</dd>
              </div>
            ))}
          </dl>
          <p className="review-helper">
            Host deductions remain disabled pending confirmed tax policy. Live
            payouts remain disabled.
          </p>
        </section>
        <section className="card console-panel">
          <h2>Destination used for this withdrawal</h2>
          <Facts
            items={[
              ["Method", label(record.destination?.method_type)],
              ["Masked destination", record.destination?.masked_account],
              ["Accepted method version", record.destination?.version],
              ["Payout rail", record.payout_mode],
              [
                "Account",
                <StateBadge key="owner" value={record.account_status} />,
              ],
            ]}
          />
          {canViewUsers && (
            <Link className="text-link" href={`/users/${record.account_id}`}>
              Open Users record
            </Link>
          )}
          <p className="review-helper">
            Later payout-account changes do not alter this accepted destination.
          </p>
        </section>
      </div>
      <section className="card console-panel">
        <h2>Transfer and funds evidence</h2>
        <Facts
          items={[
            [
              "Payout status",
              <StateBadge key="status" value={record.status} />,
            ],
            [
              "Funds status",
              <StateBadge key="funds" value={record.funds_status} />,
            ],
            [
              "Provider status",
              record.status === "PENDING_APPROVAL"
                ? "Provider approval pending"
                : label(record.provider_status),
            ],
            ["Provider reference", record.provider_id],
            ["UTR", record.utr],
            [
              "Accepted",
              <Timestamp key="accepted" value={record.accepted_at} />,
            ],
            [
              "Completed / terminal time",
              <Timestamp key="completed" value={record.completed_at} />,
            ],
            [
              "Record updated",
              <Timestamp key="updated" value={record.updated_at} />,
            ],
            [
              "Next eligible withdrawal",
              <Timestamp key="next" value={record.next_withdrawal_at} />,
            ],
            [
              "Reservation",
              record.hold
                ? `${inr(record.hold.amount_paise)} · ${label(record.hold.state)}`
                : "No retained hold record",
            ],
            ["Failure / review code", label(record.failure_code)],
          ]}
        />
        <h3 className="console-subheading">Settlement journal references</h3>
        {record.journals.length === 0 ? (
          <p className="console-muted">No settlement journal is recorded.</p>
        ) : (
          <ul className="console-journals">
            {record.journals.map((journal) => (
              <li key={journal.id}>
                <strong>{label(journal.source)}</strong>
                <span className="console-reference">{journal.id}</span>
                <Timestamp value={journal.created_at} />
              </li>
            ))}
          </ul>
        )}
      </section>
      <section className="card console-panel">
        <h2>Recorded provider costs</h2>
        <Facts
          items={[
            ["Provider fee", inr(record.provider_fees_paise)],
            ["Provider tax", inr(record.provider_tax_paise)],
          ]}
        />
        <p className="review-helper">
          These recorded business costs are separate from the host payout
          breakdown. A zero field does not establish that the provider's final
          billing has been received.
        </p>
      </section>
      <ReconcileControl
        id={record.id}
        adminId={adminId}
        allowed={record.allowed_actions.includes("RECONCILE")}
        activeId={record.active_operation_id}
        onChange={resource.refresh}
      />
      {record.block_reasons.length > 0 && (
        <p className="notice">
          Reconciliation restrictions:{" "}
          {record.block_reasons.map(label).join(" · ")}
        </p>
      )}
      <section className="card console-panel">
        <h2>Recorded activity</h2>
        {eventResource.error && (
          <p className="notice warning" role="status">
            {eventResource.error}
          </p>
        )}
        <FinancialHistory items={eventResource.data.items} />
        {eventResource.data.next_cursor && (
          <Link
            className="text-link"
            href={`/withdrawals/${record.id}?return=${encodeURIComponent(returnQuery)}&events_cursor=${encodeURIComponent(eventResource.data.next_cursor)}`}
          >
            More recorded activity
          </Link>
        )}
        {eventsCursor && (
          <Link
            className="text-link"
            href={`/withdrawals/${record.id}?return=${encodeURIComponent(returnQuery)}`}
          >
            Latest activity
          </Link>
        )}
        <p className="review-helper">
          Only recorded facts are shown; unavailable historical transitions are
          not reconstructed.
        </p>
      </section>
    </div>
  );
}
