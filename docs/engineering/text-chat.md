# Durable text chat

| Field | Detail |
|---|---|
| Status | Implemented on `codex/chat-feature`, 4 December 2026. Validation and device handoff are recorded below. Free chat is restricted to explicitly allowlisted local/test accounts. |
| Purpose | One durable user–host conversation, asynchronous delivery, host consent, recovery and safety. |
| Related | [Product requirements](../product/PRD.md), [notification preferences](notification-preferences.md), [Safety contract](safety-blocks-contract.md), [mobile build rules](../../rules.md) |

## Behavior

Users can send while a host is offline or busy. The API commits every message to PostgreSQL before acknowledging it. Hosts read pending requests and messages when they return; going online is never required for sending, reading, accepting or replying. Chat never renews or modifies a calling presence lease.

A user opens one conversation with an eligible, verified host. The first message creates a pending request lasting seven days. Users can continue sending while it is pending. Hosts must explicitly accept before replying. Accepting updates the sender immediately, even when the host does not reply. Declined or expired requests cannot accept new messages. Their stored history is not deleted. There is no automatic re-request after decline or expiry in this version.

Eligible, allowlisted hosts receive new requests by default, including while offline. Messages has no request-reception toggle or chat-off banner. Hosts control each request through Accept or Decline. Legacy `host_profiles.chat_enabled` values do not disable chat admission or discovery message buttons. The compatibility `GET|PATCH /v1/host/chat-preferences` endpoint always returns `accept_new_requests: true` without changing calling presence or channel settings. The dashboard's Voice/Video controls and availability rules stay independent.

Both **Chats** and **Requests** tabs remain visible for users and hosts, even when there are no requests. Incoming request data and Accept/Decline remain host-only. The user-side Requests tab shows an empty state without fetching host endpoints; sent pending conversations remain in Chats. Opening Requests or returning to Chats does not delete or reset existing conversations. The `tab=requests` route works for both roles.

This version uses `billing_mode: FREE_TEST`. It has no diamond debit, earnings, quota exhaustion or recharge requirement. Images, voice notes, paid chat and the separate System Notices feature are deferred. The unsupported Notices tab is hidden in the live inbox.

## Data and authorization

Apply `202612030003_durable_text_chat`, `202612040001_chat_push_session_cleanup` and `202612040002_chat_runtime_grants` before starting the new API or worker. The first adds threads, participant positions/preferences, immutable application-level messages, durable socket hints and device/session-bound push jobs. The second makes expired-session cleanup cascade only to ephemeral chat notification attempts; it preserves messages, threads and live sessions. The third explicitly grants the runtime role access to the five chat tables, including installations without default owner grants. Existing accounts, sessions and calling tables are retained. Rollback means disabling chat admission and running the previous API; retain the additive tables and messages. The cascade can be reverted to `ON DELETE NO ACTION` without changing readers or writers, though already-purged notification attempts are intentionally not restored.

The pair is unique. `(sender_id, client_msg_id)` uniquely identifies a send attempt; changing the thread or text while reusing that key returns `409 IDEMPOTENCY_KEY_REUSED`. Sends take the same account/pair locks as blocks. Both participants must remain eligible and explicitly allowlisted. The server masks supported phone, email, URL and social-handle patterns before persistence and delivery. This deterministic filter does not claim to detect every obfuscation.

Message text is limited to 2,000 Unicode codepoints. Per-account sends are limited to 30 per minute in addition to existing API limits. New messages, receipts, request transitions and retries are participant-authorized. CHAT reports resolve the other participant from durable records and reuse the atomic report/block path. Blocked pairs cannot send or receive queued socket/push content.

Clear and delete affect only the acting participant. Clear advances a visibility watermark. Delete also hides the inbox row until a new message arrives. Neither erases the peer's messages or changes a delivery into a read receipt.

## API and realtime

The generated OpenAPI and Dart transport contain the current HTTP shapes:

- `POST /v1/chats {host_id}` resolves or creates a conversation and returns its real `chat_id`.
- `GET /v1/chats`, `GET /v1/chats/peer/{id}` and `GET /v1/chats/{id}/messages` return participant-owned state and history.
- `GET /v1/chats/{id}/peer-photo` returns the peer's selected approved avatar or preset as private, non-cacheable WebP. Inbox, request and thread metadata supply a versioned relative URL. Membership determines the peer; a query parameter cannot choose another owner or asset. Blocks and current selection are checked again after storage reads. Verification, rejected, purged and foreign-owned media are excluded.
- `POST /v1/chats/{id}/messages {client_msg_id,text}` durably sends text.
- `PATCH /v1/chats/{id}` changes mute duration or clears this participant's history; `DELETE` hides it.
- `POST /v1/chats/{id}/delivered` and `/read` accept `up_to_message_id`. Watermarks only move forward.
- `GET /v1/host/chat-requests` and `POST /v1/host/chat-requests/{id}/accept|decline` manage consent. Request IDs are conversation IDs.
- `GET|PATCH /v1/host/chat-preferences` retains compatibility for installed clients and always returns `accept_new_requests: true`; request consent remains per conversation.

Raw WebSocket `/ws` matches the existing Flutter client. The first frame is `{type:"auth",token}`; the server verifies the JWT, active session, device binding and account eligibility. Reconnect returns `auth.ok` and `resync`; canonical REST reads recover every missed message. Socket events are hints, never the only copy of a message. Frames use `{type,payload,seq}` with `payload.chat_id`. Events include `message.new`, `message.delivered`, `message.read`, `chat.changed` and ephemeral `chat.typing`. Sending remains REST-only.

The server polls committed hints, checks current authorization before delayed delivery, bounds socket/frame/buffer counts and revalidates session expiry/revocation. The worker expires old requests and removes socket hints older than seven days. Message history has no automatic retention deletion in this slice; a production retention decision remains required.

## Mobile recovery and notifications

Drafts, pending send IDs and inbox previews use Keychain/Keystore. Active pending attempts are bounded to 100 and drafts to 20 conversations. Up to 100 server-rejected attempts remain available as failed messages for manual retry without consuming the active outbox; the oldest rejected records are evicted beyond that separate limit. Storage failure never silently replaces an idempotency key. The session-owned retry loop keeps the original ID, bounds automatic attempts and retries temporary authentication failures after resynchronization. Logout fences old writes and clears account copies. Requests carry their original account UUID so a queued operation cannot borrow a later account's token.

Delivered requires the recipient app's acknowledgment. Read requires a current, resumed conversation or in-call chat sheet. Push acceptance does not count as delivery or reading. Reconnect detects missing page overlap so a long gap cannot make intermediate messages unreachable.

Android device registration covers both users and hosts. Generic chat notifications use the existing FCM transport, a separate notification channel, thread collapse, effective category preferences and per-thread mute. Request pushes are throttled to one per conversation/recipient per ten minutes. The current quiet-hours policy applies only to promotional/presence alerts, as documented in notification preferences; it does not silence chat.

Push payloads contain identifiers and a generic notification kind, never message bodies or names. Native taps are session/nonce bound. Flutter validates the target through authenticated REST before routing to the conversation or Requests. Worker claims, leases, bounded retries and token comparison protect against crashes and token rotation. Android physical FCM delivery remains a separate device acceptance check. iOS native push registration/presentation is not implemented by this Android integration; foreground REST/WebSocket chat shares the Flutter code but needs an iPhone runtime check.

## Local configuration and operation

Use the existing ignored backend environment. Never commit account tokens or credentials.

```dotenv
LOCAL_CHAT_ENABLED=true
LOCAL_CHAT_ACCOUNT_IDS=<explicit comma-separated test account UUIDs>
CHAT_PUSH_ENABLED=true
```

Free chat refuses startup outside `APP_ENV=local|test`. Both participants must appear in the allowlist. Chat push additionally needs the existing FCM project and sender authentication. Run the API and worker with Node 24.17.0 or the repository's compatible Node 24 runtime. Keep the LAN API relay and APK download server running for phone testing.

## Validation and handoff

### Approved inbox and request layout — 4 December 2026

Conversation rows use 52 dp circular profile photos, an aligned name and single-line preview, a trailing timestamp, and a blue unread count below it. Flat rows have text-column dividers instead of individual glass cards. Requests use larger 64 dp photos, allow two preview lines, and place matching blue Accept and red Decline pills below the preview. Both actions retain at least 48 dp tap targets. Long names, supported translations and larger text can expand or truncate without moving controls offscreen. The request toggle and its explanatory copy are removed, bringing search directly below the header. The Messages header, search styling, tabs, background and bottom navigation retain their existing design and colors.

Both account roles load their peer's actual selected profile image through the authenticated API. Known photo routes are rebuilt on the configured API origin; bearer credentials never follow an advertised external origin. Versioned cache entries are scoped to the current account and cancelled on account changes. Missing, failed or undecodable row photos fall back to an initial. Existing offline delivery, consent, unread counts, mute/delete and free local/test behavior are retained.

Focused checks after the final refinements passed 13 layout tests and 24 inbox/controller tests. Photo checks passed 7 participant-photo tests and 12 existing host-photo tests. The final Node 24 backend run passed 113 chat, auth and user/discovery tests, including always-on requests with legacy off settings, explicit reply consent and unchanged calling leases. The first row candidate passed a clean full mobile gate with 1,692 tests and 436 missing-reference parity skips. Final refinements passed the clean analysis/localization/content gate, the 37 focused tests above, and a separate delayed-resync check. Live read-only inbox checks returned matching selected profile-photo bytes for both roles without sending messages or changing requests. Final review renders are retained locally under `.local/voice/chat-rows-design-final/`.

Focused integration tests exercise offline delivery across API restart, concurrent retry deduplication, consent, participant authorization, blocks, masking, receipts, request expiry, actual WebSocket delivery/revocation and real SQL push claims with a fake external transport. Flutter tests exercise secure storage, account isolation, retries, acceptance events and in-call chat without changing call/media behavior. The full Node 24 backend suite passed **276 tests**. A separate clean-checkout mobile gate passed analysis, localization, content checks and **1,669 tests**; **436** image-parity checks skipped because their reference PNGs are absent. Subsequent focused checks passed after the final send-tap and reconnect-ordering fixes, including optimistic/late-event overlap gaps and equal-timestamp sequence ordering. The original workspace’s 12 unrelated unfinished files remain unchanged and are excluded from those candidate results.

The pre-review profile ARM64 development APK was **48,435,653 bytes**. It was built through the required size/freshness helper, independently size-checked, and installed as an update on the emulator. The emulator base APK and the fixed LAN download match SHA-256 `2f909bde507036773eb8a56d8337e776d004b7d1e81dab7287c47ec862103b7a`. App data and the existing account session were retained. Download on the same Wi-Fi: [Android local/test APK](http://192.168.0.106:8091/apk).

A read-only live-backend check returned an **OFFLINE** host with `chat_enabled: true` and successful user inbox/host request endpoints. Actual offline persistence and reply behavior were proved in isolated integration accounts, including across API restart, without sending test messages to existing users. Physical two-phone and FCM acceptance remain pending because no physical phone was attached at handoff. iOS native push is deferred as described above.

A cold start of the installed normal app retained the existing login. Opening an offline host from Home resolved a real conversation, displayed the free-test/offline-delivery explanations and exposed an enabled text composer. No message was sent during this native UI check. The screenshot is retained locally at `.local/voice/chat-offline-host-native.png`.

The final inbox/request refinement was installed as an emulator update after confirming no active call. A cold start retained Giri's login; Messages displayed the redesigned row with the real selected Shreya profile avatar and existing message preview. No message or request was sent or accepted during this read-only check. Evidence is retained locally as `.local/voice/chat-rows-installed.png` and `.local/voice/chat-rows-final-artifact.json`. Request actions and larger photos were checked in the rendered host fixtures and localized widget tests; the attached emulator uses the user role. Physical host-phone acceptance remains pending.

The always-visible Requests follow-up passed 39 focused layout/controller tests plus the clean analysis, localization and content checks. Both user tab selection and `tab=requests` show a stable empty state without requesting host data, while returning to Chats retains the existing conversation. No database records were deleted. The owner requested emulator-only testing; packaging had already completed when that steering arrived, so the existing output was installed without another build. Final artifact identity is retained locally in `.local/voice/chat-requests-tab-artifact.json`.

### PR review hardening

Chat writes take the shared legal-publication lock before account/pair locks and recheck current consent under that lock. Concurrent terms publication cannot commit an open/send/accept operation under superseded consent. Request-notification jobs wait for an older in-flight attempt rather than marking other devices delivered or permanently skipped; only confirmed delivery activates the ten-minute suppression window. Waiting does not consume provider retry attempts. Expired-session cleanup removes obsolete push attempts without touching durable chat history.

Leaving a conversation immediately after typing flushes the latest draft to the captured account/thread, including inside the 350 ms debounce window. A failed explicit Back save retains the screen and text; account changes fence late restores and saves. These review fixes are checked in source and regression tests. The pre-review APK handoff above predates the draft-save hardening; the follow-up review artifact recorded below includes it.

The review screenshots use synthetic test fixtures: [Chats layout](images/chat-inbox.png) and [Requests layout](images/chat-requests.png).

The final isolated PR candidate passed `make check`, the Node 24 backend suite (**283 tests**), and `make mobile-check` (**1,700 tests**, **436** missing-reference image-parity skips). The production dependency audit and staged-diff secret scan also passed. All 12 preserved unfinished files remain unchanged and excluded from the candidate.

### Follow-up review decisions

The supplied PR review identified additional reproducible defects. The follow-up fixes isolate stale recipient socket failures from senders, separate socket polling from frame handling, and apply configured HTTP proxy trust to socket quota identities. Short contact masks no longer expand otherwise valid messages beyond the storage limit. Hosts see a pending state for zero-message threads. Inbox admission filtering occurs before pagination, message-page receipts are loaded once per participant, and participant photos share the bounded authenticated photo budget.

Android chat hints now use elapsed time and a boot marker for local expiry; FCM's server-set transport TTL bounds delivery age. Device UTC skew cannot reject a valid hint. Transient notification-tap reads use bounded retries, and taps for the already-visible target do not stack another screen. Sending moves the original matching draft into durable outbox ownership atomically, clears the composer at queue acceptance, and preserves newer edits. A block/account change that wins before acceptance cannot leave an orphaned unsent attempt. Both full-screen and in-call composers avoid restoring queued outgoing text after closing. In-call user chat resolves the canonical thread controller. Delayed draft reads respect newer edits, and repeated visibility callbacks do not emit repeated typing-off frames.

Peer links resolve through the durable pair endpoint independently of inbox pagination or pending host requests. Inbox caches use the authenticated account UUID while Shell is loading or offline. Unread-summary refreshes coalesce another read when an event arrives during an older request.

The following suggestions are deferred or retain intentional behavior:

- Profile-photo metadata still uses one owner-scoped read per peer. Receipt query duplication was fixed; photo batching is a separate optimization that must preserve media RLS and membership checks.
- One-second socket polling remains bounded to the explicit local/test rollout and 100 total sockets. It is not a production capacity claim.
- Request notifications intentionally throttle per recipient/conversation for ten minutes after confirmed provider acceptance. Per-device alerts would change that product rule; in-flight provider failures already allow another device to deliver.
- Android push remains behind the existing development call/push feature flags. Splitting those flags belongs to a separate rollout change, rather than enabling more native behavior during a correctness fix.
- Unused toggle fields and compatibility endpoints remain for existing fixtures/installed clients. The toggle, its copy and its off banner remain absent from the UI.

The follow-up review APK is **48,453,609 bytes (48.453609 decimal MB)**, profile ARM64, package `in.dilki.mobile.dev`, code 2001. The required helper verified fresh AOT output, independent size and signature checks passed, and the fixed LAN download matches SHA-256 `fbed3c5bb635351f8254d3fd786b17978293574b5c32c5ce4b0625045bd5b25e`. It includes the draft/send and native push timing fixes; physical two-phone/FCM acceptance remains pending.

Follow-up validation passed **290 backend tests**, **1,717 mobile tests** (436 missing-reference parity skips), **21 native Android unit tests**, the repository checks, dependency audit and staged secret scan. A separate focused in-call send/close/reopen regression also passed. The emulator received a data-preserving update, started with the current account still signed in, and its installed APK hash matches the downloadable artifact. No live messages or requests were sent or accepted during this check. Backend correctness was proved in isolated test databases; this PR review did not apply the new grants migration to the live local stack.
