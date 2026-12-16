import { inr } from "./operations";

export interface Commerce {
  pricing: {
    id: string;
    version: number;
    subunits_per_diamond: string;
    billing_policy: string;
    messages_per_block: number;
    [key: string]: string | number | boolean;
  };
  bundles: {
    code: string;
    name: string;
    amount_paise: string;
    credited_subunits: string;
  }[];
  orders: {
    id: string;
    user_id: string;
    bundle_name: string;
    amount_paise: string;
    state: string;
    review_reason?: string | null;
    created_at: string;
  }[];
  can_publish: boolean;
  max_package_subunits: number;
}
export interface Campaign {
  id: string;
  kind: string;
  version: number;
  percent: number;
  segments: number[];
  min_paise: string;
  max_discount_paise: string;
  daily_budget_paise: string;
  ttl_hours: number;
  bundle_codes: string[];
  ends_at: string | null;
  paused: boolean;
}
export interface Promotions {
  campaigns: Campaign[];
  can_publish: boolean;
  grants: {
    id: string;
    user_id: string;
    kind: string;
    percent: number;
    expires_at: string;
    bound_order_id: string | null;
    redeemed_at: string | null;
    used_discount_paise: string | null;
  }[];
}
export type CommerceTab = "packs" | "rates" | "offers" | "history";
export interface CommerceActionState {
  error?: string;
}
export interface PackDraft {
  code: string;
  name: string;
  price: string;
  diamonds: string;
}
export interface PricingDraft {
  packs: PackDraft[];
  rates: Record<string, string>;
}
export const rateFields = [
  "voice_subunits_per_minute",
  "video_subunits_per_minute",
  "voice_host_paise_per_minute",
  "video_host_paise_per_minute",
  "message_subunits",
  "message_host_paise",
  "free_messages",
  "messages_per_block",
] as const;

/** Exact human units. Never round a diamond fraction or rupee amount into a different posted value. */
export function parseUnits(
  value: string,
  scale: number | string,
): number | null {
  const text = value.trim();
  if (text.length > 40 || !/^(?:\d+(?:\.\d{1,12})?|\d+\/\d+)$/.test(text))
    return null;
  let numerator: bigint, denominator: bigint;
  if (text.includes("/")) {
    const [top, bottom] = text.split("/");
    numerator = BigInt(top);
    denominator = BigInt(bottom);
  } else {
    const [whole, fraction = ""] = text.split(".");
    denominator = 10n ** BigInt(fraction.length);
    numerator = BigInt(whole) * denominator + BigInt(fraction || "0");
  }
  if (denominator === 0n) return null;
  const scaled = numerator * BigInt(scale);
  if (scaled % denominator !== 0n) return null;
  const result = scaled / denominator;
  return result <= BigInt(Number.MAX_SAFE_INTEGER) ? Number(result) : null;
}
export function unitsText(
  value: string | number,
  scale: string | number,
): string {
  const numerator = BigInt(value),
    denominator = BigInt(scale);
  if (denominator <= 0n) throw new Error("Invalid denomination");
  const whole = numerator / denominator;
  let remainder = numerator % denominator,
    fraction = "";
  for (let index = 0; remainder && index < 12; index++) {
    remainder *= 10n;
    fraction += String(remainder / denominator);
    remainder %= denominator;
  }
  if (!remainder) return `${whole}${fraction ? `.${fraction}` : ""}`;
  // Some legacy rates are exact fractions rather than finite decimals. Keep them exact on resubmission.
  let a = numerator,
    b = denominator;
  while (b) [a, b] = [b, a % b];
  return `${numerator / a}/${denominator / a}`;
}
export function money(value: string | number) {
  return inr(String(value)).replace(/\.00$/, "");
}
export function previewPrice(value: string) {
  const amount = parseUnits(value, 100);
  return amount === null ? "—" : money(amount);
}
export function diamondText(value: string) {
  if (/^\d+$/.test(value.trim()))
    return new Intl.NumberFormat("en-IN").format(BigInt(value));
  return value || "—";
}
export function rateScale(field: string, data: Commerce) {
  return field.includes("subunits")
    ? Number(data.pricing.subunits_per_diamond)
    : field.includes("paise")
      ? 100
      : 1;
}
export function pricingDraft(data: Commerce): PricingDraft {
  return {
    packs: data.bundles.map((pack) => ({
      code: pack.code,
      name: pack.name,
      price: unitsText(pack.amount_paise, 100),
      diamonds: unitsText(
        pack.credited_subunits,
        data.pricing.subunits_per_diamond,
      ),
    })),
    rates: Object.fromEntries(
      rateFields.map((field) => [
        field,
        unitsText(
          String(
            data.pricing[field] ?? (field === "messages_per_block" ? 1 : 0),
          ),
          rateScale(field, data),
        ),
      ]),
    ),
  };
}
export function validatePack(pack: PackDraft, data: Commerce): string | null {
  const denomination = Number(data.pricing.subunits_per_diamond);
  const amount = parseUnits(pack.price, 100),
    credit = parseUnits(pack.diamonds, denomination);
  if (!pack.name.trim() || pack.name.trim().length > 80)
    return "Give every pack a name of 1–80 characters.";
  if (amount === null || amount < 100 || amount > 5_000_000)
    return `${pack.name}: enter a price from ₹1 to ₹50,000, with at most two decimal places.`;
  if (credit === null || credit < 1 || credit > data.max_package_subunits)
    return `${pack.name}: enter a valid diamond quantity.`;
  if (
    data.pricing.billing_policy === "WHOLE_DIAMOND_SECONDS" &&
    credit % denomination !== 0
  )
    return `${pack.name}: diamond quantities must be whole numbers.`;
  return null;
}
export function validatePricing(
  draft: PricingDraft,
  data: Commerce,
): string | null {
  const denomination = Number(data.pricing.subunits_per_diamond);
  const values = draft.packs.map((pack) => ({
    ...pack,
    amount: parseUnits(pack.price, 100),
    credit: parseUnits(pack.diamonds, denomination),
  }));
  for (const pack of draft.packs) {
    const error = validatePack(pack, data);
    if (error) return error;
  }
  if (data.pricing.billing_policy === "WHOLE_DIAMOND_SECONDS") {
    const ordered = [...values].sort((a, b) => a.credit! - b.credit!);
    for (let index = 1; index < ordered.length; index++) {
      const current = ordered[index],
        previous = ordered[index - 1];
      const left = BigInt(current.amount!) * BigInt(previous.credit!),
        right = BigInt(previous.amount!) * BigInt(current.credit!);
      if (current.credit === previous.credit)
        return "Each pack must offer a different diamond quantity.";
      if (
        left > right ||
        (left === right &&
          !(previous.code === "premium" && current.code === "ultimate"))
      )
        return `${current.name} must offer a lower price per diamond than ${previous.name}.`;
    }
  }
  for (const field of rateFields) {
    const amount = parseUnits(draft.rates[field], rateScale(field, data));
    const minimum = [
      "voice_subunits_per_minute",
      "video_subunits_per_minute",
    ].includes(field)
      ? 60
      : ["message_subunits", "messages_per_block"].includes(field)
        ? 1
        : 0;
    const maximum =
      field === "messages_per_block"
        ? 100
        : field === "free_messages"
          ? 1000
          : field.startsWith("message_")
            ? 10000
            : 600000;
    if (amount === null || amount < minimum || amount > maximum)
      return "Check the call and message rates. Use valid amounts within the supported limits.";
    if (
      ["voice_subunits_per_minute", "video_subunits_per_minute"].includes(
        field,
      ) &&
      (amount % 60 || amount % denomination)
    )
      return "Call charges must use whole diamonds and support exact billing by connected second.";
    if (
      field === "message_subunits" &&
      data.pricing.billing_policy === "WHOLE_DIAMOND_SECONDS" &&
      amount % denomination
    )
      return "The paid message charge must use whole diamonds.";
  }
  return null;
}
export function pricingChanges(before: PricingDraft, after: PricingDraft) {
  return (
    before.packs.some(
      (pack, index) =>
        JSON.stringify(pack) !== JSON.stringify(after.packs[index]),
    ) || JSON.stringify(before.rates) !== JSON.stringify(after.rates)
  );
}
