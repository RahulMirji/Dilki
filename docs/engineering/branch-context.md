# Git branch context and working-copy guide

| Field | Detail |
|---|---|
| Status | Verified snapshot on **1 December 2026, Asia/Kolkata**, after PR #39 merged. Branch tips can change; fetch and verify before acting. |
| Purpose | Record which branches contain the calling implementation, where future work belongs, and how unfinished local files were preserved. |
| Owner | Rahul Mirji. Imtiyaz Akiwat owns the Safety and notification-preference branches listed below. |
| Related | [Foreground calling runbook](foreground-voice-calls.md), [background/PiP plan](android-background-calling-plan.md), [Safety handoff](voice-calls-safety-handoff.md), [contribution workflow](../../CONTRIBUTING.md) |

## Branch map

| Branch | Contents and verified state | What to use it for |
|---|---|---|
| `origin/dev` | Integration branch at `7cb83c3`, which merged Android calling PR #39 after documentation PR #38. Its history includes PR #37 through `e2ea4aa` and calling commits `48f3a9b` and `060e4b2`. | The current merged foundation for feature branches and PR targets. |
| `codex/android-background-calls` | Feature branch created from `origin/dev` at `657ea15`, explicitly requested by Rahul after PR #38 merged. The original project folder is checked out here. It includes an opt-in Android active-call service, native PiP, durable development FCM delivery, animated incoming-call UI and setup documentation. Physical-device acceptance and background host availability remain outstanding; iOS runtime work is deferred. | **Current implementation branch for Android background calling.** [PR #39](https://github.com/RahulMirji/Dilki/pull/39) is merged into `dev`; the current uncommitted continuation adds [30-minute background availability and host activity](background-availability-history.md). Review fixes are tracked in the [follow-up](android-calling-review.md). Physical-device acceptance remains pending. |
| `feature/calling` / `origin/feature/calling` | Documentation commit `71da5b3` is merged through PR #38. The branch contains the merged foreground foundation and branch guide. | Retained history. Rahul explicitly requested the new background-calling branch above; do not switch back automatically or open a duplicate baseline PR. |
| `codex/foreground-calls` / `origin/codex/foreground-calls` | Implementation branch at `060e4b2`. Its complete history is merged through PR #37. The runtime implementation matches `origin/dev`; subsequent branch-context documentation is absent here. | Historical reference for the completed foreground implementation. No second merge or duplicate PR is needed. |
| `codex/calling-local-backup` / `origin/codex/calling-local-backup` | Recovery commit `47ce1c6` captures the original 124 uncommitted paths before the working folder was aligned with merged `dev`. It includes older calling copies and the 12 unfinished files below. The snapshot was verified against file hashes and pushed to origin. | Recovery and selective comparison only. It is an exact preservation snapshot, **not a tested feature candidate**. Do not merge it wholesale into `dev` or restore its older calling copies over the reviewed implementation. |
| `codex/report-block` | Imtiyaz's open PR #35: persisted text reports, standalone block, block list/unblock, discovery filtering and a proposed call interaction guard/event. | Safety implementation. Sync with `dev` after calling merges, reconcile shared files and agree real call integration before marking combined behavior complete. |
| `codex/notification-preferences` | Imtiyaz's open PR #36: persisted user/host notification preferences, category locks and quiet hours. It stores preferences; it does not implement push delivery. | Notification settings. Sync with current `dev` and verify the incoming-call policy against host availability. |

PRs: [#38 — branch documentation, merged](https://github.com/RahulMirji/Dilki/pull/38), [#37 — foreground calling, merged](https://github.com/RahulMirji/Dilki/pull/37), [#35 — Safety](https://github.com/RahulMirji/Dilki/pull/35), [#36 — notification preferences](https://github.com/RahulMirji/Dilki/pull/36).

The local branch named `dev` was still at `8493932` when verified. **`origin/dev` was already at `657ea15`.** The new background-calling branch uses that fetched remote baseline. Do not mistake the stale local `dev` pointer for the remote integration state.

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
| `/Users/apple/Clinet Projects/Dilki.in` | Original workspace on `codex/android-background-calls`. Use this for Rahul's continuing work. The 12 preserved files below survived checkout with identical SHA-256 hashes. |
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

1. Check the actual current branch and worktree before editing. Continue Rahul's background-calling work on `codex/android-background-calls`, which he explicitly requested after PR #38 merged. Do not create another replacement branch unless requested.
2. Fetch origin and compare current tips. Treat commit hashes in this guide as a dated snapshot rather than permanent branch state.
3. Preserve the unfinished files and all ignored runtime configuration, credentials, APKs and symbols. Those ignored local artifacts are not part of the recovery commit.
4. Stage only files belonging to the requested task. Keep unrelated work intact.
5. Open new background-calling PRs from `codex/android-background-calls` against `dev`. Both the foreground calling baseline and branch-context documentation PR are already merged.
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
