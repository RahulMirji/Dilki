# Blocks, reports and the interaction guard

| Field | Detail |
|---|---|
| Status | Implemented on branch `codex/report-block` for issue #30, 30 Nov 2026. The guard and event are **Proposed** for Calling (#29) until Rahul confirms them. |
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
| `GET /v1/reports/target?context=PROFILE&id=` | | `200 {"target": {"id", "name"}}` | `422 REPORT_CONTEXT_UNSUPPORTED` (CALL, CHAT), `422 REPORT_SELF`, `404 REPORT_TARGET_NOT_FOUND` |
| `POST /v1/reports` + header `Idempotency-Key: uuid` | `{"target_id", "reason", "comment"?, "context": {"kind": "PROFILE", "id"}, "evidence_asset_ids": []}` | `200 {"case_id": "R-XXXXXXXXXX"}` | `409 IDEMPOTENCY_KEY_REUSED` (same key, different report), `422 REPORT_EVIDENCE_UNSUPPORTED`, the target errors above |

Details:

- `reason` is one of `NUDITY`, `HARASSMENT`, `UNDERAGE`, `FRAUD`, `IMPERSONATION`. `comment` is trimmed; blank is saved as no comment; the limit is 500 user-perceived characters.
- For `PROFILE`, `context.id` must equal `target_id`, and the target must be a host visible in discovery. Normal users cannot be reported from a profile yet, because no screen shows a user profile to another account. Call and chat reports wait for #29 and the chat slice, which will supply who was in the call or the conversation.
- A retry with the same `Idempotency-Key` and the same report returns the same `case_id` and creates nothing new, including under concurrent submissions.
- `avatar_url` in the blocked list is only the shared character avatar. A personal photo is not shown for a blocked account.

## Discovery

`GET /v1/hosts`, `/v1/hosts/{id}`, `/v1/hosts/{id}/photo` and `/v1/hosts/presence` leave out any host where a block exists between the viewer and the host, in either direction. A blocked host's profile and photo return `404`, and presence reports `OFFLINE`. The app refreshes the home feed after a block, a report or an unblock.

## Contract for Calling (#29)

Exported from `apps/backend/src/modules/blocks/index.ts`. Import `BlocksModule` into the calls module.

```ts
// Inside the transaction that creates or accepts a call. Takes the pair lock until the
// transaction ends, then throws ApiError('INTERACTION_BLOCKED', 403) if either side blocked the other.
await interactionGuard.assertCanInteract(tx, callerId, hostId);

// Once, at module start. Called after a NEW block row commits (never for a repeat).
const stop = blockEvents.onBlockCommitted(async ({ blockerId, blockedId, blockedAt }) => {
  // end any active or ringing call between the two accounts
});
```

**Why the pair lock.** A call and a block for the same pair can arrive at the same moment. Every block write and every `assertCanInteract` takes `pg_advisory_xact_lock` on the sorted pair, so they run one after the other. Either the call transaction sees the block and is refused, or the block commits after the call exists and its event ends the call. No window is left where a call between blocked accounts survives.

**Limits of the event.**

- Delivery is in-process and best effort. A handler that throws is logged and does not undo the block.
- Only the API process that saved the block runs the handlers. With more than one API instance, a call held by another instance is not told. The repository has no outbox or event bus yet (see handoff). Calling should also re-check `assertCanInteract` on accept and on reconnect, which covers this until a cross-instance signal exists.

## What this slice does not do

- Screenshot evidence. The tile on screen 39 is shown disabled with a note, and the server refuses evidence ids.
- Call and chat report contexts, chat and matching enforcement, the moderation admin queue, and automatic penalties.

## Verification

Run on 30 Nov 2026 against local PostgreSQL 17 and Redis with `pnpm backend:test`: the new `safety.test.ts` and the existing suites pass. It covers both block directions in discovery, persistence across sessions, pagination with equal timestamps and a block added between pages, idempotent and concurrent reports, validation, the append-only grant, and a call-side transaction racing a block. Flutter: `report_test.dart` and `safety_test.dart` pass. No two-device manual run has been recorded yet.
