"use client";
import Link from "next/link";
import { type AdminProfile, languages } from "@/lib/types";
import {
  type PageResult,
  type UserCall,
  type UserDetail,
  type UserEvent,
  type UserFinancialSummary,
  type UserSession,
  type UserWarning,
  type UserPurchase,
  inr,
  label,
} from "@/lib/operations";
import { EmptyState, Facts, StateBadge, Timestamp } from "./console-ui";
import { ReadStatus, RevokedAccess, useLiveRead } from "./live-read";
import { useUserActionControl } from "./user-action-control";
import { useRouter } from "next/navigation";

export type UserTabRows = PageResult<
  UserCall | UserWarning | UserSession | UserEvent | UserPurchase
>;
export function UserConsole({
  initial,
  admin,
  tab,
  rows,
  financial,
  returnQuery,
  cursor,
}: {
  initial: UserDetail;
  admin: AdminProfile;
  tab: string;
  rows?: UserTabRows;
  financial?: UserFinancialSummary;
  returnQuery: string;
  cursor?: string;
}) {
  const resource = useLiveRead(initial, `/users/${initial.user.id}`, 0),
    router = useRouter();
  const record = resource.data;
  const operations = useUserActionControl({
    target: record,
    adminId: admin.id,
    canManage: admin.capabilities.users_manage,
    canDelete: admin.capabilities.users_delete,
    onChange: resource.refresh,
  });
  if (resource.denied) return <RevokedAccess />;
  const warningAccess =
    admin.capabilities.users_manage &&
    !["DELETING", "DELETED"].includes(record.user.status);
  const tabLink = (next: string, nextCursor?: string) =>
    `/users/${record.user.id}?tab=${next}&return=${encodeURIComponent(returnQuery)}${nextCursor ? `&cursor=${encodeURIComponent(nextCursor)}` : ""}`;
  return (
    <div className="console-stack">
      <Link className="back-link" href={`/users?${returnQuery}`}>
        Back to Users
      </Link>
      <div className="page-heading">
        <div>
          <h2>
            {record.user.nickname ||
              (record.user.status === "DELETED"
                ? "Deleted account"
                : "Dilki member")}
          </h2>
          <p>
            {record.user.public_id} · {label(record.user.role)}
          </p>
        </div>
        <StateBadge value={record.user.status} />
      </div>
      <ReadStatus {...resource} />
      <section className="card console-panel">
        <h2>Account summary</h2>
        <Facts
          items={[
            ["Phone", record.user.phone_masked ?? "Erased / unavailable"],
            [
              "Joined",
              <Timestamp key="created" value={record.user.created_at} />,
            ],
            [
              "Host verification",
              <StateBadge
                key="verification"
                value={record.user.verification_status}
              />,
            ],
            ["Onboarding", label(record.user.onboarding_step)],
            ["Gender", label(record.user.gender)],
            ["State", record.user.state],
            [
              "Languages",
              record.user.languages
                ?.map((code) => languages[code] ?? code)
                .join(", ") || "—",
            ],
            [
              "Last seen",
              <Timestamp key="last-seen" value={record.user.last_seen_at} />,
            ],
            [
              "Payment status",
              record.user.has_paid == null
                ? "Finance access required"
                : record.user.has_paid
                  ? "Paid"
                  : "Not paid yet",
            ],
            ["Total calls", record.activity.total_calls],
            ["Connected calls ended", record.activity.completed_calls],
            ["Messages sent", record.activity.messages_sent],
            ["Current active sessions", record.active_sessions],
            ["Current active calls", record.active_calls],
            [
              "Public restriction reason",
              label(record.user.restriction?.reason),
            ],
            ["Restriction reference", record.user.restriction?.reference_id],
            [
              "Suspended until",
              <Timestamp
                key="suspend"
                value={record.user.restriction?.suspended_until}
              />,
            ],
          ]}
        />
        <div className="console-inline-actions">
          {admin.capabilities.kyc_review && record.user.role === "HOST" && (
            <Link
              className="button secondary compact"
              href={`/financial-kyc/${record.user.id}`}
            >
              Financial KYC
            </Link>
          )}
          {admin.capabilities.payout_review && record.user.role === "HOST" && (
            <Link
              className="button secondary compact"
              href={`/withdrawals?tab=ALL&account=${record.user.id}`}
            >
              Withdrawals
            </Link>
          )}
        </div>
      </section>
      {record.deletion && (
        <section className="card console-panel">
          <h2>
            {record.deletion.completed_at
              ? "Erasure completed"
              : record.deletion.restored_at
                ? "Previous deletion cancelled"
                : "Scheduled account deletion"}
          </h2>
          <Facts
            items={[
              [
                "Origin",
                record.deletion.origin === "ADMIN"
                  ? "Administrator"
                  : "Account owner",
              ],
              [
                "Nominal erasure deadline",
                <Timestamp key="delete" value={record.deletion.delete_at} />,
              ],
              [
                "Completed",
                <Timestamp
                  key="completed"
                  value={record.deletion.completed_at}
                />,
              ],
              [
                "Cancelled",
                <Timestamp
                  key="restored"
                  value={record.deletion.restored_at}
                />,
              ],
              ["Deferral / block", label(record.deletion.blocked_reason)],
            ]}
          />
          <p className="review-helper">
            Admin-origin deletion can be cancelled only by an authorized
            administrator before erasure commits. Financial records and
            uncertain transfers remain protected.
          </p>
        </section>
      )}
      {operations.panel}
      <nav className="tabs console-tabs" aria-label="Account details">
        {[
          "overview",
          "calls",
          "warnings",
          "sessions",
          "events",
          ...(admin.capabilities.finance_read
            ? ["financial", "purchases"]
            : []),
        ].map((value) => (
          <Link
            key={value}
            href={tabLink(value)}
            className={tab === value ? "selected" : ""}
            aria-current={tab === value ? "page" : undefined}
          >
            {value === "events"
              ? "History"
              : value === "purchases"
                ? "Payments"
                : label(value)}
          </Link>
        ))}
      </nav>
      <section className="card console-panel">
        {tab === "overview" && (
          <>
            <h2>Operational boundaries</h2>
            <p className="console-muted">
              Actions enforce the current account state, permissions and
              revision. Resume or Unban keeps old sessions revoked and hosts
              offline. Warnings do not apply automatic numbered penalties.
              Active call cleanup follows the normal billing and RTC worker
              path.
            </p>
          </>
        )}
        {tab === "purchases" && (
          <>
            <h2>Recharge payment history</h2>
            <p className="review-helper">
              TEST wallet records. Only successful recharges count as paid.
            </p>
            <div className="table-scroll">
              <table aria-label="User recharge payments">
                <thead>
                  <tr>
                    <th>Recharge pack</th>
                    <th>Amount</th>
                    <th>Status</th>
                    <th>Created</th>
                    <th>Completed</th>
                  </tr>
                </thead>
                <tbody>
                  {(rows?.items as UserPurchase[] | undefined)?.map(
                    (purchase) => (
                      <tr key={purchase.id}>
                        <td>
                          {purchase.bundle_name}
                          <small>{purchase.id}</small>
                        </td>
                        <td>{inr(purchase.amount_paise)}</td>
                        <td>
                          <StateBadge value={purchase.state} />
                        </td>
                        <td>
                          <Timestamp value={purchase.created_at} />
                        </td>
                        <td>
                          <Timestamp value={purchase.fulfilled_at} />
                        </td>
                      </tr>
                    ),
                  )}
                </tbody>
              </table>
            </div>
          </>
        )}
        {tab === "calls" && (
          <>
            <h2>Call history</h2>
            <div className="table-scroll">
              <table>
                <thead>
                  <tr>
                    <th>Call</th>
                    <th>Kind / state</th>
                    <th>Connected</th>
                    <th>Ended</th>
                    <th>Outcome</th>
                    {warningAccess && <th>Action</th>}
                  </tr>
                </thead>
                <tbody>
                  {(rows?.items as UserCall[] | undefined)?.map((call) => (
                    <tr key={call.id}>
                      <td className="console-reference">{call.id}</td>
                      <td>
                        {label(call.kind)}
                        <small>{label(call.status)}</small>
                      </td>
                      <td>
                        <Timestamp value={call.connected_at} />
                      </td>
                      <td>
                        <Timestamp value={call.ended_at} />
                      </td>
                      <td>{label(call.end_reason)}</td>
                      {warningAccess && (
                        <td>
                          <button
                            className="text-button"
                            disabled={!call.ended_at || operations.pending}
                            onClick={() =>
                              operations.open("ISSUE_WARNING", {
                                callId: call.id,
                              })
                            }
                          >
                            Issue warning
                          </button>
                        </td>
                      )}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </>
        )}
        {tab === "warnings" && (
          <>
            <div className="queue-heading">
              <h2>Call-bound warnings</h2>
              {warningAccess && (
                <button
                  className="button secondary compact"
                  disabled={operations.pending}
                  onClick={() => operations.open("ISSUE_WARNING")}
                >
                  Issue warning
                </button>
              )}
            </div>
            <div className="table-scroll">
              <table>
                <thead>
                  <tr>
                    <th>Warning / violation</th>
                    <th>Expiry</th>
                    <th>Acknowledged</th>
                    <th>Reversed</th>
                    {warningAccess && <th>Action</th>}
                  </tr>
                </thead>
                <tbody>
                  {(rows?.items as UserWarning[] | undefined)?.map(
                    (warning) => (
                      <tr key={warning.id}>
                        <td>
                          {label(warning.violation)}
                          <small className="console-reference">
                            {warning.call_id}
                          </small>
                        </td>
                        <td>
                          <Timestamp value={warning.expires_at} />
                        </td>
                        <td>
                          <Timestamp value={warning.acknowledged_at} />
                        </td>
                        <td>
                          <Timestamp value={warning.reversed_at} />
                        </td>
                        {warningAccess && (
                          <td>
                            <button
                              className="text-button"
                              disabled={
                                !!warning.reversed_at || operations.pending
                              }
                              onClick={() =>
                                operations.open("REVERSE_WARNING", {
                                  warningId: warning.id,
                                })
                              }
                            >
                              Reverse warning
                            </button>
                          </td>
                        )}
                      </tr>
                    ),
                  )}
                </tbody>
              </table>
            </div>
          </>
        )}
        {tab === "sessions" && (
          <>
            <h2>Session history</h2>
            <div className="table-scroll">
              <table>
                <thead>
                  <tr>
                    <th>Device</th>
                    <th>Created</th>
                    <th>Last seen</th>
                    <th>Expires</th>
                    <th>Revoked</th>
                  </tr>
                </thead>
                <tbody>
                  {(rows?.items as UserSession[] | undefined)?.map(
                    (session) => (
                      <tr key={session.id}>
                        <td>
                          {label(session.platform)}
                          <small>
                            {session.app_version || "Version unavailable"}
                          </small>
                        </td>
                        <td>
                          <Timestamp value={session.created_at} />
                        </td>
                        <td>
                          <Timestamp value={session.last_seen_at} />
                        </td>
                        <td>
                          <Timestamp value={session.expires_at} />
                        </td>
                        <td>
                          <Timestamp value={session.revoked_at} />
                        </td>
                      </tr>
                    ),
                  )}
                </tbody>
              </table>
            </div>
          </>
        )}
        {tab === "events" && (
          <>
            <h2>Administrator history</h2>
            <ol className="console-timeline">
              {(rows?.items as UserEvent[] | undefined)?.map((event) => (
                <li key={event.id}>
                  <strong>{label(event.action)}</strong>
                  <span>
                    <Timestamp value={event.created_at} /> ·{" "}
                    {event.actor_name || "Recorded administrator"}
                  </span>
                  {event.before_status && (
                    <span>
                      {label(event.before_status)} to{" "}
                      {label(event.after_status)}
                    </span>
                  )}
                  {event.reason_code && (
                    <span>Public reason: {label(event.reason_code)}</span>
                  )}
                  {event.private_note && <p>{event.private_note}</p>}
                  {event.operation_id && (
                    <span className="console-reference">
                      Receipt {event.operation_id}
                    </span>
                  )}
                </li>
              ))}
            </ol>
          </>
        )}
        {rows && rows.items.length === 0 && (
          <EmptyState title="No recorded items">
            No matching records are available for this account.
          </EmptyState>
        )}
        {rows && (
          <div className="pagination">
            <span>{rows.items.length} records</span>
            <div>
              {cursor && (
                <Link className="button secondary compact" href={tabLink(tab)}>
                  Latest records
                </Link>
              )}
              {rows.next_cursor && (
                <Link
                  className="button secondary compact"
                  href={tabLink(tab, rows.next_cursor)}
                >
                  Next page
                </Link>
              )}
              <button
                type="button"
                className="button secondary compact"
                onClick={() => router.refresh()}
              >
                Refresh section
              </button>
            </div>
          </div>
        )}
        {tab === "financial" && financial && (
          <>
            <h2>Financial account summary</h2>
            <Facts
              items={[
                [
                  "Payment status",
                  financial.payments.successful_count ? "Paid" : "Not paid yet",
                ],
                ["Successful recharges", financial.payments.successful_count],
                ["Total recharged", inr(financial.payments.total_paise)],
                [
                  "First paid",
                  <Timestamp
                    key="first-paid"
                    value={financial.payments.first_paid_at}
                  />,
                ],
                [
                  "Last paid",
                  <Timestamp
                    key="last-paid"
                    value={financial.payments.last_paid_at}
                  />,
                ],
                ["Pending recharges", financial.payments.pending_count],
                ["Failed recharges", financial.payments.failed_count],
                ["Recharges needing review", financial.payments.review_count],
              ]}
            />
            <div className="table-scroll">
              <table>
                <thead>
                  <tr>
                    <th>Account</th>
                    <th>Balance</th>
                    <th>Reserved</th>
                    <th>Access</th>
                  </tr>
                </thead>
                <tbody>
                  {financial.accounts.map((account, index) => (
                    <tr key={`${account.realm}:${account.kind}:${index}`}>
                      <td>
                        {label(account.kind)}
                        <small>
                          {account.realm} · {account.unit}
                        </small>
                      </td>
                      <td>
                        {account.unit === "INR_PAISE"
                          ? inr(account.balance)
                          : `${account.balance} accounting subunits`}
                      </td>
                      <td>
                        {account.unit === "INR_PAISE"
                          ? inr(account.reserved)
                          : `${account.reserved} accounting subunits`}
                      </td>
                      <td>
                        {account.frozen
                          ? "Frozen"
                          : "Available under account policy"}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <p className="review-helper">
              Pending withdrawals: {financial.pending_withdrawals}. This summary
              cannot adjust balances, release holds or create transfers.
            </p>
          </>
        )}
      </section>
    </div>
  );
}
