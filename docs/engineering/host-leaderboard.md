# Host earnings leaderboard

| Status | Implemented; additive migration applied to the local/test database on 6 December 2026. |
| Purpose | Rank eligible hosts by completed service earnings. |
| Related | [MVP wallet rules](../engineering/razorpay-wallet-local.md), [API guidelines](./api-guidelines.md), [branch context](./branch-context.md) |

## Rules

- Daily uses the current India calendar day. Weekly starts Monday. Monthly uses the India calendar month.
- Scores use posted INR-paise credits to host earnings wallets. Call earnings count after the call settles. Eligible delivered chat blocks count after settlement.
- Recharge credits, withdrawals, adjustments, pending calls, and other ledger realms do not count.
- Only active, verified hosts with current discovery eligibility appear. A host can hide their name and earnings from public entries. Their own private earnings remain in the `me` response.
- Equal totals share rank. The response returns at most 100 public entries plus the signed-in host's private rank and gap to the next higher total.
- The app displays 20 rows first and loads more from the returned entries. It pins the signed-in host's row above the bottom navigation.
- Earnings are exact paise, displayed as rupees. `to_next_paise` is the amount needed to exceed the nearest higher total by one paise.
- Scores cache for five minutes. Host eligibility, identity and visibility are read fresh on every request; an opt-out therefore affects the next response immediately.

## API

- `GET /v1/host/leaderboard?period=DAILY|WEEKLY|MONTHLY` returns the public entries, private own position, India reporting window, and snapshot timestamp.
- `PUT /v1/host/leaderboard/visibility` accepts `{ "visible": true|false }` for the authenticated host.
- Both routes require an active host account with completed onboarding and legal access.

The read path only queries posted ledger data. It does not create, debit, settle, or approve wallet transactions. Host photos use the authenticated photo endpoint and existing mobile photo cache.

## Data and rollback

`host_profiles.leaderboard_visible` defaults to `true`. Migration `202612060001_host_leaderboard_visibility` adds this preference. It was applied to the local/test database on 6 December 2026 after a private full database backup. No financial tables or balances were migrated.

Rollback requires a preference decision. Dropping the column also discards host opt-outs recorded after migration. Preserve those values before rollback if the feature has reached users. No score or wallet data needs migration.

## Verification

The isolated backend leaderboard suite covers India date boundaries, settled-service filtering, ties, visibility, eligibility, caching, the 100-entry cap, and read-only ledger behavior. The Flutter leaderboard suite covers API parsing, period/account races, visibility failures, layout at large text sizes in five locales, and a rendered preview.

The original implementation was preview-only. The local publication described below applies its additive migration and includes it in the requested Android test build.

## Host photos and responsive Home header — 6 December 2026

Leaderboard medallions use each host's API `photo_url` through the existing authenticated photo cache. Missing, loading or failed images use a profile glyph instead of a letter. The rendered preview uses test-only portrait fixtures; production data and amounts are never replaced with fixture data.

A read-only local audit found all six stored account avatar URLs pointed at the Android emulator-only `10.0.2.2` origin. Known immutable preset URLs now resolve to the identical bundled preset artwork, including historical origins. Personal uploaded avatars and host photos retain authenticated API transport and existing viewer authorization. A failed host photo retries when connectivity returns.

The normal-user Home header measures its localized greeting and controls. When one row cannot show the full identity, filter and balance controls move onto a second row, and the name wraps. Feed padding, fades, new-host notifications and scroll thresholds receive the measured header height. Regression coverage includes 320/360/390/448 logical pixels, large text in all five locales, and both header actions.

The private pre-migration backup is `.local/voice/leaderboard-before-20261206.dump`, with an ACL fingerprint beside it. Local API, worker, relay and APK listener were restored without changing authentication settings, sessions or commercial rates. LAN readiness and public preset-image requests return HTTP 200. The physical phone was not attached; the owner chose to retest the APK on it.

The focused Flutter suite passed 118 tests; the isolated backend leaderboard suite passed 8 tests. Changed source analysis and the content gate passed. Full-resolution leaderboard crowns/podiums and three existing illustrations were encoded as lossless WebP for the Android budget. Their decoded RGBA bytes and dimensions match the PNG originals exactly; the private comparison record is `.local/voice/leaderboard-art-lossless.json`.

The final local-test APK is **49,869,969 bytes**, ARM64 profile, package `in.dilki.mobile.dev`, code `2001`. The [size record](mobile-size-budget.md#leaderboard-photos-and-responsive-home-header--6-december-2026) includes its SHA-256 and fresh AOT identity. The emulator remained signed in and displayed its own and host portraits with the full Home greeting. Native host-account leaderboard acceptance and the physical-phone retest remain separate from the portrait-fixture preview. No test data was inserted into production.

## Local leaderboard preview earnings — 6 December 2026

Three explicitly labelled `TEST`-realm `LOCAL_DEMO` host earnings credits were added to the local database so the daily design has sample data: Shreya M ₹284.50, Nidhi M ₹231.80 and Sonu M ₹197.25. They are not backed by customer charges or service usage, and must never be copied into production. The normal user spending ledger was unchanged. Repeating the seed is idempotent; the isolated backend test verifies duplicate prevention, balanced journals and reversal.

Run `node apps/backend/dist/scripts/seed-leaderboard-demo.js` for a dry run. Apply with `node apps/backend/dist/scripts/seed-leaderboard-demo.js --apply`. Revert that date with `node apps/backend/dist/scripts/seed-leaderboard-demo.js --apply --remove --date=2026-12-06`; this writes compensating ledger journals and keeps the audit history.

Existing discovery and legal eligibility stays in force. Shreya is currently eligible. Nidhi and Sonu still need to accept current host terms, so their seeded credits appear in their host wallets but not in the public leaderboard until they become eligible. The seed does not change terms, visibility, or onboarding.

All user and host bottom-navigation destinations now share the filled blue active icon with the reference frosted circles on inactive icons. The leaderboard owns the full-screen lavender background through the status area, without the generic back header. Tests cover all nine destinations, inactive-circle styling, leaderboard route wrapping and daily demo-ledger behavior.
