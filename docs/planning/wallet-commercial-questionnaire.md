# Wallet pricing and payment decisions for the client

| Field | Detail |
|---|---|
| Status | Awaiting client decisions, 4 December 2026. Existing PRD prices are examples, not approved commercial terms. |
| Purpose | Collect the business decisions needed for Razorpay user recharges, offers and any future membership. |
| Owner | Client/product owner, with finance/accountant and support input where indicated. |
| Related | [Implementation plan](razorpay-wallet-integration-plan.md), [product requirements](../product/PRD.md), [launch scope](launch_phase.md). |

Please answer each numbered item or mark it **Deferred**. For each decision, name the approver and effective date. Select the first-release scope before supplying detailed rules for features that can wait.

At the owner's request, [development wallet economics](development-wallet-economics.md) now supplies temporary rates, normalized test package quantities, ten free daily messages and host earning calculations. The client meeting is still pending, and the owner expects small but important rate changes afterwards. These defaults allow development to proceed while the client confirms live commercial terms. Use the [meeting update checklist](development-wallet-economics.md#after-the-client-meeting) to record and apply those changes. The questions below remain the checklist for those confirmations.

The proposed first release supports one-time diamond bundles and purchase recovery. Subscriptions and promotions are optional additions. Host withdrawals, bank details, earnings conversion and payout execution are outside this questionnaire.

## Decisions needed before the first payment implementation

These answers determine the first build: Q1–Q7 for product/platform scope; Q8–Q15 for prices; Q16–Q20 for balance rules; Q26 for promotion scope; Q39 for subscription scope; Q50–Q58 for refunds/tax; and Q59–Q62 for the merchant account. The developer can use a clearly labelled test catalog while commercial amounts remain pending. No example amount becomes a live price without approval.

## Product and launch scope

1. Are we launching one-time diamond recharges only, a recurring membership, a non-renewing membership, or a combination?
2. What exactly can purchased diamonds buy at launch: live voice calls, live video calls, stored text messages, gifts, or other benefits? Which paid service will be usable when we start collecting real money?
3. Are recharges available only to normal users? Can an approved host buy diamonds when exploring as a user? Should role changes preserve the spending balance separately from earnings?
4. Which launch channels are included: a directly shared Android APK, Google Play, iOS App Store, or a website? Which countries and currencies are allowed?
5. Who will confirm that the real product and each distribution channel permit the proposed payment route? Has Razorpay approved the actual business model and category?
6. Is the initial delivery a test-mode demonstration, a closed test, or a real-money launch? Who approves moving to live mode, and what is the target date?
7. Which features must be ready on day one, and which can wait: promo codes, first-recharge bonus, memberships, invoice PDF, emailed receipts, refund admin screens and finance exports?

## Recharge bundles and prices

8. How many bundles should the store show? What are their exact names, payable prices, base diamonds and bonus diamonds? Complete the bundle table below.
9. Are prices tax-inclusive or tax-exclusive? What exact total should the customer see and pay before checkout?
10. Is there a standard rupee-to-diamond reference rate, or does every bundle have its own value? Should larger bundles provide better value?
11. Are bundles fixed, or can users enter a custom rupee amount? If custom amounts are allowed, what are the minimum, maximum, increment and diamond rounding rules?
12. Which bundle should be selected by default or labelled recommended? What qualifies a bundle for a best-value or VIP label?
13. Are displayed bonus diamonds additional to the base quantity, or already included in the advertised total? What rounding rule applies to percentage bonuses?
14. Are prices different by platform, country, campaign or customer group? Who may approve a price change, and when does it take effect?
15. How long is a displayed price valid after checkout begins? If a bundle is changed or disabled while payment is pending, should a later successful payment receive the original offer or a refund?

| Bundle name | Currency | Final payable amount | Tax treatment | Base diamonds | Extra bonus diamonds | Total credited | Availability and label |
|---|---|---|---|---|---|---|---|
| To decide | To decide | To decide | To decide | To decide | To decide | To decide | To decide |
| To decide | To decide | To decide | To decide | To decide | To decide | To decide | To decide |
| To decide | To decide | To decide | To decide | To decide | To decide | To decide | To decide |

## Balance ownership and validity

16. Do purchased diamonds expire? Do bonus or promotional diamonds expire on different dates? If so, what notices and grace period apply?
17. In what order are diamonds spent: expiring bonuses first, other bonuses first, purchased diamonds first, or oldest credit first?
18. Are diamonds strictly usable in Dilki, with no cash redemption or transfer between users? Are gifting, sharing or balance transfer required? These choices also need payment-provider and legal review before launch.
19. What happens to unused purchased and bonus diamonds during suspension, permanent ban, account deletion, restoration, phone-number changes or a change of role?
20. Are there maximum wallet balances, per-purchase limits, daily/monthly recharge limits or limits on simultaneous pending purchases? Are there special limits for newly created accounts?

## What customers receive for their diamonds

These answers explain the value being sold. They do not authorize adding paid calling or paid chat to the initial recharge integration.

21. What are the voice and video rates in diamonds? Are rates fixed for everyone, set by host, or grouped into approved price bands?
22. When does charging begin, and what is the billing unit: per second, a full minute, or another block? What minimum charge and rounding rule apply?
23. What happens if no host answers, media never connects, a call drops, the user reconnects, or the provider has an outage? Which diamond charges are refunded?
24. If paid chat is planned, what is free, what does each paid message or period cost, and when does the free allowance reset? Are unanswered requests charged?
25. Should low-balance users manually recharge during a call, get a grace period, or end the call? Are small in-call bundles needed? Automatic recharge requires a separate explicit decision and mandate flow.

## Offers and promotions

26. Which promotions belong in the first release: none, first-recharge bonus, promo codes, seasonal offers, referral rewards, return-user offers or something else?
27. Is each offer a lower rupee price, extra diamonds, a benefit, or a later cashback reward? If cashback is used, where is it credited and when?
28. What are the exact values: fixed reward or percentage, minimum spend, maximum reward, eligible bundles, start/end date and timezone?
29. Who qualifies: every user, first successful purchaser, registered-before-date users, selected languages/regions, targeted accounts or inactive users?
30. What defines the first recharge: account, verified phone number, person, device or another rule? Does a cancelled, failed or refunded payment consume eligibility?
31. Can a bundle bonus, first-recharge offer, promo code, referral benefit and payment-provider offer be combined? If not, which takes priority?
32. What are the per-user usage cap, campaign redemption cap and total budget? What should happen when two payments compete for the last eligible reward?
33. Does an offer expire when checkout starts, when payment is authorized or when payment is captured? How should late bank confirmations be treated?
34. Are promo codes public or assigned to specific accounts? Can users reuse a code? What happens after a typo, an expired code or a code applied to an ineligible bundle?
35. What happens to bonus diamonds after a full or partial refund? If a promotional reward was already spent, what recovery rule applies?
36. Are rewards credited immediately after a captured payment or after a waiting period? What abuse rules and manual review thresholds apply?
37. Who creates, approves, pauses and edits campaigns? What audit history and preview are required? Can staff issue goodwill diamonds, and who approves them?
38. Should promotional messages be sent by push, SMS or email? What approved wording, translations, consent and opt-out rules apply? Are chance-based spin rewards required at all? If so, define separate odds, eligibility and review before including them.

| Offer name | Benefit and cap | Eligible users and bundles | Minimum spend | Start/end and timezone | Stacking rule | Usage/budget limit | Refund rule |
|---|---|---|---|---|---|---|---|
| None or to decide | To decide | To decide | To decide | To decide | To decide | To decide | To decide |

## Membership and subscription decisions

A recurring subscription charges the customer repeatedly with authorization. A diamond bundle or a VIP label does not do that. Answer this section only if membership is in scope; otherwise mark it deferred.

39. Do we need membership now? Is it manually renewed or automatically renewed? Is automatic low-balance recharge a separate product requirement?
40. What are the plan names, exact prices, tax treatment and billing intervals? Is a month a calendar month or a fixed number of days?
41. What does each plan include: diamonds per cycle, discounted call rates, free minutes, free messages, badges or another benefit? Are there usage limits, and when do benefits begin?
42. Do unused plan diamonds or allowances roll over? Do they expire or disappear at cancellation? Can a subscriber still buy ordinary recharge bundles?
43. Is there a free trial or introductory price? How long does it last, who qualifies, and what is the first full renewal amount/date?
44. Can users hold multiple memberships? How should simultaneous purchases and memberships bought on different platforms be handled?
45. How do upgrades and downgrades work: immediately or next cycle? Are there prorated charges, credits or refunds?
46. Can customers cancel or pause in the app? Does access end immediately or at the end of the paid period? When can a cancelled subscription be restarted?
47. What happens when renewal fails: retry schedule, grace period, customer notices and benefit suspension? What happens if payment later succeeds?
48. What is the refund policy for an accidental renewal, unused period or partially used benefits? How should price increases and renewed customer consent be handled?
49. Which payment methods and storefronts support the chosen recurring product? Who confirms provider eligibility and the required authorization/renewal notices before implementation?

| Plan name | Price and tax | Billing interval | Included benefits | Trial/intro price | Rollover and expiry | Cancellation and renewal rules |
|---|---|---|---|---|---|---|
| Deferred or to decide | To decide | To decide | To decide | To decide | To decide | To decide |

## Refunds and customer disputes

Customer refunds are part of accepting payments. This section does not include host withdrawals.

50. In which cases may customers receive a refund: unused balance, duplicate payment, accidental purchase, failed service, account closure or other cases? What request window applies?
51. Are partial refunds allowed? How is the refundable amount calculated after some diamonds are spent or discounted? Are bonuses removed proportionally or by another rule?
52. If a refund or chargeback arrives after diamonds are spent, should we freeze spending, allow a negative balance, recover from the next recharge or use another approved process?
53. Who approves refunds, what amount requires a second approver, and what information must support collect? Is Razorpay Dashboard processing sufficient initially?
54. What response SLA and customer wording apply to pending payments, missing credits, refunds and chargebacks? Who owns bank/provider escalation and chargeback evidence?

## Tax documents and commercial responsibility

55. Which legal entity sells the recharge? Provide the business name, registered address, relevant GST registration and invoice contact. Which entity issues receipts and tax invoices?
56. What tax treatment, rate, place-of-supply information and rounding rules has the accountant approved? Does tax arise on recharge or service consumption under the approved model?
57. What customer billing data is required? Are B2B invoices, customer GST details, PDF downloads, emailed invoices and refund credit notes required at launch?
58. Who bears gateway fees, taxes on fees, refunds and chargebacks? Are any fees passed to customers? Provide actual contracted costs and the target contribution margin so offers do not sell below the approved economics. No host payout workflow is implied.

## Razorpay account and payment experience

59. Is the Razorpay account owned by the correct business, and is live onboarding complete? Who controls the account, receives settlement reports and grants developer access?
60. Which payment methods should be enabled: UPI, cards, netbanking and supported wallets? Is India/INR sufficient initially? Are international customers/cards allowed and approved?
61. Should payments be automatically captured? Who confirms the capture configuration and handles authorized-but-uncaptured payments?
62. Who will supply test key ID, test key secret, webhook secret and a public staging webhook domain through the agreed secure channel? Who later provisions separate live credentials? Secrets must remain on the backend and outside git, screenshots and mobile builds.
63. What merchant name, logo, support email/phone and payment descriptor should customers see? May checkout prefill the signed-in phone number? Is customer email optional or required?
64. What should customers see after cancel, decline, pending bank confirmation and success? Where should they return after a purchase? Must payment completion be announced through push, email or SMS?
65. If a payment stays unresolved, when should support be alerted? Who handles captured money without credits, duplicate payments, failed refunds and disabled webhooks?

## Administration and launch acceptance

66. Who can edit bundles and prices, view payment/customer records, export finance reports, issue goodwill credits and approve refunds? Which actions need a second approver?
67. What reports are needed at launch: daily collections, taxes, provider fees, unsettled amounts, refunds, outstanding diamond balances or campaign usage? What timezone and delivery cadence apply?
68. What support contact, refund policy, terms, privacy wording and purchase/expiry disclosures are approved? Who supplies translations for the app's supported languages?
69. What transaction limits or abnormal behavior should trigger manual review? How long should payment, audit and webhook evidence be retained, and who approves access and deletion rules?
70. Who signs off the test-mode flow, refund cases, receipt format and real-device checkout? Who owns the switch that pauses new purchases during an incident while existing payments still reconcile?

## Client return sheet

Return the completed bundle table and the applicable offer/membership table, together with these decisions:

- First-release scope, distribution channels, countries and approved payment route.
- Rules for purchased versus bonus diamonds, spending value, expiry, refunds and negative balances.
- Accountant-approved tax treatment, invoice identity, fee responsibility and unit economics.
- Razorpay account owner, secure credential handoff, staging domain and live activation owner.
- Support contacts, incident/refund owners, approved policy text and acceptance approver.

The developer owns signature checks, atomic crediting, duplicate prevention, order recovery and safe secret handling. The client supplies the commercial values and approves customer promises. The developer should not select live prices, invent memberships or infer permission for recurring charges.
