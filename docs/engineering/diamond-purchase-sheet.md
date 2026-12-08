# Diamond package purchase sheet

## Treasure Home offer — 8 December 2026

The owner approved the “Claim it now” golden script ribbon and purple diamond chest, requested space between the ribbon and chest and a shorter payment control, then requested loading it into the emulator. The Home offer now uses this composite illustration over a native cream/lavender panel. Original/payable prices, actual savings, the blue Pay button, purchase progress/errors, secure-payment footer and close control remain Flutter widgets. The existing offer repository, checkout callback, once-per-launch admission and expiry lifecycle are preserved. The popup no longer displays the old quantity panel, discount ribbons, generic promotional copy or countdown; it still closes at expiry and waits for an active purchase to finish.

Amounts come from the backend offer's `price` and valid higher `original_price`, using integer minor units for the saving. The displayed percentage is calculated from those actual amounts, rounded to one decimal where needed, so a capped nominal discount cannot exaggerate the saving. Ordinary reminders show their payable price without an invented original price or discount. Savings, Pay and secure-payment copy are localized in all five languages. The approved English “Claim it now” lettering is decorative artwork, with a localized semantic label.

The clean transparent PNG remains at `.local/voice/offer-concepts/claim-it-now-hero-v1.png` (1448 × 1086). The app uses `assets/art/offer-treasure-v1.webp` at 864 × 648, 398,324 bytes. Lossless WebP decoding exactly matches the PNG resized to that mobile resolution, including alpha. The proof is `.local/voice/offer-treasure-art-proof.json`. No prices, buttons or payment branding are baked into the artwork. The superseded gem illustration is preserved in ignored `.local/voice/offer-art-history/`. The generated approval mockup is `.local/voice/offer-concepts/claim-it-now-preview-v1.png`.

Thirty-six focused offer, promotion, Store and preview checks passed, including actual capped savings, no-discount reminders, failure/retry, expiry during purchase, scrim dismissal, package-to-checkout confirmation and enlarged text in all supported languages. Changed-source analysis and the content gate passed. The rendered native-widget preview is `.local/voice/offer-treasure-preview/home-offer-treasure-v1.png`; it uses display-only fixture data, with no payment or API call.

The owner-requested emulator install then passed both APK size/freshness gates at 49,988,334 bytes. Update installation preserved the user session and first-install timestamp; installed and served hashes match the artifact recorded in the size budget. Native Home opened the real offer with ₹149 struck through, payable ₹138.57, saving ₹10.43 and 7% off. The payment button remained untouched. The screenshot is `.local/voice/offer-treasure-native.png`.

## Compact reference spacing — 8 December 2026

The purchase sheet now follows the latest reference's inner phone canvas rather than its surrounding handset frame. At a 390 logical-pixel parent width and normal text size, its top-to-bottom content height is 434.5 pixels plus the device's bottom safe inset. It stays full width and flush with the parent bottom. The header, summary, usage list, payment button and secure footer use proportional dimensions at other phone widths; larger text and narrow screens retain scrolling content and a pinned payment action.

| Reference anchor, relative to sheet top | Logical pixels at width 390 |
| --- | ---: |
| Blue package panel top | 37.5 |
| Diamond quantity summary top | 98 |
| Usage heading top | 176 |
| Successive usage row/divider spacing | 35.5 |
| Payment button top / height | 340 / 45 |
| Secure footer top | 395 |

The existing `DiamondArt.bundleAsset` mapping, quote overrides and per-card artwork are preserved. Illustrations render at 74 × 73 pixels in the compact summary slot. The owner previewed 1.5× artwork in the emulator and requested reducing it by 0.5×, returning it to this 1× size. The reference's generic outline diamond is not substituted. The label is now “Equivalent usage”, translated in all five supported languages, to describe alternative uses of the same diamond quantity.

The focused purchase, Store and promotion suites passed 37 tests. Reference anchors are checked at 360, 390 and 448 logical-pixel widths; compact enlarged-text coverage includes all five languages. The tests also preserve dynamic prices, quantities and usage rates, package artwork selection, close/swipe dismissal and confirmation before checkout. Source analysis and the content gate passed. Basic and Diamond Flutter renders are saved in ignored `.local/voice/purchase-reference-preview/`. No APK was built or installed for this update; the Wallet view and artwork registry remain byte-for-byte unchanged.

| Field | Value |
|---|---|
| Status | Implemented locally on 6 December 2026; physical-device payment acceptance remains pending |
| Purpose | Match the owner's latest crystal-themed purchase reference while preserving the Wallet canvas |
| Related | [Wallet testing](razorpay-wallet-local.md), [APK budget](mobile-size-budget.md), [MVP plan](../planning/diamond-wallet-mvp-update-plan.md) |

## Headline and CTA preview adjustment — 6 December 2026

At the owner's request, the Home offer no longer displays the two-line playful headline or its yellow accents. Claim This Offer now uses a native gift-box icon, and the one-time-purchase label is horizontally centered between equal dividers. Pricing, purchase callbacks and all other screens remain unchanged. The updated Flutter component render is `.local/voice/flutter-preview/home-offer-v3-card.png`.

Twenty focused Flutter tests, source analysis and content checks passed. Preview checks confirm both headline lines are absent, the gift icon is present and the purchase label shares the price panel's horizontal center. No APK was built or installed for this adjustment; the previously published APK hash remains unchanged.

## Emulator installation — 6 December 2026

The owner subsequently requested loading the new design into the emulator, superseding the preview-only boundary for this installation. The required clean ARM64 profile helper built and published a **49,988,183-byte** APK. The first candidate exceeded the cap by 2,591 bytes; rendering the same hero from its original PNG at 480 × 360 and losslessly encoding it reduced the download without changing its composition. The separate size check and fresh-AOT gate passed. The [size budget](mobile-size-budget.md#home-offer-redesign-and-flush-purchase-sheet--6-december-2026) records the hash and AOT identity.

The app was update-installed as `in.dilki.mobile.dev`, version `1.0.0`, code `2001`. Published, installed and LAN-download SHA-256 match. The first-install timestamp remains `2026-11-26 23:32:50`. No call was active before installation, and six users, fifteen sessions, thirty purchase orders, 293 journals and the aggregate balance/reservation fingerprint remained unchanged.

The relaunched signed-in Home screen automatically opened the redesigned popup. Native inspection verified the hero, ribbons, two-line headline, quantity, discount terms and Claim This Offer button. This account's existing offer remains ₹138.57 from ₹149, with approximately 49.67 legacy diamonds and a 7% discount. The banner correctly says Diamond Offer because this response supplies no expiry. Those are live offer values, distinct from the approved Basic-package preview fixture. No purchase or call was initiated. The captured native screen is `.local/voice/flutter-preview/offer-v2-emulator.png`. Physical-device and live-payment acceptance remain pending.

## Promotional offer restyle — 6 December 2026

The owner's latest reference supersedes the earlier Home offer appearance below. The popup now uses an angled purple ribbon, a crystal hero with floating shards, two italic headline lines, a yellow underline, a gold corner ribbon, a blue/violet price panel, a diamond quantity capsule, a one-time-purchase label and the full-width Claim This Offer button. All labels are translated into the five supported languages.

The limited-time ribbon appears only when the server offer supplies an expiry. An ordinary recharge reminder uses Diamond Offer and Diamond Pack copy. Targeted first-recharge/promotional offers retain the deal labels, while existing original prices, discounts, terms and countdowns remain visible when present. The existing purchase callback, retry state, duplicate-tap guard, dismissal and expiry behavior remain intact. No pricing, backend or ledger logic changes.

Verification passed 45 focused Flutter tests, including expiry during purchase, retry behavior, five-language enlarged-text layouts, the ordinary reminder's neutral labels and purchase-sheet edge bounds. Source analysis, content checks, documentation checks and whitespace checks passed. The final component render was visually inspected. Hash checks confirmed the preserved surfaces and published APK are unchanged.

This is still a Flutter-preview-only update. No APK is built or installed. The purchase bottom sheet, Wallet canvas, Home content, shared navigation and previously published APK remain unchanged from the start of this restyle. Full-frame and component-only renders are saved as `.local/voice/flutter-preview/home-offer-v2.png` and `home-offer-v2-card.png`. They use test-only first-recharge data with the approved 200-diamond/₹49 package and a sample expiry; they are not a live offer response.

The updated artwork is `apps/mobile/assets/art/offer-diamond-v2.webp`, a 480 × 360 transparent lossless WebP measuring 125,708 bytes. The built-in image generation tool reconstructed only the crystal illustration from the latest reference. All copy, ribbons, accents, controls and surfaces remain native Flutter. The prior 119,386-byte hero is retained byte-for-byte under `.local/voice/popup-art-history/offer-diamond-v1.webp` and is no longer bundled. The earlier 512 × 384 preview variant is retained under `offer-diamond-v2-512.webp` in that same ignored history folder. The smaller source is rendered from the original generated PNG, preserving the composition and alpha while reducing the APK download.

Final image-generation prompt:

> Use case: background-extraction. Asset type: transparent crystal hero artwork for a native Flutter promotional wallet popup. Input image 1 is the EDIT TARGET. Extract ONLY the upper crystal illustration between the purple ribbon and the headline: the large faceted cyan-blue-violet diamond, its glowing lavender elliptical platform with white concentric rings, two small floating angular crystal shards (one on each side), the white four-point sparkles and the immediately attached soft purple glow. Preserve the diamond silhouette, facet geometry, perspective, colors, shard positions and platform proportions as closely as possible. Remove every other part of the screenshot: outer card, background, purple ribbon, close control, all text, all numbers, yellow marks, yellow deal tag, lower price card, small quantity gem, CTA and footer. No text or UI. Keep only that crystal illustration with genuine transparent alpha and soft clean glow edges. Center it on a compact horizontal 4:3 canvas with small transparent padding and no cropped tips. No orbit, extra gems, baked checkerboard, opaque rectangle or new decorative elements.

## Scope and payment boundary

Only the purchase sheet and its package-tap handler change. The Wallet view, balance presentation, package grid, navigation and bottom tabs remain unchanged. The sheet recreates the supplied reference with native text, gradients, summary, usage cards and controls. The small estimate disclaimer requested earlier remains visible to explain that the three benefits are alternatives.

Every package opens confirmation, including undiscounted packages and the existing promotions-unavailable fallback. Creating a quote does not create a provider order, debit diamonds or credit a host. Checkout begins only after the payment CTA. Close, barrier dismissal and swipe-down cancel confirmation. The handler rejects repeated taps and checks that the signed-in account has not changed across asynchronous waits.

The sheet uses the selected quote's package name, exact diamond quantity, payable price and immutable usage rates. The catalog supplies current-package rates for direct checkout. These rates describe the purchased package even when the customer still holds legacy funds. Integer arithmetic floors available call seconds and complete paid chat blocks; free daily messages are not included in the paid-message equivalent. No host earnings or financial rate changes are introduced by this sheet.

On compact screens or enlarged text, the content scrolls while the payment CTA stays visible. All five supported languages have translated purchase copy. Missing usage metadata on an older backend displays an unavailable estimate rather than an invented rate.

## Hero artwork provenance

The only added raster asset is `apps/mobile/assets/art/purchase-diamond.webp`, a 512 × 512 transparent lossless WebP measuring 145,868 bytes. Existing Wallet assets remain unchanged. The hero was reconstructed from the owner's latest reference with the built-in image generation tool in background-extraction/edit mode, then losslessly encoded and resized for mobile. It is a close reconstruction, not a claim of identical source pixels. No full-sheet screenshot, text or payment UI is embedded as artwork.

Final image-generation prompt:

> Use case: background-extraction. Asset type: transparent PNG hero artwork for a Flutter purchase bottom sheet. Input image 1 is the EDIT TARGET, an existing purchase-sheet reference. Extract ONLY the upper-left hero illustration: the large faceted cyan-blue-violet diamond, its thin purple elliptical orbit passing around it, the small purple sparkles, the translucent angular crystal pedestal underneath, and the soft violet glow attached immediately beneath the pedestal. Preserve the original diamond silhouette, flat facet geometry, perspective, facet colors, relative orbit and sparkle positions, crystal shapes, and lighting as closely as possible. Remove ALL other pixels and content: sheet panel, pale background, text, crowns, prices, divider, close button, UI cards, smaller diamond, CTA, labels, footer. Keep only the hero illustration on a genuinely transparent background with clean alpha and softly fading glow; no solid rectangle, no checkerboard baked into pixels. Center the isolated hero within a compact square canvas with small transparent padding; all orbit and sparkle tips visible. Do not generate a new UI, alter the jewel design, add elements, or include any text.

## Verification

On 6 December 2026, 63 focused mobile tests and 45 backend tests passed. Coverage includes confirmation before quoted and direct checkout, undiscounted and unavailable-promotion cases, dismissal, dynamic quote totals, package-specific rates with a legacy balance, exact benefit arithmetic, and all five languages at 320 × 568 with 1.6× text. Source analysis, content checks and generated OpenAPI output passed. Basic's native widget render was inspected against the reference. Wallet-view SHA-256 matches the snapshot taken before this task.

The delivered profile ARM64 APK was update-installed on the existing emulator without clearing storage. Installed and LAN download SHA-256 match the published artifact; the [size budget](mobile-size-budget.md#package-purchase-sheet--6-december-2026) records its 49,853,271 bytes. Native Basic showed ₹49, 200 diamonds, 20 voice minutes, 3 minutes 20 seconds of video and 800 paid messages. Closing and selecting Starter showed ₹119, 500 diamonds, 50 voice minutes, 8 minutes 20 seconds of video and 2,000 paid messages. Checkout was not opened. Wallet text and element bounds match the pre-update capture, including the balance and all twelve package entries. The balance/reservation fingerprint, six users, fifteen sessions and 293 journals remained unchanged. All twelve preserved unfinished files still match both preservation records.

Financial acceptance of Razorpay on a physical phone remains pending. The tests use a fake payment gateway; preview inspection does not prove a captured payment.

## Home offer and flush sheet preview — 6 December 2026

The owner requested a new Home-entry offer design and a purchase sheet that fills its parent width with no exterior bottom gap. This follow-up changes Flutter presentation only. No APK is built or installed; the previously published APK remains unchanged and therefore does not include these preview-only updates.

Verification on 6 December 2026 passed 45 focused tests covering offers, promotions, purchase confirmation, Store behavior and Home navigation. Enlarged-text checks cover all five supported languages. Source analysis, content and documentation checks passed. The previews were visually inspected. SHA-256 checks confirm the published APK, Wallet view, Home view/controller and shared bottom navigation are unchanged from the start of this follow-up.

The Home offer now uses a single cream/lavender glass panel over blurred Home content, an isolated crystal on a glowing platform, a highlighted Wallet heading, a blue price panel with a quantity capsule, a coral Buy Now button and a secure Razorpay footer. Prices, quantities, discounts, terms, expiry and purchase recovery still come from the existing offer model and callback. Discounted offers retain their original price and discount; eligible countdowns still close at expiry. The old balance pill and external close control are replaced by the reference's close control inside the panel.

The purchase sheet now paints across its entire parent width and down to the physical bottom. Only its upper corners are rounded. Bottom safe-area padding is inside the painted surface, protecting the payment control without leaving a gap below the sheet. The Wallet view, package grid, navigation, business rates and backend remain unchanged.

Actual Flutter widget previews, rendered at 390 × 844 logical pixels and 3× resolution, are saved under the ignored workspace folder `.local/voice/flutter-preview/` as `home-offer.png` and `purchase-sheet.png`. They use existing Home, Wallet and tab-bar components with test-only approved Basic package data: ₹49 and 200 diamonds. They do not represent a live payment or a new installed build.

The new hero asset is `apps/mobile/assets/art/offer-diamond.webp`: a 512 × 512 transparent lossless WebP, 119,386 bytes. It was reconstructed with the built-in image generation tool in background-extraction/edit mode, then losslessly encoded and resized. Existing assets remain unchanged. Final prompt:

> Use case: background-extraction. Asset type: transparent hero illustration for a native Flutter wallet offer popup. Input image 1 is the EDIT TARGET. Extract only the large cyan-blue-violet faceted diamond floating just above the small lavender elliptical display platform in the upper middle of the glass popup, together with the two tiny white four-point sparkles and the soft purple glow immediately around and below the platform. Preserve its front-facing perspective, wide brilliant-cut top, pointed bottom, facet geometry, cyan left side, violet right side, platform rings, relative proportions and lighting as closely as possible. Remove the entire phone screenshot, background, glass card, close control, all text, all numbers, blue price card, the smaller gem, buttons and footer. No text or UI. Center the isolated diamond and platform on a compact square canvas, with small transparent padding. Produce genuinely transparent alpha outside the artwork, no rectangle or baked checkerboard. Do not add an orbit, crystal shards, extra jewels, or other elements.
