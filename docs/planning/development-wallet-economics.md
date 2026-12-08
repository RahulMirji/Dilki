# Development wallet pricing and host earnings

| Field | Detail |
|---|---|
| Status | Temporary development defaults, 4 December 2026. Rates are expected to change after the pending client meeting. Final commercial values and tax/provider classification remain unconfirmed. |
| Purpose | Provide one consistent basis for diamond packages, voice/video usage, ten free daily messages, paid messages and host earnings. |
| Scope | Economic rules and calculations for development. This document does not implement billing or move funds. Host payouts remain excluded. |
| Related | [Razorpay integration plan](razorpay-wallet-integration-plan.md), [client questionnaire](wallet-commercial-questionnaire.md), [product requirements](../product/PRD.md), [backend architecture](../architecture/backend-and-portability.md). |

The [paid wallet feature plan](paid-wallet-feature-plan.md) maps these values into existing UI entry points, backend gates, database tables and delivery phases. Keep commercial numbers here and implementation coverage there.

> **Working MVP update, 5 December 2026:** The owner supplied a new locked twelve-package catalog, whole-diamond quantities, 10/60 diamonds per voice/video minute, one diamond per four paid messages and independent host earnings. The [MVP pricing and billing update plan](diamond-wallet-mvp-update-plan.md) records the requested replacement, policy decisions and migration sequence. The values below remain the dated development baseline; the new plan has not changed runtime pricing or historical balances.

> **Pricing review pending:** These rates are working values for development. The owner expects small but important changes after meeting the client. Voice/video prices, message pricing, host earnings, recharge packages and diamond conversion must remain editable. The Premium test bundle has a provisional ₹1 discount: ₹7,999 for 800,000 subunits. Use the [client meeting update checklist](#after-the-client-meeting) to revise all values; do not treat the current numbers or 40% host share as permanent commercial rules.

## After the client meeting

The client meeting has not yet supplied final prices. This document is the central reference for the development baseline and the subsequent agreed changes.

| Decision to revisit | Current development value |
|---|---|
| Displayed diamond value | One diamond = ₹3; 300 integer subunits per diamond |
| Voice charge | One diamond/minute, equivalent to ₹3/minute |
| Video charge | Three diamonds/minute, equivalent to ₹9/minute |
| Free outgoing messages | Ten per user per India calendar day, across all hosts |
| Paid message charge | Five paise per qualifying outgoing message |
| Host voice earnings | ₹1.20 per connected minute |
| Host video earnings | ₹3.60 per connected minute |
| Host paid-message earnings | Two paise per qualifying paid message |
| Host share | Currently equivalent to 40% of paid customer usage; subject to confirmation |
| Recharge packages | Twelve test packages in [the catalog below](#diamond-packages-for-development); prices and credited quantities remain provisional |
| Taxes, gateway and operating costs | Assumptions in [the economic inputs below](#why-these-prices); replace with confirmed treatment and measured costs |

After the meeting:

- [ ] Record the meeting date, confirmed values, who confirmed them and their effective date. Keep a dated record of the superseded baseline.
- [ ] Update the selected-rate table, host earnings and recharge catalog in this document. Confirm whether host earnings are fixed amounts or a percentage under the revised terms.
- [ ] Recalculate diamond quantities, per-second charges and rounding, paid-message deductions, host accruals, free-message subsidy and company contribution. Even a small price change can alter the current exact per-second arithmetic.
- [ ] When billing is implemented, update one centralized, versioned backend pricing configuration. Generate customer quotes and displayed rates from that configuration; do not scatter commercial constants through mobile screens, backend services or workers. This configuration is an implementation requirement, not an existing feature.
- [ ] Publish a new rate version for new quotes and new usage. Preserve in-progress purchase quotes, active-call rate snapshots, completed transactions and accrued host earnings.
- [ ] Treat a diamond-denomination change separately from a service-price change. Preserve underlying stored value and residual subunits; never silently revalue existing balances.
- [ ] Update dependent API examples, UI price labels and billing checks, then rerun the relevant calculations and implementation tests before applying the revised prices.

## Selected rates

The owner selected **one displayed diamond = ₹3 of customer purchase value**, with **one diamond per voice minute and three diamonds per video minute**. This changes the displayed denomination while preserving every rupee charge, host earning rate and company contribution below. Prices include an assumed sales GST allowance. There are no bundle discounts, extra diamonds, expiry, subscriptions or recurring charges in this development model.

| Paid service | Customer charge | Diamond charge | Gross host earnings | Company contribution after modeled costs |
|---|---|---|---|---|
| Voice, one connected minute | ₹3.00 | 1 | ₹1.20 | ₹0.971573 |
| Video, one connected minute | ₹9.00 | 3 | ₹3.60 | ₹2.914719 |
| One paid outgoing user text message | ₹0.05, or 5 paise | 1/60 | ₹0.02, or 2 paise | ₹0.016193, or about 1.6193 paise |

Host earnings equal 40% of the customer face value consumed, before any applicable deductions from the host. The company bears the modeled gateway and sales-tax allowances. The final column is an estimated contribution before free-message costs, fixed overhead, extraordinary refunds/chargebacks, future payout-processing costs and income tax. It is not measured net profit.

At these rates, 60 fully connected paid minutes accrue ₹72 for a voice host or ₹216 for a video host. Those are earnings per connected hour, not per hour of availability. One thousand paid user messages accrue ₹20 for the host. Five-paise messaging is therefore a small supplementary earning source; it cannot support substantial host compensation for long replies.

## Display units and exact accounting

Use integer **diamond subunits** in persistence: one subunit has one paise of customer purchase value, and **300 subunits = one displayed diamond**. This preserves the previous minor-unit arithmetic without floats. Host earnings remain integer INR paise in a separate ledger. A display conversion must never change a stored balance's underlying value.

- Voice costs five subunits per connected second, or one displayed diamond per minute.
- Video costs fifteen subunits per connected second, or three displayed diamonds per minute.
- A paid message costs five subunits, or 1/60 of a displayed diamond. Show **5 paise/message** after the free allowance; an optional explanation can say **60 paid messages per diamond**.
- A ₹300 recharge credits 30,000 subunits, displayed as exactly 100 diamonds. A ₹100 recharge credits 10,000 subunits, exactly 33⅓ diamonds.
- For a repeating decimal balance, show an approximation such as **≈33.33 diamonds** alongside the exact **₹100.00** purchase value in wallet details. Never silently discard the residual subunits, round a debit up to a whole displayed diamond or use the rounded label for spending eligibility.
- Future API amounts must state their units explicitly, such as integer `balance_subunits` with `subunits_per_diamond: 300`. Update the existing mobile integer-diamond assumptions and generated contracts together when implementing; a formatter change alone is insufficient.

One currency value must apply to both services. Displaying one diamond/minute for voice and six for video would change the price ratio; the selected one/three rates preserve ₹3/₹9.

## Why these prices

The development targets are gross host earnings of ₹1.20 per voice minute, ₹3.60 per video minute and ₹0.02 per paid message. These are chosen assumptions, not market wage research. Video is priced at three times voice to support a higher host earning rate and a larger delivery-cost allowance. Set a target company contribution of at least 30% of customer spend after the modeled variable costs.

The model uses these inputs:

| Input | Development value | Basis |
|---|---|---|
| Razorpay platform fee | 2% of the recharge amount | Standard domestic pricing assumption; actual merchant/method pricing can differ. |
| GST on that gateway fee | 18% of the fee | Produces a total gateway cash deduction of 2.36% of the recharge amount. |
| Sales GST | Assumed 18%, included in the customer price | Separate from gateway-fee GST. Accountant must confirm rate, taxable basis, principal/agent treatment and timing. |
| Input tax credit | Zero benefit modeled | Conservative cash calculation; any allowable recovery requires accountant confirmation. |
| Paid-usage operating budget | 10% of customer spend | A chosen budget for delivery, hosting, storage, moderation and support, not a measured supplier quote. |
| Free-message delivery budget | ₹0.005 per message | Chosen planning allowance of half a paise; validate against actual volume and costs. |
| Minimum company contribution target | 30% of customer spend | Before free-message subsidy, fixed overhead and excluded costs. |

Razorpay confirms the standard 2% fee plus 18% GST on that fee, giving 2.36% on the transaction amount; some methods have different rates. See [Razorpay pricing](https://razorpay.com/pricing/) and its [domestic fee example](https://razorpay.com/solutions/e-commerce/). This model assumes no temporary fee waiver.

For a tax-inclusive customer price `P`, assumed sales GST `g`, host earning `H`, gateway deduction fraction `f`, operating-budget fraction `o` and desired contribution margin `m`:

- Tax-exclusive revenue = `P / (1 + g)`.
- Gateway cost allocation = `P × f`.
- Company contribution = `P / (1 + g) − P × f − H − P × o`.
- Minimum viable price for the chosen target = `H / (1 / (1 + g) − f − o − m)`.

The denominator must be positive. Using `g = 0.18`, `f = 0.0236`, `o = 0.10` and `m = 0.30` gives a denominator of `0.4238576271`.

| Service | Host target | Calculated minimum customer price | Selected price |
|---|---|---|---|
| Voice minute | ₹1.20 | ₹2.831139 | ₹3.00 |
| Video minute | ₹3.60 | ₹8.493418 | ₹9.00 |
| Paid message | ₹0.02 | ₹0.047186 | ₹0.05 |

The sales-tax extraction follows the tax-inclusive arithmetic described in [CGST Rule 35](https://cbic-gst.gov.in/pdf/01062021-CGST-Rules-2017-Part-A-Rules.pdf). This document assumes the full customer service value forms the modeled tax-inclusive base; it does not establish the applicable tax treatment for Dilki.

## Per-unit breakdown

| Item | Voice minute | Video minute | Paid message |
|---|---|---|---|
| Customer spend | ₹3.000000 | ₹9.000000 | ₹0.050000 |
| Assumed sales GST included | ₹0.457627 | ₹1.372881 | ₹0.007627 |
| Allocated Razorpay fee including fee GST | ₹0.070800 | ₹0.212400 | ₹0.001180 |
| Host earnings | ₹1.200000 | ₹3.600000 | ₹0.020000 |
| Company contribution before operating budget | ₹1.271573 | ₹3.814719 | ₹0.021193 |
| Operating budget | ₹0.300000 | ₹0.900000 | ₹0.005000 |
| Company contribution after operating budget | ₹0.971573 | ₹2.914719 | ₹0.016193 |

Every paid unit has the same modeled contribution margin of **32.3857627% of customer spend**, equivalent to 38.2152% of tax-exclusive revenue. The amounts shown are analytical allocations. Do not round every allocated fee to a paise on every message; retain precise analytical totals and reconcile to the actual provider invoice.

The operating allowance can be as high as approximately 12.3858% of customer spend while retaining the 30% contribution target under the other assumptions. If actual delivery costs exceed the selected 10% allowance, measured contribution falls accordingly. For example, a ₹1.50 video delivery cost instead of ₹0.90 reduces contribution to approximately ₹2.314719 per minute. No claim of actual profit is possible until measured delivery, free-user and fixed costs are available.

## The first ten messages each day

- Each normal user gets **ten free outgoing text messages per India calendar day**, across all hosts combined. Reset at midnight in `Asia/Kolkata`, not every rolling 24 hours or on reinstall.
- Count successfully persisted messages in accepted conversations. Pending request introductions are not paid messages and need their existing anti-spam limits. Rejected/blocked/failed sends and retries of the same message do not incur duplicate charges or consume the quota again.
- The eleventh and later qualifying outgoing user messages cost five paise each, deducted as five subunits or 1/60 of a displayed diamond. Host replies are free. No charge applies to typing, read receipts or system events.
- Hosts receive no earnings for the ten free messages or their own replies. Each qualifying paid user message accrues two paise once to its recipient host. Refunds reverse the linked accrual once.
- Enforce quota, debit, durable message creation and earning accrual together on the backend. A client clock, counter reset, second device or concurrent send cannot create extra free messages or duplicate earnings. Wallet insufficiency rejects a paid send before delivery.

At the assumed half-paise delivery budget, ten free messages cost **₹0.05 per user per day**. Ten thousand users who each use the full allowance require an estimated **₹500/day**, or **₹15,000 for 30 days**, before fixed overhead. This is a planning allowance, not a measured cost.

That example covers only the accepted-chat free allowance. The [full feature plan](paid-wallet-feature-plan.md#daily-chat-allowance-and-paid-sends) also proposes one free introduction per pending request, capped at ten newly messaged hosts per IST day, with free host replies. Ten extra introductions add up to another ₹0.05 per user/day under the same cost assumption. Include host replies as additional free deliveries; the ten-message example is not a cap on total free operating costs.

One paid message contributes approximately ₹0.01619288 after its own modeled costs. Four paid messages contribute about ₹0.06477153, enough to cover one user's ₹0.05 free allowance under these assumptions. Users who do not pay must be subsidized by contribution from paying users and calls. A standalone chat model needs about 0.3088 paid messages per free message to cover the selected free-message allowance before fixed overhead.

For a day with paid voice minutes `V`, paid video minutes `W`, paid messages `M`, all free delivered messages `F` (including accepted-chat allowance, request introductions and host replies) and fixed daily overhead `K`, the selected-rate model estimates:

`Daily operating result before excluded items = 0.9715728814 × V + 2.9147186441 × W + 0.01619288136 × M − 0.005 × F − K`.

Use actual connected seconds divided by 60 for fractional minutes. Replace the operating budgets with measured costs when available; do not subtract both a budget and the same actual cost.

## The ₹100 recharge example

A ₹100 recharge buys exactly 33⅓ displayed diamonds, stored as 10,000 subunits. Razorpay's modeled cash deduction is ₹2.36, leaving ₹97.64 in merchant settlement before other deductions. That cash receipt is not company profit. The following allocation assumes the entire purchased value is eventually consumed under these rates, without refunds:

| Allocation | Amount |
|---|---|
| Customer paid | ₹100.000000 |
| Assumed sales GST reserved within that price | ₹15.254237 |
| Razorpay fee and fee GST | ₹2.360000 |
| Host earnings on completed paid usage | ₹40.000000 |
| Paid-usage operating budget | ₹10.000000 |
| Remaining contribution before free usage, fixed overhead and excluded items | ₹32.385763 |

The tax-exclusive value is `₹100 / 1.18 = ₹84.745763`. Do not subtract 18% of ₹100 as the included sales-tax amount. The host's share accrues when the paid service is supplied, not immediately when the customer recharges. Unused diamonds represent an outstanding service obligation; merchant settlement cash cannot all be treated as earned profit.

If the accountant establishes no sales GST on the modeled base, the same fee, host and operating assumptions leave ₹47.64 per ₹100. That is a sensitivity case, not the selected default. If gateway-fee GST is recoverable, the accounting cost also differs from the conservative cash allowance. Actual taxes and recognition must follow the approved accounting model.

## Diamond packages for development

Normalize the pasted catalog to the selected ₹3 per displayed diamond, with one-paise subunits for exact credits. Retain its names and rupee amounts as test data only. This explicitly replaces its inconsistent diamond quantities for development; it does not approve its prices for live sales. The fractions below are exact; store the integer subunits, not a rounded decimal diamond quantity.

| Package | Test purchase price | Internal subunits | Displayed diamonds, exact |
|---|---|---|---|
| Starter | ₹62 | 6,200 | 20⅔ |
| Mini | ₹149 | 14,900 | 49⅔ |
| Basic | ₹251 | 25,100 | 83⅔ |
| Popular | ₹550 | 55,000 | 183⅓ |
| Value | ₹405 | 40,500 | 135 |
| Silver | ₹1,049 | 104,900 | 349⅔ |
| Gold | ₹1,999 | 199,900 | 666⅓ |
| Platinum | ₹2,651 | 265,100 | 883⅔ |
| Premium | ₹7,999 | 800,000 | 2,666⅔ |
| Elite | ₹9,999 | 999,900 | 3,333 |
| Royal | ₹17,999 | 1,799,900 | 5,999⅔ |
| Ultimate | ₹28,499 | 2,849,900 | 9,499⅔ |

Sort the store by payable price. Do not label Premium as best value until the client confirms the ₹1 adjustment. Do not add further discounts or bonuses without rerunning the model: fixed host earning rates can make discounted service value unprofitable. A ₹100 example order can be used in controlled tests without adding it to the customer catalog.

The Wallet balance and bundle-card counts now round to the nearest whole diamond for display, with positive halves rounding up. For example, 20⅔ appears as 21. Exact fractional balances remain authoritative for credits and usage charges; display rounding neither awards nor removes value. The diamond guide and development Terms disclose this rule. The client meeting must confirm this presentation policy along with final prices.

## Billing and implementation boundaries

Voice costs **five subunits per completed connected second**, accruing **two paise per second** to the host. Video costs **fifteen subunits per completed connected second**, accruing **six paise per second**. These correspond to one and three displayed diamonds per minute, respectively, and need no floating-point balance or fractional host paise. Accumulate server-measured connected duration across reconnects; bill completed whole seconds once, without rounding each reconnect fragment separately. Never charge a call that did not establish media. Require sufficient funds for the next billable interval and end gracefully when funds are exhausted.

These rules replace the old PRD's whole-minute/first-minute charging proposal for development. Snapshot the agreed rate version at call start and attribute voice/video time to the actual accepted mode. A voice-to-video transition must keep the existing consent behavior. Existing `NON_BILLABLE` calls and `FREE_TEST` chat remain free until the paid path is separately implemented and tested.

The 2.36% provider fee is charged on recharge, not on each call minute or message. Unit tables allocate that recharge cost to consumed value; they do not create extra Razorpay transactions. Use append-only diamond-subunit and host-earning journals with separate units, transaction boundaries and unique operation references. Record host accruals without adding withdrawals, banking, payout KYC or RazorpayX.

New rate versions apply prospectively; they must not rewrite completed calls, paid messages, purchase snapshots or previously issued diamond quantities. All development prices and eligibility must remain configurable without changing accounting history.

Paid stored text chat expands the earlier call-only product scope. A live Razorpay route cannot automatically rely on an exception for qualifying one-to-one real-time calls. Confirm billing eligibility for the actual mixed product before launch. These margins model a Razorpay domestic route and exclude any app-store billing fees. See [Google's payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en) and [Apple's purchase rules](https://developer.apple.com/app-store/review/guidelines/#business).

## Remaining client confirmation

Development can use these defaults while the client later confirms the package/rate schedule, host terms, sales-tax model, free-message compensation, deletion/refund policy and approved payment route. Subscriptions, promotional rewards and payout execution remain outside this scope. Confirm actual operating costs with usage measurements before describing contribution as net profit.

## Verification

Computed using decimal and exact rational arithmetic from the listed inputs. Reconciled the ₹100 allocation, the three per-unit allocations, the 30% minimum-price equation, free-message subsidy, integer per-second debits/accruals and all twelve package conversions to the selected displayed denomination. This is documentation and planning work only; no payment, billing, host earnings or transfer has been executed.


## Implemented development promotion defaults, pending client confirmation

The owner approved implementation of the existing lucky spinner and app-open recharge popup on 5 December 2026. The [promotion API extension](paid-wallet-feature-plan.md#spinner-and-app-open-recharge-promotions--implementation-approved-5-december-2026) records one free daily spin, six equal-probability discount segments (2/3/4/5/7/10%), a ₹20 discount ceiling, ₹62 minimum package, 24-hour spin grants, 5% welcome discount and ₹1,000 per India-day budget for each development campaign. These values are published and enabled only for admitted local/test accounts. They remain **provisional development terms**, awaiting the client meeting. Publish future campaign versions through Commerce; never rewrite an existing reward or order.

Promotions reduce INR paid while preserving package subunits and usage-based host accrual. Company contribution must therefore account for the actual discounted cash collected, applicable gateway charges and the full usage liability. The discount ceiling limits subsidy; a nominal diamond value is not a promise that every promotional diamond was bought at the base conversion. Review these terms, budgets, probabilities and cancellation/resume rules with the client before a live rollout.

The client can change the percentage segments, welcome percentage, cap, minimum, allowed package codes, validity and daily campaign budget through the audited promotion editor. The one-spin-per-India-day entitlement and once-per-account/cold-launch popup frequency are version-one application policies; changing those requires a deliberate policy/code update, not a price edit. The owner confirmed that Home should remove the spin banner after use and restore eligibility at the next India midnight.
