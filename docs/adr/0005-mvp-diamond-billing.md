# ADR-0005: MVP diamond billing and legacy fund preservation

| Field | Value |
|---|---|
| Status | Accepted owner decision, 5 December 2026. Working commercial rates remain provisional pending final client approval. |
| Purpose | Define exact call rounding, paid chat blocks and the transition from earlier development wallet rates. |
| Related | [MVP catalog and implementation](../planning/diamond-wallet-mvp-update-plan.md), [prior economics](../planning/development-wallet-economics.md), [local runbook](../engineering/razorpay-wallet-local.md). |

The 24 December owner decision in [ADR-0006](0006-server-pricing-unified-wallets.md) supersedes the fund-age tariff and separate spending partitions below. Historical purchase quantities, balances, journals, and active usage snapshots remain preserved.

## Decision

- New recharge quantities are whole diamonds from the supplied twelve-package catalog. Ultimate contains 25,000 diamonds for ₹4,275, exactly ₹0.17100 per diamond. Premium and Ultimate have equal value; every other successive tier improves value.
- Voice costs ten diamonds per minute; video costs sixty. Accumulate verified completed connected seconds and round the cumulative customer total up to whole diamonds. A previously charged diamond funds its remaining connected time. Preserve that credit across ticks, reconnects and mode changes.
- Host voice/video earnings use independent rates of 148/700 paise per minute. Accumulate exact integer numerators and post cumulative whole paise, retaining the remainder across settlement ticks and mode changes.
- Ten outgoing customer chat messages are free each `Asia/Kolkata` calendar day, across hosts and devices. After that allowance, reserve one diamond per four-message block within a customer/host conversation. Settle one diamond and ten host paise only after all four messages are acknowledged delivered by the recipient. Incomplete blocks carry across days. Host replies and free messages create no earnings.
- Existing funds keep their original service rates and exact residual fractions. New purchases fund the new policy. Separate the balance and reservations under the same authoritative account lock; never silently revalue existing funds. Old orders and issued quotes retain their original terms after late payment capture.
- Calls and blocks retain their pricing snapshot. A legacy-funded call ends at exhaustion rather than silently switching rates. New funds remain available for another deliberately started call under its displayed quote.
- Keep customer diamond journals separate from host INR journals. Recharge does not create host earnings. Retain unique operation keys and atomic linked consumption/earning transactions. Expose pending and approved host totals; withdrawals and provider refund execution remain deferred.

## Consequences

Pricing publication changes future offers while preserving historical journals, existing purchases and active usage snapshots. The implementation retains a scale of 300 integer accounting subunits per diamond for compatibility, with whole-diamond movement constraints for the new policy. A scale is not a rupee exchange rate.

Legacy and new funds can display different eligible service rates. The app obtains the rate for the selected service from the backend. Recharging during a legacy call does not extend that call with new-policy money. This prevents a hidden tariff change or spending new money at the old tariff.

The local/test boundary, account sessions, signing requirements and the 50,000,000-byte shared APK limit remain unchanged. A successful automated test does not establish physical two-way media or production-payment readiness.
