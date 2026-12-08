/** Working MVP commercial defaults. Published versions remain authoritative. */
export const MVP_PRICING = {
  subunits_per_diamond: 300,
  voice_diamonds_per_minute: 10,
  video_diamonds_per_minute: 60,
  voice_host_paise_per_minute: 148,
  video_host_paise_per_minute: 700,
  chat_diamonds_per_block: 1,
  chat_messages_per_block: 4,
  chat_host_paise_per_block: 10,
  free_messages: 10,
  packages: [
    { code: "basic", name: "Basic", diamonds: 200, amount_paise: 4900 },
    { code: "starter", name: "Starter", diamonds: 500, amount_paise: 11900 },
    { code: "mini", name: "Mini", diamonds: 800, amount_paise: 18300 },
    { code: "bronze", name: "Bronze", diamonds: 1200, amount_paise: 26300 },
    { code: "silver", name: "Silver", diamonds: 1500, amount_paise: 31500 },
    { code: "gold", name: "Gold", diamonds: 2000, amount_paise: 39900 },
    { code: "platinum", name: "Platinum", diamonds: 2500, amount_paise: 47500 },
    { code: "diamond", name: "Diamond", diamonds: 5000, amount_paise: 89900 },
    { code: "pro", name: "Pro", diamonds: 6500, amount_paise: 113700 },
    { code: "premium", name: "Premium", diamonds: 9000, amount_paise: 153900 },
    { code: "ultimate", name: "Ultimate", diamonds: 25000, amount_paise: 427500 },
    { code: "mega", name: "Mega", diamonds: 35000, amount_paise: 594900 },
  ],
} as const;

export const MAX_PACKAGE_SUBUNITS = 100_000_000;

interface PackageValue {
  code: string;
  amount_paise: number;
  credited_subunits: number;
}

/** Compare exact purchase ratios without floating-point price rounding. */
export function hasValidPackageValue(
  packages: readonly PackageValue[],
  subunitsPerDiamond: number,
): boolean {
  if (!Number.isSafeInteger(subunitsPerDiamond) || subunitsPerDiamond <= 0)
    return false;
  if (packages.length === 0) return false;
  if (packages.some((p) =>
    !Number.isSafeInteger(p.amount_paise) || p.amount_paise <= 0 ||
    !Number.isSafeInteger(p.credited_subunits) || p.credited_subunits <= 0 ||
    p.credited_subunits > MAX_PACKAGE_SUBUNITS ||
    p.credited_subunits % subunitsPerDiamond !== 0,
  )) return false;
  if (new Set(packages.map((p) => p.code)).size !== packages.length) return false;
  const ordered = [...packages].sort((a, b) => a.credited_subunits - b.credited_subunits);
  return ordered.every((current, i) => {
    if (i === 0) return true;
    const previous = ordered[i - 1]!;
    if (current.credited_subunits === previous.credited_subunits) return false;
    const left = BigInt(current.amount_paise) * BigInt(previous.credited_subunits);
    const right = BigInt(previous.amount_paise) * BigInt(current.credited_subunits);
    return left < right || (left === right &&
      previous.code === "premium" && current.code === "ultimate");
  });
}
