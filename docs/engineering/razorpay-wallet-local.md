# Razorpay wallet local testing

## Current pricing policy — 24 December 2026

[ADR-0006](../adr/0006-server-pricing-unified-wallets.md) supersedes the fund-age tariff and client price-confirmation behavior in the historical sections below. New calls use the current database publication for every wallet. Active calls retain their starting version; funded chat blocks retain theirs until completion. The current voice/video rates are 10/60 diamonds per minute. The server chooses prices, reserves funds, verifies media, and posts usage; a client `pricing_version` is a non-authoritative compatibility hint.

Apply migration `202612240001_unified_spending_funds` during a controlled API/worker cutover. It audits and clears obsolete funding metadata while retaining exact balances, holds, orders, journals, and usage history. Old pending purchases still credit their original quantity once into the unified balance. Do not restore an old database over later activity. Follow the [remote deployment record](../infra/03-remote-test-server.md) and ADR rollback boundary.

## MVP pricing update — 5 December 2026

The owner-selected [MVP update](../planning/diamond-wallet-mvp-update-plan.md) and [ADR-0005](../adr/0005-mvp-diamond-billing.md) supersede the temporary prices below for new-policy funds. Existing funds and old pending purchases retain their original service rates and exact fractions.

New packages range from 200 diamonds for ₹49 to 35,000 for ₹5,949. Ultimate contains 25,000 diamonds for ₹4,275. Customer voice/video rates are 10/60 diamonds per minute, based on cumulative verified connected seconds rounded up to whole diamonds. Host earnings accrue independently at 148/700 paise per minute with exact cumulative arithmetic.

After ten free outgoing customer messages per IST day, paid blocks belong to one customer/host conversation. Reserve one diamond, then settle it with ten host paise after four authenticated deliveries. Incomplete blocks survive daily resets; free messages and undelivered messages earn nothing. Legacy paid messages retain their earlier customer charge but now accrue host earnings only after recipient delivery.

The account stores separate legacy balance/reservation columns alongside the unchanged aggregate ledger balance. Every financial write locks that account and checks the selected partition. The call and chat block store their original pricing version. `/wallet/pricing?mode=voice` and `mode=video` select the eligible billing tariff; Quick Match and direct call admission use this quote. Home and host profiles display the current published tariff from the discovery API, separately from a legacy-funded billing quote. Wallet displays one combined balance; the funding partitions remain internal. New purchase credit is not calculated from INR price.

Apply additive migrations through `202612050007_mvp_spending_policies` before running the new API/worker. The owner-only local/test publication command is:

```sh
pnpm --filter @dilki/backend build
node apps/backend/dist/scripts/publish-mvp-pricing.js
```

Publication is idempotent and records a commercial audit event. It refuses active paid calls and a changed denomination. Existing orders, quotes, journals and balances are retained. Dedicated admin Commerce controls subsequent package/rate versions and block size, with whole-unit and package-value validation. A legacy policy requires one-message units; whole-diamond policies support configurable delivered block sizes.

An ongoing legacy call cannot consume new-policy recharge money at its old rate. It ends at legacy-fund exhaustion; a deliberately started next call obtains the current eligible quote. Do not interpret the old rate still shown for an existing balance as a stale APK.

Provider refunds, withdrawals and bank disbursements remain deferred. The host wallet shows pending call earnings and approved consumed-service earnings, while keeping withdrawals unavailable. No new payment provider or promotion is added.

### MVP verification and local publication

A private PostgreSQL backup was checked with the matching server's `pg_restore --list` before migration. Both additive migrations were applied locally. Pricing version **3**, policy `WHOLE_DIAMOND_SECONDS`, was published; retrying publication made no change. The live catalog contains all twelve selected packages. Ultimate is 427,500 paise and 7,500,000 subunits, exactly 25,000 diamonds. The aggregate balance/reservation checksum stayed unchanged through migration and publication. Six users, fifteen sessions, twenty-eight orders and 293 journals remained present. Existing funds were wholly classified as legacy without conversion.

The full backend suite passed **351 tests**. The configured admin suite passed **22 tests**, with admin typecheck and production build also passing. The clean full mobile gate passed **1,795 tests**, with **436 visual comparisons skipped** for missing references. Final focused checks passed 127 financial tests, 43 wallet tests after adding captured-Ultimate/late-legacy-capture cases, two call funding/privacy checks after the final host-response filtering change, 49 chat/Store UI tests and 40 in-call tests. Analysis, localization, content, generated contracts, documentation and whitespace checks passed. All twelve preserved unfinished files match the earlier SHA-256 records.

Call coverage includes cumulative rounding, prepaid seconds at zero remaining wallet balance, exact host accrual, mode changes, legacy/new separation, cutoff and caller-balance privacy. Chat coverage includes ten free messages, totals at 14/18/22, zero earnings before delivery, duplicate settlement races, incomplete blocks across daily resets, acknowledgement ranges over 100 messages, and ₹1/₹2.50 for 40/100 paid messages. Reports count four messages per settled block and use the database reporting clock.

The exact shared ARM64 profile APK measures **49,695,511 bytes (49.695511 decimal MB)**, below 50,000,000 bytes. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `af6b08f6b02dbf42cddc5311a679f72f81018a3636f23b6201672f15fb7de308`. Fresh AOT build ID `fa292fd0da53a14c22eabed677784e4e` passed the helper's freshness check. Published, LAN-downloaded and installed emulator APK hashes match. Update installation preserved the signed-in session and first-install timestamp of 26 November 2026; no storage was cleared.

The emulator displayed 200/500/800 diamonds for ₹49/₹119/₹183 and the final 9,000/25,000/35,000 tiers for ₹1,539/₹4,275/₹5,949. Its existing balance remains approximately 49.67 legacy diamonds and zero new diamonds. An issued old-package discounted resume quote retained its original terms. No purchase or call was initiated during this emulator check. API, worker, LAN relay and download server are running; app reads loaded the new catalog and LAN readiness confirms PostgreSQL and Valkey.

Download from `http://192.168.0.103:8091/apk` on the Mac's LAN, or use `.local/voice/dilki-voice-dev.apk`. Physical two-phone paid media/reconnect/cutoff, iOS native Checkout and signed webhook acceptance remain pending. Live payments and payouts are not activated.

## Historical development baseline — 4 December 2026

The development feature adds Razorpay test recharges, exact wallet journals and reservations, paid voice/video, daily chat allowance, paid messages, read-only INR host earnings, and versioned commercial pricing. It runs only in `APP_ENV=local` or `test`, for explicit account UUIDs. Live payments, subscriptions, promotional bonuses, refunds, chargebacks and host payouts are excluded from this implementation. The owner deferred refunds explicitly.

**Client meeting pending: every price below is provisional.** Change future prices through the admin Commerce page, not historical orders or journal rows. See [development economics](../planning/development-wallet-economics.md) and [client questions](../planning/wallet-commercial-questionnaire.md).

| Item | Customer charge | Host accrual |
|---|---|---|
| Voice | 1 displayed diamond/minute = ₹3/minute; 5 subunits per verified second | 2 paise/second = ₹1.20/minute |
| Video | 3 displayed diamonds/minute = ₹9/minute; 15 subunits per verified second | 6 paise/second = ₹3.60/minute |
| Accepted outgoing chat | First 10 persisted messages per IST day free, globally across threads/devices; then 5 paise/message | 0 on free messages; 2 paise on each paid message |
| Pending request | One free introduction per host request; at most 10 new introductions per IST day | 0 |

One displayed diamond contains **300 integer subunits** and represents ₹3 at the initial purchase conversion. Ledger quantities use integers; repeating decimal displays carry `≈` and never control charging. Each initial package credits one subunit per paise paid, with no bonus. Home, Store, payment results and history retain fractional value. Voice/video rates appear on Home/profile and Quick Match. Message controls and conversation-header call buttons retain their existing appearance; those calls still use the shared billing gate.

## Local configuration

Use the existing ignored `apps/backend/.env`. Never put key secrets, access tokens or RTC credentials in Flutter defines, source control, logs or chat.

```dotenv
WALLET_ENABLED=true
WALLET_PAID_ACCOUNTS=<explicit-user-uuid>,<explicit-host-uuid>
WALLET_MAX_PAID_CALLS=5
WALLET_PURCHASES_PAUSED=false
WALLET_CALLS_PAUSED=false
WALLET_CHAT_PAUSED=false
RAZORPAY_KEY_ID=<Razorpay-test-key-id>
RAZORPAY_KEY_SECRET=<Razorpay-test-key-secret>
# Optional for local checkout; required only for signed webhook delivery:
# RAZORPAY_WEBHOOK_SECRET=<secret-matching-the-Test-mode-webhook>
```

Both participants must be admitted for paid calls. Keep existing RTC configuration, host approval, enabled channels, device-owned Online lease and authenticated sessions. Accounts outside paid admission retain their existing free-test eligibility. No migration reinterprets historical free records or provides starter credit. A paid account starts with zero until a captured recharge succeeds.

Apply the additive migration before starting the new API and worker:

```sh
pnpm --filter @dilki/backend migrate
pnpm backend:dev
```

The migration creates 15 commerce/billing tables and extends call/admin records. It permits generic wallet hints through the existing authenticated chat event transport. App-role financial history cannot be updated or deleted; journals must balance within the creation transaction. Do not reset the database or app storage. The worker reconciles pending orders and delivers wallet hints every ten seconds. Authoritative REST reads recover after missed hints or process restarts.

Test keys alone support native Checkout, server signature verification, captured-payment lookup and polling/reconciliation. Configure automatic payment capture in Razorpay Test mode: this slice credits **captured payments only** and does not assume an `authorized` payment is captured. Dismissal and SDK errors retain a recoverable order; a returned order ID never proves credit. The durable payment order remains recoverable until provider evidence resolves it. The user-facing result and history show failure when checkout closes or expires without an active payment attempt; authorized or other bank-pending attempts retain the processing state.

## Optional webhook testing later

Local checkout does not require a public webhook. The owner chose to provide the webhook secret later. Until then, `/v1/webhooks/razorpay` rejects unconfigured signatures and reconciliation remains available.

For full delivery acceptance later, expose the local API through a supported public HTTPS development endpoint and configure Razorpay **Test mode** with `<public-api>/v1/webhooks/razorpay`. Localhost/private LAN addresses cannot receive provider delivery. Subscribe to `payment.captured`, `payment.failed`, and `order.paid`. Store the same webhook secret in the ignored backend environment and restart API/worker safely. No tunnel is created automatically. Follow [Razorpay webhook validation](https://razorpay.com/docs/webhooks/validate-test).

Validation uses the original raw request body, `x-razorpay-signature` and `x-razorpay-event-id`. Duplicate event IDs are idempotent; the same ID with different bytes is rejected. Provider payloads never directly credit a wallet: the backend re-fetches the payment and checks stored order, amount, currency and capture state. A refund observed before fulfillment puts the order in review. Refund reversal after credit is deferred; do not run refund acceptance against this slice.

## Editing prices after the client meeting

The existing admin account needs explicit `finance_read` for Commerce and `pricing_write` to publish. These capabilities default to false. The owner CLI grants the restricted database permissions separately from the mobile runtime role:

```sh
pnpm --filter @dilki/backend admin:manage grant
pnpm --filter @dilki/backend admin:manage finance <admin-email> read
pnpm --filter @dilki/backend admin:manage finance <admin-email> write
```

Use `/commerce` in the admin app. Enter INR paise and integer subunits, review packages and host rates, then publish with an audit reason. Publication creates a new immutable version, rejects stale editing sessions and keeps prior purchase/call snapshots unchanged. New chats/calls must carry the accepted pricing version. Queued messages preserve their original version, including legacy sends with no quote; they cannot silently adopt new prices. A rejected old quote requires refreshing and sending again under the displayed terms.

The initial implementation requires per-minute customer and host rates divisible by 60, plus whole displayed-diamond customer minute rates. This gives exact integer per-second billing. Changing denomination or allowing arbitrary fractional per-second rates requires an explicit follow-up; do not change `300` independently in the database. Packages and message prices can change in their existing integer units. Recalculate the [contribution model](../planning/development-wallet-economics.md) before publishing: gateway fees are estimates until the actual settlement is reconciled, and remaining contribution is not net company profit.

Pause new purchases/calls/chat independently using the flags above. Existing order verification and reconciliation continue during purchase pause. Existing calls retain their snapshot and drain through final settlement. For rollback, pause new admissions, end/drain paid calls, verify zero held funds, and retain all financial tables. Never drop history to roll back app code.

## Billing and acceptance boundaries

The server reserves at most five seconds, locks wallet/call state and atomically posts customer debits and host accruals. Charging uses provider publication state plus fresh authenticated participant subscription reports, with video consent/readiness for video. Whole connected seconds accumulate; unknown gaps and stale observations are not reconstructed after an outage. Free-test calls have no billing state. Terminal settlement releases remaining holds once. Host snapshots omit the caller's wallet balance/reservations.

A server worker and client control/funding deadlines stop unfunded or uncontrolled service. These are development controls, capped at five simultaneous paid calls. Publication/subscription evidence and mocked RTC tests do not prove packets, two-way audible media, physical cutoff latency or production resilience. Keep physical acceptance pending until tested on both devices.

Before accepting a device build:

1. Update the user and host apps without clearing data. Confirm package, API base URL, current sessions and paid admission.
2. Recharge through Home `+`, complete a Test-mode Checkout, and verify one order, one credit journal, correct package subunits and balance after app restart.
3. Dismiss/fail Checkout, retry, lose the callback and reopen the pending order. Check reconciliation; no success UI may invent a credit.
4. Exercise Home, profile, Quick Match, chat-header calls and redial. Check offline/busy/channel and low-balance gates. Never auto-call after returning from recharge.
5. Check real two-way voice/video, initial join, reconnect, camera consent/upgrade, provider outage and balance exhaustion. Compare billed seconds, customer debits, host paise and released holds.
6. Send messages from two devices/threads around the tenth/eleventh send and midnight IST. Host replies remain free. Verify old offline attempts cannot acquire a newer price.
7. Confirm read-only INR host totals/history and default-denied Commerce permissions. No active payout action belongs to this acceptance.
8. Use `infra/scripts/voice-local.sh build-apk` and check the exact published ARM64 profile APK against **50,000,000 bytes**. iOS checkout needs separate native acceptance.

See the [feature plan](../planning/paid-wallet-feature-plan.md), [mobile size budget](mobile-size-budget.md) and [calling runbook](foreground-voice-calls.md).

## Development verification — 4 December 2026

The additive migration was applied to the local database after a private PostgreSQL 18 backup. Existing data and sessions remain intact. Paid-test admission uses the six existing local calling accounts; other accounts retain their prior admission. No starter credit was inserted. The API/worker and local RTC service were restarted while no call was active.

The Mac's Wi-Fi address changed from `192.168.0.106` to `192.168.0.103`. Local API/RTC/mobile configuration and the API/download listeners were updated without losing the background-calling flag. The test APK therefore uses `http://192.168.0.103:8080/v1`; its local download is `http://192.168.0.103:8091/apk`. Recheck this address if the Mac changes networks.

An update installation on the ARM64 Android emulator retained its signed-in Home session. Home displayed voice `1/min` and video `3/min`; offline hosts remained uncallable. Home's plus button opened the real recharge catalog. A native Razorpay **Test-mode** ₹62 netbanking transaction completed through the provider's demo bank page. The provider API confirmed `captured`; the local order became `SUCCEEDED`, with exactly one recharge journal, 6,200 spending subunits, zero reserved funds and displayed balance `≈20.67` diamonds. Repeated canonical reads/reconciliation retained one credit. The balance survived force-stop/relaunch. No real money moved and no webhook secret was configured.

The backend suite passed 302 tests, including callback/webhook/reconciliation races, HMAC/raw JSON, ledger grants/balancing, paid call cutoff/settlement, cross-device daily chat quota and admin publication permissions. The generated-contract/call follow-up passed 108 checks. Admin typecheck/build and documentation/terminology gates passed. Mobile validation runs in a clean checkout excluding the twelve preserved unrelated files. The final full pass recorded 1,722 tests, including both purchase-recovery regressions, with 436 visual comparisons skipped for missing reference PNGs. Final artifact measurements and the latest validation result are recorded in the [size budget](mobile-size-budget.md).

Remaining acceptance: physical two-device paid audio/video, reconnect/upgrade/cutoff latency, Android background/PiP after adding Checkout, iOS native Checkout, and signed public webhook delivery when the owner provides its secret later. The emulator recharge proves the local collection/credit path; it does not prove those media or platform behaviors. Refunds, chargebacks, subscriptions/offers and payouts remain deferred.

## Wallet presentation update — 4 December 2026

Bundle selection no longer displays the black processing toast. The selected bundle retains its loading indicator and duplicate-tap guard. Android preloads Razorpay resources when the Store or low-balance catalog opens, without creating an order or opening Checkout. Order creation still completes before native Checkout opens; provider and network latency remain outside the app's control. Preload failure does not prevent checkout. This follows the provider's [Android preload guidance](https://hdfcbank-collectnow-docs.razorpay.com/payments/payment-gateway/android-integration/standard/integration-steps/).

Transaction type chips share one horizontal row, distribute spare width into equal gaps, and scroll on narrow screens or longer translations. The first and last chips align with the content edges. Purchase-status filters use the same spacing. Consumer transaction cards, detail sheets and payment results hide order identifiers; internal recovery and ownership checks retain them. Pending payments use the wallet illustration, animated ring and three-step confirmation timeline. The final step remains incomplete until the backend reports success; the UI makes no fixed bank-confirmation time promise.

The onboarding green check is now a shared animated success mark, reused by payment success and the common success hero. The original onboarding timing remains intact. A purchase/recovery result with confirmed `SUCCEEDED` status shows a congratulations dialog with the exact credited diamond display and finite confetti. The dialog is remembered once per order within the signed-in account session. Historical receipts do not trigger it. Pending/failed orders cannot trigger it. Reduced-motion settings suppress the confetti and entrance motion. All five supported locales include the new copy.

Verification passed 51 focused wallet checks and the full isolated mobile gate: **1,734 tests passed**, with 436 visual comparisons skipped because reference PNGs are absent. Small-screen, enlarged-text and five-locale fixtures cover pending/success/failure and the celebration dialog. Rendered previews were inspected. The installed Android emulator also showed the single-row transaction filters, hidden IDs and new pending timeline against its existing orders. No new test purchase or wallet mutation was needed for this UI check. The signed-in session and existing `≈20.67`-diamond balance survived the update. The latest APK, served download and emulator-installed package share the hash recorded in the [size budget](mobile-size-budget.md#wallet-presentation-build-4-december-2026).

### Profile balance correction

The user Profile wallet card previously rendered a hard-coded unavailable value even when the account summary had loaded. It now uses the existing wallet-backed shell summary. The summary adds exact `diamond_balance_subunits` and `subunits_per_diamond` fields while preserving the original whole-diamond field for older clients. The mobile parser also accepts older summaries without the new pair. Profile uses the same localized diamond formatter as Home and Store, so 6,200 subunits display as `≈20.67`, rather than losing the fractional balance. Profile refreshes a retained summary when opened and after returning from Wallet or purchase history. Existing account-scoped shell event refreshes continue to recover wallet changes. Saving a profile identity retains the exact balance metadata.

The focused regression covers fractional balance rendering and a changed balance after returning from Wallet. Friend/favourite actions are separately deferred to Q2 and disabled in the host profile and call-ended UI; no social relationship is created by these controls.

### Crystal wallet presentation

The owner's wallet reference is implemented with a glass balance card, responsive three-column bundles, the exact reference crystal/chest illustrations, the Popular badge and the compact nominal ₹3 exchange pill. All twelve active packages remain available; the first nine match the reference section, with remaining packages farther down the page. Narrow screens and enlarged text use two columns. The Wallet balance and bundle labels round to whole diamonds; exact fractions remain in checkout and ledger. A new versioned migration aligns Premium to ₹7,999 with the original 800,000-subunit credit, a ₹1 provisional discount for the client meeting. Historical and pending order snapshots retain their old version. The full-page Wallet keeps a Back action and a header History pill. The information link below the exchange pill opens a diamond guide with an explicit display-rounding disclosure. Local Terms `3.2-diamonds` include that same disclosure while retaining older documents and acceptance records. Loading, offline, failed and duplicate-purchase states retain their existing gates. The payment note identifies Razorpay in all five locales.

The faceted jewel replaces the shared diamond glyph across Home, profile, call rates, wallet/history, chat balance notices and existing reward artwork. The ten reference-derived WebP assets total 212,444 bytes. See [reference source, asset paths and measured geometry](diamond-wallet-art.md). The versioned ₹1 Premium adjustment is provisional; other prices, billing rules, host earnings, order verification and credit logic remain unchanged.

## Detailed host earnings — 4 December 2026

The INR Earnings screen now follows the owner's glass-card reference: one Back/Earnings/date-filter header, a continuous cream/blue/coral surface, the host portrait, period credit and lifetime total, separate voice/video/message summaries, and detailed activity cards. The owner subsequently requested a new sharp transparent wallet PNG; the generated source and bundled rendition are documented in [earnings artwork](host-earnings-art.md). Payout actions remain excluded from this INR report.

`GET /v1/host/earnings` reads the signed-in admitted host's posted TEST INR earnings ledger. It groups each call's accrual ticks, retaining voice/video paid seconds and historical credited amounts. Each entry shows its member, credit date/time, amount and paid duration; message entries expose no message body. Avatars reuse existing authenticated participant-photo routes, whose authorization and block checks remain in force. Missing or unavailable photos fall back to initials.

Filters are Today, Yesterday, Last 7 days, Last 30 days, Last 90 days and Last year. Ranges use India calendar midnights; rolling ranges include today, and Last year covers 365 calendar days. Totals and activity use the same snapshot and range. A call crossing a range boundary includes only credits and paid seconds posted inside that range. The shown credit timestamp is the last credit within that range, not the call's start time. Mixed calls retain the voice/video duration split. Keyset pagination keeps its original snapshot; new credits appear after refresh. Refresh failures preserve loaded data, and account changes clear the previous host's report.

Lifetime earned sums positive historical credits and is separate from the available balance. Values retain exact paise. No current pricing change can reprice historical earnings. No new financial tables, synthetic live credits, payout flow or withdrawal capability were added for this report.

Verification includes ledger grouping, all six ranges, IST boundaries, tenant/role/consent gates, stable pagination and peer-photo attribution. Mobile checks cover filter changes, stale responses, account changes, retry, one shared Back control and enlarged text in all five locales. A read-only local report returned one real 83-second video credit of ₹4.98 from Poorvi M. Rendered design previews use test fixture amounts and portraits; the currently connected native emulator is a normal user account, so native host-account acceptance remains pending. The final artifact measurement is recorded in the [size budget](mobile-size-budget.md).

## Shared navigation blur — 4 December 2026

The owner approved moving the Home edge treatment into shared navigation and then clarified that its existing behavior must stay the same. `NavigationContent` preserves the original 12-logical-pixel scroll ramp, sigma-6 top blur with a 45% mask, and sigma-20 bottom edge. The top effect is absent at the scroll start and reaches its original strength after 12 pixels. The bottom edge uses the existing tab-bar position/safe-area calculation and disappears with the keyboard. The navigation capsule retains its own sigma-14 frosted surface and existing tab animations. No stronger always-on top frost was added.

`NavigationScrollFrame` owns each fixed header and its overlapping content viewport. It measures custom/composite headers, keeps titles/buttons/search/filter controls sharp, and places the scroll content behind them using Home's original 40%/60% overlap. `NavigationScrollView` reserves that header before scrolling and reports its obstruction to keyboard focus, accessibility and scroll-into-view behavior. Profile, Wallet, INR/legacy Earnings, Chats, host Dashboard/Call History/Leaderboard, transaction history, settings, safety, legal and ordinary onboarding/gate pages now reuse this treatment. Home uses the extracted original viewport directly, preserving its feed layout and Quick Match behavior. The host Dashboard greeting is pinned. Conversation uses its existing header and quota/notices above the reversed message list; the composer retains its own behavior.

Wallet screen 30 now retains the user `AppShell` from the Wallet tab and pushed recharge entry points. Its Back/Wallet/History header remains singular, and end padding keeps packages and the diamond guide reachable above the restored bar. Host Earnings screen 32 keeps the five-tab host shell in loading, failure and INR-loaded states. Its report and backend behavior are unchanged. Call/media/camera controls, modal sheets and native Razorpay Checkout retain their specialized navigation; no tab bar was added to a detail-only flow.

Validation ran 93 unit-test files, excluding the two previously preserved unrelated profile/mock test files. The broad run passed 1,706 checks; its one outdated tutorial scroll-widget finder was corrected, and all 18 checks in the tutorial/shared-navigation follow-up passed. New regression checks cover shared top/bottom strengths, fixed header/bar geometry, keyboard hiding, Back-only pages, the user Wallet's two entry paths, and the host Earnings loading-to-INR transition. Source analysis and the 421-file content gate passed. The exact final artifact and device verification are recorded in the [size budget](mobile-size-budget.md).

Native verification on the final update confirmed the retained user session and balance, Wallet's selected bottom bar from both its tab and Home `+`, the extra bundle section, fixed Wallet/Profile headers during scrolling, and the History link opening its Back-only detail flow. Installed and served APK hashes match the size-budget record. No payment, credit or account switch was performed. The connected device is a normal-user emulator; native host-screen acceptance remains pending, with the host bar/report transition covered by widget checks.

## Abandoned checkout recovery and wallet footer — 4 December 2026

The reproduced purchase failure was `POST /wallet/orders` returning 429 after five unpaid provider orders occupied the pending-order limit. Razorpay listed no payment attempts for those orders. The recovery worker was running; unpaid orders were incorrectly consuming admission slots for the entire 24-hour window.

An additive migration gives each order a separate `checkout_expires_at` lease, initially 30 minutes. Existing rows receive `created_at + 30 minutes`, so older unused checkouts release their slots without being deleted or falsely marked as failed payments. Payment state, evidence, amount/pricing snapshots, signatures and ledger entries remain intact. The recovery worker and webhooks still accept late captured payments and use the existing exactly-once ledger operation. Known bank-pending/authorized payments remain counted even after the checkout lease expires. Settled credits and active payment exposure retain the ₹50,000 admission limit; late captures are included from fulfillment time. Limits serialize per account, so different purchase keys cannot race past the five-slot cap. An idempotent retry reopens its original order and renews its checkout lease, including orders created on an earlier day.

The authenticated owner-only `POST /wallet/orders/:id/checkout/close` reconciles provider evidence and releases an unused/failed-attempt checkout slot. It cannot cancel or fail a genuine bank-pending payment. Android/iOS dismissal and the client checkout timeout send this optional notification; if delivery fails, server lease expiry still recovers admission. No order/evidence cleanup or refund flow was added. Older app versions remain compatible and receive timeout recovery even without the new close notification.

Mobile retains purchase failure details and maps pending-checkout limits, recharge limits, changed plans, unavailable payments and connectivity failures to specific localized messages. It refreshes changed plan prices before the next deliberate selection. Backend codes, credentials and configuration details are not displayed in product messages.

Regular bundle cards now use 98%/92% white gradient opacity; the Popular styling and disabled/purchasing dimming remain intact. More bundles follows the main nine-card grid. The payment note, nominal exchange pill and diamond guide now follow every bundle, with the exchange/guide pair at the bottom above the navigation scroll clearance.

The migration was applied to the local database after a private schema/data/ACL dump at `.local/voice/wallet-backup/pre-checkout-leases.dump`, with zero active calls. Rollback can revert application code while retaining the additive column/index and all payment evidence; no financial data contraction is required. Source and bundled app changes introduce no new SDK or ABI. Focused backend checks cover expired and resumed orders, ownership, repeated close, protected bank-pending attempts, late capture, concurrency and daily limits. Mobile checks cover SDK dismissal/success, retained idempotency keys, localized failure behavior, footer order/reachability and all five locales. Final artifact measurements and native acceptance are recorded in the [size budget](mobile-size-budget.md).

Native acceptance of this fix opened the ₹149 Razorpay test checkout from the installed app and dismissed it without paying. Both order creation and the owner-scoped close endpoint returned 200. The new order stayed recoverable with zero provider payment attempts and an expired checkout lease. Balance remained 4,955 subunits, with zero reserved and one historical recharge credit. The five older unpaid orders remain preserved and consume zero active checkout slots. The stronger card surfaces and final exchange/guide placement were verified on the emulator. No successful payment or ledger credit was added for this acceptance.


## Cancelled checkout result — 4 December 2026

The processing screen persisted after dismissal because releasing the checkout lease did not change the displayed order outcome. The client also opened the result before the close request finished, and its `PopScope` blocked Android Back.

The result and transaction history now share one server-side status projection. A closed or expired checkout with no non-failed payment attempt displays `FAILED`. A provider-confirmed failed attempt displays `FAILED` with the declined reason. An active payment attempt remains `PENDING`, and a captured payment always takes precedence. The durable order and payment evidence remain available for late capture and the existing exactly-once wallet credit. No financial row is falsely settled or discarded.

The additive optional `checkout_incomplete` response flag selects clear checkout-closed/expired copy in all five languages. Older clients can still read the established `FAILED` status and `TIMEOUT` reason. New clients await the close request before opening the result, with an eight-second network bound. A failed close notification falls back to server reconciliation and lease expiry. The full result uses the failure controls, and the compact call-recharge result uses a short failure message. Unconfirmed checkout cancellation does not promise an automatic refund.

Android Back now returns to the existing route. Retry returns to Wallet, including direct links with no previous route. Successful-payment celebration and genuine bank-pending recovery retain their existing behavior.

Validation passed 13 backend wallet checks and the API schema/error-response contract check. Fifty-four focused mobile checks passed, followed by all 18 payment-result/SDK checks after lint fixes. Source analysis and the 421-file content gate passed. Coverage includes waiting for close before navigation, compatibility with older responses, cancellation failure copy, Android Back, direct-link Retry, shared history status, protected bank-pending attempts and exactly-once late capture. Final artifact and native cancellation acceptance are recorded in the [size budget](mobile-size-budget.md).


Native acceptance opened and dismissed ₹149 and ₹62 test checkouts. Both showed the red failure state with checkout-closed copy. Retry and Android Back each returned to Wallet. The new orders retained their provider evidence and expired checkout leases with zero payment attempts. Exact balance remained 4,955 subunits, reserved funds stayed zero and the historical recharge credit count stayed one. History showed Failed for both new cancellations and the older expired unpaid checkouts. No successful payment or new credit was added.


## Payment failure reference design — 4 December 2026

The full-screen failed result now follows the owner's card-and-receipt reference: a transparent 3D hero, larger two-line “Payment not completed” heading, separate recovery and wallet-safety rows, a saturated blue gradient Retry button with a circular arrow, and a bold bundle link. The lighter cream canvas, blue/coral glows and fine corner curves are local to the failed result. Its fixed Back header still uses the shared navigation frame and scroll-responsive blur.

The first row describes automatic wallet credit after a confirmed payment. The second explains that only confirmed payments add diamonds. The reference's refund promise and five-to-seven-day guarantee are not claimed; refunds remain deferred. Cancellation, timeout and provider failures retain their distinct body messages. Backend statuses, protected bank-pending attempts and exactly-once late capture are unchanged.

The illustration uses built-in image generation. [Artwork, final prompt and source/runtime paths](assets/payment-failure-art.md) record its provenance, alpha checks and packaging. The 768-pixel lossless WebP is 246,166 bytes; the larger source stays outside the APK. No SDK or native dependency was added.

Content and actions form one accessible scroll area. Narrow screens and larger text can scroll to Retry, bundle selection and optional support without clipping. Validation covers all five languages, cancelled-result navigation, success/pending presentation, history, checkout SDK callbacks and the reference hierarchy. The final artifact and native cancellation acceptance are recorded in the [size budget](mobile-size-budget.md).


Native acceptance opened the ₹149 Razorpay test checkout and dismissed it without paying. The installed app displayed the new 3D failure hero, two-line heading, status-specific cancellation text, both reassurance rows and the saturated blue actions. The shared root Back header remained singular. Balance stayed at 4,955 subunits, reserved funds at zero and the historical recharge-credit count at one. The order remained recoverable with an expired checkout lease and zero payment attempts.


## Razorpay test-bank rate-limit recovery — 4 December 2026

The stuck screen was reproduced in the installed product app. Its visible SDK WebView was on Razorpay's `api.razorpay.com/v1/gateway/mocksharp/payment/submit` test-bank endpoint and displayed `{"error":{"code":"BAD_REQUEST_ERROR","description":"Too many requests"}}`. The SDK did not deliver its failure callback, leaving the wallet purchase future and loading button active. A separate authenticated provider order/payment read returned HTTP 200. This evidence identifies the test-bank page rejection; it does not establish that our order API or the reconciliation worker caused that provider limit.

An Android lifecycle guard observes only test-key Checkout activities. It reads a short JSON error document only on the exact HTTPS Razorpay host and mock-bank path, then exits through the SDK's failure-result path for the explicit rate-limit error. It does not replace SDK WebView clients, inspect payment forms, read bank pages, clear storage or change payment evidence. Live-key Checkout is excluded. The installed SDK's public Checkout activity methods are used; SDK updates require repeating native error-page acceptance.

The purchase adapter maps that error to a localized Checkout-busy message, clears the purchase lock after notifying the backend, and enforces a one-minute local retry cooldown across bundles. There is no automatic payment retry. The message directs users to purchase history if a debit is uncertain. Bank-pending attempts remain recoverable; this UI recovery does not mark them financially failed or add diamonds. The provider's own throttle cannot be bypassed by this fix.

The existing ten-minute purchase watchdog now requests native Checkout dismissal as well as closing the checkout lease. SDK Checkout receives the same timeout. Optional native inspection and older-host dismissal failures retain the existing server recovery fallback. No backend schema, payment keys, refunds, payouts or spinner/offer features change.


Validation for this recovery passed 50 focused Flutter tests and three native policy tests. Regression checks cover the explicit rate-limit callback, clearing the purchase lock, preventing rapid repeat orders across bundles, renewing the deliberate retry key after cooldown, native dismissal at the watchdog deadline, and preserving ordinary cancellation/success behavior. Native policy checks reject live keys, non-HTTPS URLs, lookalike hosts, credentials in URLs, nonstandard ports and non-test-bank paths. Source analysis, the 424-file content gate and whitespace checks passed. Final package and native acceptance are recorded in the [size budget](mobile-size-budget.md).


During native acceptance, the installed update opened normal Razorpay test Checkout and reached its demo-bank Success/Failure page. The provider subsequently reported that ₹149 test payment captured; the app showed success and one new journal credit of 14,900 subunits. The exact balance changed from 4,955 to 19,855 subunits, with zero reserved and two total historical recharge credits. This observed test credit is preserved. No live-mode key or real-money payment was used. The explicit error-document acceptance is recorded separately below so this successful payment is not represented as a rate-limit reproduction.


Native error acceptance used a second unpaid test checkout. Through the emulator's local WebView debugging connection, its page was replaced with the exact previously observed JSON error document and corresponding test-bank path, without a provider payment submission. The guard closed Checkout through the SDK result callback and restored Wallet's enabled plan cards. The test completed while preserving the captured test balance of 19,855 subunits; financial recovery remains server-owned. This proves handling of the observed error, not removal of Razorpay's provider-side throttle. The debugging port forward was removed after use.


## Successful result auto-close — 4 December 2026

At the owner's request, a successful payment result now returns to its previous screen after 500 milliseconds. A direct result with no previous route returns to Wallet. The congratulations dialog remains user-dismissible; the 500-millisecond timer starts after that dialog is dismissed. The timer cannot pop a covering route and is cancelled when the result is disposed. Pending and failed payments retain their recovery controls.

Timing regression tests assert that the successful page is still present at 499 milliseconds and gone at 500, both with and without the congratulations dialog. The dialog remains visible beyond one second until dismissed. The final focused suite passes 52 Flutter checks; the three native checkout policy checks and source/content checks also pass.


Final native auto-close acceptance reopened an existing successful order through the signed-in user's normal route. A screen recording shows the success page briefly and then Wallet without pressing Continue. No additional order or payment was created for this check. Exact balance remained 19,855 subunits with zero reserved and two historical recharge credits. The deterministic widget tests establish the 499/500-millisecond boundary; the native recording proves the installed route returns automatically.

## Daily spinner and app-open recharge promotions — 5 December 2026

The owner approved the [promotion extension](../planning/paid-wallet-feature-plan.md#spinner-and-app-open-recharge-promotions--implementation-approved-5-december-2026). It is implemented and enabled through `WALLET_PROMOTIONS_ENABLED=true` in the ignored local backend environment. The ordinary wallet gate, explicit paid-test account list, active USER/onboarding checks and local/test environment restriction remain required. No live payment activation is included.

The existing wheel and recharge popup now use persisted server eligibility. One free spin is accepted per account per India calendar day, across devices and campaign versions. The server chooses one of 2/3/4/5/7/10% with equal probability using cryptographic randomness and saves its exact segment before replying. A transport retry retains its logical key. Home displays the banner while a spin is available, removes it after use, and restores eligibility at midnight IST. The owner explicitly confirmed this behavior; the banner is not a permanently pinned control.

Spin discounts last 24 hours, have a ₹20 cap and require at least ₹62 recharge. New accounts without a successful recharge can receive a 5% welcome discount with the same cap. The greatest eligible saving applies; promotions do not stack. A returning account without a benefit receives an ordinary recharge reminder, without an invented discount, countdown or crossed-out price. The optional popup appears once per authenticated account per cold app launch after Home loads. It does not repeat after a tab change or bank return. An initial transient fetch failure has a bounded retry.

### Routes, storage and exact money

| Route | Purpose |
|---|---|
| `GET /v1/wallet/spin` | Current version, exact segments, equal probabilities, remaining entitlement, terms, server time and next India reset |
| `POST /v1/wallet/spin` | Displayed `version` and UUID `Idempotency-Key`; atomically saves the award and reserves subsidy |
| `GET /v1/wallet/rewards` | Owned rewards, expiry, cap/minimum and any original resumable quote |
| `GET /v1/wallet/offer?version=2` | Best benefit, ordinary reminder or bound-checkout recovery; legacy reads retain `offer: null` |
| `POST /v1/wallet/recharge-quotes` | Owned five-minute quote from a bundle and optional reward/observed campaign/pricing version |
| `POST /v1/wallet/orders` | New clients send `quote_id`; existing clients may still send `bundle_id`. Exactly one is required. |

Four additive tables hold immutable campaign versions, spin attempts, grants and quotes. Orders store quote/grant references, original price and discount; `amount_paise` is the amount sent to Razorpay. Existing ledger, webhook, outbox and reconciliation paths remain authoritative. Quotes and rewards cannot be transferred between users, and clients cannot supply money or spin outcomes.

Discounts reduce INR paid, not the package's exact diamond subunits. The native acceptance used the ₹149 bundle with a saved 10% reward: list 14,900 paise, discount 1,490 paise, actual Razorpay amount 13,410 paise, credit 14,900 subunits (approximately 49.67 displayed diamonds). Host usage accrual is unchanged; the company funds the promotion. Do not treat the undiscounted list price as collected revenue.

### Recovery, budgets and editing client decisions

Binding a grant to a provider order reserves it permanently for that recoverable checkout until settlement. Cancellation and checkout-lease expiry do not free it for another purchase. Wallet exposes **Resume discounted recharge**, which reuses the original quote, order, provider identity and amount. Existing bound orders recover after quote/reward expiry or campaign pause; a captured payment still credits the promised full package once. Only a definitive rejection before any provider order identity exists can release a grant. A partial unique index permits that safe retry while preserving rejected-attempt audit links; a known provider identity always retains exclusivity.

Each campaign starts with a ₹1,000 India-day commitment budget. An award reserves its maximum potential subsidy before the result is drawn. Settlement replaces that reservation with the actual discount; expired unbound rewards release their reservation. Unresolved bound orders retain their reservation, including across expiry or a later calendar day. The budget belongs to the original award cohort and spans campaign versions. It is not a cash wallet credit.

Commerce now includes a promotion editor. `finance_read` permits inspection; `pricing_write` additionally permits publication/pause. Publication requires the previous version and an audit reason. Pause requires an audit reason and covers every version of that campaign. Audit failure rolls back the change. Runtime credentials cannot rewrite campaigns, spin evidence, quote prices or issued benefits.

Editable future terms are the welcome percentage, equally likely spin percentages, cap, minimum, allowed bundle codes, reward hours, campaign end and daily budget. Prices/rates remain in the separate existing pricing editor. **These development terms still need the client meeting.** Existing awards and bound orders retain their snapshots. Changing the one-per-day entitlement or cold-launch frequency requires a policy/code update. A follow-up migration publishes deduplicated bundle-code lists because older pricing versions retain active bundle rows for financial history.

### Local migration, rollback and validation

Applied migrations `202612050001` through `202612050004` add promotion storage, recovery privileges, safe pre-provider rejection retry and deduplicated campaign versions. The initial host `pg_dump` attempt failed on a PostgreSQL version mismatch. The repository's version-matched backup command subsequently wrote `.local/voice/wallet-backup/promotions-schema-inactive.dump` (304,197 bytes) and its ACL fingerprint **after the first additive schema and before activation**. This is not represented as a pre-migration snapshot. The empty failed placeholder was removed.

Rollback disables `WALLET_PROMOTIONS_ENABLED` and restarts the backend safely after checking active calls. Retain all additive tables, snapshots and evidence. Ordinary bundle checkout remains compatible; order reads, verification and reconciliation keep recovering already-created payments. Pausing a campaign through Commerce stops new awards/checkouts while preserving bound recovery. Never delete financial data or clear app storage to roll back the UI.

Validation passed 321 backend tests with the optional admin integration suite skipped in that run. A separate configured admin run passed all 22 tests, including capability boundaries, immutable publication, stale-version rejection and audit rollback. After the final migrations, all 22 real-PostgreSQL wallet tests passed again. The focused Flutter suite passed 119 tests; eight offer tests passed again after the final account-state adjustment. Source analysis, the 427-file content gate, OpenAPI/Dart generation, the schema contract check, admin typecheck/build and whitespace checks passed. All twelve preserved unfinished files match the preservation manifest after restoring the declaration regenerated by the admin build.

Native emulator acceptance retained Poorvi M's existing account and data. It showed the ordinary returning-user popup, daily spin entry and persisted 10% reward. Razorpay Test Checkout displayed ₹134.10. Cancellation retained the original provider order; Wallet's resume link reopened that same discounted checkout. Its simulated bank Success completed with one 14,900-subunit journal and one redeemed grant using 1,490 paise subsidy. Balance changed from 19,855 to **34,755 subunits**, reserved funds stayed zero, and historical successful recharge count changed from two to three. The spin count stayed one. No live payment or active call was used. Physical-phone and iOS acceptance, plus signed webhook delivery using the deferred webhook secret, remain pending.

## PR #44 review validation — 5 December 2026

The supplied review was checked against PR head `5b1fd29` before changing code. The findings below separate confirmed defects from intended development policies. Pricing, package credits, reward terms, refunds and payout scope are unchanged.

| Review item | Decision and final behavior |
|---|---|
| 1. Missing or false media acknowledgements suppress paid billing | Confirmed. Billable readiness now comes from LiveKit's published microphone tracks and, for paid video, both camera tracks plus server video grants. Client acknowledgements remain diagnostic. Missing provider readiness follows the existing bounded disconnect path. Regression tests show billing with no acknowledgements and with both clients reporting false. Published tracks are not proof of physically audible two-way media. |
| 2. Paid-only chat/push accounts and mixed free/paid pairs | Confirmed. Chat admission, inbox/request/unread filters, realtime delivery and maintenance use the same paid/free classification. Push accepts paid-only accounts. Calls, Quick Match and discovery capabilities reject mixed pools in both directions. Host availability uses the same admitted call configuration. |
| 3. Provider creation, lookup failures and reconciliation backlog | Confirmed. Only the requesting purchase path may claim the first provider POST; workers cannot steal it. A failed receipt lookup never becomes evidence that creation was rejected. Uncertain delivery retains the original receipt and reward. Mismatches become durable REVIEW records; hour-old uncertain creations receive a visible review reason while slow lookup remains available. Reconciliation backs off and reserves separate slots for fresh and oldest-due work. Old financial evidence is retained for late capture. |
| 4. Admin and runtime database grants | Confirmed. Additive migration `202612050005_wallet_review_hardening` grants existing dedicated admin roles their finance privileges. Runtime can no longer publish pricing/audit records or delete financial evidence. Startup checks reject unsafe wallet privileges and require the recovery columns. Tests verify grants before the optional admin-maintenance command runs. |
| 5. External wallet, stale native replies and disposal | Mostly confirmed. External-wallet selection now resolves immediately through server recovery. Native replies belong to the exact MethodChannel invocation; event-listener resync cannot attach an old reply to a new purchase. A native operation must finish closing before another opens, including across account adapters. Disposal dismisses Checkout and closes the server slot; a late order response cannot launch retired-account Checkout. Retaining an idempotency key when Checkout is still unknown is intentional and necessary for safe recovery. |
| 6. Grant/order deadlock and quoted-resume limits | Confirmed for lock order and limits. Settlement and quote admission now take the same account lock first. Resuming a recoverable quoted order passes the ordinary checkout and daily amount limits and keeps its original amount. Returning an existing terminal order is a safe idempotent read, not another purchase. |
| 6. Cancelled offers and welcome “stacking” | Intended policy. A cancelled provider order can still capture, so its reward remains bound and its resume action remains available. An unused second reward can still apply through another package selection. Welcome eligibility was explicitly defined as no successful recharge when first bound; a separate pending ordinary purchase does not violate that rule. Each order uses at most one promotion. No policy change was made. |
| 7. TEST rows on read, inactive wallets and missing read guards | Confirmed. Balance reads use SELECT only and return an empty inactive balance without creating an account or requiring pricing for a never-admitted account. Non-local environments do not read TEST balances. Existing local/test funds remain readable for owned recovery after admission is paused. Wallet balance requires the USER admission gate; transaction and host-wallet reads enforce completed onboarding/consent. Enabling development promotions outside local/test now rejects startup. |
| 8. India-midnight drift | Confirmed. Paid-message counter insert, lock and update use one captured India date. Spin entitlement, budget cohort and issued grant share one captured day. The clock response derives all fields from one statement timestamp. A simulated boundary test verifies the persisted spin and reservation cohort agree. |
| 9. Initial, upgraded and cleared mobile billing | Confirmed. Paid billing is populated on load and video transition, and absent/host billing can be cleared explicitly. The paid video affordability check converts displayed diamonds into exact subunits before camera permission. Server acceptance counts the current call's own hold while protecting other reservations. |
| 9. “0 minutes” and grace countdown | Partly incorrect. The existing zero-minute plural already says “less than a minute”; truncating seconds for that label is intentional. Paid calls stop at their funded boundary. No extra unpaid grace period or fictional server countdown was introduced. Current billing comes from polled call snapshots, so a separate billing WebSocket event is not required for correctness. |
| 9. Control lease and in-call recharge navigation | Confirmed. The initial media control lease starts after native permission/connect work, and network time cannot extend a returned deadline. A failed confirmation read retains the created top-up order. An ended call waits while Wallet/Payment Result covers it, then opens its summary. The Wallet entered from an active call omits tab navigation. Ordinary Wallet entry retains its tabs. |
| 10. Admin redirect, date and alert handling | Confirmed. Commerce catches rethrow Next.js control-flow errors before showing application errors. Invalid or ambiguous campaign dates cannot throw an unhandled `toISOString` error; the API validates ISO timestamps with offsets. Promotion outcomes have promotion-specific alerts. The compiled admin app returns the expected login redirects for missing and expired sessions. |
| Provider failures, raw webhooks and envelope validation | Confirmed. Provider transport errors are API errors with 503/retry metadata. Razorpay webhooks accept the raw Buffer parser path, reject null/array envelopes safely and can recover from the order entity. Authenticated receipt/amount/currency evidence can repair a lost provider identity. LiveKit duplicate event IDs must retain the same payload hash; processed duplicates do not repeat work. |
| Cursor ordering, call observation versions and denomination | Confirmed. Wallet notifications acquire the shared chat event-order lock before allocating event IDs. Beginning a disconnected interval increments call version. Historical transaction and resumed-offer denominations come from the stored pricing version. |
| Expiring offer navigation | Confirmed. An in-progress purchase prevents popup expiry/back dismissal. The popup closes its own route; Home navigates only after that dialog returns. A delayed purchase no longer pops an unrelated root route. |
| Successful receipt auto-close and export | Auto-close defect confirmed for history: receipt/status reads now stay open. New purchase results retain the owner's 500-millisecond return. Receipt export remains disabled because its real backend endpoint is not implemented; enabling a dead action would be incorrect. |
| Account switches and overlapping resume actions | Confirmed. Quote/reward and payment-order transports carry the expected account ID through the existing session interceptor. Resuming a promotion shares the quote/purchase guard. |
| Message retry and price presentation | Confirmed. Deliberate manual retry uses the currently displayed accepted pricing revision, pending-request errors refresh metadata, and paid-message amounts use the shared localized INR formatter. |
| Android guard callback and cancellation payload | Confirmed. Async inspection verifies the currently resumed Checkout activity, active poll, visible WebView and unchanged URL. Dismissal uses Razorpay's JSON error envelope. |
| Host-wallet fallback | The cited branch is the INR compatibility branch, not a supported non-INR payment flow. Its duplicate amount was a real defect: it now shows available and lifetime values separately inside the shared scrolling frame. |
| Contracts and tests | Confirmed. Server webhooks are excluded from the generated mobile client. Commerce response shapes and idempotency headers are documented. Added real PostgreSQL, provider-boundary, authenticated HTTP, native-reply, popup, receipt and billing regressions. Promotion-test configuration is restored after its suite. |
| Android CI and mobile selection | Confirmed. CI generates its ignored Gradle wrapper through Flutter's artifact-free `--config-only` step, compiles Android Checkout code and runs the available dev-debug JVM test task; the required mobile aggregate depends on it. The feature scope includes all wallet, earnings, calls, chat and match tests. Debug unit-test output is never the shared deliverable. |
| Broad UI scope, reference PNGs and asset conversion | No removal requested. These UI changes were explicitly requested earlier in this conversation. Reference/source images are regression/provenance files outside the packaged assets. Removing them would reduce review evidence without reducing the APK. Runtime artwork is retained with the mandatory measured 50,000,000-byte ceiling. No speculative quality/format change was made. |

The additive migration retains every order, grant, journal and account. A version-matched pre-change backup is stored privately at `.local/voice/wallet-backup/pr44-review-before.dump` with its ACL fingerprint (312,939 bytes). A rollback must retain the schema/evidence and the corrected runtime privileges; do not restore broad pricing-write/delete permissions to run older code. Existing admin pricing and provider settlement use their intended dedicated roles.

Validation ran in `.local/pr44-review`, an ignored isolated copy with the twelve unfinished files restored/excluded from the candidate. All twelve original hashes still match. Runtime secrets stay ignored; account sessions and release signing are preserved.

The final backend suite passed all **339 tests**. The separately configured admin integration suite passed **22 tests**, and the production Next.js build passed. Compiled admin requests with missing and expired sessions returned the expected login redirects. The full mobile gate passed analysis, locales, privacy checks, the **427-file** content gate and **1,795 tests**; **436 parity cases** were skipped because their reference PNGs are absent. Android compiled the Checkout guard and passed **24 JVM tests**. OpenAPI/Dart regeneration and whitespace checks passed. A reward/settlement race fixture was corrected to select its explicit spin grant, rather than randomly choosing between welcome and spin benefits. CI caught a stale documentation-scope fixture after payouts joined the production API list; the fixture now owns a fixed allowlist, and the mobile-scope runner checks pass. The call/chat fixture now sets its free-chat admission flag and allowlist explicitly instead of inheriting local `.env` settings; all **80 call integration tests** passed again with the inherited flag forced off. The exact memory-bounded Android CI command also passed locally after regenerating the ignored wrapper from scratch.

The mandatory clean profile ARM64 build produced **49,692,315 bytes (49.69 MB)**, below the 50,000,000-byte limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `ec7420a78a3fb8126b685554e8309b9c0cc947a374ef7e23fcd91c053008abcf`; fresh AOT build ID `fa292fd029c9d21422eabed677a48e08`. The published, emulator-installed and LAN `/apk` hashes match. Update installation retained the signed-in Shree Ram account and first-install timestamp `2026-11-26 23:32:50`; last update is `2026-12-05 18:12:49` India time.

Zero calls were active before the final backend rebuild and update installation. Local readiness returned HTTP 200 afterward. Native acceptance opened the existing 7% offer in Razorpay Test Checkout at **₹138.57**, dismissed it without paying, reached the failure page and returned to Home. Wallet retained discounted-order recovery; History marked cancellation as Failed and displayed the existing successful receipt without closing it. No payment was submitted. Exact existing balances stayed **14,900 subunits** for Shree Ram and **139,220 subunits** for Poorvi M, with zero reserved funds. No call was used for acceptance. Physical two-device paid media, iOS Checkout and signed Razorpay webhook delivery remain pending; the webhook secret is still deferred.


## Wallet presentation cleanup — 5 December 2026

At the owner's request, Wallet displays the combined decimal balance without an approximation symbol and omits the legacy/new funding rows and the inline discounted-recharge resume shortcut. The verified emulator screen shows **49.67 Diamonds** followed by Add Diamonds. Funding partitions, stored balances, pending orders, history and existing payment recovery remain unchanged. No backend or rate configuration changed.

The focused Wallet and purchase-recovery suite passed **43 tests**. Source analysis and the 427-file content gate passed. The required clean ARM64 profile build passed size and fresh-AOT checks: **49,691,491 bytes (49.691491 decimal MB)**, SHA-256 `c589a006866c43fa5fd9789f087bb49d65ac5ac3ad9d1e614272ec702f6fd0b3`, AOT build ID `fa292fd0f5239b0422eabed68fca6921`. Package/version remain `in.dilki.mobile.dev`, `1.0.0`, code `2001`. Installed emulator, shared file and LAN `/apk` hashes match. The signed-in account and original first-install timestamp remain intact; all twelve preserved unfinished files remain unchanged. No purchase or call was initiated. Physical-phone visual acceptance remains separate.
