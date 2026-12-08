# Diamond wallet MVP pricing and billing update plan

| Field | Detail |
|---|---|
| Status | Implementation and acceptance record, 5 December 2026, Asia/Kolkata. The owner supplied the twelve working MVP packages and subsequently selected ₹0.17100 per Ultimate diamond. Ultimate therefore contains 25,000 diamonds for ₹4,275; the other eleven packages remain as supplied. Host earnings and commercial rates remain provisional pending final client approval. The implementation uses separate legacy and new funds; local/test publication and acceptance are recorded below. |
| Purpose | Replace temporary development economics with whole-diamond packages, revised call rates, four-message chat billing and independent host INR earnings. Preserve accounts, sessions, transactions and purchase recovery. |
| Related | [Earlier economics](development-wallet-economics.md), [paid wallet feature plan](paid-wallet-feature-plan.md), [local implementation runbook](../engineering/razorpay-wallet-local.md), [client questionnaire](wallet-commercial-questionnaire.md), [branch context](../engineering/branch-context.md). |

## Changes from the earlier development model

The earlier documents anticipated these changes after the client meeting. The wallet foundation already exists: captured-payment fulfillment, separate diamond and INR journals, reservations, versioned admin pricing, paid calls, daily chat counters and read-only host earnings. Extend that implementation rather than rebuilding it from older planning-only descriptions.

| Rule | Existing development baseline | Requested working MVP |
|---|---|---|
| Diamond purchase value | ₹3 per displayed diamond; 300 internal subunits | Package-dependent value, approximately ₹0.245 to ₹0.17 per diamond |
| Diamond quantities | Exact fractional balances; some labels round | Whole diamond quantities; display rounding cannot conceal fractional billing |
| Voice deduction | 1 diamond per connected minute | 10 diamonds per minute |
| Video deduction | 3 diamonds per connected minute | 60 diamonds per minute |
| Free accepted chat | 10 outgoing customer messages per IST day, across hosts and devices | Retain 10 daily free messages; retain global IST scope as the proposed interpretation |
| Paid chat | Each subsequent message costs 5 subunits | 1 diamond per 4 additional messages |
| Host voice earnings | ₹1.20 per minute | ₹1.48 per minute, or 148 paise |
| Host video earnings | ₹3.60 per minute | ₹7.00 per minute, or 700 paise |
| Host paid chat earnings | ₹0.02 per message, credited on send | ₹0.10 per 4 eligible paid messages; undelivered messages earn nothing |
| Host earnings basis | Existing values happen to equal 40% of consumed face value | Independent configured service rates; no percentage of recharge value |
| Financial operations | Local/test collections and read-only earnings; refunds and payouts deferred | Include refund/adjustment tracking, pending/approved earnings, withdrawals and payout history in the delivery plan |

## Locked recharge catalog

These are the supplied quantities and prices with the owner's subsequent Ultimate correction applied. Store INR prices as integer paise. The final column is an analytical ratio, not a wallet redemption rate. The selected ₹0.17100 applies to Ultimate, matching Premium; it is not a universal conversion rate for every package.

| Package | Diamonds | Price | Effective rupees per diamond |
|---|---:|---:|---:|
| Basic | 200 | ₹49 | 0.245000 |
| Starter | 500 | ₹119 | 0.238000 |
| Mini | 800 | ₹183 | 0.228750 |
| Bronze | 1,200 | ₹263 | 0.219167 |
| Silver | 1,500 | ₹315 | 0.210000 |
| Gold | 2,000 | ₹399 | 0.199500 |
| Platinum | 2,500 | ₹475 | 0.190000 |
| Diamond | 5,000 | ₹899 | 0.179800 |
| Pro | 6,500 | ₹1,137 | 0.174923 |
| Premium | 9,000 | ₹1,539 | 0.171000 |
| Ultimate | 25,000 | ₹4,275 | 0.171000 |
| Mega | 35,000 | ₹5,949 | 0.169971 |

**Owner correction:** Ultimate's selected effective price is exactly ₹0.17100: 25,000 × ₹0.17100 = ₹4,275, stored as 427,500 paise. This replaces the initially supplied ₹4,299. Premium and Ultimate now have equal value; every other increase in package size improves value. Validate that larger packages never offer worse value, with equality permitted for this specific Premium/Ultimate pair. Do not describe Ultimate as better value than Premium. Compare ratios using integer cross-multiplication, not rounded labels.

Recalculate the earlier contribution model at every package tier. Remove the universal ₹3 diamond and 40% host-share assumptions. For example, ten Mega diamonds cost approximately ₹1.699714 at purchase, leaving approximately ₹0.219714 after the ₹1.48 voice earning, before all other costs. Earlier tax, gateway and operating allowances remain unconfirmed assumptions; this remainder is not profit. Existing spin/welcome discounts need review because they reduce the effective price further.

## Owner-selected billing policies

The owner selected these rules on 5 December 2026. [ADR-0005](../adr/0005-mvp-diamond-billing.md) records the decision.

1. **Calls:** Accumulate verified completed connected seconds across worker ticks and reconnects. Round the cumulative customer charge up to whole diamonds. Host earnings use consumed seconds and cumulative integer-paise accrual; do not truncate the host minute rate before accumulation. Carry rounding credit across voice/video transitions within the same call.
2. **Chat:** Each user receives ten free outgoing accepted-chat messages per India calendar day, globally across devices and hosts. Subsequent messages enter a paid block belonging to that customer/host conversation. Reserve one diamond before admitting a block. Debit it and credit ₹0.10 only when all four messages have authenticated recipient delivery/read acknowledgements. Incomplete blocks and their reservation carry across days; new daily free messages do not consume the earlier block.
3. **Legacy funds:** Preserve existing balances and exact fractions in a separate funding partition. They retain the pre-update service rates until consumed. New recharge funds use the new tariff. Old pending purchases and issued quotes retain their original quantity, price and legacy classification after late capture. Do not convert or revalue stored funds.
4. **Admission and rate disclosure:** Select the legacy service tariff while unreserved legacy funds cover its minimum unit; otherwise quote the new tariff. Snapshot that selection for a call or paid chat block. Do not silently move an ongoing legacy call to a more expensive tariff. A legacy-funded call ends when its own funds run out; new recharge funds can fund a subsequent deliberately started call under the new quote.
5. **Delivery and earnings:** Message persistence or push submission alone does not earn money. Call earnings stay pending while the call remains unsettled, then become approved for consumed service on final settlement. Completed delivered chat blocks are approved once. Host replies, free messages, pending-request introductions and failed/unconnected media earn nothing.
6. **Scope:** Preserve local/test admission and existing request limits. Track earning states and history in the separate INR ledger. Provider refund execution, bank setup, withdrawals and disbursement execution remain deferred; no working withdrawal action or fictitious payout history is added.

The examples of 40 chat messages = ₹1.00 and 100 = ₹2.50 must mean **eligible paid messages**. Free messages and host replies earn zero. With one host and the daily free allowance fully used, 50 total outgoing messages contain 40 paid messages; 110 contain 100 paid messages.

## Central pricing and unit contract

Reuse immutable backend pricing versions and admin Commerce publication. Each version contains the packages, customer voice/video rates, block size of four messages, block diamond charge, daily free allowance, independent host voice/video paise rates, host chat paise per block, billing policy, rounding policy and effective time. Record provisional/final approval status and an audit reason.

Use integers throughout. INR uses paise; customer-facing quantities and new-policy credits/debits use whole diamonds. An internal compatibility scale may remain, but each new-policy diamond movement must be an exact multiple of that scale. With scale 300, Basic credits 60,000 subunits and Mega credits 10,500,000. Credits come from package quantities, never the rupee price. Do not change the global denominator to 1 as an isolated configuration edit.

Define explicit API units for whole diamonds, legacy residuals, reservations, chat block progress, service rates and INR earnings. Historical operation responses use their stored pricing version. Regenerate OpenAPI and clients from backend definitions. Mobile and admin display returned amounts and policies; neither owns a separate price table or percentage-based earning formula.

## Current code and required changes

| Area | Existing implementation | Planned change |
|---|---|---|
| Pricing | [Commerce controller](../../apps/backend/src/modules/wallet/api/admin/commerce.controller.ts) requires exact per-second rates and caps package credits at 5,000,000 subunits | Add policy-aware validation, whole-diamond checks and exact value checks. Permit the selected Premium/Ultimate equality; reject worsening value. Raise the credit cap safely for Ultimate/Mega if retaining scale 300. Keep financial capabilities. |
| Persistence | [Initial migration](../../apps/backend/prisma/migrations/202612040001_wallet_billing/migration.sql), subsequent migrations and [schema](../../apps/backend/prisma/schema.prisma) | Add migrations for policy snapshots, accrual remainders, block membership/holds and earning states. Do not edit applied migrations or immutable journals. |
| Recharge | [Wallet service](../../apps/backend/src/modules/wallet/application/wallet.service.ts) snapshots orders and credits captured purchases once | Credit the exact package quantity; retain verification and callback/webhook/reconciliation deduplication. Audit resumed-order presentation for historical denomination. No recharge host earnings. |
| Calls | [Usage billing](../../apps/backend/src/modules/wallet/application/usage-billing.service.ts) divides customer and host minute rates by 60 | Keep legacy handlers for old snapshots; add whole-diamond charging and cumulative rational host accrual. Update admission, reservations, cutoff, upgrades and final settlement together. |
| Chat | [Chat service](../../apps/backend/src/modules/chat/application/chat.service.ts) bills on send and separately acknowledges delivery | Allocate allowance/block/hold atomically; settle delivery-qualified blocks. Cumulative acknowledgements need durable batched processing beyond the existing 100-message event limit. |
| Host wallet | [Host earnings service](../../apps/backend/src/modules/wallet/application/host-earnings.service.ts) aggregates posted INR entries | Add pending/approved/reversed totals and history linked to consumed service. Only approved amounts become eligible for later withdrawal. |
| Mobile | [Diamond formatter](../../apps/mobile/lib/features/wallet/diamond_amount.dart), Store, chat models and wallet/call screens | Replace fractional new-policy balances and fixed-rupee-value copy. Show whole quantities, 10/60 call rates, allowance/block progress, holds and INR earnings. Preserve drafts, retry keys and deliberate return actions. |
| Admin and offers | [Commerce page](../../apps/admin/app/(workspace)/commerce/page.tsx) and [promotion service](../../apps/backend/src/modules/wallet/application/promotion.service.ts) | Fix paise/diamond labels and exact-per-second assumptions. Review package eligibility, defaults, thresholds and discount caps. Preserve issued quotes; do not introduce new promotions or bonuses. |

### Call accounting

The host rates 148/60 and 700/60 are not whole paise per second. Current bigint division would underpay, and current admin validation rejects these rates. Accumulate the exact numerator over consumed time. Post the difference from the previously settled cumulative amount using the agreed paise rounding rule. Preserve remainders across ticks and reconnect fragments; mode changes must not lose or duplicate value.

Calculate customer diamonds separately with the approved whole-diamond rule. Reserve enough for the next funded interval. Derive cutoff from funded service entitlement, including already paid time, rather than the old truncated per-second rate. Chat cannot spend call reservations. Unanswered or unconnected calls produce no debit or earnings. Other failed/interrupted-call outcomes follow the approved completion policy; they cannot create earnings for unconsumed service.

Retain consent, enabled channels, availability, server media evidence, sequence keys and atomic paired settlement. Verify actual two-device media and cutoff behavior; publication alone does not prove audible two-way consumption.

### Chat accounting

Lock customer/day allowance and wallet/block rows in a consistent order. Determine whether each successfully persisted outgoing customer message is free. Free messages do not enter paid blocks. Derive `Asia/Kolkata` dates on the database so reinstall, concurrent threads and additional devices cannot reset the ten-message allowance.

Under the selected completed-block policy, reserve funds before admitting paid messages and link each message to its block and pricing snapshot. Undelivered messages generate no host earnings. On four qualifying deliveries, atomically post one diamond debit and ₹0.10 host earning allocation, mark the block settled and release its hold. Use unique membership and settlement keys. A settlement failure rolls back debit and earning together. Blocks stay within one conversation and carry across days, so no cross-host allocation or daily release applies.

Do not reuse only the current per-message price field or compare funds with one quarter of a diamond. Expose progress and spendable funds explicitly. Preserve offline delivery, consent, anti-spam controls, account-scoped drafts and retry deduplication. Failed sends and retries must not consume another free slot or block position. Read and delivery acknowledgements of the same messages cannot settle twice.

### Separate ledgers and financial history

Reuse balanced append-only customer and host journals with unique operation keys. Purchases, consumption, refunds and adjustments each need traceable history. Show holds separately from posted debits. Refund allocation uses the original paid amount and purchased quantity; discounted packages make a universal rupee conversion invalid.

Represent pending/approved/reversed earnings through auditable state transitions and compensating journals. Failed calls, undelivered/free messages and recharges cannot create approved earnings. Every reversal references its original operation once. Add withdrawal/payout history without treating merchant collections as host payments.

The financial-accounting phase must define adjustment authorization, reversal allocation, withdrawal eligibility, payout history states and reconciliation. Reuse existing ledger and payout seams where valid. Do not expose a working withdrawal action until the separately deferred payout feature exists. Provider refunds, bank integration and disbursement execution remain outside this update; no synthetic history entry may claim that money moved.

## Delivery sequence

| Phase | Work | Exit condition |
|---|---|---|
| 1. Freeze policy | Apply the owner's Ultimate correction, resolve remaining policy details, recalculate tier economics and offer limits | Ultimate is ₹4,275 for 25,000 diamonds; all other supplied packages remain intact; Premium/Ultimate equality is explicit |
| 2. Contracts and migration | Add policy/block/earning state, integer API amounts and legacy migration tooling; update admin validation | Packages fit; old snapshots deserialize; dry-run balances, residuals, holds and journals reconcile |
| 3. Calls | Update whole-diamond charging, exact host accrual, funding, transitions and endings | Examples match; tick partitioning/reconnects cannot change totals; failures and cutoff preserve funds |
| 4. Chat | Add approved grouping/timing, daily allowance, delivery settlement, hold release and retries | Boundary, cross-device, midnight, undelivered and duplicate-acknowledgement cases pass |
| 5. App and earnings | Update Home, Store, profiles, Quick Match, chat, recovery, history, host earnings and admin from backend pricing | All entry points use shared server guards; credits match whole displayed quantities; pending/approved totals agree |
| 6. Financial accounting | Update pending/approved earnings, adjustment/reversal rules and truthful withdrawal/payout history contracts | Earnings and journals reconcile; duplicate operations cannot repeat financial entries; deferred transfer execution stays unavailable |
| 7. Rollout | Drain old usage, apply approved conversion if needed, publish in local/test, run device acceptance and update docs | No session loss, historical repricing or unresolved holds; exact artifact passes size gate; production/client approval remains respected |

Promotions exist in current source despite the earlier first-delivery exclusion. Deliberately migrate or pause new offer issuance during cutover. Preserve issued entitlements and captured-payment recovery. Do not silently apply old campaign settings to new package codes and prices.

## Migration and rollback

Before implementation, inspect actual backend pricing, wallet residuals, calls, unsettled chat, open orders and issued quotes. The local runbook records the verified pre-publication account and financial-state fingerprints. Back up financial state and produce a dry-run conversion report before migration. Use additive migrations; never reset wallets, uninstall the app or clear sessions.

Pending orders and quotes retain their original quantities and amounts. Drain old calls/blocks under their old policy, or retain a legacy handler until completion. Carry the existing daily free usage across publication so a mid-day price change does not grant another ten messages or retroactively rebill earlier sends.

The additive migration snapshots existing spending balances and reservations into legacy partitions without changing ledger totals. A late legacy purchase credits that partition. Every debit and reservation is checked against its own funding partition under the account lock. Exact legacy fractions remain visible alongside the new whole-diamond balance; no conversion or denominator change is performed.

For rollback, pause new paid operations, continue purchase recovery, drain/release reservations and select a compatible prior policy for future operations. Do not delete history, undo completed service to change versions or drop populated tables. Keep readers for unresolved old operations.

## Implementation acceptance

- Verify all twelve exact quantities/prices, integer credits and captured-payment amounts. Ultimate must charge 427,500 paise and credit exactly 25,000 diamonds. Exercise Basic/Ultimate/Mega checkout, Ultimate/Mega publication, duplicate capture and old-order recovery after publication.
- Assert that Ultimate is exactly ₹0.17100 per diamond and equals Premium. Reject worsening value; allow equality only for the selected Premium/Ultimate pair. Every other successive package must offer better value. Never obtain this rate by relabeling or rounding the original ₹4,299 price.
- Verify voice at 10/30/60 minutes: 100/300/600 customer diamonds and ₹14.80/₹44.40/₹88.80 host earnings. Verify video: 600/1,800/3,600 diamonds and ₹70/₹210/₹420.
- Test 0/1/59/60/61 seconds, tick partitioning, reconnects, mode transitions, failed media, insufficient funds and concurrent call/chat against the chosen rounding policy. Old calls retain old results.
- Test chat counts 10/11/13/14/17/18/22 under the chosen timing rule. Required totals: 10 free, 14 = 1 diamond, 18 = 2, 22 = 3. Check 40/100 eligible paid messages earn ₹1.00/₹2.50 independently of free messages.
- Test two devices, cross-host grouping, IST midnight, unfinished blocks, expiry, late delivery, read-before-delivery, acknowledgement ranges over 100 messages and duplicate/out-of-order events. Undelivered messages earn nothing.
- Prove paired rollback, unique operation keys, pending-to-approved transitions, authorized accounting reversals and journal/balance reconciliation in real PostgreSQL. Keep provider refund execution and payout execution deferred; history must not invent successful transfers.
- Update affected backend, contract, admin and Flutter tests. Use an isolated validation checkout if the twelve preserved unfinished files still block the full mobile gate.
- For later Android delivery, use `infra/scripts/voice-local.sh build-apk` and measure the exact shared ARM64 profile artifact with `tools/check-apk-size.py`. Maximum: **50,000,000 bytes**. Preserve signing, data and sessions. Check installed artifact and live backend responses before diagnosing stale screens.

## Planning verification

Source and package arithmetic were checked on 5 December 2026. The actual checkout is `bug-fixes` at `edeb8fb`; a fresh remote-head read confirmed `origin/dev` at the same commit. The historical `codex/razorpay-wallet` working-branch instruction is not the current checkout. No branch switch belongs to this plan.

Planning checks passed: `make check-docs check-terms`, `git diff --check`, an explicit offline link check of this new document, and exact comparison of all twelve packages and effective-price ratios. SHA-256 comparisons confirmed that all twelve pre-existing unfinished files remained unchanged.

The implementation adds versioned billing policies, exact host accrual, funding partitions, delivery-settled chat blocks and backend-driven UI metadata. Final local publication, artifact measurements and verification results are recorded in the local runbook. Physical two-device media/cutoff and native payment acceptance remain separate from automated verification.
