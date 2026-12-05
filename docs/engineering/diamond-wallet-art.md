# Reference wallet artwork and measured layout

The owner requires the supplied Wallet reference, rather than a stylistic interpretation. The final app uses artwork extracted from [that exact image](../../apps/mobile/test/fixtures/wallet/reference.png). No generated redraws are bundled. The original reference remains a test fixture, never an app background or screenshot-based replacement for interactive UI.

The deterministic extraction script is [extract_wallet_reference.mjs](../../apps/mobile/tool/design/extract_wallet_reference.mjs). It crops the nine separate illustrations, removes their surrounding backgrounds, preserves the internal source facets, and saves lossless WebP assets. The balance illustration preserves the reference's right-hand artwork and blends its empty left edge into the native glass surface. All monetary text remains native, localized and supplied by the backend. Run from `apps/mobile`:

```sh
node tool/design/extract_wallet_reference.mjs
```

| App asset | Source crop size | Bytes |
|---|---|---:|
| [diamond-gem.webp](../../apps/mobile/assets/art/diamond-gem.webp) | 108 × 107 | 10,162 |
| [diamond-pair.webp](../../apps/mobile/assets/art/diamond-pair.webp) | 139 × 112 | 13,572 |
| [diamond-trio.webp](../../apps/mobile/assets/art/diamond-trio.webp) | 151 × 116 | 15,614 |
| [diamond-crystals.webp](../../apps/mobile/assets/art/diamond-crystals.webp) | 151 × 125 | 15,466 |
| [diamond-crystals-popular.webp](../../apps/mobile/assets/art/diamond-crystals-popular.webp) | 182 × 96 | 11,220 |
| [diamond-chest.webp](../../apps/mobile/assets/art/diamond-chest.webp) | 151 × 132 | 17,860 |
| [diamond-chest-small.webp](../../apps/mobile/assets/art/diamond-chest-small.webp) | 157 × 125 | 16,276 |
| [diamond-chest-medium.webp](../../apps/mobile/assets/art/diamond-chest-medium.webp) | 153 × 128 | 19,364 |
| [diamond-chest-large.webp](../../apps/mobile/assets/art/diamond-chest-large.webp) | 170 × 128 | 23,978 |
| [diamond-balance-crystals.webp](../../apps/mobile/assets/art/diamond-balance-crystals.webp) | 806 × 225 | 68,932 |

Total bundled artwork: **212,444 bytes**. `DiamondArt` registers the files, and the content gate verifies that registration. `DiamondIcon` owns the app-wide currency image. Existing `LucideGlyph.gem` callers delegate to it, including dynamically selected gems in cards, notices and menus. Decorative offer gems share the same image. Other Lucide icons retain their existing rendering.

## Geometry and behavior

Measurements normalize the 857-pixel-wide reference to 390 logical pixels. The owner's [revised detail reference](../../apps/mobile/test/fixtures/wallet/reference-details.png) refines typography, card spacing and the compact footer. The shared safe-area header now places the balance at approximately y=103, card rows at y=259/405/553 and the 132×38 exchange pill at y=711 in the 390×835 fixture. The first nine packages form three columns with 8-pixel gaps and approximately 138/140/136-pixel card heights. The balance jewel occupies a 40-pixel image box so its visible facets match the reference's 32-pixel jewel, with 30-pixel balance text and a 16-pixel Diamonds caption. Fine white borders, the Popular badge, individual bundle illustrations, footer accents, cream/blue/coral glows and the large left-aligned Wallet heading follow the supplied image. The wallet is a full page with Back, a History pill on the header's right and no bottom navigation. System status/navigation bars remain device-owned.

The header uses the shared `TopBarButton`, which registers with `PageBackFrame`. This suppresses the generic fallback header and lets the Wallet canvas span the entire screen. A custom unregistered Back control previously caused a duplicate header and restarted the background below it. The wallet regression now renders inside the real shared frame and checks for exactly one Back control, rather than checking the isolated screen alone.

All twelve active packages remain available. The first nine form the reference section; remaining packages appear farther down the scroll. History opens transaction history from the header. The underlined information link below the exchange pill opens the diamond guide. Narrow screens and enlarged text use two columns, with an adaptive balance/header layout. The Popular badge is the owner's curated design label; no purchase-popularity analytics are inferred from it.

Bundle cards and the Wallet balance round diamond labels to the nearest whole number to match the reference; halves round up for positive values. Other balance views, checkout, payment results and the ledger retain fractional precision. Rounding changes display only. The diamond guide and Terms explicitly disclose the rule and explain that exact fractions still determine credits and usage charges. The versioned development catalog also matches the reference's ₹7,999 Premium price while retaining its 800,000 subunits, a ₹1 provisional discount. The exchange footer shows the nominal ₹3 value when package ratios stay within 0.1%; larger promotions hide it. Prices and rates remain provisional pending the client meeting; edit versioned pricing, not artwork or display text.

Migration [202612040002](../../apps/backend/prisma/migrations/202612040002_wallet_reference_premium_price/migration.sql) publishes a new pricing version and records the prior version in the audit payload. It leaves old bundles and purchase snapshots intact. To revert, publish a new version cloned from that prior catalog; do not reactivate an older version, delete rows or rewrite orders.

## Development Terms disclosure

Run `pnpm build` then `pnpm legal:wallet-rounding:local` from `apps/backend` after seeding or publishing development Terms. The [publication script](../../apps/backend/scripts/publish-wallet-rounding-terms.ts) is restricted to local/test environments and a loopback migration URL. It copies the current Terms into a new immutable version and appends the same localized disclosure used by the diamond guide. Old documents and consent records remain intact. Re-running with an unchanged disclosure is a no-op. Existing accounts may be prompted to accept the new version through the normal consent flow; publication does not accept it for them.

On 4 December, the development API served `3.2-diamonds` in English and Hindi. Production legal publication remains part of the existing reviewed publishing workflow.
