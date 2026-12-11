"use client";
import { useActionState, useRef, useState } from "react";
import {
  pausePromotion,
  publishPromotion,
} from "@/app/(workspace)/commerce/promotion-actions";
import { dateTime } from "@/lib/types";
import {
  money,
  parseUnits,
  previewPrice,
  unitsText,
  type Campaign,
  type Commerce,
  type Promotions,
} from "@/lib/commerce";

function localTime(value: string | null) {
  return value
    ? new Date(Date.parse(value) + 330 * 60_000).toISOString().slice(0, 16)
    : "";
}
function RewardWheel({ segments }: { segments: string[] }) {
  const colors = [
    "#fff4d6",
    "#ef6268",
    "#eaf0ff",
    "#5b7cfa",
    "#fff4d6",
    "#758cff",
    "#f5c9dc",
    "#eae9fe",
  ];
  return (
    <div className="commerce-wheel">
      <span className="commerce-wheel-pointer" aria-hidden="true">
        ▼
      </span>
      <svg
        viewBox="0 0 240 240"
        role="img"
        aria-label={`Equal chance discount wheel: ${segments.join(", ")} percent`}
      >
        {segments.map((segment, index) => {
          const from = (index / segments.length) * Math.PI * 2 - Math.PI / 2,
            to = ((index + 1) / segments.length) * Math.PI * 2 - Math.PI / 2,
            middle = (from + to) / 2;
          return (
            <g key={index}>
              <path
                d={`M120,120 L${120 + 106 * Math.cos(from)},${120 + 106 * Math.sin(from)} A106,106 0 ${to - from > Math.PI ? 1 : 0},1 ${120 + 106 * Math.cos(to)},${120 + 106 * Math.sin(to)} Z`}
                fill={colors[index]}
                stroke="white"
                strokeWidth="1.5"
              />
              <text
                x={120 + 71 * Math.cos(middle)}
                y={125 + 71 * Math.sin(middle)}
                textAnchor="middle"
                fontSize="14"
                fontWeight="700"
                fill={[1, 3, 5].includes(index) ? "white" : "#10233f"}
              >
                {segment || "—"}%
              </text>
            </g>
          );
        })}
        <circle
          cx="120"
          cy="120"
          r="109"
          fill="none"
          stroke="#10233f"
          strokeWidth="9"
        />
        <circle
          cx="120"
          cy="120"
          r="20"
          fill="white"
          stroke="#10233f"
          strokeWidth="7"
        />
        <circle cx="120" cy="120" r="8" fill="#ef6268" />
      </svg>
    </div>
  );
}
export function PromotionEditor({
  data,
  bundles,
}: {
  data: Promotions;
  bundles: Commerce["bundles"];
}) {
  const [selected, setSelected] = useState(data.campaigns[0]?.kind ?? "");
  if (!data.campaigns.length)
    return (
      <section className="card commerce-empty">
        <h3>No offers configured</h3>
        <p>Published campaigns will appear here.</p>
      </section>
    );
  return (
    <div className="commerce-offers">
      <div className="commerce-section-title">
        <h3>Offers & spin</h3>
        <p>Edit the offer customers see, with a preview of its reward.</p>
      </div>
      <div className="commerce-offer-choices">
        {data.campaigns.map((entry) => (
          <button
            type="button"
            key={entry.kind}
            aria-pressed={selected === entry.kind}
            onClick={() => setSelected(entry.kind)}
          >
            <span aria-hidden="true">{entry.kind === "SPIN" ? "◉" : "◇"}</span>
            <span>
              <strong>
                {entry.kind === "SPIN"
                  ? "Daily lucky spin"
                  : "First recharge welcome"}
              </strong>
              <small>
                {entry.paused
                  ? "Paused"
                  : entry.ends_at && Date.parse(entry.ends_at) <= Date.now()
                    ? "Ended"
                    : "Active"}{" "}
                · Version {entry.version}
              </small>
            </span>
          </button>
        ))}
      </div>
      {data.campaigns.map((campaign) => (
        <div key={campaign.id} hidden={selected !== campaign.kind}>
          <CampaignEditor
            campaign={campaign}
            bundles={bundles}
            canPublish={data.can_publish}
          />
        </div>
      ))}
      <section className="card commerce-history">
        <div className="commerce-panel-heading">
          <div>
            <h3>Recent rewards</h3>
            <p>Latest {data.grants.length} recorded rewards · India time</p>
          </div>
        </div>
        <div className="table-scroll">
          <table>
            <thead>
              <tr>
                <th scope="col">Customer reference</th>
                <th scope="col">Offer</th>
                <th scope="col">Reward</th>
                <th scope="col">Status</th>
                <th scope="col">Expires</th>
              </tr>
            </thead>
            <tbody>
              {data.grants.map((grant) => (
                <tr key={grant.id}>
                  <td>Customer · {grant.user_id.slice(-8)}</td>
                  <td>
                    {grant.kind === "SPIN" ? "Lucky spin" : "First recharge"}
                  </td>
                  <td>{grant.percent}% off</td>
                  <td>
                    {grant.redeemed_at
                      ? "Used"
                      : grant.bound_order_id
                        ? "Reserved for checkout"
                        : Date.parse(grant.expires_at) <= Date.now()
                          ? "Expired"
                          : "Available"}
                  </td>
                  <td>{dateTime(grant.expires_at)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {!data.grants.length && (
          <div className="commerce-empty">
            <p>No rewards have been issued yet.</p>
          </div>
        )}
      </section>
    </div>
  );
}
function CampaignEditor({
  campaign: c,
  bundles,
  canPublish,
}: {
  campaign: Campaign;
  bundles: Commerce["bundles"];
  canPublish: boolean;
}) {
  const spin = c.kind === "SPIN";
  const initial = {
    percent: String(c.percent),
    segments: c.segments.map(String),
    minimum: unitsText(c.min_paise, 100),
    maximum: unitsText(c.max_discount_paise, 100),
    budget: unitsText(c.daily_budget_paise, 100),
    hours: String(c.ttl_hours),
    packs: c.bundle_codes,
    ends: localTime(c.ends_at),
  };
  const [draft, setDraft] = useState(initial);
  const [message, setMessage] = useState("");
  const [mode, setMode] = useState<"publish" | "pause" | null>(null);
  const [state, action, publishing] = useActionState(publishPromotion, {});
  const [pauseState, pauseAction, pausing] = useActionState(pausePromotion, {});
  const dialog = useRef<HTMLDialogElement>(null);
  const pending = publishing || pausing;
  const disabled = !canPublish || pending || !!mode;
  const changed = JSON.stringify(initial) !== JSON.stringify(draft);
  const endDate = draft.ends ? new Date(`${draft.ends}:00+05:30`) : null;
  const validEnd = !endDate || Number.isFinite(endDate.getTime());
  const endsAt =
    draft.ends === initial.ends
      ? (c.ends_at ?? "")
      : endDate && validEnd
        ? endDate.toISOString()
        : "";
  const min = parseUnits(draft.minimum, 100),
    max = parseUnits(draft.maximum, 100),
    budget = parseUnits(draft.budget, 100);
  const edit = (field: string, value: string) =>
    setDraft((current) => ({ ...current, [field]: value }));
  const review = (nextMode: "publish" | "pause") => {
    if (nextMode === "publish") {
      const values = draft.segments.map((value) => parseUnits(value, 1));
      let error = "";
      if (
        min === null ||
        min < 100 ||
        min > 5_000_000 ||
        max === null ||
        max < 1 ||
        max > 500_000 ||
        budget === null ||
        budget < max ||
        budget > 50_000_000
      )
        error =
          "Check recharge, discount and daily budget amounts. The daily budget must cover the maximum discount.";
      else if (
        !draft.packs.length ||
        draft.packs.some((code) => !bundles.some((pack) => pack.code === code))
      )
        error = "Choose eligible packs from the current catalogue.";
      else if (
        !/^\d+$/.test(draft.hours) ||
        Number(draft.hours) < 1 ||
        Number(draft.hours) > 168
      )
        error = "Reward validity must be 1–168 whole hours.";
      else if (
        spin &&
        (values.length < 2 ||
          values.length > 8 ||
          new Set(values).size !== values.length ||
          values.some((value) => value === null || value < 1 || value > 99))
      )
        error = "Use 2–8 different wheel discounts, each from 1% to 99%.";
      else if (
        !spin &&
        (!/^\d+$/.test(draft.percent) ||
          Number(draft.percent) < 1 ||
          Number(draft.percent) > 99)
      )
        error = "Enter a welcome discount from 1% to 99%.";
      else if (!validEnd || (endsAt && Date.parse(endsAt) <= Date.now()))
        error = "Choose a future campaign end time, or leave it blank.";
      if (error) {
        setMessage(error);
        return;
      }
    }
    setMessage("");
    setMode(nextMode);
    dialog.current?.showModal();
  };
  const close = () => {
    if (!pending) {
      dialog.current?.close();
      setMode(null);
    }
  };
  return (
    <>
      <div className="commerce-offer-workbench">
        <section
          className="card commerce-offer-form"
          aria-label={
            spin
              ? "Daily lucky spin settings"
              : "First recharge welcome settings"
          }
        >
          <div className="commerce-panel-heading">
            <div>
              <h3>{spin ? "Daily lucky spin" : "First recharge welcome"}</h3>
              <p>
                Version {c.version} · {c.paused ? "Paused" : "Active"}
              </p>
            </div>
            <span className="commerce-pill">
              {canPublish ? "Editable" : "View only"}
            </span>
          </div>
          <fieldset disabled={disabled}>
            <legend className="sr-only">Offer settings</legend>
            {spin ? (
              <div className="commerce-slices">
                <h4>Wheel discounts</h4>
                <p>
                  Every slice has the same chance. Rewards discount a recharge;
                  they do not add diamonds.
                </p>
                <div>
                  {draft.segments.map((segment, index) => (
                    <label key={index}>
                      Slice {index + 1}
                      <span>
                        <input
                          inputMode="numeric"
                          aria-label={`Slice ${index + 1} discount percent`}
                          value={segment}
                          onChange={(event) =>
                            setDraft((current) => ({
                              ...current,
                              segments: current.segments.map(
                                (value, position) =>
                                  position === index
                                    ? event.target.value
                                    : value,
                              ),
                            }))
                          }
                        />
                        <b>%</b>
                        <button
                          type="button"
                          aria-label={`Remove slice ${index + 1}`}
                          disabled={draft.segments.length <= 2}
                          onClick={() =>
                            setDraft((current) => ({
                              ...current,
                              segments: current.segments.filter(
                                (_, position) => position !== index,
                              ),
                            }))
                          }
                        >
                          ×
                        </button>
                      </span>
                    </label>
                  ))}
                </div>
                <button
                  className="text-button"
                  type="button"
                  disabled={draft.segments.length >= 8}
                  onClick={() =>
                    setDraft((current) => ({
                      ...current,
                      segments: [...current.segments, ""],
                    }))
                  }
                >
                  Add slice
                </button>
              </div>
            ) : (
              <label>
                Welcome discount (%)
                <input
                  inputMode="numeric"
                  value={draft.percent}
                  onChange={(event) => edit("percent", event.target.value)}
                />
              </label>
            )}
            <div className="commerce-offer-fields">
              <label>
                Minimum recharge (₹)
                <input
                  inputMode="decimal"
                  value={draft.minimum}
                  onChange={(event) => edit("minimum", event.target.value)}
                />
              </label>
              <label>
                Maximum discount (₹)
                <input
                  inputMode="decimal"
                  value={draft.maximum}
                  onChange={(event) => edit("maximum", event.target.value)}
                />
              </label>
              <label>
                Daily discount budget (₹)
                <input
                  inputMode="decimal"
                  value={draft.budget}
                  onChange={(event) => edit("budget", event.target.value)}
                />
              </label>
              <label>
                Reward validity (hours)
                <input
                  inputMode="numeric"
                  value={draft.hours}
                  onChange={(event) => edit("hours", event.target.value)}
                />
              </label>
              <label>
                Campaign ends (India time)
                <input
                  type="datetime-local"
                  value={draft.ends}
                  onChange={(event) => edit("ends", event.target.value)}
                />
                <small>Leave blank for no scheduled end.</small>
              </label>
            </div>
            <div className="commerce-eligible">
              <h4>Eligible recharge packs</h4>
              <div>
                {bundles.map((pack) => (
                  <label key={pack.code}>
                    <input
                      type="checkbox"
                      checked={draft.packs.includes(pack.code)}
                      onChange={(event) =>
                        setDraft((current) => ({
                          ...current,
                          packs: event.target.checked
                            ? [...current.packs, pack.code]
                            : current.packs.filter(
                                (code) => code !== pack.code,
                              ),
                        }))
                      }
                    />
                    {pack.name} · {money(pack.amount_paise)}
                  </label>
                ))}
                {draft.packs
                  .filter((code) => !bundles.some((pack) => pack.code === code))
                  .map((code) => (
                    <label key={code}>
                      <input
                        type="checkbox"
                        checked
                        onChange={() =>
                          setDraft((current) => ({
                            ...current,
                            packs: current.packs.filter(
                              (entry) => entry !== code,
                            ),
                          }))
                        }
                      />
                      Unavailable pack ({code})
                    </label>
                  ))}
              </div>
            </div>
          </fieldset>
          {message && (
            <p className="commerce-error" role="alert">
              {message}
            </p>
          )}
          <div className="commerce-offer-actions">
            <button
              type="button"
              className="button secondary"
              disabled={!changed || disabled}
              onClick={() => {
                setDraft(initial);
                setMessage("");
              }}
            >
              Discard changes
            </button>
            <button
              type="button"
              className="button primary"
              disabled={!changed || disabled}
              onClick={() => review("publish")}
            >
              Review offer
            </button>
          </div>
          <div className="commerce-campaign-control">
            <div>
              <strong>
                {c.paused ? "Resume this offer" : "Pause this offer"}
              </strong>
              <p>
                {c.paused
                  ? "Allow new checkouts to use this campaign again."
                  : "Stop new checkouts from using this campaign."}
              </p>
            </div>
            <button
              type="button"
              className="button secondary"
              disabled={disabled || changed}
              onClick={() => review("pause")}
            >
              {c.paused ? "Resume campaign" : "Pause campaign"}
            </button>
          </div>
        </section>
        <aside className="card commerce-offer-preview">
          <div className="commerce-panel-heading">
            <h3>Customer offer preview</h3>
            <span className="commerce-pill">Preview only</span>
          </div>
          <div className="commerce-offer-preview-surface">
            <p>{spin ? "Spin & win" : "Welcome to Dilki"}</p>
            <h3>
              {spin
                ? "A discount on recharge"
                : `${draft.percent || "—"}% off your first recharge`}
            </h3>
            {spin ? (
              <RewardWheel segments={draft.segments} />
            ) : (
              <div className="commerce-welcome-gift" aria-hidden="true">
                ◇<span>{draft.percent || "—"}% OFF</span>
              </div>
            )}
            <strong>Up to {previewPrice(draft.maximum)} off</strong>
            <p>Minimum recharge {previewPrice(draft.minimum)}</p>
            <small>
              {spin ? "One free spin daily. " : "First recharge only. "}Reward
              valid for {draft.hours || "—"} hours.
            </small>
          </div>
          <p className="commerce-muted">Offer terms update as you edit.</p>
        </aside>
      </div>

      <dialog
        ref={dialog}
        className="commerce-review-dialog"
        aria-labelledby={`offer-review-${c.id}`}
        onCancel={(event) => {
          if (pending) event.preventDefault();
          else setMode(null);
        }}
      >
        <form action={mode === "pause" ? pauseAction : action}>
          <h2 id={`offer-review-${c.id}`}>
            {mode === "pause"
              ? `${c.paused ? "Resume" : "Pause"} this offer?`
              : "Review offer changes"}
          </h2>
          <p>
            {mode === "pause"
              ? "This changes availability for new promotion checkouts."
              : "These terms apply to new rewards. Existing rewards keep their recorded terms."}
          </p>
          {mode !== "pause" && (
            <dl className="commerce-offer-summary">
              <div>
                <dt>{spin ? "Wheel discounts" : "Welcome discount"}</dt>
                <dd>
                  {spin
                    ? draft.segments.map((value) => `${value}%`).join(" · ")
                    : `${draft.percent}%`}
                </dd>
              </div>
              <div>
                <dt>Minimum recharge</dt>
                <dd>{previewPrice(draft.minimum)}</dd>
              </div>
              <div>
                <dt>Maximum discount</dt>
                <dd>{previewPrice(draft.maximum)}</dd>
              </div>
              <div>
                <dt>Daily budget</dt>
                <dd>{previewPrice(draft.budget)}</dd>
              </div>
              <div>
                <dt>Reward validity</dt>
                <dd>{draft.hours} hours</dd>
              </div>
              <div>
                <dt>Eligible packs</dt>
                <dd>
                  {draft.packs
                    .map(
                      (code) =>
                        bundles.find((pack) => pack.code === code)?.name ??
                        "Unavailable pack",
                    )
                    .join(", ")}
                </dd>
              </div>
              <div>
                <dt>Campaign end</dt>
                <dd>
                  {endsAt ? `${dateTime(endsAt)} IST` : "No scheduled end"}
                </dd>
              </div>
            </dl>
          )}
          <input type="hidden" name="previous_version" value={c.id} />
          <input type="hidden" name="id" value={c.id} />
          <input type="hidden" name="paused" value={String(!c.paused)} />
          <input
            type="hidden"
            name="percent"
            value={spin ? c.percent : draft.percent}
          />
          <input
            type="hidden"
            name="segments"
            value={draft.segments
              .map((value) => parseUnits(value, 1) ?? "")
              .join(",")}
          />
          <input type="hidden" name="min_paise" value={min ?? ""} />
          <input type="hidden" name="max_discount_paise" value={max ?? ""} />
          <input type="hidden" name="daily_budget_paise" value={budget ?? ""} />
          <input type="hidden" name="ttl_hours" value={draft.hours} />
          <input
            type="hidden"
            name="bundle_codes"
            value={draft.packs.join(",")}
          />
          <input type="hidden" name="ends_at" value={endsAt} />
          <label>
            Reason for change
            <textarea
              name="reason"
              required
              minLength={1}
              maxLength={300}
              rows={3}
              disabled={pending}
            />
          </label>
          {(mode === "pause" ? pauseState.error : state.error) && (
            <p className="commerce-error" role="alert">
              {mode === "pause" ? pauseState.error : state.error}
            </p>
          )}
          <div className="dialog-actions">
            <button
              type="button"
              className="button secondary"
              disabled={pending}
              onClick={close}
            >
              Keep editing
            </button>
            <button
              className="button primary"
              disabled={pending || !canPublish}
            >
              {pending
                ? "Saving…"
                : mode === "pause"
                  ? `${c.paused ? "Resume" : "Pause"} campaign`
                  : "Publish offer"}
            </button>
          </div>
        </form>
      </dialog>
    </>
  );
}
