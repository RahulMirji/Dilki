# Android background availability and host call activity

## Scope and owner decisions

This extends the Android calling work merged in PR #39. Rahul approved a **30-minute** availability session and a missed-call total that includes **unanswered and declined** invitations. History preserves those as separate outcomes. Calling remains non-billable, local/test and account-allowlisted. iOS, billing and Safety integration retain their separate handoffs.

## Availability

New Android clients opt in with `background:true` on explicit Online and visible foreground renewal. The backend requires enabled local calling, host admission and enabled call push. The existing 45-second foreground lease remains separate. Old clients that omit the flag retain foreground-only availability.

`host_profiles.background_until` stores the bounded session deadline. `availability_session_id` binds it to the exact authenticated session and `online_device_id` owns the device. Existing generation checks prevent stale renewal after Offline. Invitations capture that generation, so going Online again cannot revive an older ringing call. Channel-only saves never renew either deadline. Renewal stops when the app is backgrounded; returning before expiry revalidates and renews, while returning after expiry requires Go Online.

`host_availability_until` is shared by discovery, availability reads, call creation, acceptance and ringing reconciliation. A background route requires the owner's active session, Android token and recorded camera, microphone and notification grants. Device/provider information is best effort, not proof that a phone is currently reachable. Confirmed invalid tokens immediately remove background eligibility; exhausted provider retries suspend the captured background route without overwriting a newer renewal or rotated token, and preserve a `PUSH_UNAVAILABLE` dashboard warning until availability is reset. An already active call continues past availability expiry. Logout and revoked sessions retain normal call termination rules.

The dashboard explains expired or unavailable background delivery. It does not display the 30-minute deadline. No idle media service, microphone capture, background timer or heartbeat push keeps a host online.

## History and Today

`GET /v1/host/calls` reads terminal call records for the authenticated host, including after relogin or on another device. It uses 20-row keyset pages ordered by terminal timestamp and UUID. Cursors bind to the host and filters. `from` and `to` are inclusive calendar dates in `Asia/Kolkata`. New terminal calls appear on first-page refresh. History never exposes RTC credentials.

| Outcome | History status | Missed total | Completed total |
|---|---|---|---|
| Connected, normal hang-up | ANSWERED / Completed | No | Yes |
| Invitation expired | MISSED / Unanswered | Yes | No |
| Host declined | REJECTED / Declined | Yes | No |
| Caller cancelled | CANCELLED | No | No |
| Connection failed | FAILED | No | No |
| Connected, then dropped | INTERRUPTED | No | No |
| Host/session unavailable | UNAVAILABLE | No | No |

Duration uses server `connected_at` to `ended_at`, clamped nonnegative. Ringing and connection setup contribute zero. This is connected-session duration, including bounded reconnect grace, not exact speech or billing time. Interrupted connected sessions contribute duration. Voice-to-video upgrades remain one record.

Today counts completed/missed outcomes on the terminal day. Connected-session duration is split by overlap with India-time day boundaries and finalized after termination. A 23:58–00:03 call contributes 120 seconds to the first day and 180 to the next, with one completion on the latter day.

Stats preserve legacy `available:false` and integer fields, adding independent `activity_available:true`, `earnings_available:false` and the reporting timezone. New clients show measured activity while earnings remain `—`. History's explicit `earnings_available:false` permits null financial fields; malformed older answered payloads still fail validation. Existing layouts, paging, retries and account-scoped offline copies are reused. Refreshes follow terminal call responses, resume and reconnect without holding availability renewal hostage.

## Rollout and rollback

1. Apply `202612010002_background_availability_history` before starting the updated API/worker. It adds columns, a shared predicate/view and history indexes without rewriting account, session or call records.
2. Deploy API/worker and regenerate compatible OpenAPI/Dart transport. Update both test phones with the size-gated profile ARM64 APK through the required build helper.
3. Keep the account allowlist, local/test admission and independent media/push flags. Never clear phone data or replace host sessions to manufacture proof.
4. On rollback, disable call push and restart the updated API/worker first; startup revokes only background availability deadlines. Then roll back application code. Retain the columns, predicate, view and call history. Existing foreground paths still work. Disabling push delivery also requires revoking outstanding background deadlines; stopping a sender alone cannot revoke a previously granted session.

## Acceptance

Automated checks must cover competing ownership, token invalidation, Offline/renewal races, expired acceptance, active calls at expiry, logout, all outcomes, unknown earnings, authorization, tied-time pagination and India-time midnight. Preserve unrelated local edits; use an isolated checkout for the full mobile gate.

Physical acceptance remains pending on two phones: real two-way screen-lock audio, native Answer/Decline/vibration, PiP camera transitions, audio routes, and incoming calls after the old 45-second lease but before the 30-minute deadline. Test explicit Offline and expiry, then verify one persisted history row and matching Today activity. An emulator, provider acknowledgement or unit test does not prove these phone outcomes.
