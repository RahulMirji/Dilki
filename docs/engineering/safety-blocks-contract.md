# Blocks, reports and the interaction guard

| Field | Detail |
|---|---|
| Status | Integrated with Calling on `codex/report-block` for issue #30, 2 Dec 2026. Automated verification covers the shared API/worker path; two-phone acceptance remains required. |
| Purpose | The API shapes for screens 39 and 41, and the contract other features use to respect blocks. |
| Related | [`launch-pending-features.md`](../planning/launch-pending-features.md) item 12, [`api-guidelines.md`](./api-guidelines.md), [`handoff.md`](./handoffs/handoff.md) |

## Rules

- A block hides two accounts from each other in **both** directions, whoever created it. Only the person who created a block can see or lift it.
- Blocking needs no reason and files no report. Filing a report always blocks the person, in the same database transaction.
- A report never bans or restricts the target on its own. Moderators act on it later.
- Report evidence is append-only: the runtime database role cannot update or delete report rows, and the API refuses to start if it can.

## Endpoints

All need a signed-in account that finished onboarding (otherwise `409 USER_ONBOARDING_STATE_INVALID`, or `403 LEGAL_ACCEPTANCE_REQUIRED`).

| Endpoint | Request | Success | Errors |
|---|---|---|---|
| `POST /v1/blocks` | `{"user_id": uuid}` | `200 {"user_id", "blocked_at"}`. Repeating it returns the original `blocked_at`. | `422 BLOCK_SELF`, `404 BLOCK_TARGET_NOT_FOUND` |
| `GET /v1/blocks?cursor=` | | `200 {"items": [{"user_id", "display_name", "avatar_url", "blocked_at"}], "next_cursor"}`, newest first, 30 per page | `422 BLOCK_CURSOR_INVALID` |
| `DELETE /v1/blocks/{userId}` | | `204`, also when there was no block | `422 VALIDATION_FAILED` |
| `GET /v1/reports/target?context=PROFILE\|CALL\|CHAT&id=` | | `200 {"target": {"id", "name"}}` | `422 REPORT_SELF`, `404 REPORT_TARGET_NOT_FOUND` |
| `POST /v1/reports` + header `Idempotency-Key: uuid` | `{"target_id", "reason", "comment"?, "context": {"kind": "PROFILE", "id"}, "evidence_asset_ids": []}` | `200 {"case_id": "R-XXXXXXXXXX"}` | `409 IDEMPOTENCY_KEY_REUSED` (same key, different report), `422 REPORT_EVIDENCE_UNSUPPORTED`, the target errors above |

Details:

- `reason` is one of `NUDITY`, `HARASSMENT`, `UNDERAGE`, `FRAUD`, `IMPERSONATION`. `comment` is trimmed; blank is saved as no comment; the limit is 500 user-perceived characters.
- For `PROFILE`, `context.id` must equal `target_id`, and the target must be a host in discovery. For `CALL` or `CHAT`, the authenticated account must be one of the durable record's participants, and `target_id` must be the other participant. Both roles can report after relogin. Unrelated IDs return 404; a forged target returns 422. See the [text-chat implementation](text-chat.md).
- A retry with the same `Idempotency-Key` and the same report returns the same `case_id` and creates nothing new, including under concurrent submissions.
- CALL retry identity includes the call ID. Existing PROFILE request hashes remain compatible with earlier attempts. Missing or malformed context is rejected before service execution.
- `avatar_url` in the blocked list is only the shared character avatar. A personal photo is not shown for a blocked account.

## Discovery

`GET /v1/hosts`, `/v1/hosts/{id}`, `/v1/hosts/{id}/photo` and `/v1/hosts/presence` leave out any host where a block exists between the viewer and the host, in either direction. A blocked host's profile and photo return `404`, and presence reports `OFFLINE`. The app refreshes the home feed after a block, a report or an unblock.

## Contract for Calling (#29)

Exported from `apps/backend/src/modules/blocks/index.ts`. Import `BlocksModule` into the calls module.

```ts
// Inside the transaction that creates a call. Takes the pair lock until the
// transaction ends, then throws ApiError('INTERACTION_BLOCKED', 403) if either side blocked the other.
await interactionGuard.assertCanInteract(tx, callerId, hostId);

// Once, at module start. Called after a NEW block row commits (never for a repeat).
const stop = blockEvents.onBlockCommitted(async ({ blockerId, blockedId, blockedAt }) => {
  // end any active or ringing call between the two accounts
});
```

**Lock order.** Calling takes the shared legal-publication lock, sorted user rows, the pair advisory lock, sorted sessions, host profile and call row. Block/unblock takes the same sorted user rows and pair lock, so a concurrent create, accept or upgrade cannot bypass a committed block. Calling consumes the public guard's state rather than querying Safety tables.

**Durable revocation.** Each new block rotates `interaction_pair_versions.version` in the block transaction. A call captures that generation at creation. Unblock removes the block but never rewinds the generation: an affected old call still ends with `BLOCKED`; a newly eligible call captures the new generation. Repeated block requests do not rotate it again. API reads/acceptance, upgrade acceptance and the existing call worker check both the current block and generation, release reservations and persist room cleanup before provider I/O. Provider failures retain `cleanup_pending` across restarts. The immediate event accelerates the same path; it is not the durable authority.

**Limits of the event.**

- Delivery is in-process and best effort. A handler that throws is logged and does not undo the block.
- Only the API process that saved the block runs the handlers. Other instances and a restarted worker recover the persisted generation through ordinary call reconciliation. A lost event followed by immediate unblock cannot revive the old call.

## Mobile recovery and deployment

The report draft and retry key are saved in Keychain/Keystore before submission, scoped to the authenticated account and context. Relaunch restores the pending attempt; a lost successful response reuses its key. A confirmed case stays until Done. Logout clears attempts; token-revision checks prevent an older asynchronous write or acknowledgement from racing cleanup. Failure to save the initial attempt prevents an unrecoverable network submission. Report text is never stored in plain preferences or logs.

Apply `202612020002_safety_call_integration` after the existing Safety and calling migrations. It adds the generation table and nullable call column, and expands report contexts to CALL without deleting records. Deploy the matching API and worker together before enabling the integrated slice; old processes do not maintain generations. Rollback application code with call admission disabled, retaining the additive schema and all reports/blocks. Existing non-billable local/test allowlists remain enforced.

## What this slice does not do

- Screenshot evidence. The tile on screen 39 is shown disabled with a note, and the server refuses evidence ids.
- The moderation admin queue and automatic penalties. Chat contexts and enforcement are implemented in the [text-chat slice](text-chat.md); matching enforcement is part of [Quick Match](quick-match.md).

## Verification

The focused integration regressions exercise real HTTP auth/database locks and fake only external RTC operations: both block directions for voice/video, online/busy presence privacy, active-call termination, lost delivery plus quick unblock, API restart, provider cleanup failure, acceptance credential races, concurrent call creation, blocked video upgrades and participant-authorized CALL reports. Flutter regressions exercise durable retry identity, completed-case recovery, account isolation, logout/write races and failed storage. Full gate results are recorded with the PR. Two-device manual acceptance remains separate; unit tests do not prove physical media behavior.

Local verification on 2 December passes all 210 backend tests and 1,414 Flutter tests. Another 440 image-parity checks skip because reference PNGs are absent. Localization, full analysis, content checks and repository checks pass. The original workspace's 12 unfinished files are excluded from these gates and preserved separately.

On 2 December 2026 an isolated smoke room on the deployed LiveKit 1.13.11 accepted an initial 30-second token and issued a real 600-second refresh token. Both validated before deletion. After `DeleteRoom`, both still-unexpired tokens returned 404 from validation and failed actual WebSocket rejoin; neither recreated the room. The room was removed and no real accounts/calls were used. This verifies signaling admission with the configured `room.auto_create:false` and no `roomCreate` grant, not audio/video stop latency on phones. See the [upstream room-creation policy](https://docs.livekit.io/intro/basics/rooms-participants-tracks/rooms/).
