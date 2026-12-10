# TEST payouts and financial KYC

This implements the [approved RazorpayX plan](../planning/razorpayx-payouts-kyc-plan.md). Synthetic simulation and RazorpayX TEST mode are available only in local/test environments. There is no live payout mode; the collection gateway also continues to reject live keys. TEST earnings never become LIVE balances.

## PR 54 review fixes

The review fixes keep an existing provider payout's status, settlement timestamp and funds unchanged when a provider status read fails. Mismatched provider evidence still requires manual review; an already completed payout keeps its settlement and records the mismatch flag. Automatic withdrawal polling excludes `REVIEW`; a signed webhook or the restricted operator reconcile API can resolve those records. Unknown creates still retain their original request key and reservation, and completed payouts continue their scheduled reversal checks.

KYC rejection remains possible for a matching pending, failed or review-state beneficiary; approval still requires a ready beneficiary. Resubmitting rejected identity or payout details leaves the old beneficiary revision mismatched until corrected details are confirmed with OTP. Returning from setup without saving therefore continues to offer payout setup rather than trapping the host in document capture. An unclear-document rejection retains the existing destination and requests a fresh document. Failed-beneficiary and required-correction edits bypass the old edit timer; a replacement still receives the normal withdrawal cooldown and requires approval.

Provider-mode changes cannot submit a simulated fund account to RazorpayX TEST or reuse its simulated contact. Withdrawal options and acceptance reject the incompatible destination before reserving money or starting a new 24-hour timer. Replacing it creates a new destination version under the selected provider with OTP and new KYC approval. Drain or reconcile existing accepted withdrawals before changing provider configuration.

Payout-method recovery asks for fresh proof against the original live intent and idempotency key after an uncertain or invalid-proof response. Cancelling that OTP prompt retains durable recovery metadata. Only a confirmed saved method or typed definitive absence clears the attempt. KYC action responses now return their actual next action, and both mobile submission paths accept the documented action enum. Wallet balance, payout options and KYC are read within one repeatable-read snapshot.

The financial KYC/payout review interface in `apps/admin` remains intentionally deferred. Restricted backend review APIs and capability provisioning are implemented; this follow-up does not expand the admin product UI. Live payments, tax deductions, runtime configuration, stored data and the twelve unfinished files remain unchanged. No APK is rebuilt or installed for this PR-only follow-up; the earlier APK below predates these fixes.

Ten review regression cases fail on the original implementation. The corrected implementation passes all eleven new backend regression cases, including mismatched provider evidence, within the complete **468-test** backend suite. The focused mobile recovery/KYC suite passes 69 tests; the complete mobile gate passes **2,021 tests** with **436 missing-reference visual skips**, plus localization, analysis and content checks. Contract regeneration is deterministic; the generated OpenAPI action enum and both mobile parsers agree. Repository checks and the production dependency audit pass. All twelve unfinished paths, runtime configuration and the prior published APK retain their original hashes.

## Approved KYC status redesign — 10 December 2026

The owner approved the three-state visual preview before implementation. KYC now uses a compact centered Identity, Bank / UPI and Review tracker and a single frosted status card containing its history. The separate timeline and development banner are removed from this screen. The approved state reuses the shared animated green `SuccessMark`; its action returns to Earnings without starting a withdrawal. A rejection shows the localized reviewer reason code and the existing document or details correction action. Private audit notes are not exposed as public reviewer text.

While the visible screen is in review, it reads status every 15 seconds, pauses in the background or behind another route, and refreshes on resume. The controller retains account ownership, request coalescing and stale-response guards. Polling stops after a terminal state. Existing timestamps come from server events; current-state labels do not invent submission or decision times.

All five supported languages use localized status and action copy. Rendered checks cover all three states, 390 dp reference sizing, 320 dp with enlarged text, the integrated history, centered tracker, visible actions and existing green success animation. Screen tests cover approval refresh, terminal polling stop, background/resume and returning to Earnings. Financial approval, OTP, minimum, cooldown, disabled live providers and zero deductions remain unchanged. APK and installation evidence follows in the size budget.

The handoff passed 84 focused checks, the isolated full mobile gate (2,020 passing tests, 436 missing-reference visual skips), all 456 backend tests, the admin build, dependency audit and repository gates. The **49,990,487-byte** profile ARM64 APK is installed on the emulator with matching installed/download hashes. Native inspection shows the existing in-review record with the integrated history and no test banner. Encrypted login storage, the original install timestamp, runtime configuration and all twelve unfinished paths remain intact. See the [size and artifact record](mobile-size-budget.md#approved-kyc-status-redesign--10-december-2026).

## Host rules and money

| Rule | Behavior |
|---|---|
| Amount | Integer INR paise throughout; minimum ₹100 (`10000` paise). Diamond withdrawal bodies are rejected. |
| Frequency | One accepted withdrawal per rolling 24 hours, measured from the reservation transaction's `accepted_at`. Midnight does not reset it. |
| Retry/failure | Replaying an accepted key never restarts the timer. Rejection before acceptance does not start it. Later provider failure or reversal does not shorten or extend it. |
| Eligibility | Active, fully onboarded HOST, current required consent, acknowledged warnings, approved financial KYC and the matching approved beneficiary version. Video approval alone is insufficient. |
| Proof | OTP binds the account, session, device, purpose and immutable intent. Beneficiary changes, withdrawals and deletion use separate purposes. |
| Reservation | Only settled, available TEST earnings can be reserved. Unknown provider outcomes retain the hold. Completion debits once; reversal restores once. |
| Development policy | Version 1 limits each withdrawal to ₹10,000 and daily accepted amounts to ₹20,000. Host deductions are zero. These limits and the seven-day replacement cooldown are TEST fixtures, not approved live policy. |

The INR wallet exposes setup, KYC, withdrawals and history. Exact two-decimal input and Max observe the server's policy. The server returns its clock and next eligible time. Recovery remains accessible when new withdrawals are blocked by KYC, balance or eligibility.

### Approved deduction boundary — 10 December 2026

The owner confirmed the ₹100 minimum, one accepted withdrawal per rolling 24 hours, approved financial KYC and withdrawal OTP. Confirmation shows the immutable withdrawal amount, platform fee, TDS, GST, net amount and masked destination in all five supported languages. Host fees, TDS and GST are zero; the mobile contract rejects unexpected nonzero fees or withholding. The tax-review note describes deductions as disabled, not a tax exemption.

Do not set a TDS rate from an app/Aadhaar mobile-number match. Any identity discrepancy requires verification or manual review. The current manual TEST review does not claim Aadhaar-linked mobile verification, provider PAN validation or automated bank ownership checks.

Tax deductions and live payments remain disabled until written CA confirmation and a separate owner-approved activation change. That review must establish payment classification, applicable TDS rates and thresholds, tax base, deduction timing, GST responsibilities, certificates and reversal treatment. Prevent deductions twice when earnings were already taxed at credit. RazorpayX fees and GST on those fees remain separate business costs; do not treat provider GST as 18% of the host's withdrawal. No tax-rate setting, live mode, migration, runtime configuration or financial balance changes are introduced here.

Validation passed 60 focused payout tests, all 476 backend tests and the full isolated mobile gate with 1,984 passing tests and 436 missing-reference visual skips. Localization, analysis, content and repository checks passed. The five-language summary fits a 320 dp screen with enlarged text. All twelve unfinished paths remain byte-for-byte preserved and excluded from the isolated candidate. The subsequent owner-requested APK handoff is recorded below.

### Payout breakdown emulator handoff — 10 December 2026

The owner requested an APK and emulator update for the breakdown. The required build helper produced a fresh profile ARM64 APK of **49,971,795 bytes**, package `in.dilki.mobile.dev`, code `2001`. The independent size gate passed. Published, installed-base and LAN-download SHA-256 hashes match `5e3ce49ab2940a7a488ea0b2e174baf9fc9af0eac5101120cc4fee75bc24ded5`; fresh AOT ID is `fa292fd0779d340322eabed66d20d86f`.

An update install and fresh launch preserved encrypted login-storage hashes, the original first-install timestamp and the existing signed-in host. The emulator is open on Earnings with ₹291.22 available. Its financial KYC/payout setup is incomplete, so confirmation and its new breakdown remain gated until approved setup. No role, balance, beneficiary, KYC approval or eligibility was changed to display a preview, and no OTP or withdrawal was requested. Native breakdown inspection on this account remains pending that setup.

Zero calls were active before installation. The live local API returned healthy liveness/readiness, with the TEST policy at ₹100 minimum, 86400-second interval and zero fee/withholding. Payout mode remains simulation; live keys are absent. Private runtime settings and all twelve unfinished paths remain unchanged. Provider acceptance still requires RazorpayX TEST access; no live payments were enabled.

## Approved Earnings screen redesign — 10 December 2026

The earlier payout-breakdown update changed withdrawal confirmation but did not implement the owner-approved Earnings preview. The owner then explicitly requested that reference layout. The INR Earnings screen now uses a prominent available-to-withdraw card with the signed-in host's profile photo, wallet illustration, minimum/interval rule and one primary action. Identity verification and payout-account rows sit below it. A separate period-earnings card contains the date filter and lifetime total, followed by the three earning metrics, compact activity and one withdrawal-history entry. The existing language pill opens the shared language sheet; all new copy is translated into English, Hindi, Kannada, Tamil and Telugu.

The primary action is Complete KYC for incomplete verification, View KYC status during review and Withdraw only after approval. Withdrawal remains disabled when offline, below the minimum, without a payout account or blocked by the server, including the rolling 24-hour cooldown. No balances or approvals are fabricated. Profile images, exact rupee values, period filtering, pagination, retry/offline behavior, account isolation and the five-tab shell reuse existing data and components. The large test-mode banner and duplicate text links are removed from this Earnings canvas; provider/test restrictions and the withdrawal confirmation's zero-deduction contract are unchanged. Withdrawal history retains a header action to recover the original withdrawal attempt, including while offline, below minimum or KYC-blocked. This keeps recovery available without adding another Earnings action.

The screen adapts to 320 dp and enlarged text in all five languages. Native build/installation evidence is recorded in the size budget after validation. No tax deduction, live payment, schema, backend setting or unfinished-file change is included.

The owner then reported the compact Complete KYC label sitting too low. The shared button retained its 56 dp text baseline when rendered at 42 dp. The height-aware baseline now follows the button centre, including its icon and progress-label placement, while retaining the existing default-height baseline. A raster test using the bundled font reproduced an 8.33 dp vertical offset before the fix and verifies optical centring at 42 and 56 dp after it. The rendered button was inspected before rebuilding; earnings, recovery and auth-layout regression checks passed.

## Beneficiaries and private KYC

Bank setup takes holder name, account number and IFSC, plus PAN for financial KYC. Provider-compatible field checks run before OTP. PAN is encrypted in the identity record; destination details are separately encrypted. Host responses return masks only. Known host Contacts are reused for replacement beneficiary versions. A replacement cannot redirect an accepted withdrawal.

IMPS and NEFT appear when enabled by `RAZORPAYX_BANK_MODES`. UPI requires explicit `RAZORPAYX_UPI_ENABLED=true` and confirmed merchant capability. RTGS remains unavailable because the current TEST ceiling is below its bank minimum. Unsupported PayPal, wallet, card and gift-card products are not offered as cash withdrawals. Confirm the actual account product, modes and operating constraints during setup. [Provider payout modes](https://razorpay.com/docs/x/payouts/).

Financial KYC follows `DRAFT → IN_REVIEW → VERIFIED/REJECTED`. An owned, completed document must match the current draft. Reviewers approve the identity, private document and beneficiary version with an immutable reason. Approval is explicitly `MANUAL_TEST`; no automatic PAN, bank ownership or penny-drop verification is claimed. Stable public rejection codes are separate from private reviewer explanations.

JPEG/PNG documents use private quarantine and `kyc/<asset-id>.webp` keys. Processing validates size, MIME, checksum and malware, strips metadata and preserves the whole document. It does not apply avatar cropping, face processing or public moderation. No public URL is issued. Authenticated, capable reviewers receive audited bytes with `private, no-store` caching.

The TEST retention fixture expires unattached documents after 24 hours, and abandoned drafts, superseded versions and rejected documents after seven days. Current submitted/verified documents remain until account deletion. Cleanup is durable and retries partial storage failures while preserving audit links and hashes. This is not a live retention policy.

## First account setup

Implementation validation left actual environment files, running databases, account sessions and the published APK unchanged. The later owner-requested local emulator setup is recorded below. Example configuration defaults to disabled admission/dispatch.

1. Obtain RazorpayX access and confirm the business/bank product, payout modes and separately enabled verification services. The owner currently has no account or TEST credentials. Do not activate live payments as part of this task.
2. Select provider TEST mode. Obtain a TEST key/secret, correct source-account identifier and merchant account ID. Configure required egress IP allowlisting and dummy balance. [TEST setup](https://razorpay.com/docs/x/dashboard/test-mode/), [API keys](https://razorpay.com/docs/x/dashboard/api-keys/).
3. Privately configure a distinct `PAYOUTS_DATA_KEY`, explicit host UUIDs in `PAYOUTS_ACCOUNT_IDS`, and the required `RAZORPAYX_*` values. Never commit or paste credentials. Retain the data key while encrypted records or reconciliation jobs exist.
4. Object storage requires a distinct private `R2_KYC_BUCKET`, separate from quarantine, avatar, verification and public buckets. Synthetic simulation can use the existing local private storage emulator.
5. Apply migrations using the migration role. Run API and worker from the same revision. Use `PAYOUTS_MODE=simulation` without provider access, or `razorpayx_test` only after TEST prerequisites are ready. Explicitly enable `PAYOUTS_DISPATCH_ENABLED` for selected local/test accounts. The existing test earnings wallet has separate `WALLET_ENABLED`/`WALLET_PAID_ACCOUNTS` controls.
6. Register `/v1/webhooks/razorpayx` with its dedicated `RAZORPAYX_WEBHOOK_SECRET` and correct merchant ID. The collection webhook secret is separate. Raw-body verification and encrypted event deduplication precede authoritative provider fetching. [Webhook verification](https://razorpay.com/docs/webhooks/validate-test/).
7. Use synthetic identities, PAN, bank/UPI details and images. Complete manual KYC, request ₹100 with OTP, and record provider/application evidence before extending admission.

The legal operator, support/grievance contacts, live deductions/tax policy and financial compliance remain separate activation requirements. Local legal samples are not production approval.

## Restricted review and recovery

Admin capabilities `kyc_review` and `payout_review` default to false. Use the existing migration-role maintenance command to install restricted grants and assign explicit capabilities:

```sh
pnpm --filter @dilki/backend admin:manage grant
pnpm --filter @dilki/backend admin:manage payouts reviewer@example.com kyc
# Capability alternatives: operations, both, off.
```

The `/admin/v1/payouts` API lists KYC, serves current private documents and records version-bound decisions. Operational endpoints list withdrawals, request reconciliation and advance known simulated objects. Simulation is forbidden for the RazorpayX TEST provider. No endpoint arbitrarily marks a real payout paid or releases an unknown hold.

Provisioning and payout creation record uncertainty before external I/O. Unknown Contact/Fund Account creation requires review before another create. Unknown payout creation never generates a replacement provider key. Reconcile the original reference through provider evidence or a redelivered signed webhook.

`PAYOUTS_DISPATCH_ENABLED=false` pauses new financial actions and dispatch while known provider transfers and signed webhook processing drain. Retain valid TEST read credentials, merchant/webhook settings and the data key. Provider calls have bounded timeouts and webhook retries are bounded; unresolved evidence remains in `REVIEW` with funds held. Do not erase identities or reset reservations to clear the dashboard.

Mobile financial recovery uses a separate account-scoped Keychain/Keystore namespace. It stores request/intent/quote metadata and a durable final-POST marker, never OTPs, proof tokens, PAN or bank details. It survives logout and refresh failure. Possibly dispatched requests retain their identity until an owned result or server-fenced absence is known. Undispatched abandoned preparations can be retired safely. Reinstallation or explicit data reset clears local metadata; server history remains authoritative.

Account erasure cancels provably unsent requests and removes identity/private documents while retaining financial evidence. Known completion or reversal can settle a frozen retained account without making it spendable or transferring claims to a reused phone number.

## Validation and external acceptance

Automated checks use disposable PostgreSQL databases, isolated Valkey namespaces, synthetic images and mocked provider HTTP. The populated upgrade check compares existing users, devices, sessions, refresh tokens, pricing, bundles, legal documents and ledger rows before/after migration. All twelve preserved unfinished files remain unchanged and are excluded from the clean validation checkout.

Validation on 10 December 2026 passed 476 backend tests with no skips, the full mobile gate with 1,942 passing tests and 436 normal missing-reference parity skips, the admin production build, every repository check and the production dependency audit. Independent regeneration produced identical OpenAPI and Dart transport files. The populated upgrade preserved all rows in the ten checked existing tables, including sessions and ledger balances/reservations. Original and clean-candidate feature files matched byte-for-byte, and all twelve unfinished paths retained their original hashes.

External RazorpayX acceptance awaits the account and TEST credentials. It must prove source-account/egress setup, synthetic Contact/Fund Account, dummy balance, exact-paise payout, authenticated webhook, authoritative fetch and matching holds, journals and history. Fixture state advancement does not prove bank settlement. Physical-device camera, OTP and restart acceptance remain separate.

Shared builds must follow [the mobile size rules](../../rules.md), remain below 50,000,000 bytes and preserve sessions. Live activation requires a separate instruction and review.

## Local emulator handoff — 10 December 2026

At the owner's request, the current code was built and installed on the existing `Pixel_10_Pro_XL` ARM64 emulator without clearing storage. The 49,714,538-byte profile APK passed freshness and size checks; its installed SHA-256 matches the published artifact. The signed-in Shree Ram caller account and original first-install timestamp remain intact. The owner must sign in as a host to inspect host earnings, beneficiary setup, financial KYC and withdrawals.

A private PostgreSQL 18 custom-format dump and configuration backup preceded local migration. The pending review-safety, non-payout completion and TEST payout migrations applied successfully. Immediate before/after hashes and row counts matched for all ten checked existing account, session, pricing, legal and ledger tables. No role, balance or KYC approval was manufactured for this handoff.

The local API and matching worker now run with `PAYOUTS_MODE=simulation` and explicit admission for the existing Nidhi M, Sonu M and Shreya M TEST hosts. IMPS/NEFT simulation is enabled; UPI remains disabled pending confirmed provider capability. The private encryption key is retained in ignored local configuration. The existing SMS provider, calling flags and account sessions were preserved. Live collections and live payouts remain disabled. Synthetic provider state does not establish RazorpayX or bank settlement acceptance.
