# Razorpay wallet integration plan

| Field | Detail |
|---|---|
| Status | Planning, 4 December 2026. Current rates are temporary development defaults and are expected to change after the pending client meeting; live commercial terms and production payment routing remain unconfirmed. |
| Purpose | Implement Razorpay collections for the user's diamond spending wallet, with reliable credits and purchase recovery. |
| Base | `origin/dev` at `20dfec4`, which includes merged chat PR #43. Working branch: `codex/razorpay-wallet`. |
| Related | [Development rates and economics](development-wallet-economics.md), [client questionnaire](wallet-commercial-questionnaire.md), [product requirements](../product/PRD.md), [launch scope](launch_phase.md), [backend architecture](../architecture/backend-and-portability.md), [API guidelines](../engineering/api-guidelines.md), [branch context](../engineering/branch-context.md). |

For the complete implementation across Home/profile/Quick Match/chat call controls, paid-call accounting, paid messaging, database tables and admin operations, start with the [paid wallet feature plan](paid-wallet-feature-plan.md). This document retains the detailed collection and purchase-recovery design.

## Scope and proposed first delivery

The owner requested Razorpay integration for user wallet recharges. Build one-time purchases of approved diamond bundles first, using Razorpay test mode. Reuse the existing Store, Payment Result and Transactions screens. A successful delivery must prove that a captured payment credits the correct account exactly once, including when the app closes or notifications arrive late.

Payouts are excluded: no RazorpayX, bank beneficiaries, withdrawals, host financial KYC or disbursement workflow. Refunds of customer purchases remain part of payment correctness; they are separate from host payouts.

Subscriptions, recurring mandates, automatic low-balance recharges, referrals, spin rewards and promotion campaigns need explicit client scope decisions. A bundle labelled `vip` does not establish membership benefits or recurring billing. The proposed first delivery has no automatic charges.

The owner subsequently requested development prices for voice/video, ten free daily messages followed by paid chat, and host earning calculations. [Development wallet economics](development-wallet-economics.md) defines those defaults and supersedes older provisional rates for development. Paid-consumption implementation and host earning accrual are separate from payout execution. Existing calls and chat remain non-billable test flows until that paid path is implemented and tested. A public real-money launch also needs an approved, usable service for purchased diamonds; test checkout completion alone does not satisfy that condition.

The owner expects small but important pricing changes after meeting the client. Keep commercial values in one versioned backend configuration when implementing, and derive displayed quotes from it. Follow the [client meeting update checklist](development-wallet-economics.md#after-the-client-meeting) to revise prices, host earnings, package credits and margin calculations without changing historical transactions.

## Current implementation and reuse

Verified against the fetched base on 4 December 2026:

| Area | Current behavior | Integration consequence |
|---|---|---|
| [Wallet controller](../../apps/backend/src/modules/wallet/api/wallet.controller.ts) and [module](../../apps/backend/src/modules/wallet/wallet.module.ts) | The only live wallet endpoint is authenticated `GET /wallet/offer`, returning `offer: null`. | Implement catalog, balance, orders, verification and history. Existing filenames do not prove implementation. |
| [Database schema](../../apps/backend/prisma/schema.prisma) | No wallet, bundle, purchase, ledger, promotion or webhook models exist. | Add the wallet and payment persistence foundation. |
| [Ledger directory](../../apps/backend/src/modules/ledger/ledger.module.ts) | Ledger service, domain and jobs are empty scaffolds. | Implement atomic balance changes and an append-only journal before crediting diamonds. |
| [Gateway handler](../../apps/backend/src/modules/wallet/application/handle-gateway-webhook.use-case.ts) | Gateway verification, reconciliation, receipts, bundle administration and promotion handlers are empty. | Implement the required path; do not treat the scaffolds as working services. |
| [Store repository](../../apps/mobile/lib/features/wallet/store/data/store_repository.dart) | Integer minor-unit prices and bundle models exist. `/wallet/store` has no backend. `StorePurchasesUnavailable` always fails. | Reuse models and the `StorePurchases` seam; replace the unavailable checkout implementation. |
| [Store screen](../../apps/mobile/lib/features/wallet/store/store_screen.dart) | Purchase completion opens screen 48 and refreshes the store and shell. | Keep navigation; also recover orders outside the screen lifecycle. |
| [Payment result](../../apps/mobile/lib/features/wallet/payment_result/data/payment_order_repository.dart) | Only `SUCCEEDED`, `PENDING` and `FAILED` are modeled. Existing controller polls every 5 seconds for 2 minutes. | Distinguish checkout dismissal from confirmed payment failure. Add refund presentation through an agreed contract. |
| [Transactions repository](../../apps/mobile/lib/features/wallet/transactions/data/transactions_repository.dart) | History, details and receipt exports expect APIs that do not exist. Models assume receipt IDs even for unfinished payments. | Align contracts and make receipts available only when issued. |
| [Shell](../../apps/backend/src/modules/users/api/shell.controller.ts) and [discovery](../../apps/backend/src/modules/discovery/application/list-hosts.use-case.ts) | User balances are hardcoded to zero. | Read the same authoritative wallet balance across these responses. Keep host earnings separate. |
| [OpenAPI](../../packages/contracts/openapi.yaml) | Only the wallet offer route exists. Older endpoint documentation and mobile requests disagree. | Agree one implemented API shape and regenerate the contract and Dart client together. |
| [Bootstrap](../../apps/backend/src/bootstrap.ts) and [public route list](../../apps/backend/src/platform/auth/public-routes.ts) | No raw webhook body capture or wallet webhook exception exists. | Verify exact request bytes; permit only the signed provider webhook without mobile JWT headers. |
| [Worker registration](../../apps/backend/src/worker.module.ts) | No wallet worker exists. Generic webhook, idempotency and outbox helpers are empty. | Reuse working PostgreSQL job patterns, with durable payment-specific recovery. |

Existing wallet mobile tests use fake responses and fake checkout. There is no backend wallet or ledger test suite. Neither Razorpay nor an app-store purchase SDK is installed.

## Product and payment routing decisions

The PRD currently specifies store billing for launch diamonds and leaves gateway payments subject to review. Its recharge prices and bonus percentages are explicitly placeholders. This request authorizes planning Razorpay integration; it does not supply approved prices or resolve production storefront eligibility.

For Play-distributed apps, digital goods and virtual currency generally fall under Google Play billing, with exceptions and enrolled alternative-billing programs. Google's policy also describes an exception for qualifying one-to-one services that cannot be replayed. Apple permits external payment for qualifying real-time services between two individuals. **Our assessment:** Dilki's calls may be relevant to those exceptions, but a common diamond balance also intended for stored chat, gifts or membership cannot be assumed to qualify. Decide the actual products, distribution channels and territories before enabling production checkout. See [Google Payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en), [Google one-to-one service guidance](https://support.google.com/googleplay/android-developer/answer/10281818?hl=en) and [Apple guideline 3.1.3(d)](https://developer.apple.com/app-store/review/guidelines/#business).

Use the [client questionnaire](wallet-commercial-questionnaire.md) to settle these decisions. Test keys allow provider integration work; live activation additionally needs the merchant account, approved commercial terms and a permitted distribution route. If a storefront requires a different purchase route, gate Razorpay appropriately rather than replacing that route globally.

## Proposed purchase flow

Razorpay documents server-created orders, server-side Checkout signature verification, delivery after capture, and webhook/API confirmation. It requires the server's stored order ID when checking the Checkout signature. See [Flutter integration steps](https://razorpay.com/docs/payments/payment-gateway/flutter-integration/standard/integration-steps/).

1. The signed-in user loads the server catalog. The server returns active bundles, payable price, currency, base diamonds, bonus diamonds and relevant terms. Historical example prices are never seeded as approved live prices.
2. The app submits a bundle ID, any supported promotion reference and an `Idempotency-Key`. The server checks account eligibility and computes the final purchase. It never trusts a client-supplied price or diamond quantity.
3. Persist a local purchase intent before calling Razorpay. Snapshot the catalog version, price, tax treatment, base diamonds, bonus, eligible offer and terms. Associate it with the user and environment.
4. Create the Razorpay Order from the backend and save its mapping. Perform provider HTTP calls outside transactions that hold database locks. Only return the public key ID, provider order ID, amount, currency and permitted customer-prefill data to the app. Disable partial payments for a single bundle. Handle an uncertain create response through recovery; do not blindly create another order after a timeout.
5. Flutter opens Razorpay Checkout through the existing purchase seam. Prevent repeated taps while the same attempt is opening. A dismissal changes the local UI; it does not prove that a bank payment failed.
6. The app submits the payment ID and signature to the backend against its internal order ID. The server checks ownership, environment, signature, provider-order mapping, exact amount, currency and payment capture state. An authorized payment awaiting capture stays pending.
7. A single transactional fulfillment operation locks the affected purchase and wallet, inserts the balanced diamond journal, changes the cached balance, records fulfillment and consumes any promotion entitlement. Database uniqueness prevents repeated fulfillment. A second captured payment unexpectedly linked to an already fulfilled purchase goes to review/refund handling instead of receiving an unexplained extra credit.
8. The callback verifier, webhook worker and reconciliation job all invoke that same fulfillment operation. The result screen shows success only when the server confirms the credit committed. A pending purchase remains visible and recoverable after restart, logout/login or device change on the same account.
9. Refresh wallet, shell and discovery balances from the same source. Recover through authenticated reads even when push or realtime delivery fails. Reuse payment notification preferences if resolution notifications are included.
10. Expose authorized order history, diamond journal history and receipts. Reconciliation detects captured-but-uncredited orders, missing provider mappings and balance/journal differences. Alert an operator with internal and provider IDs.

## Persistence and invariants

Use additive PostgreSQL migrations. Existing accounts acquire a spending wallet without rewriting profiles, sessions, calls or chat records. Use integer diamond subunits and integer minor units for money; INR values use paise. The selected denomination is 300 subunits per displayed diamond, with one subunit representing one paise of purchase value; voice/video show one/three diamonds per minute while charging ₹3/₹9. See [development rates and exact accounting](development-wallet-economics.md#display-units-and-exact-accounting). Follow the repository's `bigint` money rule and define safe JSON serialization rather than converting arbitrary database values to JavaScript numbers.

Proposed minimum records:

- **Catalog:** stable bundle ID, version, activation dates, currency, price, base diamonds, explicit bonus quantity and display order. Preserve old versions used by purchases.
- **Wallet:** user-owned spending balance in integer subunits and revision, with row locking for changes. Separate purchased and promotional value whenever expiry, refund eligibility or spending rules differ.
- **Purchase and payment attempt:** immutable purchase snapshot, account/environment, request hash and idempotency key, local state, provider order/payment IDs, provider observations and fulfillment reference. Track individual failed payment attempts without failing an order that later succeeds.
- **Diamond journal and lines:** immutable, balanced entries for each diamond movement, denominated in integer diamond subunits. Store money/tax/provider references separately; never balance INR ledger entries against diamond ledger entries. Use compensating journals for reversals. Do not lock a shared platform running-balance row for every purchase.
- **Webhook inbox:** provider event ID, account/environment, payload digest, necessary retained evidence, processing state, attempts and last error. Apply a documented retention policy and redact payment/customer data in logs.
- **Refund and reversal:** provider refund ID, requested/processed amount, diamond/bonus allocation, status, journal references and operator audit. Support cumulative partial refunds without exceeding the original amount or reversing the same diamonds twice.

Enforce unique provider order mappings, provider payment claims, event IDs and fulfillment references within their merchant/environment context. Scope request idempotency to the actor and operation, store a body hash, and reject reuse with different inputs. Keep financially relevant deduplication records long enough to survive late notifications.

Follow the existing architecture's database protections: deferred journal-balancing constraints, no application-role updates/deletes of posted journal rows, explicit wallet row locks and bounded retries for deadlocks or serialization failures. If completion notifications ship, record their durable delivery work in the same transaction as fulfillment. Test these invariants against real PostgreSQL 18 rather than an in-memory substitute.

Catalog changes cannot change an existing purchase. Concurrent first-purchase offers must not both receive a once-only benefit. If offers ship, reserve eligibility or atomically claim it with deterministic handling for another already-paid order; never reduce promised diamonds after taking payment. No client or admin action directly edits the cached balance without a journal.

## API and mobile changes

Agree the contract before implementing responses. Generate OpenAPI and Dart output from the existing controller/DTO tooling using `pnpm --filter @dilki/backend contract`; do not hand-edit generated files.

| Proposed API | Purpose |
|---|---|
| `GET /v1/wallet/store` | Match the existing mobile catalog seam; return real balance and active bundles. Reconcile the older `/wallet/bundles` design without adding unnecessary duplicate endpoints. |
| `GET /v1/wallet` | Return the spending balance and its revision where a separate wallet read is useful. |
| `POST /v1/wallet/orders` | Create or recover an idempotent bundle purchase and server-created provider order. |
| `POST /v1/wallet/orders/:id/verify` | Verify Checkout evidence and return the server's fulfillment state. |
| `GET /v1/wallet/orders/:id` and `GET /v1/wallet/orders` | Recover one purchase and list the caller's purchases. |
| Transaction and receipt endpoints | Implement the existing screens' agreed contract; distinguish paid purchase receipts from diamond movement history. |
| `POST /v1/webhooks/razorpay` | Receive signed provider events, persist them durably and process them idempotently. |

These are proposed paths, not existing endpoints. Require authenticated ownership on all customer order, history and receipt reads. Enforce server-side role and account-status checks. Define read-only financial-history access for suspended or deleting accounts without permitting new purchases. Limit request rates and outstanding attempts.

Represent payment collection, diamond fulfillment and refund state separately. A provider capture may precede a successful credit transaction; show processing and retry fulfillment. A failed Checkout attempt must not overwrite a later capture. Refunded and partially refunded orders need history labels beyond the existing three result states. Unpaid attempts do not have issued tax invoices.

Persist only the internal pending-order references needed for recovery, scoped to the account. A purchase initiated by account A must never credit whichever account is signed in when Checkout returns. Preserve the underlying call if checkout is opened during a test call. In-call paid top-ups and low-balance billing remain dependent on the separate paid-consumption feature.

## Webhooks and recovery

Verify `X-Razorpay-Signature` against the unmodified raw request body using the webhook secret, which is separate from the API key secret. Deduplicate `x-razorpay-event-id`; events can repeat and arrive out of order. See [Razorpay webhook validation](https://razorpay.com/docs/webhooks/validate-test/).

Add route-specific raw-body handling and the narrow public-route exception required by the current guards. Retain signature validation on that route. Persist an accepted event before acknowledging it; if persistence fails, return a retryable failure. Process durable inbox work through the existing worker process with retries, claim/lease handling and operator visibility.

Handle captured payments and paid orders through the shared fulfillment operation. Observe failed attempts, authorizations, refunds and relevant dispute events. Do not treat a payment failure event as final evidence that every attempt on the order failed. Do not let older events undo newer confirmed states. Preserve event-secret version handling for legitimate retries after rotation.

Reconcile pending and unknown orders through authenticated Razorpay API reads with bounded backoff. Alert when a purchase remains unresolved past the approved threshold. An expired app quote does not justify ignoring money captured later; apply the approved credit-or-refund policy. Refunds arriving before their corresponding purchase-credit event must prevent a later incorrect credit.

## Refunds and finance operations

Customer refunds remain in scope even though payouts are excluded. Razorpay supports full and partial refunds of captured payments and provides pending, processed and failed states. Track actual provider status rather than promising completion when a refund request is accepted. See [Razorpay refunds](https://razorpay.com/docs/payments/refunds/).

For the first delivery, an audited operator procedure may initiate refunds in the Razorpay Dashboard. The application must still ingest/reconcile those refunds and prevent double reversals. A custom refund administration screen is a separate scope choice. Before introducing paid spending, settle reservation and recovery behavior when purchased diamonds have already been consumed or transferred into another product benefit.

The client and accountant must supply tax treatment, invoice issuer/content, credit-note requirements and rounding rules. Track gross payment, taxes, provider fees and settlement evidence separately. Merchant settlement reporting is collection reconciliation; it does not introduce host payouts. Do not equate a captured payment with settlement to the merchant bank.

## Delivery sequence

1. **Commercial and channel decisions:** collect questionnaire answers, approve at least the test catalog structure, decide launch providers/platforms and identify finance/support owners. Confirm the separate work needed to make diamonds usable.
2. **Contract and persistence:** define states and API examples, add additive migrations and implement wallet/journal invariants. Prove concurrent credits and reversals before connecting a provider.
3. **Razorpay test backend:** implement order creation, capture verification, signed webhook inbox, one fulfillment operation and reconciliation. Install only the provider dependency required by the chosen approach.
4. **Mobile checkout and recovery:** wire the existing screens, account-scoped pending orders, authoritative balances, cancellation, failure, pending and history states. Keep unapproved offers and subscription controls hidden.
5. **Operational completion:** prove refund recovery, finance exports/receipt behavior required at launch, alerts, support lookup and a switch that stops new orders while continuing webhooks, reconciliation and refunds.
6. **Acceptance and permitted release:** run the checks below. Test mode can finish before live merchant activation; real charges require approved prices, policies, route and available paid benefits.

If recurring membership is selected, estimate a separate extension after the initial recharge contract. It needs subscription and mandate state, renewal invoices, benefits/entitlements, failed-renewal behavior and cancellation. Credit each paid billing cycle once; mandate authorization alone must not grant a paid cycle. [Razorpay Subscriptions](https://razorpay.com/docs/payments/subscriptions/) manages scheduled recurring collections; a one-time recharge order does not create that lifecycle.

## Acceptance checks for implementation

- Verify a captured test payment credits exactly the snapshotted base and bonus diamonds once. Authorized, failed, unsigned, mismatched-amount and wrong-environment payments never credit.
- Race callback verification, duplicate webhooks and reconciliation against the same purchase. Restart the API/worker between provider capture and journal commit. Verify eventual single fulfillment.
- Test dropped callbacks, checkout dismissal followed by capture, app termination, account switching, stale catalog versions, uncertain provider order creation and late captures.
- Reject cross-user verification/history reads, replayed payment IDs, reused idempotency keys with different bodies, tampered signatures and arbitrary frontend prices.
- Test full/partial refunds, duplicate refund events, failed refunds, refund-before-credit events and the approved insufficient-balance policy. Reconcile wallet totals against journals.
- If offers ship, race two first recharges and exercise global budgets, expiry, stacking, rounding, failed payments and refund-related eligibility.
- Test catalog, balance, order history, pending recovery, receipts, error recovery and supported translations. Existing mobile fake tests do not substitute for backend database and provider tests.
- Preserve calling/chat test behavior, account sessions and unrelated local work. Use a clean validation checkout when the 12 known unfinished files would contaminate results.
- After SDK/native dependency changes, verify supported-device install/startup and affected media behavior. Use `infra/scripts/voice-local.sh build-apk` for the shared profile ARM64 APK and `python3 tools/check-apk-size.py .local/voice/dilki-voice-dev.apk --max-mb 50`. The exact shared artifact must not exceed **50,000,000 bytes**. Production signing remains a separate release requirement.

## Planning verification

Fetched `origin`, fast-forwarded local `dev`, ran `git pull --ff-only origin dev`, and created `codex/razorpay-wallet` from `20dfec4`. SHA-256 checks preserved all 12 pre-existing unfinished files byte-for-byte. This work changes documentation only. No provider keys were requested or used, no payment was created, no live backend was probed, and no application build or device installation was performed. Documentation check results are recorded in the task handoff.
