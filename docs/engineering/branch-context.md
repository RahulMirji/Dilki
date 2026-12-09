# Git branch context and working-copy guide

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
