# Notification preferences

| Field | Detail |
|---|---|
| Status | Implemented on branch `codex/notification-preferences` for issue #32, 30 Nov 2026. Storage only: **no notification is sent yet**. The category list and defaults are **Proposed** until the owner confirms them. |
| Purpose | What screen 60 stores, the rules the server enforces, and how a future push sender must read it. |
| Related | [`launch-pending-features.md`](../planning/launch-pending-features.md) items 18 and 19, [`api-guidelines.md`](./api-guidelines.md) |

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
- A host's `incoming_calls` is shown on and locked while the host is online (`host_profiles.online_until` is in the future and voice or video is enabled). The saved choice is kept and applies again when the host is offline. This module only reads availability; it never changes it.

## API

| Endpoint | Body | Success | Errors |
|---|---|---|---|
| `GET /v1/notification-preferences` | | `200 {"groups": [{"kind", "categories": [{"key", "enabled", "lock"}]}], "presence_frequency": null, "quiet_hours": {"from", "to", "timezone"} \| null}` | `401`, `403`, `409` (onboarding not finished) |
| `PATCH /v1/notification-preferences` | `{"categories"?: {key: bool}, "quiet_hours"?: {"from", "to", "timezone"?} \| null}` | `200`, the same body as GET, after the write | `409 NOTIFICATION_PREFERENCE_LOCKED` (`details.key`, `details.lock`), `422 NOTIFICATION_PREFERENCE_UNKNOWN`, `422 QUIET_HOURS_EMPTY`, `422 VALIDATION_FAILED` |

- **Merge.** Only the fields sent change. The categories are merged with one atomic `jsonb ||` update, so two devices changing different categories at the same moment both keep their change. Two changes to the same category are last write wins.
- **Atomic.** One refused category refuses the whole request; nothing is saved.
- **Stale answers.** The app sends saves one at a time and applies only the newest answer (`notification_prefs_controller.dart`), so a slow answer cannot turn a switch back.
- **Quiet hours.** `from` and `to` are 24-hour `HH:MM`. `to` earlier than `from` runs over midnight. Equal times are refused, because the window would be either empty or the whole day. The timezone is stored with the window; `Asia/Kolkata` is the only accepted value. `"quiet_hours": null` turns them off.

## Rules for a future sender (item 19)

1. Read the effective value through `NotificationPreferencesService`, never the raw row. Locked categories are always on.
2. Quiet hours are meant to silence non-urgent alerts only: `offers`, and presence if it ever ships. They must never hold back `account_safety`, `payouts_kyc` or `incoming_calls`.
3. The app preference and the OS permission are separate. Screen 60 shows a banner when the OS permission is off, and switching a category on never claims that the OS permission was granted.

## What this does not do

It does not send push or SMS, register device tokens, provide a notification centre, or use CallKit or a full-screen call UI. Those belong to items 06 and 19 and to #29.

## Verification

Run on 30 Nov 2026 against local PostgreSQL 17 and Redis:
- Backend: `notification-preferences.test.ts` (8 tests) and the full suite (148 tests). Covered: defaults, persistence across sessions and devices, concurrent edits from two devices, security and online locks, unknown and host-only keys, quiet-hours validation and turning them off, authorization, and the OpenAPI shapes.
- Flutter: `settings_a_test.dart` and `settings_b_test.dart` (118 tests), including the server shapes and turning quiet hours off.
- No manual two-device run is recorded yet.
