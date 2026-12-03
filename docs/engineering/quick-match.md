# Quick Match

Quick Match allocates an existing real voice/video call. Host acceptance, ringing deadlines, room preparation, media tokens, push delivery, Safety and cleanup use the same calling services as a direct profile call. This implementation retains the existing explicit local/test account allowlist and non-billable admission. It does not enable unrestricted production calling.

## API

`POST /v1/calls/quick-match` requires the normal bearer token, device/app headers and a UUID `Idempotency-Key`:

```json
{"mode":"voice","languages":["kn","hi"]}
```

`mode` is `voice` or `video`. `languages` contains distinct supported profile catalogue codes and matches any supplied code; omission or `[]` means any language. Unsupported or duplicate codes are rejected. The response contains the existing `call` object, `attempt_id` and `match_result` (`PREFERRED`, `FALLBACK` or `ANY`). A selected host starts in `RINGING`; the existing host accept endpoint advances the same call to media preparation.

The server selects random eligible host IDs, preferring a shared requested language. If no preferred host is available, it widens only the language preference. It continues to require a valid foreground/background availability lease, the requested voice/video channel, approved discovery eligibility, an admitted account, no participant reservation and no block in either direction. The sole eligible host is selected immediately. Language overlap and all existing call admission checks run again inside the call transaction. A lost candidate race tries another candidate with a bounded retry budget. Contention exhaustion is retryable and is not reported as proof that no hosts exist.

A successful attempt atomically writes its selected call ID, both participant reservations and the existing incoming-call outbox intent. Duplicate starts return the same call. Request fingerprints include mode and sorted language codes; changing those fields with the same key returns `IDEMPOTENCY_CONFLICT`. Direct-call keys cannot be repurposed as matching keys. A new deliberate attempt uses a new UUID.

`POST /v1/calls/quick-match/{attempt}/cancel` creates a session/device-owned cancellation tombstone, even if cancellation arrives before Start. Repeated cancellation is safe. If a call was already allocated, acknowledgment waits for termination. The call acceptance/reconciliation path also observes the tombstone, so a process failure between cancellation commit and call termination cannot leave an accepted invitation behind. Call outbox cancellation and existing RTC cleanup remain authoritative.

Relevant failures:

| Code | Meaning |
|---|---|
| `QUICK_MATCH_NO_HOSTS_AVAILABLE` | No eligible host was available after language fallback. |
| `QUICK_MATCH_CANCELLED` | This attempt was cancelled. |
| `QUICK_MATCH_EXPIRED` | Its unallocated 30-second attempt window expired; start a new attempt. |
| `QUICK_MATCH_BUSY` | Candidate contention exhausted the bounded budget; retry the same attempt. |
| `CALL_ALREADY_IN_CALL` | Caller already owns a call reservation. |
| `CALL_FEATURE_UNAVAILABLE` | Existing call admission does not permit this account. |

Other auth, validation, rate-limit and service failures keep their existing HTTP status and retry guidance. There is no artificial match polling loop or required `/match/quote` request.

## Mobile

The picker checks the existing `/calls/active` admission response and `/users/me` profile. Language defaults use Home's selected language codes, otherwise the saved profile codes. The “Match my languages first” switch sends those codes when enabled and `[]` when disabled. Start reads the latest controller draft, including selections before the next frame.

Microphone access is required before allocation; video additionally requires camera access. Permission recovery links to system settings. Offline, unavailable and in-call states do not invent prices or successful matches. The picker identifies the current non-billable call mode. Searching reflects the real allocation request; success opens the existing Ringing screen with the selected `call_id`. Language fallback has a visible explanation there.

An uncertain response retries the same attempt UUID. No-host, expired and already-ended matches can start fresh. An ended retry result stays on the recovery card instead of opening Ringing. Missing or unknown route modes default to voice. If allocation remains pending for four seconds after permission checks, Radar shows the “still looking” reassurance; no additional allocation request is made.

Cancellation wins over late responses, and failed cancellation stays recoverable. Back always leaves Radar, including offline; the explicit Cancel action waits for confirmation. Leaving queues cancellation against the owning account. Foreground discovery retries cleanup independently, shares in-flight cancellation requests and drops definitive 4xx failures except retryable 408/429 responses. Pending attempts suppress only their own outgoing navigation; incoming calls, unrelated calls and terminal reconciliation continue. Session changes clear that account's pending state.

Caller snapshots from `/calls/active` and `/calls/{id}` include nullable `quick_match_attempt_id` and `match_result`. Direct calls and host snapshots return null. This uses the attempt's existing composite primary key and preserves the language-fallback explanation across lost responses and process restarts. Older clients may ignore both additive fields.

## Cost and scope

The current candidate query restricts by the explicit admitted-account IDs, evaluates real eligibility, and returns at most eight randomized host IDs per query. Up to four rounds handle contention. Only the selected host's call response is loaded. No new backend polling loop, queue service, Redis availability cache or socket transport is required.

This is bounded by the current local/test admission set, not a claim of constant-time random selection over a production catalogue. `ORDER BY random()` scans/sorts the eligible admitted pool. The Home recency B-tree is not a random-selection index. Before expanding admission materially, benchmark the larger pool and replace candidate enumeration with an indexed random-start/wraparound scan or a maintained eligible pool if measurements justify it. Cache designs must retain per-viewer blocks, lease expiry and transactional call reservation.

A disposable PostgreSQL test with three admitted hosts measured 20 candidate reads per state: median approximately 0.55 ms with three available hosts, 0.49 ms with one and 0.45 ms with none. These are local candidate-query timings, not full request latency, load capacity or production throughput. Captured plans and samples remain in the ignored task artifacts.

## Rollout and verification

Deploy migration `202612030002_quick_match_attempts` before the new backend. It only adds operational attempt state and its retention index; existing users, sessions, hosts and calls are unchanged. Existing direct-call clients keep their contract. Application rollback may retain the table. Do not drop it to roll back application code.

The owner-run retention script removes terminal/abandoned attempt keys older than seven days in bounded batches and preserves allocations linked to live calls. The API role has no DELETE grant on this table. Call history and security evidence keep their existing retention rules.

`quick_match_attempts` is intentionally managed by its SQL migration, including status/result checks, grants and retention. It is not a Prisma Client model; runtime access uses parameterized SQL, and startup verifies the required table. Current lookups use the caller/device/attempt primary key, so no `call_id` index is required. A call foreign key would require an explicit deletion policy coordinated with both retention jobs; this review does not change that lifecycle or the applied migration.

Backend HTTP/database tests cover a single host, preference/fallback, video capability, lease expiry, both block directions, admission, concurrent callers, idempotent retry, cancellation ordering, worker/acceptance recovery and retention. Flutter tests cover the real request payload, language defaults/toggle, permission gating, Ringing handoff, uncertain retries, cancellation/disposal, foreground recovery and five-language small-screen layouts. RTC boundaries in automated tests are controlled; physical two-device audio/video acceptance remains separate. On 3 December 2026, the 48,382,585-byte profile ARM64 APK was installed as an update on the physical itel S667LN and emulator. Installed hashes match the published artifact, app data remains intact, and the emulator retains its Home session. At the final installation check the phone is signed in to an online host account, while the emulator retains its signed-in user session. Physical two-device media acceptance has not been exercised by the agent.
