"use client";
import Link from "next/link";
import { useActionState, useMemo, useRef, useState } from "react";
import { publishPricing } from "@/app/(workspace)/commerce/actions";
import { dateTime } from "@/lib/types";
import {
  diamondText,
  money,
  parseUnits,
  previewPrice,
  pricingChanges,
  pricingDraft,
  rateFields,
  rateScale,
  validatePricing,
  type Commerce,
  type CommerceTab,
  type PricingDraft,
  type Promotions,
} from "@/lib/commerce";
import { Icon } from "../icons";
import { WalletArt } from "./wallet-art";
import { WalletPreview } from "./wallet-preview";
import { PromotionEditor } from "./promotion-editor";
import styles from "./wallet-payments.module.css";

const tabs: [CommerceTab, string][] = [
  ["packs", "Recharge packs"],
  ["rates", "Call & chat rates"],
  ["offers", "Offers & spin"],
  ["history", "Purchase history"],
];
const rateLabels: Record<string, string> = {
  voice_subunits_per_minute: "Voice call charge",
  video_subunits_per_minute: "Video call charge",
  voice_host_paise_per_minute: "Host voice earnings",
  video_host_paise_per_minute: "Host video earnings",
  message_subunits: "Paid message charge",
  message_host_paise: "Host message earnings",
  free_messages: "Free messages per day",
  messages_per_block: "Delivered messages per charge",
};
function previewRates(data: Commerce, draft: PricingDraft) {
  return Object.fromEntries(
    rateFields.map((field) => [
      field,
      parseUnits(draft.rates[field], rateScale(field, data)),
    ]),
  );
}
export function WalletPayments({
  data,
  promotions,
  initialTab = "packs",
  published,
  canOpenUsers,
}: {
  data: Commerce;
  promotions: Promotions | null;
  initialTab?: CommerceTab;
  published?: string;
  canOpenUsers: boolean;
}) {
  const original = useMemo(() => pricingDraft(data), [data]);
  const [draft, setDraft] = useState<PricingDraft>(original);
  const [tab, setTab] = useState<CommerceTab>(initialTab);
  const [selected, setSelected] = useState(
    data.bundles[Math.min(4, data.bundles.length - 1)]?.code ?? "",
  );
  const [allPacks, setAllPacks] = useState(false);
  const [message, setMessage] = useState("");
  const [reviewing, setReviewing] = useState(false);
  const [state, action, pending] = useActionState(publishPricing, {});
  const dialog = useRef<HTMLDialogElement>(null);
  const [orderQuery, setOrderQuery] = useState("");
  const changed = pricingChanges(original, draft);
  const disabled = !data.can_publish || pending || reviewing;
  const pack = draft.packs.find((value) => value.code === selected);
  const whole = data.pricing.billing_policy === "WHOLE_DIAMOND_SECONDS";
  const rates = previewRates(data, draft);
  const visible = allPacks ? draft.packs : draft.packs.slice(0, 9);
  const updatePack = (field: "name" | "price" | "diamonds", value: string) =>
    setDraft((current) => ({
      ...current,
      packs: current.packs.map((entry) =>
        entry.code === selected ? { ...entry, [field]: value } : entry,
      ),
    }));
  const updateRate = (field: string, value: string) =>
    setDraft((current) => ({
      ...current,
      rates: { ...current.rates, [field]: value },
    }));
  const closeReview = () => {
    if (!pending) {
      dialog.current?.close();
      setReviewing(false);
    }
  };
  const review = () => {
    const error = validatePricing(draft, data);
    setMessage(error ?? "");
    if (!error) {
      setReviewing(true);
      dialog.current?.showModal();
    }
  };
  const reset = () => {
    setDraft(pricingDraft(data));
    setMessage("");
  };
  const orders = data.orders.filter((order) =>
    `${order.id} ${order.user_id} ${order.bundle_name} ${order.state}`
      .toLowerCase()
      .includes(orderQuery.trim().toLowerCase()),
  );
  return (
    <section className={styles.root}>
      <div className="commerce-page-heading">
        <div>
          <h2>Wallet payments</h2>
        </div>
      </div>
      {published && (
        <p className="notice success" role="status">
          {published === "promotion"
            ? "Promotion changes were saved."
            : "New pricing was published."}
        </p>
      )}
      <div
        className="commerce-tabs"
        role="tablist"
        aria-label="Wallet management"
      >
        {tabs.map(([key, text], index) => (
          <button
            key={key}
            id={`commerce-tab-${key}`}
            type="button"
            role="tab"
            aria-selected={tab === key}
            aria-controls={`commerce-panel-${key}`}
            tabIndex={tab === key ? 0 : -1}
            onClick={() => setTab(key)}
            onKeyDown={(event) => {
              if (
                !["ArrowLeft", "ArrowRight", "Home", "End"].includes(event.key)
              )
                return;
              event.preventDefault();
              const next =
                event.key === "Home"
                  ? 0
                  : event.key === "End"
                    ? tabs.length - 1
                    : (index +
                        (event.key === "ArrowRight" ? 1 : -1) +
                        tabs.length) %
                      tabs.length;
              setTab(tabs[next][0]);
              document.getElementById(`commerce-tab-${tabs[next][0]}`)?.focus();
            }}
          >
            {text}
            {changed && key === "packs" && (
              <span
                className="commerce-draft-dot"
                aria-label="Unpublished pricing changes"
              />
            )}
          </button>
        ))}
      </div>

      <div
        role="tabpanel"
        id="commerce-panel-packs"
        aria-labelledby="commerce-tab-packs"
        hidden={tab !== "packs"}
      >
        <div className="commerce-workbench">
          <section className="card commerce-pack-panel">
            <div className="commerce-panel-heading">
              <div>
                <h3>Recharge packs</h3>
                <p>Select a card to {data.can_publish ? "edit" : "inspect"}.</p>
              </div>
              <span className="commerce-muted">{draft.packs.length} packs</span>
            </div>
            <div className="commerce-pack-grid">
              {visible.map((entry, index) => (
                <button
                  className={`commerce-pack ${selected === entry.code ? "selected" : ""}`}
                  key={entry.code}
                  type="button"
                  aria-pressed={selected === entry.code}
                  aria-label={`Select ${entry.name} pack`}
                  onClick={() => setSelected(entry.code)}
                >
                  {index === 4 && (
                    <span className="commerce-popular">♛ Popular</span>
                  )}
                  <span className="commerce-pack-name">
                    {entry.name || "Untitled pack"}
                  </span>
                  <span className="commerce-pack-edit" aria-hidden="true">
                    {selected === entry.code ? "✓" : "✎"}
                  </span>
                  <div className="commerce-pack-inner">
                    <WalletArt index={index} />
                    <div>
                      <strong>{diamondText(entry.diamonds)}</strong>
                      <span>Diamonds</span>
                      <b>{previewPrice(entry.price)}</b>
                    </div>
                  </div>
                </button>
              ))}
            </div>
            {draft.packs.length > 9 && (
              <button
                className="text-button"
                type="button"
                onClick={() => setAllPacks((current) => !current)}
              >
                {allPacks
                  ? "Show fewer packs"
                  : `Show all ${draft.packs.length} packs`}
                <Icon name="forward" />
              </button>
            )}
            {pack && (
              <div className="commerce-pack-editor">
                <h3>
                  {data.can_publish ? "Editing" : "Viewing"}:{" "}
                  {pack.name || "Untitled pack"}
                </h3>
                <fieldset disabled={disabled}>
                  <legend className="sr-only">Selected pack details</legend>
                  <div className="commerce-editor-fields">
                    <label>
                      Pack name
                      <input
                        value={pack.name}
                        onChange={(event) =>
                          updatePack("name", event.target.value)
                        }
                        maxLength={80}
                        autoComplete="off"
                      />
                    </label>
                    <label>
                      Diamonds
                      <input
                        inputMode="decimal"
                        value={pack.diamonds}
                        onChange={(event) =>
                          updatePack("diamonds", event.target.value)
                        }
                        autoComplete="off"
                      />
                    </label>
                    <label>
                      Customer pays (₹)
                      <span className="commerce-money-input">
                        <span aria-hidden="true">₹</span>
                        <input
                          inputMode="decimal"
                          value={pack.price}
                          onChange={(event) =>
                            updatePack("price", event.target.value)
                          }
                          autoComplete="off"
                        />
                      </span>
                    </label>
                  </div>
                </fieldset>
                <p>
                  Customers pay <strong>{previewPrice(pack.price)}</strong> and
                  receive <strong>{diamondText(pack.diamonds)} diamonds</strong>
                  .
                </p>
              </div>
            )}
          </section>
          <WalletPreview packs={draft.packs} selected={selected} />
        </div>
      </div>

      <div
        role="tabpanel"
        id="commerce-panel-rates"
        aria-labelledby="commerce-tab-rates"
        hidden={tab !== "rates"}
      >
        <section className="commerce-rates">
          <div className="commerce-section-title">
            <h3>Call & chat rates</h3>
            <p>
              Set customer charges and host earnings in the units people
              understand.
            </p>
          </div>
          <div className="commerce-rate-grid">
            {(["voice", "video", "message"] as const).map((kind) => {
              const customer =
                kind === "message"
                  ? "message_subunits"
                  : `${kind}_subunits_per_minute`;
              const host =
                kind === "message"
                  ? "message_host_paise"
                  : `${kind}_host_paise_per_minute`;
              return (
                <article className="card commerce-rate-card" key={kind}>
                  <span className="commerce-rate-icon">
                    <Icon
                      name={
                        kind === "video"
                          ? "video"
                          : kind === "voice"
                            ? "phone"
                            : "message"
                      }
                    />
                  </span>
                  <h3>
                    {kind === "voice"
                      ? "Voice calls"
                      : kind === "video"
                        ? "Video calls"
                        : "Messages"}
                  </h3>
                  <fieldset disabled={disabled}>
                    <legend className="sr-only">{kind} rates</legend>
                    <label>
                      Customer pays (diamonds
                      {kind === "message" ? " per charge" : " / minute"})
                      <input
                        inputMode="decimal"
                        value={draft.rates[customer]}
                        onChange={(event) =>
                          updateRate(customer, event.target.value)
                        }
                      />
                    </label>
                    <label>
                      Host earns (₹
                      {kind === "message" ? " per charge" : " / minute"})
                      <span className="commerce-money-input">
                        <span aria-hidden="true">₹</span>
                        <input
                          inputMode="decimal"
                          value={draft.rates[host]}
                          onChange={(event) =>
                            updateRate(host, event.target.value)
                          }
                        />
                      </span>
                    </label>
                    {kind === "message" && (
                      <>
                        <label>
                          Free messages per user per day
                          <input
                            inputMode="numeric"
                            value={draft.rates.free_messages}
                            onChange={(event) =>
                              updateRate("free_messages", event.target.value)
                            }
                          />
                        </label>
                        {whole && (
                          <label>
                            Delivered messages per charge
                            <input
                              inputMode="numeric"
                              value={draft.rates.messages_per_block}
                              onChange={(event) =>
                                updateRate(
                                  "messages_per_block",
                                  event.target.value,
                                )
                              }
                            />
                          </label>
                        )}
                      </>
                    )}
                  </fieldset>
                  <p className="commerce-rate-summary">
                    {kind === "message"
                      ? `${draft.rates.free_messages || "—"} free daily, then ${draft.rates.message_subunits || "—"} diamonds per ${whole ? draft.rates.messages_per_block || "—" : "1"} delivered messages.`
                      : `Charged for connected call time at ${draft.rates[customer] || "—"} diamonds per minute.`}
                  </p>
                </article>
              );
            })}
          </div>
          <p className="commerce-muted">
            Call charges use connected seconds
            {whole ? ", rounded cumulatively up to whole diamonds" : ""}.
            Recharge pack prices are set separately.
          </p>
        </section>
      </div>

      <div
        role="tabpanel"
        id="commerce-panel-offers"
        aria-labelledby="commerce-tab-offers"
        hidden={tab !== "offers"}
      >
        {promotions ? (
          <PromotionEditor data={promotions} bundles={data.bundles} />
        ) : (
          <section className="card commerce-empty">
            <h3>Offers are unavailable</h3>
            <p>Refresh the page to try again.</p>
          </section>
        )}
      </div>

      <div
        role="tabpanel"
        id="commerce-panel-history"
        aria-labelledby="commerce-tab-history"
        hidden={tab !== "history"}
      >
        <section className="card commerce-history">
          <div className="commerce-panel-heading">
            <div>
              <h3>Purchase history</h3>
              <p>Latest {data.orders.length} recorded purchases · India time</p>
            </div>
            <label className="commerce-history-search">
              <span className="sr-only">Search purchases</span>
              <input
                placeholder="Search pack, status or reference"
                value={orderQuery}
                onChange={(event) => setOrderQuery(event.target.value)}
              />
            </label>
          </div>
          <div className="table-scroll">
            <table>
              <thead>
                <tr>
                  <th scope="col">Customer</th>
                  <th scope="col">Pack</th>
                  <th scope="col">Paid amount</th>
                  <th scope="col">Status</th>
                  <th scope="col">Date</th>
                  <th scope="col">Reference</th>
                </tr>
              </thead>
              <tbody>
                {orders.map((order) => (
                  <tr key={order.id}>
                    <td>
                      {canOpenUsers ? (
                        <Link
                          className="text-link"
                          href={`/users/${order.user_id}`}
                        >
                          Customer · {order.user_id.slice(-8)}
                        </Link>
                      ) : (
                        `Customer · ${order.user_id.slice(-8)}`
                      )}
                    </td>
                    <td>{order.bundle_name}</td>
                    <td>{money(order.amount_paise)}</td>
                    <td>
                      <span
                        className={`commerce-order-state ${order.state === "SUCCEEDED" ? "paid" : ""}`}
                      >
                        {(
                          {
                            SUCCEEDED: "Paid",
                            PENDING: "Pending",
                            CREATED: "Created",
                            FAILED: "Failed",
                            REFUNDED: "Refunded",
                            REVIEW: "Needs review",
                            CANCELLED: "Cancelled",
                          } as Record<string, string>
                        )[order.state] ??
                          order.state.replaceAll("_", " ").toLowerCase()}
                      </span>
                      {order.review_reason && (
                        <small>
                          {order.review_reason
                            .replaceAll("_", " ")
                            .toLowerCase()}
                        </small>
                      )}
                    </td>
                    <td>
                      <time dateTime={order.created_at}>
                        {dateTime(order.created_at)}
                      </time>
                    </td>
                    <td>
                      <details>
                        <summary>View reference</summary>
                        <code className="commerce-reference">{order.id}</code>
                      </details>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {!orders.length && (
            <div className="commerce-empty">
              <Icon name="inbox" />
              <h3>
                {data.orders.length
                  ? "No matching purchases"
                  : "No purchases yet"}
              </h3>
              <p>Recorded recharge purchases will appear here.</p>
            </div>
          )}
        </section>
      </div>

      {(tab === "packs" || tab === "rates") && (
        <footer className="card commerce-action-bar">
          <div>
            <strong>
              {changed
                ? "You have unpublished changes"
                : "New prices apply to future purchases."}
            </strong>
            <p>
              {changed
                ? "Review the complete pricing update before publishing."
                : "Selecting a card does not make a purchase."}
            </p>
          </div>
          <div>
            <button
              type="button"
              className="button secondary"
              disabled={!changed || disabled}
              onClick={reset}
            >
              Discard changes
            </button>
            <button
              type="button"
              className="button primary"
              disabled={!changed || disabled}
              onClick={review}
            >
              Review & publish
            </button>
          </div>
          {message && (
            <p className="commerce-error" role="alert">
              {message}
            </p>
          )}
        </footer>
      )}

      <dialog
        ref={dialog}
        className="commerce-review-dialog"
        aria-labelledby="pricing-review-title"
        onCancel={(event) => {
          if (pending) event.preventDefault();
          else setReviewing(false);
        }}
      >
        <form action={action}>
          <h2 id="pricing-review-title">Review pricing changes</h2>
          <p>
            New prices apply to future purchases. Confirm the changes below
            before publishing.
          </p>
          <div className="commerce-change-list">
            {draft.packs.map((entry, index) => {
              const prior = original.packs[index];
              return JSON.stringify(entry) !== JSON.stringify(prior) ? (
                <div key={entry.code}>
                  <strong>{entry.name}</strong>
                  <span>
                    {diamondText(prior.diamonds)} diamonds /{" "}
                    {previewPrice(prior.price)}
                  </span>
                  <b>
                    {diamondText(entry.diamonds)} diamonds /{" "}
                    {previewPrice(entry.price)}
                  </b>
                  {entry.name !== prior.name && (
                    <small>Previously named {prior.name}</small>
                  )}
                </div>
              ) : null;
            })}
            {rateFields
              .filter((field) => original.rates[field] !== draft.rates[field])
              .map((field) => (
                <div key={field}>
                  <strong>{rateLabels[field]}</strong>
                  <span>
                    {original.rates[field]}
                    {field.includes("paise")
                      ? " rupees"
                      : field.includes("subunits")
                        ? " diamonds"
                        : ""}
                  </span>
                  <b>
                    {draft.rates[field]}
                    {field.includes("paise")
                      ? " rupees"
                      : field.includes("subunits")
                        ? " diamonds"
                        : ""}
                  </b>
                </div>
              ))}
          </div>
          <input
            type="hidden"
            name="previous_version"
            value={data.pricing.id}
          />
          <input type="hidden" name="tab" value={tab} />
          {rateFields
            .filter((field) => whole || field !== "messages_per_block")
            .map((field) => (
              <input
                key={field}
                type="hidden"
                name={field}
                value={rates[field] ?? ""}
              />
            ))}
          {draft.packs.map((entry) => (
            <span key={entry.code}>
              <input type="hidden" name="bundle_code" value={entry.code} />
              <input
                type="hidden"
                name={`${entry.code}_name`}
                value={entry.name.trim()}
              />
              <input
                type="hidden"
                name={`${entry.code}_amount`}
                value={parseUnits(entry.price, 100) ?? ""}
              />
              <input
                type="hidden"
                name={`${entry.code}_credit`}
                value={
                  parseUnits(
                    entry.diamonds,
                    data.pricing.subunits_per_diamond,
                  ) ?? ""
                }
              />
            </span>
          ))}
          <label>
            Reason for change
            <textarea
              name="reason"
              required
              minLength={1}
              maxLength={300}
              rows={3}
              placeholder="Explain why these prices are changing"
              disabled={pending}
            />
          </label>
          {state.error && (
            <p className="commerce-error" role="alert">
              {state.error}
            </p>
          )}
          <div className="dialog-actions">
            <button
              className="button secondary"
              type="button"
              disabled={pending}
              onClick={closeReview}
            >
              Keep editing
            </button>
            <button
              className="button primary"
              disabled={pending || !data.can_publish}
            >
              {pending ? "Publishing…" : "Publish new pricing"}
            </button>
          </div>
        </form>
      </dialog>
    </section>
  );
}
