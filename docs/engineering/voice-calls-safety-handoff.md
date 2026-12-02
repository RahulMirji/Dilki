# Voice calling: Safety handoff for Imtiyaz

## Current decision

Rahul authorized completing the Safety integration on 2 December 2026 after PR #40 merged. The implementation is on `codex/report-block` in PR #35. Calling still runs only for allowlisted accounts with `LOCAL_VOICE_CALLS_ENABLED=true` and `APP_ENV=local` or `test`. Enabling this non-billable mode in staging or production is rejected at startup.

JWT authentication, device/session ownership, participant authorization, approved-host eligibility, current consent and account-state checks remain enforced. Persisted blocks/reports, bidirectional admission checks, durable block generations, immediate termination delivery and CALL-context authorization are implemented on the feature branch. Pinned-server signaling rejoin checks passed; physical two-device acceptance remains required before closing the combined Safety acceptance.

## Integration points

- `apps/backend/src/modules/calls/infrastructure/prisma-calls.repository.ts`: create, accept, video upgrades and reconciliation share the interaction locks and check durable generations. Blocked peers cannot read private call photos.
- `apps/backend/src/modules/calls/application/calls.service.ts`: subscribes to committed-block events, ends affected calls through the repository and owns provider operations outside transactions. It rechecks revocation after credential signing or permission synchronization.
- `apps/backend/src/modules/calls/jobs/reap-calls.job.ts`: ordinary persisted reconciliation recovers generation changes and cleanup failures after process restarts, including a block followed immediately by unblock.
- `apps/backend/src/modules/blocks/index.ts`: publishes the interaction guard and event. See the [frozen Safety contract](safety-blocks-contract.md) for locks, generations, report authorization and deployment sequencing.

## Required behavior

1. Check both block directions before create and accept. A concurrent block and call mutation must serialize on the same participant locks.
2. Preserve the lock order: shared legal-publication lock, user rows in UUID order, pair advisory lock, session rows in UUID order, host profile, then call row.
3. After a block commits, terminate the pair's nonterminal call with a documented `BLOCKED` reason. Make terminal transitions and reservation release idempotent. Do not renew host presence or revive an ended call.
4. Persist cleanup intent before invoking LiveKit. Retry provider failures across worker/API restarts. A process-local event alone does not guarantee delivery.
5. Reconcile blocked pairs after reconnect, accept retries and worker restart. Never put RTC credentials in Safety records, logs, common events or an outbox.
6. Map `BLOCKED` to a localized terminal UI state and prevent new attempts. Report/block actions use authenticated persisted APIs; CALL reports derive their target from participant records.

## Self-hosted RTC caveat

Self-hosted LiveKit does not provide the same token revocation guarantees as LiveKit Cloud. Calling issues 30-second initial join tokens, stops issuing credentials after termination, deletes ended rooms and persists cleanup retries/tombstones. LiveKit can refresh connected participants' tokens. `DeleteRoom` alone does not prove that all previous credentials are revoked.

Before claiming strict blocked-call enforcement, test rejoin with both initial and refreshed tokens against the pinned server. Define and verify an enforcement deadline. Add a suitable admission/revocation boundary if the server cannot meet it. See the [official token lifecycle documentation](https://docs.livekit.io/frontends/reference/tokens-grants/).

The 2 December 2026 smoke run on LiveKit 1.13.11 proved that deleting an isolated room rejects both its initial token and an actual server-refreshed token while they remain valid. Both validation and WebSocket rejoin failed, and the room stayed absent. The deployed `room.auto_create:false` policy is essential because participant tokens have no room-creation grant. This proves rejoin denial after successful deletion; provider-outage retry duration and phone media-stop latency remain separate from that proof.

## Required evidence

- Both block directions reject create and accept.
- Racing block/create and block/accept cannot establish a forbidden call.
- Blocking an active peer ends both UIs and media within the agreed deadline.
- Duplicate block delivery, provider failure and restart leave no permanently busy participants or orphaned media.
- Initial and refreshed RTC credentials cannot sustain forbidden interaction beyond that deadline.
- Unblocking permits a new eligible call without reviving an ended call.

Production and paid calling require a separate release decision after Safety, billing and device acceptance are complete.

## Live video follow-up

The local allowlisted slice now includes direct video and caller-requested voice-to-video switching. Apply the same transaction-aware Safety pair checks to video call creation, host acceptance and `PrismaCallsRepository.answerVideo` before accepting an upgrade. Declined, expired or cancelled requests must never receive camera grants. On an interaction block, terminate the durable call and close the RTC room so both microphone and camera stop.

`LivekitProvider` limits initial voice grants to microphone and accepted video grants to microphone/camera; screen share and data publishing remain disabled. The native adapter derives camera state from real publications and performs teardown on end/logout/background. No live face detection, recording detection, content moderation or screenshot prevention is implemented by this change; the pre-existing display states are not evidence that these protections run.
