# Voice calling: Safety handoff for Imtiyaz

## Current decision

Rahul explicitly deferred Safety integration on 30 November 2026 so the first real foreground audio path could be completed. Calling runs only for allowlisted accounts with `LOCAL_VOICE_CALLS_ENABLED=true` and `APP_ENV=local` or `test`. Enabling this non-billable mode in staging or production is rejected at startup.

JWT authentication, device/session ownership, participant authorization, approved-host eligibility, current consent and account-state checks remain enforced. Block persistence, bidirectional block checks, committed-block delivery and abuse-report persistence are not implemented. Do not describe Safety issue #30 as complete.

## Integration points

- `apps/backend/src/modules/calls/infrastructure/prisma-calls.repository.ts`: `create()` and `action(..., 'accept', ...)` contain comments marking the transaction-aware interaction-guard insertion points.
- `apps/backend/src/modules/calls/application/calls.service.ts`: owns provider operations outside database transactions. Add a public call-side operation for terminating an affected pair; do not impersonate a participant or invoke a controller.
- `apps/backend/src/modules/calls/jobs/reap-calls.job.ts`: persisted reconciliation recovers after process restarts. Add a durable check for committed blocks missed by immediate delivery.
- `apps/backend/src/modules/blocks/index.ts`: the existing public feature seam remains scaffolding. Publish the real Safety contract here. Calling should consume that contract rather than query Safety tables directly.

## Required behavior

1. Check both block directions before create and accept. A concurrent block and call mutation must serialize on the same participant locks.
2. Preserve the current lock order: shared legal-publication lock, user rows in UUID order, session rows in UUID order, host profile, then call row. Coordinate additional Safety locks with this order.
3. After a block commits, terminate the pair's nonterminal call with a documented `BLOCKED` reason. Make terminal transitions and reservation release idempotent. Do not renew host presence or revive an ended call.
4. Persist cleanup intent before invoking LiveKit. Retry provider failures across worker/API restarts. A process-local event alone does not guarantee delivery.
5. Reconcile blocked pairs after reconnect, accept retries and worker restart. Never put RTC credentials in Safety records, logs, common events or an outbox.
6. Map `BLOCKED` to a localized terminal UI state and prevent new attempts. Wire real report/block actions separately from their current visual screens.

## Self-hosted RTC caveat

Self-hosted LiveKit does not provide the same token revocation guarantees as LiveKit Cloud. Calling issues 30-second initial join tokens, stops issuing credentials after termination, deletes ended rooms and persists cleanup retries/tombstones. LiveKit can refresh connected participants' tokens. `DeleteRoom` alone does not prove that all previous credentials are revoked.

Before claiming strict blocked-call enforcement, test rejoin with both initial and refreshed tokens against the pinned server. Define and verify an enforcement deadline. Add a suitable admission/revocation boundary if the server cannot meet it. See the [official token lifecycle documentation](https://docs.livekit.io/frontends/reference/tokens-grants/).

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
