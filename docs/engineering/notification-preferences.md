# Notification preferences

| Field | Detail |
|---|---|
| Status | Integrated with calling and Safety on branch `codex/notification-preferences` for issue #32, 2 December 2026. This feature stores choices; existing incoming-call delivery remains active. The category list and defaults are **Proposed** until the owner confirms them. |
| Purpose | What screen 60 stores, the rules the server enforces, and how a future push sender must read it. |
| Related | [`launch-pending-features.md`](../planning/launch-pending-features.md) items 18 and 19, [`api-guidelines.md`](./api-guidelines.md) |

The [non-payout completion](non-payout-api-completion.md) adds the account-owned System Notices inbox and transactional receipt/deletion delivery. Inbox reads do not depend on push preferences. This does not add presence campaigns, unread/mark-read APIs, payouts or live payments.

## Categories

The server decides which categories a role sees. Screen 60 draws what it receives.

| Role | Group | Category | Default | Lock |
|---|---|---|---|---|
| User | Other | `chat_messages` | on | |
| User | Other | `offers` | off | |
| User | Other | `payments` | on | |
| User | Other | `account_safety` | on | `SECURITY`, always on |
| Host | Host alerts | `incoming_calls` | on | `ONLINE`, while the host is online |
| Host | Host alerts | `chat_requests` | on | |
| Host | Host alerts | `payouts_kyc` | on | `SECURITY`, always on |
| Host | Other | `chat_messages` | on | |
| Host | Other | `account_safety` | on | `SECURITY`, always on |

- `offers` defaults to off, so nobody receives promotions without opting in.
- Presence alerts ("a favourite host came online") and their frequency are not offered. Favourites and presence pushes are outside the launch scope. `presence_frequency` is always `null`, and the app hides the frequency tabs.
- Only explicit choices are stored. An account without a row reads the defaults. A category added later gets its default without rewriting saved rows.
- A host's `incoming_calls` is shown on and locked while the host is online (the shared `discovery_hosts.online` predicate, including `host_availability_until`, account eligibility, enabled channels and a usable 30-minute background route). The saved choice is kept and applies again when the host is offline. This module only reads availability; it never changes it. Preference updates acquire the account lock before reading availability, matching Go Online/Offline and preventing stale lock decisions during concurrent writes.

## API

| Endpoint | Body | Success | Errors |
|---|---|---|---|
| `GET /v1/notification-preferences` | | `200 {"groups": [{"kind", "categories": [{"key", "enabled", "lock"}]}], "presence_frequency": null, "quiet_hours": {"from", "to", "timezone"} \| null}` | `401`, `403`, `409` (onboarding not finished) |
| `PATCH /v1/notification-preferences` | `{"categories"?: {key: bool}, "quiet_hours"?: {"from", "to", "timezone"?} \| null}` | `200`, the same body as GET, after the write | `409 NOTIFICATION_PREFERENCE_LOCKED` (`details.key`, `details.lock`), `422 NOTIFICATION_PREFERENCE_UNKNOWN`, `422 QUIET_HOURS_EMPTY`, `422 VALIDATION_FAILED` |

- **Merge.** Only the fields sent change. The categories are merged with one atomic `jsonb ||` update, so two devices changing different categories at the same moment both keep their change. Two changes to the same category are last write wins.
- **Atomic.** One refused category refuses the whole request; nothing is saved.
- **Stale answers.** The app sends saves one at a time and applies only the newest answer (`notification_prefs_controller.dart`), so a slow answer cannot turn a switch back. Failed or uncertain saves reload canonical values and locks; offline read failures fall back to the previous value. Screen disposal and session changes fence late responses and cancel unsent queued edits. Resume refreshes preferences in the background unless a save is still running, including quiet-hours saves. Loaded values and an open quiet-hours sheet remain usable during refresh; transient refresh failures retain the last confirmed state. Any edit invalidates earlier reads, so a late refresh cannot undo even a completed save.
- **Quiet hours.** `from` and `to` are 24-hour `HH:MM`. `to` earlier than `from` runs over midnight. Equal times are refused, because the window would be either empty or the whole day. The timezone is stored with the window; `Asia/Kolkata` is the only accepted value. `"quiet_hours": null` turns them off.

## Rules for a future sender (item 19)

1. Read the effective value through `NotificationPreferencesService`, never the raw row. Locked categories are always on.
2. Quiet hours are meant to silence non-urgent alerts only: `offers`, and presence if it ever ships. They must never hold back `account_safety`, `payouts_kyc` or `incoming_calls`.
3. The app preference and the OS permission are separate. Screen 60 shows a banner when the OS permission is off, and switching a category on never claims that the OS permission was granted.

## What this does not do

This settings feature adds no push campaigns, SMS, notification centre or presence alerts. Android calling already registers tokens and sends mandatory call invitations/cancellations. The current call sender does not consult optional preferences: an available host’s incoming calls stay on, quiet hours never mute them, and cancellations always reach existing alerts. Future optional senders must use the effective-preferences service and implement the quiet-hours policy above.

## Verification

Integration validation on 2 December 2026:

- Focused backend tests cover role defaults, per-account persistence, concurrent independent edits, security locks, background availability, route expiry, a coordinated availability-write race, preservation of unknown stored categories, quiet hours, authorization and OpenAPI shapes.
- Calling regression proof checks delivery despite a saved offline `incoming_calls: false` choice and active quiet hours.
- Flutter tests cover canonical lock reconciliation, leaving during a pending save, session changes with queued edits, out-of-order reads, quiet-hours saves and existing screen behavior.
- Apply the additive `202611300002_notification_preferences` migration before starting this API. Keep its existing name once applied; the current local database history is healthy. Rollback the API to `dev` if needed; keep the additive table and saved choices. Existing sessions and calling records require no changes.
- Full gate results are recorded in the PR. No manual two-device run is recorded yet.
