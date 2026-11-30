# Android background calling and floating video implementation plan

| Field | Detail |
|---|---|
| Status | **Proposed implementation, not implemented by this document.** Merge the foreground voice/video calling foundation into `dev` first; start this work from that merged baseline. |
| Purpose | Keep active calls connected outside Dilki, show native floating video, deliver incoming calls to backgrounded hosts, and preserve truthful host availability. |
| Owner | Rahul Mirji owns calling. Coordinate device notification preferences and the Safety interface with their owners before integration. |
| Owner decisions | Android first; retain the existing Dilki theme and working voice/video UI. Vibration first, ringtone later. Keep the direct-download ARM64 APK below 50,000,000 bytes. |
| Related | [Foreground calling runbook](foreground-voice-calls.md), [local implementation history](local-voice-call-implementation.md), [size budget](mobile-size-budget.md), [Safety handoff](voice-calls-safety-handoff.md), [repository build rules](../../rules.md) |

## 1. Starting point

The current local/test app supports foreground voice calls, direct video calls, consent-based voice-to-video switching, microphone/speaker controls, camera off/on and camera flipping. Video fills the screen; tapping the smaller preview swaps feeds, and tapping the main video hides/restores the controls. The minimize button currently displays a coming-soon message.

The owner reported smooth direct video calling on two physical Android phones on 30 November 2026. This report confirms the tested path, not every failure or lifecycle scenario. The current app deliberately ends a known call when backgrounded. Background delivery and native picture-in-picture are not shipped yet.

Relevant existing behavior:

- `apps/mobile/lib/features/calls/foreground_calls.dart` polls active calls while foreground and currently disconnects media and ends the call on background lifecycle events.
- `apps/mobile/lib/features/calls/in_call/livekit_call_media.dart` already owns one LiveKit room through an application provider. Preserve that single-room ownership.
- `apps/mobile/lib/features/calls/in_call/in_call_controller.dart` follows call state, controls media and reconciles terminal states. Separate its screen subscriptions from the lifetime of an active media session.
- `apps/mobile/lib/features/host_ops/dashboard/dashboard_controller.dart` renews foreground availability every 15 seconds. The backend grants a 45-second, device-owned presence lease.
- `apps/mobile/android/app/src/main/kotlin/in/dilki/mobile/MainActivity.kt` owns the existing verification-video channel. Preserve its encoder and cleanup behavior while adding calling bridges.
- The Android manifest currently has camera, microphone and notification permissions, but no native PiP registration or active-call foreground service.
- `devices.push_token`, notification permission state and the authenticated device registration API already exist. Reuse them and their session/device ownership checks.
- `CallsWorkerModule` and `ReapCallsJob` already reconcile calls. The generic push/outbox files are scaffolding, not a working FCM delivery pipeline. The backend already depends on `firebase-admin`; inspect its existing initialization before adding another provider.

## 2. Target design

Use three distinct mechanisms:

| Mechanism | Responsibility |
|---|---|
| Android active-call foreground service | Maintain a user-visible ongoing call and its media/engine lifetime while the app is backgrounded |
| Native Android picture-in-picture (PiP) | Show the existing video call above other apps, with system move/resize/expand behavior |
| FCM plus a durable backend delivery worker | Notify a backgrounded host about a new call without depending on a continuously running Dart poller |

A periodic mobile worker is not the owner of a real-time media session. Do not use WorkManager timers as the incoming-call transport or as proof that a host remains online. Do not create a second LiveKit room, second media isolate, or another calling SDK for the floating window.

```mermaid
flowchart LR
    U[Caller UI] --> A[NestJS call API]
    A --> D[(PostgreSQL call state and delivery intent)]
    D --> W[Existing worker plus push delivery job]
    W --> F[Firebase Cloud Messaging]
    F --> N[Host Android incoming-call notification]
    N --> H[Host opens and accepts in Dilki]
    H --> A
    A --> M[Existing LiveKit media session]
    M --> S[Active-call foreground service]
    M --> P[Native PiP video presentation]
```

PostgreSQL remains authoritative for participants, reservations, call mode, version, expiry and terminal state. A notification is a delivery signal, not authorization to join or activate a camera.

## 3. Delivery order and merge boundaries

| Change | Deliverable | Required proof before continuing |
|---|---|---|
| Foundation PR | Existing foreground calling, UI, local RTC setup, APK-size safeguards and this plan | Merge into `dev`; keep background/PiP explicitly deferred |
| Stage A | Active-call lifetime and ongoing notification | Voice survives Home, another app and screen lock; End cleans up from either side |
| Stage B | Native floating video and restoration | Video survives PiP entry/exit without a new room or camera reactivation |
| Stage C | FCM registration, durable delivery and incoming notification | Backgrounded host receives one current invitation and can answer/decline safely |
| Stage D | Background availability and operational recovery | Available hosts stay discoverable within the defined availability session; stale/offline devices expire |

Keep each stage reviewable. Do not remove the current foreground-only cleanup until the replacement lifetime and termination tests pass. Use separate feature flags so unsupported devices or incomplete setup retain the existing foreground path.

## 4. Stage A: preserve active calls outside the app

1. Add an Android `ActiveCallService` and a small Flutter/native bridge. Names are proposed; follow the existing project package layout.
2. Declare `FOREGROUND_SERVICE` and the appropriate microphone/camera foreground-service permissions and types. Check the pinned target SDK and runtime Android version during implementation. Request microphone/camera consent through the visible call flow before media starts.
3. Start the service while the call activity is visible, before transitioning to the background. Use only microphone service type for voice; add camera only after valid video consent while visible. If the service cannot start, expose the failure and retain the foreground-only fallback.
4. Post an ongoing call notification with Return to call, Mute/Unmute and End. Actions refer to the current call ID and are idempotent. Returning must restore the same call rather than create another activity/room unnecessarily.
5. Retain one app-owned Flutter engine for the active call and ensure the native service and Flutter media owner have a consistent lifetime. An empty native service alone is insufficient if the engine hosting LiveKit can be destroyed. Prove this with the current Flutter/LiveKit versions before generalizing ownership.
6. Replace unconditional background hang-up in `ForegroundCalls` with explicit states: foreground, entering PiP, PiP, background-audio, ending and ended. Keep polling/reconciliation for an active call under the call owner, rather than a visible screen timer.
7. Keep logout, revoked sessions, explicit hang-up, server terminal state and unrecoverable media loss as termination paths. Stop the foreground service, notification, room, microphone/camera and retained engine ownership exactly once when the call ends.
8. Screen lock or loss of visible video pauses local camera publication while audio continues. Preserve the user's camera-off choice. Restore camera only through the allowed visible lifecycle and existing consent policy; never start it from an incoming push.

Android applies while-in-use restrictions to camera and microphone services. Follow the current [foreground service type requirements](https://developer.android.com/develop/background-work/services/fgs/service-types) and [background-start restrictions](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start).

**Pass condition:** a real voice call on two phones survives Home, app switching and screen lock, while notification actions and either-side hang-up remain correct. No extra microphone/camera remains active after termination.

## 5. Stage B: native floating video

1. Register PiP support on the call activity and implement a method/event channel for capability, entry, transition and exit state. Guard devices below Android API 26 or with PiP unavailable/disabled.
2. Connect the existing minimize button to native PiP. Enable Home-to-PiP only during an eligible ongoing video call; disable it after termination. Do not trigger PiP from ringing, login, verification or ended screens.
3. Make the existing video surface respond to actual PiP state. Render the remote feed and a small self-preview when practical. Hide the full header, dock, chat/reaction sheets, banners and decorative UI in the tiny window. A camera-off participant retains the existing avatar treatment.
4. Keep the same room, tracks, mute, camera, audio route and call timer. PiP transitions must not execute a new connect or enable a camera the user disabled. Handle the Android pause callback as a PiP transition rather than immediate hang-up.
5. Use native system move/resize/expand behavior and supported custom actions, initially Mute and End. Expanding restores the existing full-screen layout and controls. PiP does not promise the full-screen preview-swap gestures inside the system-controlled window.
6. Define PiP dismissal explicitly: dismissing the video window pauses camera and retains an audio call with its ongoing notification. End remains the explicit hang-up action. Test activity destruction and dismissal callbacks to enforce this consistently.
7. If PiP entry fails, keep the call screen visible with an actionable explanation. Voice minimization uses the ongoing call notification. Do not request a generic draw-over-other-apps permission for this feature.

Use Android's [native PiP guidance](https://developer.android.com/develop/ui/views/picture-in-picture), including transition callbacks, source bounds and capability checks. Keep the existing cream/blue/coral/navy/white full-screen theme; the floating window primarily contains the actual video.

**Pass condition:** both phones can minimize, drag, expand and restore video repeatedly without a disconnect, new room, leaked renderer or unexpected camera activation. Unsupported/disabled PiP has a working fallback.

## 6. Stage C: incoming calls while backgrounded

### Configuration and device registration

1. Configure a Firebase project and Android app for `in.dilki.mobile.dev`. Configure staging/release application IDs separately when those environments are introduced.
2. Keep backend sending credentials outside git through the existing environment/credential mechanism. The mobile app must not contain Firebase administrative or LiveKit server secrets.
3. Select and pin the minimal compatible mobile Firebase dependencies during implementation. Reuse backend `firebase-admin` rather than add a second push provider.
4. Register and rotate the FCM token through the existing authenticated device endpoint. Associate the token with its user/session/device and record actual notification permission. Preserve logout/revocation cleanup and token reassignment rules.

### Backend delivery

1. Persist a call notification delivery intent in the same transaction that creates the ringing call and reserves participants. Add an additive call-delivery/outbox migration rather than relying on an in-memory callback after commit.
2. Add a bounded delivery job to the existing worker. Claim rows safely across worker instances, use leases/retries with backoff, and make event/device delivery idempotent.
3. Scope invitations to the host device that owns availability. Store event ID, call ID, version, expiry, target device, retry state and delivery outcome. Treat FCM acceptance as sent, not as proof that the phone displayed or answered the call.
4. Use time-sensitive, high-priority delivery for actual user-visible incoming calls. Bound TTL and retries by the remaining ring deadline. Payloads contain minimal caller presentation, call mode and expiry; no RTC bearer credentials.
5. Send cancellation/end signals where useful, but retain local expiry and authoritative API checks because pushes may be duplicated, delayed or reordered. Remove invalid push tokens and feed that result into host reachability.

### Android incoming experience

1. Receive the incoming signal through one background-capable handler; avoid duplicate notifications from independent native and Flutter receivers.
2. Display a native call notification with Answer and Decline, vibration and the incoming caller identity. Use a dedicated notification channel; honor notification permission, channel settings and Do Not Disturb. Add ringtone as a later product change.
3. Use `call_id`/event version for deduplication across FCM, polling, retries and notification actions. Ignore expired signals and terminal-call tombstones. Expire the invitation locally even if cancellation delivery fails.
4. Answer opens the visible call flow, revalidates the call through the authenticated API, obtains any required camera/microphone permissions, and accepts the exact current call. A notification must never silently join or activate media in the background.
5. Decline is idempotent and handles an ended call as a terminal result. Cold-start actions must recover the correct signed-in account/device and reconcile before opening a call screen.
6. Begin with native call-style/heads-up notifications and a lock-screen-capable answer flow. Add full-screen intent only if the app qualifies and the required permission/access is available; retain the notification fallback.

References: [FCM Flutter receive behavior](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages), [Android message priority](https://firebase.google.com/docs/cloud-messaging/android-message-priority), and [Android call-style notifications](https://developer.android.com/develop/ui/views/notifications/call-style). Force-stopping an Android app from Settings requires reopening it before FCM resumes. Push delivery and OEM battery behavior cannot be promised as unconditional availability.

**Pass condition:** a backgrounded or normally terminated host receives one current invitation, vibrates according to settings, and can answer/decline. Expired, cancelled, duplicated and wrong-session invitations do not start a call.

## 7. Stage D: truthful background availability

The current 45-second foreground lease cannot be renewed reliably by a background Dart timer. Separate these concepts on the server:

| State | Meaning |
|---|---|
| Foreground presence | A recent authenticated foreground heartbeat from the owning device |
| Call availability | The host explicitly chose Go Online for enabled channels during a bounded availability session |
| Push eligibility | The owning device has a current registration, notification capability and no known revoked/invalid-token condition |
| Busy | An authoritative call reservation already exists |

1. Keep Go Online as an explicit host choice that can remain effective after app switching. Define an availability-session expiry; a 30-minute renewable session is an initial proposal, not an approved permanent-online promise. Confirm/tune that duration before shipping this stage.
2. Add separate availability/push fields or records with additive migrations. Preserve device ownership and lease-version checks. Do not merely extend the existing foreground lease indefinitely or let competing devices renew each other's availability.
3. Update host availability APIs, discovery and call admission together. A foreground-online host or an eligible background-available host may receive calls; busy/expired/offline/revoked hosts remain uncallable.
4. Go Offline, logout, session revocation and availability expiry invalidate background eligibility. Invalid push tokens and repeated failed call delivery should revoke or shorten eligibility according to an explicit policy; they must not leave a fake Online badge.
5. Renew availability from actual app activity or authenticated interaction within the chosen session policy. Do not use silent high-priority pushes as permanent heartbeats or keep a microphone/camera service alive while the host is idle.
6. Reconcile on reopen and expose permission/token problems on the host dashboard. A usable FCM token is a best-effort delivery route, not proof the host is currently looking at the phone.

**Pass condition:** a host can Go Online, switch apps and receive a call within the defined session. Offline/logout/expiry and invalid-device cases update discovery and reject new calls consistently.

## 8. File map for implementation

Paths below are repository-relative. New filenames are proposals, not files already implemented.

| Area | Existing files to inspect/change | Proposed additions |
|---|---|---|
| Android platform | `apps/mobile/android/app/src/main/AndroidManifest.xml`, `apps/mobile/android/app/src/main/kotlin/in/dilki/mobile/MainActivity.kt`, Android Gradle flavor configuration | `ActiveCallService.kt`, call notification/action handlers, PiP channel, background push receiver and explicit engine ownership if required by the spike |
| Flutter lifetime | `apps/mobile/lib/features/calls/foreground_calls.dart`, `in_call/in_call_controller.dart`, `in_call/livekit_call_media.dart`, `core/app_providers.dart` | Call platform bridge and lifecycle coordinator under `features/calls/` |
| Flutter UI | `apps/mobile/lib/features/calls/in_call/in_call_screen.dart`, `in_call/video_call_view.dart`, incoming call screen, all five ARB files | Compact PiP presentation and localized permission/fallback states |
| Device registration | Existing device API, `devices.push_token`, permission reporting and auth cleanup | Mobile registration/rotation coordinator; compatible Firebase flavor setup |
| Backend calls/worker | `apps/backend/src/modules/calls/application/calls.service.ts`, `calls-worker.module.ts`, `jobs/reap-calls.job.ts`, `src/worker.module.ts` | Additive delivery migration, FCM adapter and durable push-dispatch job |
| Host availability | `apps/backend/src/modules/hosts/application/host-onboarding.service.ts`, discovery use cases, calls admission, `apps/mobile/lib/features/host_ops/dashboard/dashboard_controller.dart` | Additive availability-session model and explicit reachability policy |
| Contracts/docs | `packages/contracts/openapi.yaml`, generated Dart client, existing calling runbook and Safety handoff | Regenerated compatible contracts and stage-specific acceptance records |

## 9. Tests and acceptance record

Test each stage independently before enabling the next. Use the two physical Android phones as the primary media acceptance devices, plus automated backend/mobile tests and emulator instrumentation for lifecycle behavior.

| Scenario | Expected result |
|---|---|
| Active voice: Home, another app, lock/unlock | Audio continues; ongoing notification returns to the same call |
| Active video: minimize, Home, drag/resize, expand | Same room/tracks/timer; both feeds render; full-screen controls restore |
| Camera off before PiP or background transition | Camera remains off until the user's allowed action enables it |
| PiP dismissed or screen locked | Camera pauses; audio continues through the ongoing notification |
| End from app, notification, PiP or remote peer | One terminal transition; room, tracks, renderer, service and notification clean up |
| Background/normal cold-start incoming voice and video | One current invitation; permissions and server acceptance precede media publication |
| Caller cancels, invitation expires, duplicate/out-of-order push | Stale ringing disappears and cannot reopen a terminal call |
| Notification/PiP/microphone/camera permission denied | Clear recovery path; no falsely available host or silent camera start |
| Host Go Offline/logout, token rotated/revoked, second device | Eligibility and pending actions remain bound to the correct session/device |
| Network loss/reconnect, API/worker restart | Bounded recovery and durable delivery; no second room or endless ringing |
| Android force-stop and OEM battery restrictions | Document observed behavior; do not claim guaranteed delivery; reopen recovers state |
| No active call | No active-call service, camera, microphone or unnecessary high-frequency polling |

Run backend integration tests, affected Flutter tests, `make check` and `make mobile-check`. Add race tests for termination during PiP entry, background/accept transitions, delayed notification actions and logout. Preserve the Safety handoff; this platform work does not replace block/report enforcement.

Build through `infra/scripts/voice-local.sh build-apk`, measure the exact APK, and enforce the 50,000,000-byte limit. Reuse native Android capabilities and existing dependencies where possible. Update phones without clearing app data, only after checking for an active call. Record Android versions, device models, exact artifact hash and observed audio/video outcomes.

## 10. Local setup, rollout and completion

The Mac/Lima stack remains sufficient for same-Wi-Fi development: PostgreSQL, Valkey, API/worker and LiveKit retain their existing roles. Phones and the Mac still need LAN connectivity for API/media; FCM additionally needs internet and a correctly configured Firebase project. A push notification does not make a private Mac API reachable from another network. Public HTTPS/RTC hosting is a later infrastructure change.

Implement independent admission flags for background media, PiP, incoming push and background host availability. Their exact names and environment contract should be pinned during the first implementation PR. Default them off outside explicitly configured environments. Drain active calls before rolling back media ownership changes; retain additive schema/history so older data is not lost.

Completion requires real two-phone proof for active background calls, PiP, incoming delivery and availability, plus a passing size gate and documented permission/force-stop limitations. iOS, multi-party calls, screen sharing, billing, ringtone selection and general Safety implementation remain separate work. Merge the foreground foundation PR first; this document is the starting checklist for the subsequent implementation branch.
