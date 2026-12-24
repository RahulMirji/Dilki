# Git branch context and working-copy guide

## Unified server billing and KVM verification — 24 December 2026 UTC

The owner explicitly replaced legacy-fund tariffs with published DB prices for all new calls and confirmed that active calls retain their starting rate. [ADR-0006](../adr/0006-server-pricing-unified-wallets.md) supersedes the legacy pricing behavior in the older entries below. Work remains on `codex/kvm-team-api` in the isolated KVM checkout and draft PR #77; no merge is authorized by this handoff.

Commit `2a25164b` unifies spendable funds without changing balances or history, ignores client pricing hints as financial authority, orders admission against audited admin publication, fixes the notification/user-lock deadlock, and settles the bounded final verified interval at server hangup. The [KVM cutover record](../infra/03-remote-test-server.md#unified-server-billing-cutover--24-december-2026-utc) records the deployed image, 53 applied migrations, on/off-server backups, preserved financial/session fingerprints, both existing wallets' authenticated 10/60 quotes, admin pricing access, and unchanged APK. All 543 local backend tests and the independent 201-test KVM financial gate pass. The broader KVM run has one documented FFmpeg video-fixture incompatibility; do not describe it as fully green. Physical two-device acceptance remains pending.

The original workspace edits, user data, release signing, existing Mac services, and separate reviewer stack remain preserved. Temporary test databases, cache services, keys, and containers were removed. Recheck remote state and PR checks before any later integration.

## Current published call-button prices — 24 December 2026 UTC

The owner clarified that Home and host-profile call buttons must show the current published tariff, including for a caller with legacy funds. Work remains on `codex/kvm-team-api` in the isolated KVM checkout and draft PR #77. The discovery API now separates current listed prices from account-eligible billing quotes. A regression reproduces the old 1/min listing, then verifies 10/60 listings and preserved legacy quote/billing behavior. All 136 focused backend tests and repository checks pass. The [display deployment record](../infra/03-remote-test-server.md#published-host-card-and-profile-prices--24-december-2026-utc) records the new KVM image, live HTTPS checks, backups and unchanged financial/session state. The existing APK renders the new API values; no app rebuild, reinstall or data reset is required.

## KVM MVP pricing cutover — 24 December 2026 UTC

The owner requested checking why KVM still showed the old commercial rates. The audit found the updated MVP business logic already pushed and merged through PR #52, identical across the original pricing sources, `origin/dev`, the KVM branch and its deployed constants. The missing operation was database publication. Work remains in `codex/kvm-team-api` and draft PR #77; no branch merge or mobile source change was needed.

The [KVM publication record](../infra/03-remote-test-server.md#mvp-pricing-publication--24-december-2026-utc) documents active version 3, the complete new catalog, backup and preserved financial/session fingerprints. Existing legacy funds deliberately retain their original rates; a fresh caller account/new TEST recharge exercises the new policy immediately. Runtime prices come from database versions and API responses. A fixed five-minute display cache is not implemented or claimed. Original workspace edits, local data, APK/signing material and the separate review stack remain preserved.

## LAN APK and KVM admin handoff — 24 December 2026 UTC

At the owner's request, work continues in the existing `codex/kvm-team-api` checkout and draft PR #77. The APK download helper now serves the selected Dev or staging artifact on the fixed LAN `/apk` route. The existing 49,743,727-byte staging APK still matches fresh AOT output and the installed emulator artifact; no rebuild, reinstall or app-data reset was needed.

The existing admin UI is running privately on the Mac with its server-side API connected to KVM over a loopback-only SSH tunnel. KVM now has a restricted admin database login and a separate copy of the existing owner's admin credential hash, preserving the password and requiring normal email OTP sign-in. Its review/read capabilities cover host video verification, financial KYC, Users and finance. One pending host video application was present at verification; no approval was fabricated. The [KVM admin handoff](../infra/03-remote-test-server.md#mac-apk-download-and-kvm-admin-access--24-december-2026-utc) records the configuration, backups, rollback and session-preservation evidence. Original workspace edits, local database state and release signing remain preserved. The local VM is stopped again; PR #77 remains unmerged.

## Public KVM TEST demo — 24 December 2026 UTC

After signing in on the emulator, the owner requested all TEST payment and communication features plus direct signup for a remote client. Work continues on `codex/kvm-team-api` in the existing isolated checkout and draft PR #77. The [public TEST activation record](../infra/03-remote-test-server.md#public-test-client-access--24-december-2026-utc) supersedes the earlier six-phone-only and disabled-wallet setup. New real-SMS users receive automatic TEST wallet/chat/call admission after normal onboarding. The existing private staging APK is downloadable over KVM HTTPS and its installed bytes are unchanged.

All 539 backend tests, dependency audit and repository checks pass. Real authenticated HTTPS and chat WSS checks pass; the emulator now loads all recharge packages without a reinstall or data reset. No starting balance, host identity, verification decision or online presence was manufactured. The owner confirmed RazorpayX TEST credentials are unavailable and asked to enable other features first, so withdrawals stay disabled. Uploaded files use KVM disk; new avatar moderation still needs active Google Vision billing/authorization. The owner asked how moderation billing relates to storage, and this distinction is recorded in the runbook. Existing original-workspace changes and local data remain preserved.

## KVM staging APK and emulator — 24 December 2026 UTC

The owner requested building the KVM-connected app and opening it in the existing emulator. Work continues in the isolated `codex/kvm-team-api` checkout. The required APK helper now accepts `VOICE_APK_FLAVOR=staging`, retaining the default local dev build and its existing size/freshness gates. The [49,743,727-byte profile ARM64 artifact](mobile-size-budget.md#kvm-staging-emulator-build--24-december-2026-utc) is installed as `in.dilki.mobile.stg` and open on phone login; its installed base hash matches the checked APK. The existing Dev app, source workspace edits, local database and signing requirements remain preserved. This is a privately distributed staging package and does not add a Play listing. Handset SMS, push, calls and financial acceptance remain pending.

## KVM team API access — 23 December 2026 UTC

The owner authorized connecting the app to the real Hostinger KVM 2 backend through CLI, admitting all six phones in the existing local database, and copying its current published legal documents for team testing. Work is isolated on `codex/kvm-team-api` at `/Users/apple/.codex/worktrees/dilki-kvm-team-api/Dilki.in`, based on freshly verified `origin/dev` at `1cd1f5d6adee39e8d1345e2f6a1422a45b34ec49`.

The [team API activation record](../infra/03-remote-test-server.md#team-api-activation--23-december-2026-utc) records the deployed image, admission settings, HTTPS checks and rollback location. API, worker and Caddy now serve the real test backend at the existing staging URL. The source folder's unrelated changes, local app data and release signing material remain preserved. The temporary local VM reads exported only approved phone numbers and current published legal text. The VM was returned to its previous stopped state.

[Draft PR #77](https://github.com/dilki-in/Dilki/pull/77) holds this work and remains unmerged. The 24 December patch deployment includes `mysql2` 3.25.0 after the shared dependency audit identified an affected transitive version. All 497 backend tests pass again with the patched dependency, and all eight GitHub checks pass at commit `f063194d`. The updated deployment preserves all 52 migrations, the empty team database and the isolated reviewer's existing user and three sessions. Physical-device SMS, push and media acceptance remain pending; no APK or AAB was built during this step.

## Android Play release automation — 22 December 2026 UTC

[PR #73](https://github.com/dilki-in/Dilki/pull/73) merged the Android release workflow into `dev` at `3164ac09e09553c78d2d16e65eb182143fa7e55c`. The owner authorized CLI setup of GitHub and Google Cloud. The `android-staging-signing` and `android-staging-publish` environments are restricted to `dev`; signing has the five release secrets, Firebase project, upload certificate fingerprint and version-code offset. The `dev-guardrails` ruleset requires pull requests and the four unconditional repository checks, and blocks force pushes and deletion. Staging builds are enabled. Staging publishing is paused, and production release flags remain disabled.

Project `dilki-staging` has the `github-staging` workload identity pool, `github-dev-play` provider and `dilki-stg-play@dilki-staging.iam.gserviceaccount.com` publisher. Federation trusts the repository's numeric IDs, `dev` pushes and the staging publish job in the reusable release workflow. The publishing environment contains both provider and service-account variables. The account has no downloaded key or project-wide role. Billing remains disabled. A short-lived, correctly scoped publisher check returned `Package not found: in.dilki.mobile.stg`; the first staging upload and app-scoped Play access are required before enabling publishing. Temporary personal impersonation access used for this check was removed.

The protected `dev` runs passed all Flutter shards and Android policy tests. [PR #74](https://github.com/dilki-in/Dilki/pull/74) corrected SDK installation to invoke `sdkmanager` through `ANDROID_SDK_ROOT`. The subsequent run reached signing and exposed missing secret forwarding from the caller. Work continues on `codex/fix-android-release-secrets` in the existing isolated consolidation checkout. The caller now explicitly forwards the five secret names declared as required by the reusable workflow, allowing its signing job to resolve their values from the selected environment. The [Play CI runbook](../infra/05-android-play-ci.md) documents staging Internal testing, production approval and the remaining Play setup. Android releases do not deploy the backend or alter website publication.

## Staging Firebase and first internal-test AAB — 21 December 2026 UTC

The owner authorized a separate staging Firebase project through gcloud. Project `dilki-staging` now contains Android app `in.dilki.mobile.stg`, with billing disabled and a dedicated FCM-only sender identity. The TEST VPS uses that project/package pair and its authenticated validation-only FCM request passes. The old development project, local app data and sessions remain preserved. Public application routes still return HTTP 503 pending explicit tester access and deferred provider setup.

Work remains on `codex/android-production-readiness` in the isolated consolidation checkout. The [staging handoff](../infra/04-staging-firebase.md) records the signed AAB, Firebase resources, build configuration and verification boundary. Calling/push gates now support explicitly enabled dev and staging builds; production remains disabled. The AAB is signed by the existing upload key and is intended for a separate Dilki Staging Play listing. No Play upload or production project was created.

## Remote developer-team TEST bootstrap — 21 December 2026 UTC

The owner subsequently chose to skip Google billing setup and continue FCM independently. A protected server credential was created for the existing FCM-only service account and mounted into the worker; TEST call/chat push is enabled. An authenticated validation-only request passed without delivering a notification. Google billing and the Vision API remain disabled, no project roles were changed, and public application routes remain closed. Physical-device delivery and photo moderation remain pending. This supersedes the initial credential/push status below.

The owner provisioned a Hostinger KVM 2 VPS, authorized SSH setup through the dedicated public key, and added DNS-only test API/RTC records for `62.72.13.62`. Infrastructure work continues on `codex/android-production-readiness` in `/Users/apple/.codex/worktrees/dilki-dev-consolidation/Dilki.in`; freshly verified `origin/dev` remains `8228e147d5f3795207a5f69d48d8925688f19251`. The [remote TEST runbook](../infra/03-remote-test-server.md) records the Dockerfile, environment override, private runtime state and acceptance boundary.

The new server has key-only SSH, firewalling, Fail2ban, automatic security updates, Caddy HTTPS, PostgreSQL, Valkey, LiveKit and real ClamAV. All 52 application migrations are applied to its fresh database. The API is healthy on loopback and the worker starts under the non-root Linux image. All public application routes remain closed with HTTP 503 until explicit team admission and provider setup are ready. No local account data, sessions, existing APK, signing key or unrelated original-workspace edits were replaced.

The existing Android dev client and backend use Firebase project `dilki-development`. Read-only Google inspection found its billing and Vision API disabled; the owner asked why that project was selected. No Google project, billing, API, IAM or service-account key change has been made. The production Firebase/package decision, real moderation/server push credentials, payment webhook setup, test-account admission, device media acceptance and the signed AAB remain pending. This remote deployment supersedes only the earlier statement that no test VPS existed; the local-only production blockers still apply.

## Android production preparation and obsolete mock cleanup — 21 December 2026

The owner confirmed Android for the first release (Q1), iOS for Q2, and live recharges, paid calls and host withdrawals as Android launch requirements. Work starts from merged `origin/dev` at `8228e147d5f3795207a5f69d48d8925688f19251` on `codex/android-production-readiness` in the isolated consolidation checkout. The [production readiness plan](../planning/android-production-readiness.md) records the actual local/test-only money, communication and push gates; this is not authorization to bypass them or a claim that live providers are ready.

The owner subsequently selected remote developer-team testing through a Play internal-test AAB while live provider approvals are pending, and authorized the first upload keystore. The key is stored outside Git under `/Users/apple/.local/share/dilki/signing`, with protected credentials and backup instructions. Git-ignored signing properties in the original and isolated workspaces reference the same key. Signing verification and all three Gradle release signing configurations pass; Play registration, off-device backup, a remote HTTPS test backend and the AAB itself remain pending. Existing app sessions and runtime services were not changed.

At the owner's request, eight obsolete untracked mock files were removed from the original workspace after verifying and archiving their exact bytes. Its unfinished profile-test edits were archived and the reviewed test restored; working unit tests remain. The archive and hash manifest are outside the active project at `/Users/apple/.codex/worktrees/dilki-production-readiness-audit/obsolete-local-drafts`, and the recovery branch retains the originals. All fifteen replaced PNG paths were already absent from the active app and `dev`. The remaining generated admin file, two whitespace-only upload-controller edits, four architecture exports and local landing-page plan stay preserved. No application data, session, service, live provider setting or shared APK was changed.

## Branch consolidation into dev — 21 December 2026

The owner requested auditing branches ahead of `dev` and consolidating their changes into `dev`. Fresh remote verification found `origin/dev` at `520aca1effe9f8a438dbc7ab89d2839007d40063` and, after concurrent dependency merges, `origin/main` at `24b59c58cb15828018c8f4d94863d3f53e0c9d71`. The candidate on `codex/consolidate-into-dev` combines the complete current `main` history, including all five dependency updates from PRs #65 through #69. It includes the static website, deployment-command fixes, Google ownership verification, dependency updates and existing `dev` implementation together. The production website continues to publish from `main`.

Validation uses `/Users/apple/.codex/worktrees/dilki-dev-consolidation/Dilki.in`. Conflict resolution retains the admin browser scripts and test dependency, the newer `@fastify/proxy-addr` update and both branch-context histories, then regenerates the shared lockfile. The earlier `codex/publish-static-landing` changes match the aggregate patch merged in PR #61; `codex/fix-web-deploy-command` matches PR #62. The older `codex/public-landing-page` implementation is superseded by that published website. Its account-deletion documentation link is restored now that the target document is present in the combined tree. All three older website branches are also merged for ancestry; each history merge was verified to leave the combined file tree unchanged.

The recovery-only `codex/calling-local-backup` snapshot remains excluded under the recovery instructions below. The original workspace stays on `codex/admin-financial-kyc-withdrawals-users`; its seventeen unfinished/unrelated paths and all existing review-worktree edits remain preserved. Their pre-integration status and file hashes are recorded outside the repository in `/Users/apple/.codex/worktrees/dilki-dev-consolidation-audit/preserved-worktrees.json`. No branch or worktree is deleted, and no APK, installed application, user session, live database or runtime configuration is changed by this integration.

The combined backend checks exposed a timestamp precision boundary: PostgreSQL can round `clock_timestamp()` into the next millisecond when storing it in these columns. Payout OTP/proof invalidation now truncates its database timestamp before storing it, so a rejected send or resend cannot leave a briefly valid old proof. The call-cleanup regression fixture explicitly makes its retry overdue instead of racing the same rounding boundary. Both existing regressions failed without diagnostic delays and passed after the focused fixes; no schema migration is required.

## Static website publication — 16 December 2026

The owner requested publishing only the public landing website to `main` and the existing Cloudflare Worker `dilki` at `dilki.in`. Release work is isolated in `/Users/apple/.codex/worktrees/dilki-web-main/Dilki.in` on `codex/publish-static-landing`, based on freshly verified `origin/main` at `3b9561fab30e31ddc63d4de9c27aa58bc549ffe1`. Website implementation was first prepared in the separate `codex/public-landing-page` workspace. No mobile, backend or admin implementation changes from `dev` are included in this release.

The website exports HTML, CSS, JavaScript, images and fonts into `apps/web/out`; the root Wrangler configuration uploads only that directory. Policies remain visibly labelled drafts for the owner's legal review. The confirmed support address is `support@dilki.in`. Existing app services, APK, data, sessions and unfinished source-workspace changes remain preserved. See the [website runbook](../../apps/web/README.md) and [legal review notes](../planning/website-legal-review.md).

## Local validation for dev integration — 16 December 2026

The owner authorized merging [PR #55](https://github.com/RahulMirji/Dilki/pull/55) into `dev` after local checks because the GitHub Actions monthly allocation was exhausted. The published website remains separate on `main`, as explicitly requested. Validation uses the isolated checkout at `/Users/apple/.codex/worktrees/dilki-local-pr-check/Dilki.in`; the original workspace retains its seventeen unfinished/unrelated files and private runtime state.

The fresh run identified and fixed a [claimed-delivery lock race](realtime-audit-fixes.md#pre-merge-worker-contention-fix--16-december-2026) affecting receipt exports and deletion reminders. Deterministic regressions reproduce the previous failure and retain restriction/restoration checks. The PR records the final local validation totals and merge result. Subsequent work must verify the current remote `dev` and PR state before relying on the earlier draft-status entries below.

Final local checks pass 525 backend tests, 2,066 mobile tests and 25 native Android tests, plus 22 admin browser workflows, the production admin build/typecheck, deterministic contracts, lossless asset comparison, repository checks and the production dependency audit. The mobile run retains 436 missing-reference visual skips. Physical two-device media, background push/PiP and iOS acceptance remain pending. No APK is built or installed, and no live-data migration or deployment is performed for this integration.

## Local changes prepared for dev — 16 December 2026

The owner requested a PR into `dev` for the completed local changes. The realtime fixes and mobile motion pass are included in the existing draft [PR #55](https://github.com/RahulMirji/Dilki/pull/55) on `codex/admin-financial-kyc-withdrawals-users`, alongside its admin operations work. A fresh fetch confirmed the previous branch tip at `499d07a14081922952816b889af620d2afe2a2fc` and `origin/dev` at `82392679977673e77597d240a69b0f312ee122c3` before integration. This entry supersedes the uncommitted status in the historical entries below.

Validation uses an isolated checkout containing the completed changes. The subsequent all-branch audit added the previously ignored wallet-reference asset extractor after Node 24 syntax validation, bringing the local integration to 86 paths. Its reference input and generated art were already tracked; existing art was not regenerated. The twelve preserved unfinished paths, four unrelated architecture exports and the earlier landing-page plan remain outside the PR. Runtime configuration, the shared APK, application data and login sessions remain unchanged. No application migration, deployment or device installation is part of this PR handoff. The realtime index migration still requires the normal backend rollout; live payments and payouts remain disabled.

Fresh integration checks pass 523 backend tests, 2,066 Flutter tests and 25 native Android tests, plus the admin production build/typecheck, deterministic contract generation, lossless radar-asset comparison and repository checks. The Flutter run retains 436 missing-reference visual skips. Backend checks use disposable native PostgreSQL 17.11 and Valkey 9.2.1, with UTC and PostgreSQL fsync enabled; hosted CI uses its separately pinned service versions. Physical-device acceptance and hosted CI are not claimed by these local checks.

## Mobile motion pass — 15 December 2026

The owner approved the [mobile motion pass](mobile-motion.md), excluding sliding tab indicators, magnetic buttons, mouse spotlights, directional slides and drag-and-drop. The work stays uncommitted on `codex/admin-financial-kyc-withdrawals-users`. Read-only remote verification still showed branch tip `499d07a14081922952816b889af620d2afe2a2fc` and `origin/dev` at `82392679977673e77597d240a69b0f312ee122c3`. No PR or branch was changed. Preserve the earlier realtime fixes, all twelve unfinished paths and runtime state. Chat deletion now offers a five-second Undo window before its existing endpoint is called; no backend or contract change is included in this pass.

## Realtime audit fixes — 13 December 2026

The owner authorized the [realtime audit fixes](realtime-audit-fixes.md), automatic funded-time cutoff and five/three/one-minute recharge reminders. Changes remain uncommitted in this workspace on `codex/admin-financial-kyc-withdrawals-users`, based on verified local/remote tip `499d07a14081922952816b889af620d2afe2a2fc`; `origin/dev` was verified at `82392679977673e77597d240a69b0f312ee122c3`. Existing admin PR #55 was not changed. The twelve unfinished paths, runtime configuration, account data and login sessions remain preserved. The new additive indexes were tested only in disposable databases; local and production backends remain undeployed for this task. Recheck remote state before integration.

## Registration and payment insights — 11 December 2026

Work continues in the original workspace on `codex/admin-financial-kyc-withdrawals-users`, in the existing single draft [PR #55](https://github.com/RahulMirji/Dilki/pull/55) into `dev`. The owner requested registration cohorts, paying/nonpaying counts and fuller account details, then specified a colored bar graph with filters at the top right. Overview and Users default to a seven-day grouped bar chart with India-time today/yesterday/three-day/seven-day filters and links to exact directory cohorts. Payment counts and history retain `finance_read`; TEST recharges remain separate from disabled live payments.

The [operations runbook](admin-operations.md#registration-and-payment-reporting) defines the cohort semantics, permissions and additive migration. After disposable validation, the reporting migration was applied to the existing local database following a private PostgreSQL 18 backup. Hashes of users, mobile/admin sessions, ledger balances and financial KYC matched before and after migration. Only the local API was reloaded; the existing worker, runtime settings, APK, all mobile source files and twelve unfinished paths remain preserved. Production remains undeployed. Verify current remote/CI state before integration.

## Active workspace update — admin operations implementation

The owner approved the [admin operations plan](../planning/admin-kyc-withdrawals-users-plan.md), multiple agents and one PR into `dev`. Work continues on `codex/admin-financial-kyc-withdrawals-users`, created from freshly fetched `origin/dev` at `82392679977673e77597d240a69b0f312ee122c3` after [PR #54](https://github.com/RahulMirji/Dilki/pull/54) merged. The [operations runbook](admin-operations.md) covers Financial KYC, Withdrawals and Users, restricted capabilities, durable reconciliation, audit records and rollout.

Only authorized administrators may cancel admin-origin deletion before erasure. Mobile self-restore reports that boundary in all five languages; existing user-origin restoration stays available under its existing rules. Account actions revoke access while preserving financial evidence and the existing safe cleanup/finalization workers.

All twelve unfinished paths below, runtime configuration, existing APK, data and login remain protected. Tests use disposable accounts, databases and media. No migration has been applied to the existing local or production application database; no user account, service, APK or provider setting is changed by this implementation handoff. Live payments, tax deductions and numbered warning penalties remain disabled. The implementation passes 516 backend tests, 2,027 mobile tests (436 missing-reference visual skips), 14 browser workflows, deterministic contracts, admin build/typecheck, dependency audit and repository checks. Verify current remote state before integration.

## Active workspace update — RazorpayX TEST payouts, 10 December 2026

The owner reported a failed mobile CI aggregate after the review push. GitHub confirmed shard 3 exceeded its ten-minute deadline while still processing frames; no assertion failed. The [CI capture optimization](../../apps/mobile/test/parity/README.md#missing-reference-capture-in-ci) avoids PNG export for missing-reference comparisons that already skip, while retaining widget assertions, real-reference comparisons, strict missing-reference failures and explicit responsive exports. Four shards, the existing deadline and the aggregate guard stay intact. This CI-only follow-up preserves product code, the published APK, live-payment/tax settings and all twelve unfinished paths.

The isolated local gate passes 2,024 mobile tests with the same 436 missing-reference skips; shard 3 independently passes 494 tests with 106 skips. Focused checks cover strict missing-reference failure, existing-reference mismatch detection, manual capture and responsive exports. A 29-frame comparison reduced wall time from 20.88 to 15.86 seconds and CPU time from 10.16 to 5.01 seconds on the same machine. Repository and test-runner checks also pass; this local timing does not predict an exact hosted-runner duration.

The owner requested applying confirmed review findings to [PR #54](https://github.com/RahulMirji/Dilki/pull/54) and pushing the fixes to the existing branch. The [review record](test-payouts-kyc.md#pr-54-review-fixes) covers payout status preservation, operator-only review recovery, KYC correction and beneficiary-edit recovery, provider boundaries, purpose-bound OTP retries and consistent wallet reads. Keep this one PR into `dev`; the financial admin UI remains deferred. This review follow-up does not deploy, rebuild the earlier APK, alter app sessions or activate live payments/tax deductions. The reviewed candidate passes 468 backend tests, 2,021 mobile tests (436 missing-reference visual skips), deterministic contract generation, repository checks and the production dependency audit. The twelve unfinished paths and prior runtime/APK hashes remain unchanged.

The owner requested one consolidated PR from `codex/razorpayx-payouts-kyc` into `dev`, including the authorized TEST payouts/KYC implementation and the approved auth, Earnings and native branding redesigns. Keep this work together; preserve the twelve unfinished paths below outside the PR. Live payments and tax deductions remain disabled.

The owner approved and requested implementing the [three-state KYC status design](test-payouts-kyc.md#approved-kyc-status-redesign--10-december-2026). The **49,990,487-byte** profile ARM64 APK supersedes the button-centring artifact below. The status card now contains its history; the compact tracker is centered; approved KYC reuses the green success animation; rejected KYC shows the public reason and correction action. Review status refreshes while visible and on resume. All 84 focused checks, 2,020 mobile tests, 456 backend tests, admin build, dependency audit and repository gates passed; 436 missing-reference visual checks skipped. Update installation and native inspection preserved encrypted login storage, the original install date, the existing in-review KYC record and all twelve unfinished paths. Live payments and tax deductions remain disabled. Continue on the current branch; the freshly fetched `origin/dev` remains `9313edc` at this handoff.

The owner then identified a low Complete KYC label in the compact button. The [centring fix](mobile-size-budget.md#compact-payout-button-centring--10-december-2026) makes the shared label/icon layout height-aware and retains the default-height baseline. A rendered test reproduced the 8.33 dp offset before the fix; rendered centring, 37 focused checks and the full 1,988-test isolated mobile gate passed before rebuilding. The **49,978,655-byte** profile ARM64 artifact supersedes the earlier Earnings build. Update installation preserved login storage, app data and the twelve unfinished paths; live payments and tax deductions remain disabled.

The owner explicitly requested implementing the [approved Earnings screen reference](test-payouts-kyc.md#approved-earnings-screen-redesign--10-december-2026) after the earlier APK exposed only the payout-breakdown change. The **49,979,003-byte** profile ARM64 build now contains the balance/profile card, KYC/account rows, separate period card with filter, shared language pill and compact activity/history in all five languages. Complete KYC changes to Withdraw only after approval and still respects availability, balance, offline and cooldown gates. Withdrawal history retains original-attempt recovery when new withdrawals are blocked. The full isolated mobile gate passed 1,986 tests with 436 missing-reference visual skips; final alignment checks passed. Live payments, tax deductions, app storage and all twelve unfinished paths remain protected.

The owner confirmed the [payout deduction boundary](test-payouts-kyc.md#approved-deduction-boundary--10-december-2026): retain ₹100 minimum, rolling 24-hour acceptance, approved financial KYC and OTP. The withdrawal confirmation now itemizes platform fee, TDS, GST and net in all five languages, with zero deductions while tax policy awaits CA confirmation. Mobile rejects nonzero host fees/withholding; existing database constraints and live-mode rejection remain intact. A phone-number mismatch is not a tax-rate rule. No live activation, runtime configuration or unfinished-file changes are included.

The owner then requested the [payout breakdown emulator handoff](test-payouts-kyc.md#payout-breakdown-emulator-handoff--10-december-2026). The **49,971,795-byte** profile ARM64 APK supersedes the auth-only artifact below. Size/freshness and installed/download hash checks passed. Encrypted login storage and the existing host session remain intact. The emulator is on Earnings; that host's incomplete KYC and payout setup still gate withdrawal confirmation. No approval, OTP or withdrawal was manufactured for the preview. Tax deductions and live payments remain disabled; all twelve unfinished paths remain unchanged.

The owner then requested active Get OTP styling with phone validation and a matching OTP verification screen. The [shared auth layout](phone-login-redesign.md) reuses the existing illustration and panel while aligning Verify with Get OTP, including keyboard clearance. Invalid/empty numbers never request a code or advance. The 49,971,351-byte profile ARM64 APK supersedes the preceding image-collapse build and is installed on the emulator with app data preserved. Native OTP inspection used a restored visual route with a sample number and sent no SMS. All twelve unfinished paths and the disabled live-payment boundary remain intact.

The final auth candidate passed the isolated full mobile gate with 1,982 tests and 436 missing-reference visual skips, including localization, analysis and the content gate. It also retains code-entry focus across keyboard layout changes and prevents duplicate OTP requests. The updated validation excludes the twelve preserved unfinished paths as before.

The owner's next refinement deepens the lavender panel and keeps its heading/subtitle when the keyboard opens. The illustration area now shrinks and releases extra top spacing instead of conditionally removing form text. The [login record](phone-login-redesign.md) covers localized sizing, input visibility and preserved keyboard clearance. The 49,972,883-byte profile ARM64 APK supersedes the preceding color/heading build and is installed on the emulator with app data intact. All 76 focused checks and mobile checks passed. No live-payment activation or unfinished-file changes are included.

The owner subsequently approved a lavender phone-form background and restored the large localized heading without an underline. The top artwork and existing controls remain unchanged. The [login record](phone-login-redesign.md) covers this limited update and keyboard preservation. Its 49,971,023-byte profile ARM64 APK supersedes the earlier branding build and is installed on the emulator with app data preserved. All 76 focused checks and mobile checks passed. Continue preserving the twelve unfinished paths and the existing disabled live-payment boundary.

The owner also selected the clean [chat-and-heart logo](native-app-branding.md) for the launcher and native startup screens. The resulting 49,970,075-byte profile ARM64 APK supersedes the earlier login-only build and is installed on the emulator with app data preserved. The full isolated mobile gate passed 1,961 tests, with 436 missing-reference visual skips. The launcher and native cold-start mark were observed; native iOS build/device acceptance remains pending. This branding work stays on the current branch and preserves all twelve unfinished paths.

The owner subsequently approved and refined the [combined phone login redesign](phone-login-redesign.md) using supplied artwork. The latest design uses a square image behind a cream form with 32 dp rounded upper corners. The illustration stays visible above the keyboard and Get OTP remains 5 dp above it; the closed-state form sits higher. Startup/account gates remain intact. The 49,466,449-byte profile ARM64 APK is installed on the emulator, with 83 focused checks passing for this layering update. The twelve unfinished files below remain preserved; no live payment activation or account data reset is included. Earlier collapsed-header and rounded-image builds are superseded.

At the owner's request, the original workspace now uses `codex/razorpayx-payouts-kyc`, created directly from freshly fetched `origin/dev` at `9313edc`. [PR #53](https://github.com/RahulMirji/Dilki/pull/53) is merged into that base. The [RazorpayX payout/KYC plan](../planning/razorpayx-payouts-kyc-plan.md) audits the empty backend scaffolds, existing TEST INR ledger, mobile diamond contracts, private-document gap and deletion-only step-up implementation.

The owner authorized implementing the complete TEST payout/KYC plan with a ₹100 minimum, one accepted withdrawal per rolling 24 hours and OTP confirmation. The [implementation and setup guide](test-payouts-kyc.md) covers the additive schema, API/worker, private documents, manual review, rupee contracts and durable recovery. No RazorpayX account/test access exists yet; external provider acceptance remains pending. Live collections and live payouts stay disabled, and TEST earnings never become LIVE balances. Implementation validation preserved runtime state. The subsequent owner-requested [emulator handoff](test-payouts-kyc.md#local-emulator-handoff--10-december-2026) privately backed up and migrated the local database, enabled selected-host simulation and installed the 49,714,538-byte profile ARM64 APK while preserving app data and the caller login. All twelve unfinished paths below remain byte-for-byte intact and excluded from the clean validation candidate. Continue on this branch; verify remote state before integration.

## Non payout completion update — 8 December 2026

On 9 December the owner authorized reviewing [PR #53](https://github.com/RahulMirji/Dilki/pull/53), fixing confirmed issues and merging into `dev` after all checks pass. Review fixes cover warning-safe active calls and report/block recovery, durable outbound uncertainty, receipt date selection, zero-star favorite controls and blank local About configuration. Continue preserving the twelve unfinished paths. Verify the PR's current merge state and remote `dev` before starting follow-up work; this dated note is not a branch-switch instruction.

The owner authorized one PR into `dev` for the eleven missing non-payout operations and deletion reminders. Work continues in the original workspace on `codex/non-payout-api-completion`, created from freshly verified `origin/dev` at `cbb2c19`. The [implementation record](non-payout-api-completion.md) describes contracts, worker behavior and configuration gates. The owner selected warnings only; numbered penalties, payouts and live payments remain disabled. The twelve unfinished files listed below remain byte-for-byte preserved and excluded. Clean candidate validation uses a temporary clone without those unfinished edits. Recheck remote state before acting on this snapshot.

## Leaderboard photos and responsive Home update — 6 December 2026

The workspace remains on `bug-fixes`; a fresh remote check found `origin/dev` at `edeb8fb`. The owner requested host photos, a physical-phone image investigation, adaptive Home identity and an APK. Local/test leaderboard preference migration was applied after a private backup. The [leaderboard record](host-leaderboard.md) and [size budget](mobile-size-budget.md#leaderboard-photos-and-responsive-home-header--6-december-2026) document checks and the 49,869,969-byte profile ARM64 APK. The emulator update preserved its session; the owner chose to retest the physical phone separately. Existing unfinished files and financial history remain preserved.

## MVP wallet update — 5 December 2026

The actual workspace is on `bug-fixes` at `edeb8fb`, matching the remote `dev` tip verified before this change. No branch switch or new branch was made. The owner authorized the [MVP wallet update](../planning/diamond-wallet-mvp-update-plan.md) and selected [whole-diamond call rounding, delivery-settled chat blocks and legacy-fund preservation](../adr/0005-mvp-diamond-billing.md). Local pricing version 3 is published after private backup and additive migrations. Existing balances, orders, financial history and sessions remain intact. The [local runbook](razorpay-wallet-local.md#mvp-verification-and-local-publication) records checks and the 49,695,511-byte profile APK installed on the emulator. Physical media and iOS acceptance remain pending. All twelve unfinished files below remain unchanged. Older working-branch instructions are dated history.

## Wallet implementation update — 4 December 2026

Work continues on `codex/razorpay-wallet`. The owner authorized the local/test Razorpay feature and deferred refunds as well as payouts. The working tree now includes the additive financial migration, exact ledger/holds, test checkout and recovery, paid calls/chat, host INR accrual and versioned admin pricing. See the [local wallet runbook](razorpay-wallet-local.md) for temporary rates, configuration, limits and pending physical acceptance. The twelve unfinished files below remain excluded and preserved. Earlier planning-only statements below describe their dated audit, not the current implementation. No live payment activation is included.

## Active workspace update — Razorpay planning, 4 December 2026

At Rahul's request, the original workspace now uses `codex/razorpay-wallet`, created from freshly pulled `dev` at `20dfec4`, matching `origin/dev`. The fetched remote confirms chat PR #43 merged; the previous `codex/chat-feature` tip `262c7c6` is an ancestor of `origin/dev` and has the same file tree. Retain that branch as history.

This branch starts the [Razorpay user-wallet plan](../planning/razorpay-wallet-integration-plan.md) and [client commercial questionnaire](../planning/wallet-commercial-questionnaire.md). Current work is documentation only. Host payouts are excluded. No SDK, schema, runtime, app configuration or payment credentials have changed. All 12 unfinished local files listed below remain byte-for-byte unchanged, verified by SHA-256 before and after switching branches. Ignored runtime files and app sessions remain intact.

The owner subsequently asked the development team to select provisional voice/video rates, ten free daily messages, paid-message pricing and host earnings. [Development wallet economics](../planning/development-wallet-economics.md) records those decisions and the Razorpay/tax/cost model. The owner then selected one displayed diamond per voice minute and three per video minute, preserving ₹3/₹9 charges and existing host/margin calculations. One displayed diamond represents ₹3, with 300 integer subunits underneath. Paid billing and earning accrual remain unimplemented; host payouts remain excluded.

The owner then requested a complete code-based plan for all UI payment gates. The [paid wallet feature plan](../planning/paid-wallet-feature-plan.md) covers Home/profile/Quick Match rates, unchanged chat-header call controls, recharge return paths, proposed database tables, server billing, daily chat allowance, host earnings and phased validation. A fresh fetch still found `origin/dev` at `20dfec4`; this remains planning-only work.

This update supersedes the older active-workspace instructions below. Future payment implementation belongs on `codex/razorpay-wallet`; verify the remote again before relying on this snapshot.

## Active workspace update — 4 December 2026

The original workspace remains on `codex/chat-feature`, based on `origin/dev` at `0a2df79`. The working changes implement [durable local/test text chat](text-chat.md): offline host delivery, explicit request acceptance, account-scoped encrypted retry recovery, authenticated realtime events, Android notifications and the shared in-call conversation. These changes do not implement paid messaging or iOS native push. Both participants require explicit local/test admission; chat does not depend on or modify calling presence.

The same working changes now include the owner-approved conversation/request row redesign and participant-authorized profile photos. The latest refinement removes the request toggle, enables reception by default even for legacy off values, enlarges request photos and uses matching blue Accept/red Decline pills. Per-request consent, call settings and the existing theme remain intact. Fresh remote verification for this redesign still found `origin/dev` at `0a2df79`.

All 12 unfinished local files listed below remain byte-for-byte unchanged and are excluded from the chat PR into `dev`. Validation uses a separate clean checkout so the preserved camera/avatar tests and mock files do not change the candidate's gate results. The PR includes durable chat, default-enabled request reception, participant photos and the approved row layouts; Chats and Requests remain visible for both roles, with an empty user-side Requests state. Keep ignored runtime credentials, media, APKs and app sessions intact. This update supersedes the active-branch instructions below; retain earlier branches as history.

## Active workspace update — 3 December 2026

At Rahul's request, the original workspace at `/Users/apple/Clinet Projects/Dilki.in` now uses `codex/chat-feature`, created directly from freshly fetched `origin/dev` at `0a2df79` after PR #42 merged the host-profile recovery work. All 12 unfinished local files listed below remain preserved byte-for-byte. This branch is the starting point for the chat feature; no chat implementation has been added yet.

This update supersedes the active-branch instructions below. Retain the previous branches as history and verify remote state before acting on this snapshot.

## Current workspace update — 3 December 2026

The active workspace now uses `codex/host-profile-recovery`, created directly from freshly fetched `origin/dev` at `4ebbf5d` after [PR #41](https://github.com/RahulMirji/Dilki/pull/41) merged. It fixes the confirmed shared-IP rate-limit collision and profile cooldown handling: protected API traffic has a separate coarse IP budget, public/auth/admin traffic retains its stricter limit, and validated per-user budgets remain authoritative. Profiles honor `retry_after`, pause retries and presence reads during the countdown, and show one retry action without overlapping call controls. The historical Home/feed request burst's source remains unconfirmed and is not changed speculatively. All 12 unfinished local files listed below remain preserved unchanged. The current source also contains the five error-UI batches: measured recovery cards and retained error causes, verification/upload recovery, per-section messages, conservative profile call gating and readable photo/form feedback in all five languages. These changes do not implement payments or payouts. The source also includes the [real Quick Match allocation flow](quick-match.md), using existing local/test call admission, language-first fallback and durable cancellation. A clean 48,382,585-byte profile ARM64 APK containing these fixes was installed as an update on the USB phone and emulator on 3 December 2026; app data was preserved. See the [device handoff](foreground-voice-calls.md#quick-match-device-installation-3-december-2026).

The PR candidate updates four existing error-message assertions in `basic_profile_test.dart` from the clean base version. The original workspace’s unfinished camera/avatar edits in that file remain byte-for-byte unchanged and are not included; its remaining working diff can therefore also show reversions of those newly committed message assertions.

This update supersedes the active-branch instructions below. The `codex/next-work` discovery changes are merged into `dev`; retain that branch as history.

## Previous workspace update — 3 December 2026

At Rahul's request, the original workspace at `/Users/apple/Clinet Projects/Dilki.in` now uses `codex/next-work`, created from local `dev` after `git pull --ff-only origin dev` reached `f0913c6`. A fresh fetch before opening the discovery PR confirmed that `origin/dev` remains at this commit and includes merged notification-preferences PR #36. All 12 unfinished local files listed below remain unchanged and are excluded from the PR.

The branch contains the approved Home header, wider cards, progressive edge fades, shared liquid-glass navigation, animated Quick Match shortcut, online-recency discovery and real new-online notifications. Filters use the existing API and PostgreSQL host capabilities/languages; current selections and pagination remain consistent across Apply, Reset and request failures. [PR #41](https://github.com/RahulMirji/Dilki/pull/41) targets `dev`. Review fixes cover loading/fade transitions, stable host navigation, generation-scoped polling and removal of obsolete search calls and translations. The workspace override pins `websocket-driver` to the patched 0.8.2 release so the backend audit can run its tests. Validation uses an isolated checkout so the preserved unfinished tests and mock files do not affect the candidate. No new APK is built for the PR.

This update supersedes the older snapshot's instructions to continue work on `codex/notification-preferences`. Use `codex/next-work` for the next task; retain the older branch descriptions as history and verify remote state again before acting.

## Historical snapshot — 2 December 2026

| Field | Detail |
|---|---|
| Status | Verified snapshot on **2 December 2026, Asia/Kolkata**, after PR #35 merged and notification PR #36 integrated current `dev`. Branch tips can change; fetch and verify before acting. |
| Purpose | Record which branches contain the calling implementation, where future work belongs, and how unfinished local files were preserved. |
| Owner | Rahul Mirji. Imtiyaz Akiwat owns the Safety and notification-preference branches listed below. |
| Related | [Foreground calling runbook](foreground-voice-calls.md), [background/PiP plan](android-background-calling-plan.md), [Safety handoff](voice-calls-safety-handoff.md), [contribution workflow](../../CONTRIBUTING.md) |

## Branch map

| Branch | Contents and verified state | What to use it for |
|---|---|---|
| `origin/dev` | Integration branch at `f84c08c`, which merged Safety PR #35 after calling PRs #39 and #40. It includes 30-minute background availability, call history, participant-authorized CALL reports, durable call revocation and encrypted report retry recovery. | The current merged foundation for feature branches and PR targets. |
| `codex/android-background-calls` | Feature branch at `99312ec`, created from `origin/dev` at `657ea15` after PR #38. Its Android calling, background availability, call history and review fixes are merged through PRs #39 and #40. | Retained calling history. Physical-device acceptance remains documented in the calling handoffs; iOS runtime work is deferred. The original folder now continues notification-preference integration on `codex/notification-preferences`. |
| `feature/calling` / `origin/feature/calling` | Documentation commit `71da5b3` is merged through PR #38. The branch contains the merged foreground foundation and branch guide. | Retained history. Rahul explicitly requested the new background-calling branch above; do not switch back automatically or open a duplicate baseline PR. |
| `codex/foreground-calls` / `origin/codex/foreground-calls` | Implementation branch at `060e4b2`. Its complete history is merged through PR #37. The runtime implementation matches `origin/dev`; subsequent branch-context documentation is absent here. | Historical reference for the completed foreground implementation. No second merge or duplicate PR is needed. |
| `codex/calling-local-backup` / `origin/codex/calling-local-backup` | Recovery commit `47ce1c6` captures the original 124 uncommitted paths before the working folder was aligned with merged `dev`. It includes older calling copies and the 12 unfinished files below. The snapshot was verified against file hashes and pushed to origin. | Recovery and selective comparison only. It is an exact preservation snapshot, **not a tested feature candidate**. Do not merge it wholesale into `dev` or restore its older calling copies over the reviewed implementation. |
| `codex/report-block` | PR #35 merged into `dev` at `f84c08c` on 2 December. Reviewed feature tip `8ff4128` contains reports, blocks, discovery filtering, CALL reports, durable call revocation and encrypted retries. | Retained Safety history. Automated API/worker and Flutter checks passed; deployed LiveKit 1.13.11 rejects initial/refreshed-token rejoin after room deletion. Physical two-phone acceptance remains required. |
| `codex/notification-preferences` | Open PR #36 integrates `origin/dev` at `f84c08c` through merge `da3b1db`, retaining calling and Safety. Settings persist per-account category choices and quiet hours; host locks use shared foreground/background availability. | **Current working branch.** Review and fix notification preferences here. Existing mandatory call delivery remains active; no optional campaigns are added. Physical two-device settings acceptance remains pending. |

PRs: [#40 — background availability and call history, merged](https://github.com/RahulMirji/Dilki/pull/40), [#39 — Android calling, merged](https://github.com/RahulMirji/Dilki/pull/39), [#38 — branch documentation, merged](https://github.com/RahulMirji/Dilki/pull/38), [#37 — foreground calling, merged](https://github.com/RahulMirji/Dilki/pull/37), [#35 — Safety, merged](https://github.com/RahulMirji/Dilki/pull/35), [#36 — notification preferences](https://github.com/RahulMirji/Dilki/pull/36).

At the historical PR #38 snapshot, local `dev` was at `8493932` while `origin/dev` was at `657ea15`. The current fetched `origin/dev` is `f84c08c`. Do not mistake a stale local `dev` pointer for the remote integration state.

## What is already committed and pushed

Earlier login, onboarding, profile, avatar-upload and host flows are in the merged `dev` history. PR #37 added:

- Local/test, allowlisted foreground voice and direct video calls through self-hosted LiveKit.
- Caller-requested, host-approved voice-to-video switching, scoped media credentials and camera consent.
- Call creation, acceptance, decline, cancellation, hang-up, deadlines, reservations and durable worker cleanup.
- Redesigned incoming/outgoing/active/ended screens, circular identity, preview swapping, camera flip and tap-to-hide controls.
- Recovery fixes for failed media joins/camera upgrades, attempt idempotency, early foreground cleanup, room preparation, database-clock deadlines and host languages.
- Additive call migrations, OpenAPI/generated Dart changes, local RTC setup, smoke tools and documentation.
- Android profile ARM64 APK-size safeguards with a hard **50,000,000-byte** ceiling.
- A documented plan for background media, native PiP, incoming push delivery and background host availability. Those features were planned in the merged baseline. This feature branch adds the gated Android service, FCM registration/delivery, native Android PiP and incoming-call presentation, pending physical acceptance. Background host availability remains planned.

At the last implementation verification, the reviewed snapshot passed 1,355 mobile tests and 174 backend tests. This records that snapshot's evidence; future changes require their own checks. Native floating calls, background push delivery, paid calling and complete Safety integration must not be inferred from the presence of UI controls or planning documents.

## Working folders

| Folder | Branch and role |
|---|---|
| `/Users/apple/Clinet Projects/Dilki.in` | Original workspace, now on `codex/notification-preferences` at Rahul's request. Use this for notification-preference integration and PR #36. Preserve the 12 unfinished files below separately from the PR merge and fixes. |
| `/Users/apple/.codex/worktrees/dilki-foreground-calls` | Clean PR #37 checkout on `codex/foreground-calls`; retained as an implementation reference. |
| `/Users/apple/.codex/worktrees/dilki-calling-local-backup` | Exact recovery snapshot checkout on `codex/calling-local-backup`. |

Separate worktrees share repository history, but have their own checked-out branch and files. A commit in one worktree does not automatically commit another worktree's local edits. That separation originally caused VS Code to keep showing 124 uncommitted paths in the original folder even though the calling code was pushed through PR #37.

The original folder was subsequently aligned with merged `dev`. The duplicate calling changes disappeared from its working diff. The 12 files below were preserved byte-for-byte and remain local working edits; their contents are also committed on the remote recovery branch. This guide and its repository-instruction link are the only changes in the subsequent documentation PR from `feature/calling` into `dev`.

## The 12 preserved unfinished files

Paths are relative to the repository root. These are not missing real backend implementations.

| File | Actual local content |
|---|---|
| `apps/admin/next-env.d.ts` | Generated Next.js type imports pointing to `.next/dev/types` instead of `.next/types`. |
| `apps/backend/src/modules/uploads/api/public-media.controller.ts` | Constructor whitespace only: `{}` changed to `{ }`. The real public-media API is already merged. |
| `apps/backend/src/modules/uploads/api/uploads.controller.ts` | The same constructor whitespace change. The real upload API is already merged. |
| `apps/mobile/test/unit/basic_profile_test.dart` | Unfinished camera/avatar tests referencing missing `livePhoto...` localization getters and `RestoredAvatarDraft`; the preserved edits produced 18 analysis issues. |
| `apps/mobile/test/unit/mock_contract_test.dart` | App-parser tests against a development mock server. The required `tool/mock_api/server.mjs` is absent from this workspace. |
| `apps/mobile/tool/mock_api/modules/onboarding.mjs` | Fake gender, role and permissions endpoints. Syntax check fails on a duplicate `rememberRole` import. |
| `apps/mobile/tool/mock_api/modules/profile.mjs` | Fake profile options, nickname checks and saving. Syntax check fails on a duplicate `age` declaration. |
| `apps/mobile/tool/mock_api/modules/uploads.mjs` | Fake storage/upload/moderation responses. Syntax check fails on duplicate `CONTENT_TYPES`. |
| `apps/mobile/tool/mock_api/modules/payouts.mjs` | Fake wallet, payout-method and KYC responses. Syntax check fails on duplicate `sign`; this is not real payment processing. |
| `apps/mobile/tool/mock_api/modules/onboarding.md` | Documentation for the fake onboarding endpoints. |
| `apps/mobile/tool/mock_api/modules/profile.md` | Mock profile documentation with duplicated old/new contract descriptions. |
| `apps/mobile/tool/mock_api/modules/uploads.md` | Mock upload documentation with duplicated old/new request formats. |

Do not stage these unfinished files automatically with new calling work. Repair and verify them in a deliberate follow-up if needed. Their presence can still fail the full local mobile gate even though the merged calling snapshot passed independently.

## PR validation without the preserved edits

The Android background-calling PR excludes all 12 unfinished files above. A detached review checkout at `/Users/apple/.codex/worktrees/dilki-android-background-review` runs the actual PR content without changing the original workspace. Its full mobile gate passes analysis, localization, content checks and 1,388 tests after the PR review fixes; 440 image-parity checks skip because reference PNGs are absent. The original workspace retains all 12 edits byte-for-byte, including its 18 profile-test analysis issues. This distinction does not remove the pending physical-device calling acceptance.

## Instructions for future agents

1. Check the actual current branch and worktree before editing. Continue Rahul's notification-preference integration on `codex/notification-preferences`, requested after Safety PR #35 merged. Do not switch back to a merged calling/Safety branch or create a replacement branch automatically.
2. Fetch origin and compare current tips. Treat commit hashes in this guide as a dated snapshot rather than permanent branch state.
3. Preserve the unfinished files and all ignored runtime configuration, credentials, APKs and symbols. Those ignored local artifacts are not part of the recovery commit.
4. Stage only files belonging to the requested task. Keep unrelated work intact.
5. Keep notification-preference updates in existing PR #36 against `dev`. PR #35 and PRs #37 through #40 are merged; do not reopen or duplicate their Safety/calling baseline. Fetch and recheck PR #36 mergeability after pushing.
6. Keep the recovery branch for safety. Do not delete branches/worktrees or overwrite preserved edits without Rahul's instruction.
7. Update this guide when branch ownership, active workspace, merge state or preserved-file status changes.

## Read-only verification commands

```sh
git fetch origin
git branch --show-current
git status --short --untracked-files=all
git worktree list
git log --oneline origin/dev..origin/feature/calling
git diff --stat origin/dev...origin/feature/calling
git diff --stat origin/dev origin/codex/foreground-calls
git merge-base --is-ancestor origin/codex/foreground-calls origin/dev
```

After PR #38 merged, `origin/dev` and `origin/feature/calling` have identical file trees, and the foreground-branch ancestry check succeeds. Comparing `origin/dev` with `origin/codex/foreground-calls` now shows only the later branch-context guide and `AGENTS.md` link. The new background-calling branch started at the exact `origin/dev` commit; this feature branch adds Android background calling and setup documentation. See the [Android handoff](android-firebase-setup.md) for its gates and the [iOS handoff](ios-calling-handoff.md) for deferred work.
