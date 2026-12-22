# Android production readiness — first release

| Field | Verified state |
|---|---|
| Owner decision | 21 December 2026: Q1 is the Android first release; iOS follows in Q2. These are the owner's release labels, not assumed calendar dates. |
| Required at Android launch | Real-money recharges, paid calls and host withdrawals. |
| Code reviewed | `origin/dev` at `8228e147d5f3795207a5f69d48d8925688f19251`, including merged PR #70. |
| Readiness | Production implementation is still required. The existing test integrations cannot be activated by supplying live keys. |
| Verification boundary | Source, automated checks and repository state were reviewed. Live provider approvals and deployed production infrastructure were not verified. |

## Current milestone: developer-team internal testing

The owner confirmed an organization Play Console account with a D-U-N-S number and reports that account setup is ready. The supplied screenshot confirms the organization account type and shows that no Play app has been created yet. It does not establish an app-specific release approval. The owner reports that live collection and payout approval is still in progress and wants to distribute an AAB to the developer team while exercising Razorpay test payments.

Use the Play **Internal testing** track for this milestone. It supports restricted tester distribution before the public release. Razorpay test transactions use its simulated payment flow; they do not prove live collections or settled host payouts. Sources: [Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en), [Razorpay Flutter test integration](https://razorpay.com/docs/payments/payment-gateway/flutter-integration/standard/integration-steps/).

The initial local preflight found:

- The owner confirmed that this is the first upload keystore. A password-protected RSA-4096 JKS was created at `/Users/apple/.local/share/dilki/signing/dilki-upload.jks`, alias `upload`, with a 10,000-day certificate validity. Passwords are stored only in protected local files. Both workspaces now have git-ignored `android/key.properties` pointing to the same key. A disposable JAR signing/verification round trip passed, and Gradle verified the upload certificate for `devRelease`, `stagingRelease` and `prodRelease`. The signing directory is mode `0700`; its files and both signing properties files are mode `0600`. The owner still needs an off-device secure backup. No Play upload certificate has been registered and no signed AAB has been produced.
- The active test API address is a private Mac LAN address. Neither `api-stg.dilki.in` nor `api.dilki.in` resolved during this check. Team access from other locations needs a reachable test backend; the configured domain examples do not establish a deployed service.
- The original backend configuration has Razorpay test credentials and the development wallet enabled. Key presence was checked without exposing its value. Existing payouts use simulation, which does not verify a RazorpayX provider payout.
- The only existing Android Firebase client configuration targets `in.dilki.mobile.dev`. The intended production flavor targets `in.dilki.mobile`; its Firebase and call configuration need to match the chosen internal-test package. Current Dart and native calling/push switches also explicitly check the `dev` flavor, so a default `prod` bundle would not exercise those features.

The owner subsequently provisioned a Hostinger KVM 2 VPS in India at `62.72.13.62` and configured `api-stg.dilki.in` and `rtc-stg.dilki.in` as DNS-only records. The [remote TEST runbook](../infra/03-remote-test-server.md) records the hardened host, Docker deployment, Caddy HTTPS, PostgreSQL, Valkey, LiveKit and real ClamAV setup. All 52 application migrations are applied to the fresh remote database. The non-root API passes readiness on loopback and the worker starts. Existing Mac data and sessions were not copied or changed.

Public application routes intentionally return HTTP 503 while team access and real provider dependencies are completed. SMS and Razorpay TEST configuration are selected; no SMS or payment has been created during bootstrap. Local filesystem media storage is real and private to this TEST server; malware scanning uses ClamAV and moderation uses the real Vision adapter. Vision is not yet available: the existing `dilki-development` Firebase/Google Cloud project has billing disabled and its Vision API disabled. The owner chose to skip billing setup and continue no-cost FCM independently. TEST call/chat push is enabled using a protected worker-only credential for the existing FCM-scoped service account; an authenticated validation-only provider request passed without delivering a notification. No Google billing or project role change was made. Device delivery, photo moderation, wallet/calling/chat admission and payouts remain pending.

The owner then selected separate staging and production applications and authorized creating staging through gcloud. Firebase project `dilki-staging` and Android client `in.dilki.mobile.stg` now exist with billing disabled. The VPS uses a dedicated staging FCM identity and the matching Android package restriction. Development remains on `dilki-development`; production has not been created. The [staging release handoff](../infra/04-staging-firebase.md) records the completed Firebase setup and signed `1.0.0+1` AAB. Its 110,044,480-byte upload file corresponds to a bundletool-estimated 33,619,713-byte ARM64 device download, pending actual Play measurement. Play upload, tester admission, moderation and physical-device acceptance remain pending. Keep API secrets on the backend. See [Android upload signing](https://developer.android.com/studio/publish/app-signing).

This plan supersedes the older both-platform first-release assumption in [launch phases](launch_phase.md). The [November feature backlog](launch-pending-features.md) remains historical; many of its features have since been implemented for local/test use.

## Cleanup completed

- Removed the eight obsolete standalone mock files from the original working folder: four mock endpoint modules, three mock documents and the mock-server contract test. They were untracked and did not ship in the app.
- Restored the existing profile unit test to its reviewed `dev` version, removing the unfinished references to unavailable live-photo translations and `RestoredAvatarDraft`.
- Verified that all 15 obsolete PNG paths are already absent from the active app and `dev`; their WebP paths remain. Other current PNG assets are still used and must not be deleted indiscriminately.
- Retained unit-test doubles. They exercise real application logic without sending SMS, moving money or depending on nondeterministic external services.
- Archived the removed drafts and their hashes outside the active project at `/Users/apple/.codex/worktrees/dilki-production-readiness-audit/obsolete-local-drafts`. The recovery branch also retains their exact originals. Other local edits and architecture exports remain preserved.

## Verified production blockers

| Area | Current implementation | Work required before Android launch |
|---|---|---|
| Wallet and recharges | [WalletService](../../apps/backend/src/modules/wallet/application/wallet.service.ts) only enables local/test accounts. [RazorpayGateway](../../apps/backend/src/modules/wallet/infrastructure/razorpay-gateway.ts) accepts test credentials and local/test environments. Wallet SQL uses the `TEST` realm. | Select the permitted Android purchase route, implement its production adapter and verified purchase lifecycle, and keep live balances separate from test funds. Existing test credits must never become real money. |
| Host withdrawals and financial KYC | [RazorpayXGateway](../../apps/backend/src/modules/payouts/infrastructure/razorpayx-gateway.ts) supports only disabled, simulation and RazorpayX test modes. [Withdrawal settlement](../../apps/backend/src/modules/payouts/application/withdrawals.service.ts) uses `TEST` accounts and `MANUAL_TEST` beneficiary verification. | Implement approved live provider admission, live KYC/beneficiary verification, live holds and settlement, webhook recovery and the agreed fee/tax treatment. Test KYC approval is not production approval. |
| Paid calls and chat | [CallConfig](../../apps/backend/src/modules/calls/infrastructure/call-config.ts) and [ChatConfig](../../apps/backend/src/modules/chat/domain/chat-config.ts) admit explicit development accounts or accounts admitted by the development wallet. | Introduce production admission and real provider configuration while preserving eligibility, availability, participant authorization and server-owned billing. |
| Incoming-call push | [SendCallPushJob](../../apps/backend/src/modules/calls/jobs/send-call-push.job.ts) rejects enabled push outside local/test environments. | Implement production push admission and prove foreground, background and supported terminated-app delivery with real Firebase credentials. |
| Authentication and media services | [Environment](../../apps/backend/src/platform/config/environment.ts) requires real SMS and enforced App Check in production. [MediaConfig](../../apps/backend/src/modules/uploads/infrastructure/media-config.ts) rejects development storage/scanner/moderation substitutes outside development. | Configure and verify production SMS, Firebase App Check, HTTPS API/RTC endpoints, R2 buckets, ClamAV and Vision using private server configuration. |
| Legal and store release | [Website policies](website-legal-review.md) are explicitly drafts. [Android release signing](../../apps/mobile/android/app/build.gradle.kts) already requires the upload-key workflow. | Approve the actual policies and operator details, complete store disclosures and account-deletion links, confirm Play production access, and validate a signed release AAB. |

Do not remove the existing environment guards or substitute `APP_ENV=local` on a production server. Extend the supported production paths and their tests deliberately. Existing database contents, sessions, signing requirements and the shared APK remain protected during this work.

## First decision: Android purchase route

Google Play generally requires Play billing for in-app digital goods and virtual currencies, subject to stated exceptions and enrolled alternative-billing programs. Its separate exception for qualifying one-to-one, non-replayable services does not establish that every use of a shared diamond wallet qualifies. Dilki's paid chat and other diamond uses must be assessed alongside calls. Resolve the actual products, countries and distribution channel before implementing live collections. See the current [Payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en) and [one-to-one service guidance](https://support.google.com/googleplay/android-developer/answer/10281818?hl=en).

Play accounts subject to the new-personal-account requirements need at least 12 opted-in testers continuously for 14 days before applying for production access. Confirm account eligibility before promising a public date in the next few days. See [Google's testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en).

## Work order and acceptance

1. **Confirm external prerequisites.** Record the Google Play account type and production access, the permitted collection route, live merchant/payout approvals, production hosting/domain ownership, and named support/KYC/payout operators. Approval and account status remain unverified until the owner confirms them.
2. **Implement production money flows.** Preserve the existing durable ledger and recovery patterns. Add production provider/environment identities and separate live money from all existing test funds. Verify captured credits, duplicate/out-of-order events, refunds/reversals, concurrent spend, host earnings, payout holds, uncertain delivery and settled withdrawals. Confirm the real fee/tax policy with the responsible advisers before publishing amounts.
3. **Implement production communication admission.** Enable the real RTC, paid chat and incoming-call push paths for eligible production accounts. Preserve host availability, consent, blocking, revocation and authoritative end states. This is application work, not a configuration-only switch.
4. **Deploy and rehearse on staging.** Use production-compatible infrastructure and private configuration. Validate additive migrations and rollback/recovery procedures, restore a backup, exercise durable workers, and verify alerts and operator access. Repository configuration and local success do not prove deployed services are ready.
5. **Complete two-device Android acceptance.** Verify sign-up, host approval/online presence, recharge, paid voice/video, reconnect/network loss, background ringing, chat, report/block, deletion/restore and host withdrawal. Confirm user charges, host earnings, provider records and settled payouts agree. Any controlled real-money pilot needs owner-approved amounts and accounts.
6. **Produce and release the signed candidate.** Use the upload key and a signed release AAB. For a shared ARM64 QA APK, use the required helper and enforce the 50,000,000-byte limit. Preserve app data during update installation. Complete Play review requirements and roll out in stages after the release gates pass.

The current `dev` push has successful backend, admin, mobile, website and repository CI workflows. A previous PR run had an intermittent admin phone-lookup browser failure; the integrated push's admin workflow passed. The external Cloudflare Worker build check also failed and needs its provider build log inspected separately. Neither CI success nor removal of obsolete files establishes production-money or physical-device acceptance.

## iOS follow-up

iOS remains Q2 work: Xcode/signing setup, native incoming-call and push behavior, platform purchase-policy review, device acceptance and App Store submission. Keep shared production backend contracts platform-neutral while implementing Android first.
