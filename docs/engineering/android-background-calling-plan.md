# Android and iPhone background calling, floating video and capacity plan

| Field | Detail |
|---|---|
| Status | **Android implementation in progress; iOS deferred.** The foreground foundation is merged into `dev`. On 1 December 2026, Rahul confirmed 100,000 registered users as the future capacity target, then chose Android first and an iOS handoff for later. |
| Purpose | Keep active calls connected outside Dilki on Android and iPhone, show native floating video, deliver incoming calls to backgrounded hosts, preserve truthful host availability, and establish measurable capacity gates. |
| Owner | Rahul Mirji owns calling. Coordinate device notification preferences and the Safety interface with their owners before integration. |
| Owner decisions | Both Android and iPhone are required eventually; implement Android now and defer iOS. Retain the existing Dilki theme and working voice/video UI. Android alerts remain vibration first; iOS uses the system CallKit experience and system alert settings. Keep the direct-download ARM64 APK below 50,000,000 bytes. Capacity target: 100,000 registered users; size peak traffic separately. |
| Related | [Foreground calling runbook](foreground-voice-calls.md), [local implementation history](local-voice-call-implementation.md), [size budget](mobile-size-budget.md), [Safety handoff](voice-calls-safety-handoff.md), [repository build rules](../../rules.md) |

The existing filename is retained so repository links continue to resolve. Continue on `codex/android-background-calls`; the expanded scope does not require replacing the branch. This is a design and acceptance plan, not evidence of iPhone support or measured production capacity. See the [Android Firebase setup and current implementation handoff](android-firebase-setup.md) and [deferred iOS handoff](ios-calling-handoff.md). Android active-call lifetime, native PiP and FCM registration/delivery are now wired in the local development branch, with physical-device acceptance still required. The current continuation implements bounded Android availability; see the [availability and history handoff](background-availability-history.md). Physical acceptance remains pending. See the [floating-call handoff](android-floating-calls.md). The shared sequence below describes both eventual platforms; iOS proof is deferred and does not block Android-only development.

## 1. Starting point

The current local/test app supports foreground voice calls, direct video calls, consent-based voice-to-video switching, microphone/speaker controls, camera off/on and camera flipping. Video fills the screen; tapping the smaller preview swaps feeds, and tapping the main video hides/restores the controls. The minimize button currently displays a coming-soon message.

The owner reported smooth direct video calling on two physical Android phones on 30 November 2026. This report confirms the tested path, not every failure or lifecycle scenario. The current app deliberately ends a known call when backgrounded. Background delivery and native picture-in-picture are not shipped yet.

Relevant existing behavior:

- `apps/mobile/lib/features/calls/foreground_calls.dart` polls active calls while foreground and currently disconnects media and ends the call on background lifecycle events.
- `apps/mobile/lib/features/calls/in_call/livekit_call_media.dart` already owns one LiveKit room through an application provider. Preserve that single-room ownership.
- `apps/mobile/lib/features/calls/in_call/in_call_controller.dart` follows call state, controls media and reconciles terminal states. Separate its screen subscriptions from the lifetime of an active media session.
- `apps/mobile/lib/features/host_ops/dashboard/dashboard_controller.dart` renews foreground availability every 15 seconds. The backend grants a 45-second, device-owned presence lease.
- `apps/mobile/android/app/src/main/kotlin/in/dilki/mobile/MainActivity.kt` owns the existing verification-video channel. Preserve its encoder and cleanup behavior while adding calling bridges.
- The Android manifest now declares a microphone foreground service behind the development runtime gate. Native PiP is now registered for the local development call adapter. The ordinary feature default remains off; the local acceptance build opts in. See the [floating-call handoff](android-floating-calls.md).
- The iOS `AppDelegate.swift` owns verification-video integration. `Info.plist` has microphone/camera permission text but no call background modes. CallKit, PushKit and native video-call PiP are not wired. Xcode project settings currently declare iOS 13.0 and `in.dilki.mobile`; resolve the actual Flutter/pod minimum and environment-specific signing before promising a support matrix.
- `devices.push_token`, iOS-only `devices.voip_token`, notification permission state and the authenticated device registration API already exist. Reuse them and their session/device ownership checks. Token storage does not implement either transport.
- `CallsWorkerModule` and `ReapCallsJob` already reconcile calls. The generic notification/outbox files remain scaffolding. Android calls now have a dedicated transactional delivery table and bounded FCM worker; see the Android handoff for rollout gates and current proof. The backend already depends on `firebase-admin`; inspect its existing initialization before adding another provider.

## 2. Target design

Use shared call ownership with platform-specific lifecycle and presentation mechanisms:

| Mechanism | Responsibility |
|---|---|
| Android active-call foreground service | Maintain a user-visible ongoing call and its media/engine lifetime while the app is backgrounded |
| iOS CallKit and background audio | Integrate system call actions and audio activation with the existing LiveKit session |
| Native Android PiP and iOS AVKit video-call PiP | Present the same call through each platform's supported floating-video interface |
| Durable backend delivery worker with Android FCM and iOS APNs VoIP adapters | Notify a backgrounded host through its platform's call transport |

A periodic mobile worker is not the owner of a real-time media session. Do not use WorkManager timers as the incoming-call transport or as proof that a host remains online. Do not create a second LiveKit room, second media isolate, or another calling SDK for the floating window.

The application-scoped call coordinator owns authenticated call identity, server versions, terminal tombstones, media subscriptions and cleanup. Screens own presentation subscriptions. Platform adapters own native call UI, system actions and audio/camera eligibility. Keep server call state separate from full-screen/PiP/background placement and from the user's mute/camera choices. One platform's foreground predicate must not become a universal rule: a deliberate CallKit answer can authorize background audio without opening a Flutter screen.

```mermaid
flowchart LR
    U[Caller UI] --> A[NestJS call API]
    A --> D[(PostgreSQL call state and delivery intent)]
    D --> W[Existing worker plus push delivery job]
    W --> F[Firebase Cloud Messaging]
    W --> V[APNs VoIP]
    F --> N[Host Android incoming-call notification]
    V --> K[iPhone PushKit and CallKit]
    N --> H[Host opens and accepts in Dilki]
    K --> I[Host answers through CallKit]
    H --> A
    I --> A
    A --> M[Existing LiveKit media session]
    M --> S[Active-call foreground service]
    M --> P[Native PiP video presentation]
    M --> C[iOS CallKit audio lifecycle]
```

PostgreSQL remains authoritative for participants, reservations, call mode, version, expiry and terminal state. A notification is a delivery signal, not authorization to join or activate a camera.

## 3. Delivery order and merge boundaries

| Change | Deliverable | Required proof before continuing |
|---|---|---|
| Foundation | Existing foreground calling, UI, local RTC setup and APK-size safeguards; already merged | Use the merged baseline; validate real foreground iPhone media before extending its lifecycle |
| Architecture proof | Shared call owner, Android engine retention, iOS CallKit audio coordination and native PiP feasibility | No second room/engine; native audio and renderer integration work with pinned dependencies |
| Stage A | Android foreground service and iOS CallKit/background-audio lifetime | Voice survives Home, another app and screen lock on both platforms; End cleans up from either side |
| Stage B | Android PiP and iOS video-call PiP | Video survives supported PiP transitions without a new room or camera reactivation; capability fallback is explicit |
| Stage C | Device registration, durable FCM/APNs delivery and platform incoming UI | Backgrounded hosts receive current invitations and safely answer/decline on both platforms |
| Stage D | Shared background availability and operational recovery | Available hosts stay discoverable within the defined session on either platform; stale/offline devices expire |
| Capacity qualification | Event-driven delivery, bounded reconciliation and independent API/media load tests | Declared peak scenarios pass the measured gates in section 11 before a capacity claim |

Keep each stage reviewable. Do not remove the current foreground-only cleanup until the replacement lifetime and termination tests pass. Use separate feature flags so unsupported devices or incomplete setup retain the existing foreground path.

Android and iOS changes may use separate commits, but stage acceptance requires both. Design the event/outbox and bounded scheduling seams before Stage A; complete capacity qualification before expanding traffic. Infrastructure size follows measured demand rather than the registered-account count alone.

## 4. Stage A: preserve active calls outside the app

### Android implementation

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

### iPhone implementation

1. First prove real foreground voice, direct video and voice-to-video consent on signed physical iPhones. Existing Android results do not establish iOS media readiness.
2. Configure the appropriate Audio, AirPlay and Picture in Picture background capability. Add VoIP capability as part of the actual PushKit integration. Keep ordinary idle hosts suspended rather than using call background modes as a permanent presence mechanism.
3. Add one native `CXProvider`/`CXCallController` integration, with stable mapping from the server call ID to its CallKit UUID. Route outgoing start, incoming answer, mute, end and provider reset through the shared coordinator. Make duplicate actions idempotent and bind them to the owning account/session.
4. Coordinate LiveKit audio with CallKit activation/deactivation instead of allowing independent audio-session activation. The pinned `livekit_client` 2.14.0 exposes `AudioSessionManagementMode.externalCallSystem` and `AudioManager.setEngineAvailability`; these APIs are experimental, so validate and isolate their use behind the platform adapter. Set communication audio policy and handle audio interruptions, Bluetooth/earpiece/speaker changes and provider reset.
5. Prepare signaling without starting the audio engine. Fulfill a valid CallKit answer after server validation and connection readiness, within the system action deadline; enable audio when CallKit activates it. Do not wait for captured audio before fulfilling the answer if activation depends on fulfillment. Test this ordering against the pinned SDK.
6. Keep microphone permission acquisition in a visible consent flow. An authorized answer with an existing grant may start audio from the lock screen. Missing grants require a clear app recovery flow. Camera publication requires the existing consent and platform visibility/PiP capability; answering a video call must not silently start a background camera.
7. Preserve the same room across navigation and background transitions. End releases media, CallKit state and native presentation exactly once. A terminated process is a recovery/cleanup case, not a promise of an uninterrupted active call.

Use Apple's [audio activation callback](https://developer.apple.com/documentation/callkit/cxproviderdelegate/provider(_:didactivate:)) and [CallKit provider delegate](https://developer.apple.com/documentation/callkit/cxproviderdelegate) contracts. The proof must include screen lock, interruptions from another system call, route changes and recovery without clearing sessions.

**Pass condition:** iPhone-to-iPhone and Android-to-iPhone voice survive backgrounding and lock/unlock with actual two-way audio. Native and Flutter end/mute controls agree, and audio resources stop after termination.

## 5. Stage B: native floating video

### Android implementation

1. Register PiP support on the call activity and implement a method/event channel for capability, entry, transition and exit state. Guard devices below Android API 26 or with PiP unavailable/disabled.
2. Connect the existing minimize button to native PiP. Enable Home-to-PiP only during an eligible ongoing video call; disable it after termination. Do not trigger PiP from ringing, login, verification or ended screens.
3. Make the existing video surface respond to actual PiP state. Render the remote feed and a small self-preview when practical. Hide the full header, dock, chat/reaction sheets, banners and decorative UI in the tiny window. A camera-off participant retains the existing avatar treatment.
4. Keep the same room, tracks, mute, camera, audio route and call timer. PiP transitions must not execute a new connect or enable a camera the user disabled. Handle the Android pause callback as a PiP transition rather than immediate hang-up.
5. Use native system move/resize/expand behavior and supported custom actions, initially Mute and End. Expanding restores the existing full-screen layout and controls. PiP does not promise the full-screen preview-swap gestures inside the system-controlled window.
6. Define PiP dismissal explicitly: dismissing the video window pauses camera and retains an audio call with its ongoing notification. End remains the explicit hang-up action. Test activity destruction and dismissal callbacks to enforce this consistently.
7. If PiP entry fails, keep the call screen visible with an actionable explanation. Voice minimization uses the ongoing call notification. Do not request a generic draw-over-other-apps permission for this feature.

Use Android's [native PiP guidance](https://developer.android.com/develop/ui/views/picture-in-picture), including transition callbacks, source bounds and capability checks. Keep the existing cream/blue/coral/navy/white full-screen theme; the floating window primarily contains the actual video.

**Pass condition:** both phones can minimize, drag, expand and restore video repeatedly without a disconnect, new room, leaked renderer or unexpected camera activation. Unsupported/disabled PiP has a working fallback.

### iPhone implementation

1. Spike `AVPictureInPictureController` with `AVPictureInPictureVideoCallViewController` on supported iOS 15+ devices. Keep background audio available where video-call PiP is unsupported. Do not silently raise the existing minimum deployment target.
2. Display the current remote track through a supported native source view. Inspect the pinned WebRTC platform-view/sample-buffer renderer before writing another renderer. The spike must prove that the same remote track renders without a second room or SDK. A Flutter texture alone is not evidence of a usable AVKit PiP content source.
3. Resolve camera support separately. Check `isMultitaskingCameraAccessSupported` before enabling capture-session multitasking access. Account for the entitlement requirements of a deployment target earlier than iOS 16. If the pinned capturer lacks the necessary hook, record that concrete gap before deciding on a dependency patch or minimum-version change.
4. Handle start/stop/restore and camera-interruption callbacks. PiP dismissal, stashing and screen lock suspend camera where required while audio continues. Preserve camera-off intent and do not reactivate capture from stale lifecycle callbacks.
5. Restore the existing full-screen video UI and dispose the PiP controller at call end. iOS video-call PiP does not accept arbitrary custom touch controls; keep mute/end in supported CallKit or in-app surfaces rather than promising Android's action layout.

References: [Apple video-call PiP](https://developer.apple.com/documentation/avkit/adopting-picture-in-picture-for-video-calls) and [multitasking camera access](https://developer.apple.com/documentation/avfoundation/avcapturesession/ismultitaskingcameraaccessenabled).

**Pass condition:** supported iPhones repeatedly enter/restore PiP using the same call and track. Camera interruptions and unsupported devices have a working audio fallback. A fallback alone does not complete required floating-video acceptance on supported iPhones.

## 6. Stage C: incoming calls while backgrounded

### Configuration and device registration

1. Configure a Firebase project and Android app for `in.dilki.mobile.dev`. Configure staging/release application IDs separately when those environments are introduced.
2. Keep backend sending credentials outside git through the existing environment/credential mechanism. The mobile app must not contain Firebase administrative or LiveKit server secrets.
3. Select and pin minimal stable Android Firebase dependencies during implementation. Reuse backend `firebase-admin` for Android FCM. Add the distinct APNs VoIP adapter required for iPhone calls; regular FCM/APNs alerts do not replace PushKit call delivery.
4. Register and rotate the FCM token through the existing authenticated device endpoint. Associate the token with its user/session/device and record actual notification permission. Preserve logout/revocation cleanup and token reassignment rules.
5. For iOS, resolve development/staging/production bundle IDs, Xcode schemes, team signing, push entitlements and provisioning before configuring APNs. Do not change an installed app's identifier casually. Use `PKPushRegistry` token registration/invalidation with the existing iOS-only `voip_token` field; store APNs environment/topic and registration freshness where required. Ordinary alert permission and VoIP registration are distinct capabilities.
6. Keep APNs signing keys and Firebase administrative credentials in backend secret configuration. Separate sandbox from production delivery. TestFlight and development builds require their actual APNs environments. Reuse persistent provider connections and authenticated registration instead of creating credentials or connections per invitation.

### Backend delivery

1. Persist a call notification delivery intent in the same transaction that creates the ringing call and reserves participants. Add an additive call-delivery/outbox migration rather than relying on an in-memory callback after commit.
2. Add a bounded delivery job to the existing worker. Claim rows safely across worker instances, use leases/retries with backoff, and make event/device delivery idempotent.
3. Scope invitations to the host device/session that owns availability. Store event ID, call ID, version, expiry, target device/session, transport, retry state and delivery outcome. Treat FCM/APNs acceptance as sent, not as proof that the phone displayed or answered the call. Deduplicate with a database uniqueness constraint and persistent device state; delivery is at least once.
4. Use time-sensitive, high-priority delivery for actual user-visible incoming calls. Bound TTL and retries by the remaining ring deadline. Payloads contain minimal caller presentation, call mode and expiry; no RTC bearer credentials.
5. Persist invitation withdrawal alongside acceptance/termination. Use platform-appropriate cancellation signals, local expiry and authoritative API checks because delivery can duplicate, delay or reorder events. Remove invalid tokens only if they still match the failed registration, so an older failure cannot erase a rotated token. Feed confirmed invalidation into host reachability.
6. Send iOS invitations directly through APNs with the correct VoIP push type/topic and a zero or very short expiration bounded by the ring deadline. Use VoIP pushes only for genuine incoming calls. Do not send VoIP cancellation, availability-heartbeat or generic synchronization pushes; use the authenticated call connection and persisted deadlines for subsequent state changes.

### Android incoming experience

1. Receive the incoming signal through one background-capable handler; avoid duplicate notifications from independent native and Flutter receivers.
2. Display a native call notification with Answer and Decline, vibration and the incoming caller identity. Use a dedicated notification channel; honor notification permission, channel settings and Do Not Disturb. Add ringtone as a later product change.
3. Use `call_id`/event version for deduplication across FCM, polling, retries and notification actions. Ignore expired signals and terminal-call tombstones. Expire the invitation locally even if cancellation delivery fails.
4. Answer opens the visible call flow, revalidates the call through the authenticated API, obtains any required camera/microphone permissions, and accepts the exact current call. A notification must never silently join or activate media in the background.
5. Decline is idempotent and handles an ended call as a terminal result. Cold-start actions must recover the correct signed-in account/device and reconcile before opening a call screen.
6. Begin with native call-style/heads-up notifications and a lock-screen-capable answer flow. Add full-screen intent only if the app qualifies and the required permission/access is available; retain the notification fallback.

References: [FCM Flutter receive behavior](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages), [Android message priority](https://firebase.google.com/docs/cloud-messaging/android-message-priority), and [Android call-style notifications](https://developer.android.com/develop/ui/views/notifications/call-style). Force-stopping an Android app from Settings requires reopening it before FCM resumes. Push delivery and OEM battery behavior cannot be promised as unconditional availability.

**Pass condition:** a backgrounded or normally terminated host receives one current invitation, vibrates according to settings, and can answer/decline. Expired, cancelled, duplicated and wrong-session invitations do not start a call.

### iPhone incoming experience

1. Receive VoIP pushes natively through `PKPushRegistry` and initialize the CallKit provider early. Report an incoming call promptly when the PushKit callback requires it; do not wait for Flutter startup, an API fetch or image loading before meeting that obligation. Complete the callback correctly.
2. Reconcile server state and session ownership while the native incoming UI is presented. An explicit answer performs authenticated acceptance before media publication. End invalid, expired or cancelled calls through CallKit without joining media.
3. Do not copy Android's silent stale-message discard into the mandatory-reporting PushKit path. Use stable UUIDs, native deduplication and the applicable reporting contract to handle duplicate/stale pushes safely. Persist action and terminal state across cold starts.
4. Map CallKit Answer, End/Decline and Mute to the shared owner. Answer can occur while locked and must not depend on navigating to a visible Flutter screen. Queue actions until the authenticated owner is ready, bound recovery to ring/system deadlines, and never apply them to a different account.
5. Update cancellation/end through the live authenticated connection and local deadline, with snapshot recovery after reconnect. Do not assume APNs expiration removes a CallKit screen already displayed. Do not promise arbitrary vibration/ringtone behavior over system Focus and sound settings.

Follow [Apple's PushKit call lifecycle](https://developer.apple.com/documentation/pushkit/responding-to-voip-notifications-from-pushkit), [VoIP reporting requirement](https://developer.apple.com/documentation/pushkit/pkpushtype/voip), and [APNs request contract](https://developer.apple.com/documentation/usernotifications/sending-notification-requests-to-apns). Verify user force-quit, system termination and reboot behavior separately; none is an unconditional delivery promise.

**Pass condition:** signed physical iPhones receive and answer/decline valid background and normal cold-start calls, including lock-screen answers. Stale or wrong-session calls never establish media. Test both development and TestFlight/APNs production delivery before release certification.

## 7. Stage D: truthful background availability

The current 45-second foreground lease cannot be renewed reliably by a background Dart timer. Separate these concepts on the server:

| State | Meaning |
|---|---|
| Foreground presence | A recent authenticated foreground heartbeat from the owning device |
| Call availability | The host explicitly chose Go Online for enabled channels during a bounded availability session |
| Push eligibility | The owning device/session has the platform's current call transport and system capability, with no known revoked/invalid-token condition; Android notification capability and iOS VoIP/CallKit capability are evaluated separately |
| Busy | An authoritative call reservation already exists |

1. Keep Go Online as an explicit host choice that can remain effective after app switching. Define an availability-session expiry; Rahul approved a 30-minute renewable session for the Android implementation. Renew only through visible foreground use; require explicit Go Online after expiry.
2. Add separate availability/push fields or records with additive migrations. Preserve device ownership and lease-version checks. Do not merely extend the existing foreground lease indefinitely or let competing devices renew each other's availability.
3. Update host availability APIs, discovery, create, accept and ringing-call reconciliation together. A foreground-online host or an eligible background-available host may receive calls; busy/expired/offline/revoked hosts remain uncallable. Availability expiry prevents new calls without terminating an otherwise valid active call.
4. Go Offline, logout, session revocation and availability expiry invalidate background eligibility. Invalid push tokens and repeated failed call delivery should revoke or shorten eligibility according to an explicit policy; they must not leave a fake Online badge.
5. Renew availability from actual app activity or authenticated interaction within the chosen session policy. Do not use silent high-priority or VoIP pushes as permanent heartbeats, or keep microphone/camera capture alive while the host is idle.
6. Reconcile on reopen and expose platform-specific permission/token problems on the host dashboard. A usable FCM or PushKit token is a best-effort delivery route, not proof the host is currently looking at the phone. Do not gate iOS VoIP reachability on an Android-only notification-permission rule.

**Pass condition:** a host can Go Online, switch apps and receive a call within the defined session. Offline/logout/expiry and invalid-device cases update discovery and reject new calls consistently.

## 8. File map for implementation

Paths below are repository-relative. New filenames are proposals, not files already implemented.

| Area | Existing files to inspect/change | Proposed additions |
|---|---|---|
| Android platform | `apps/mobile/android/app/src/main/AndroidManifest.xml`, `apps/mobile/android/app/src/main/kotlin/in/dilki/mobile/MainActivity.kt`, Android Gradle flavor configuration | `ActiveCallService.kt`, call notification/action handlers, PiP channel, background push receiver and explicit engine ownership if required by the spike |
| iOS platform | `apps/mobile/ios/Runner/AppDelegate.swift`, `SceneDelegate.swift`, `Info.plist`, `Runner.xcodeproj/project.pbxproj`, existing verification encoder | CallKit/PushKit bridge, AVKit PiP adapter, verified audio coordination, environment-specific entitlements/signing |
| Flutter lifetime | `apps/mobile/lib/features/calls/foreground_calls.dart`, `in_call/in_call_controller.dart`, `in_call/livekit_call_media.dart`, `core/app_providers.dart` | Call platform bridge and lifecycle coordinator under `features/calls/` |
| Flutter UI | `apps/mobile/lib/features/calls/in_call/in_call_screen.dart`, `in_call/video_call_view.dart`, incoming call screen, all five ARB files | Compact PiP presentation and localized permission/fallback states |
| Device registration | Existing device API, `devices.push_token`, `devices.voip_token`, permission reporting and auth cleanup | Platform registration/rotation coordinator; Firebase/APNs environment configuration |
| Backend calls/worker | `apps/backend/src/modules/calls/infrastructure/prisma-calls.repository.ts`, `application/calls.service.ts`, `calls-worker.module.ts`, `jobs/reap-calls.job.ts`, `src/worker.module.ts`, existing webhook seams | Transactional outbox, FCM/APNs adapters, durable dispatch, authenticated real-time events and bounded reconciliation |
| Host availability | `apps/backend/src/modules/hosts/application/host-onboarding.service.ts`, discovery use cases, calls admission, `apps/mobile/lib/features/host_ops/dashboard/dashboard_controller.dart` | Additive availability-session model and explicit reachability policy |
| Contracts/docs | `packages/contracts/openapi.yaml`, generated Dart client, existing calling runbook and Safety handoff | Regenerated compatible contracts and stage-specific acceptance records |

## 9. Tests and acceptance record

Test each stage independently before enabling the next. Require Android-to-Android, iPhone-to-iPhone and Android-to-iPhone calls, with each platform taking caller and host roles. Use physical devices for media, lock-screen/PushKit delivery and PiP acceptance; supplement with automated backend/mobile tests and simulator/emulator lifecycle tests. The existing two Android phones do not complete iPhone acceptance.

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
| CallKit answer while iPhone is locked | Correct session accepts before media; audio activation follows CallKit without requiring a visible Flutter route |
| iPhone interruption, route change or CallKit provider reset | Bounded recovery or correct termination; no duplicate room or independent audio activation |
| iOS PiP unsupported, stashed or camera interrupted | Clear capability fallback; audio survives; camera intent remains safe |
| Development versus TestFlight iOS build | Correct entitlement, APNs environment/topic and actual delivery; signed artifact identity is recorded |

Run backend integration tests, affected Flutter tests, `make check` and `make mobile-check`. Add race tests for termination during PiP entry, background/accept transitions, delayed notification actions and logout. Preserve the Safety handoff; this platform work does not replace block/report enforcement.

Build Android through `infra/scripts/voice-local.sh build-apk`, measure the exact APK, and enforce the 50,000,000-byte limit. Reuse native platform capabilities and existing dependencies where possible. Produce correctly signed iOS device/TestFlight candidates through the approved Apple workflow; record entitlements, bundle ID and build identity. The APK limit does not establish an iOS download-size limit. Update phones without clearing app data, only after checking for an active call. Record OS versions, device models, exact artifact identity and observed audio/video outcomes.

## 10. Local setup, rollout and completion

The Mac/Lima stack remains sufficient for same-Wi-Fi development: PostgreSQL, Valkey, API/worker and LiveKit retain their existing roles. Phones and the Mac still need LAN connectivity for API/media; FCM/APNs additionally need internet and correctly configured provider projects/identities. A push notification does not make a private Mac API reachable from another network. Public HTTPS, reachable RTC/TURN and trusted certificates are required before off-LAN release acceptance; retain local configuration for local tests.

Implement independent platform/capability admission flags for background media, PiP, incoming push and background host availability. Their exact names and environment contract should be pinned during the first implementation PR. Default them off outside explicitly configured environments. Drain active calls before rolling back media ownership changes; retain additive schema/history so older data is not lost. Preserve the current local/test allowlist and production guard; production traffic also requires the separate Safety and release decisions.

Completion requires real device proof on both platforms for active background calls, supported PiP, incoming delivery and availability, plus artifact checks and documented OS limitations. Capacity certification additionally requires the measured evidence below. Multi-party calls, screen sharing, billing, custom ringtone selection and general Safety implementation remain separate work. iPhone calling remains required eventual scope; runtime implementation is explicitly deferred per the [iOS handoff](ios-calling-handoff.md).

## 11. Capacity plan for 100,000 registered users

### Capacity model and current constraints

The owner confirmed **100,000 registered users**, not 100,000 concurrent connections or calls. Registered rows alone do not determine API/media capacity. Before sizing a deployment, record peak foreground connections, available hosts, simultaneous voice/video calls, attempts per second, answer rate, average duration, region distribution and TURN relay share. Validate the arrival-rate/duration assumptions against simultaneous-call counts.

The current implementation has explicit scale limits to remove before expanding traffic:

- `ForegroundCalls` polls every three seconds for each eligible foreground client. At 10,000 such clients, that alone means roughly 3,333 requests/second. Each active call screen also polls every two seconds; 1,000 calls with two screens add roughly 1,000 requests/second.
- Each active snapshot can query LiveKit participants through `CallsService.synchronize`. Frequent client reads therefore amplify both database and RTC control-plane work.
- `ReapCallsJob` ticks once per second and the repository claims at most ten rows per batch, with live calls eligible again one second after release. This is a small bounded worker, not established capacity for thousands of active calls or deadline work mixed with cleanup tombstones.
- Foreground host renewal remains one write per 15 seconds per owning host. Include that separately in the load model; suspended hosts must not generate permanent heartbeats.
- The local LiveKit configuration is a development node with private LAN addressing. No cluster capacity or node-failure resilience has been demonstrated.

### Architecture work before traffic expansion

1. Retain the modular NestJS backend and PostgreSQL transaction authority. Run stateless API instances behind a load balancer, with bounded database connection pools. Keep participant reservations, ownership checks and create/accept decisions on the primary database. Do not weaken them through a cache or read replica.
2. Deliver authenticated foreground call events through the existing real-time seams, backed by committed event intent. Use call versions, terminal tombstones and a fresh snapshot on reconnect. Complete and verify the current WebSocket/webhook scaffolding rather than assuming the filenames establish working delivery. Use jittered bounded polling as recovery rather than duplicate continuous polling from both a screen and the app owner. Background incoming calls still use FCM/PushKit.
3. Verify, persist and deduplicate LiveKit webhook observations. Apply events through valid call transitions; tolerate duplicates, reordering and missed delivery. Keep periodic reconciliation as a bounded safety net, with adaptive scheduling by call state. Client snapshot reads should not trigger an RTC participant lookup on every request.
4. Separate urgent ring/connect deadlines, provider delivery, media audits and cleanup retry scheduling. Use indexed due-work queries, short claims, bounded parallelism, provider timeouts and recoverable leases. Measure queue age and claim throughput with multiple workers. Increasing `LIMIT 10` alone is not a capacity design. Maintain correctness when a worker dies after an external send but before recording success.
5. Index outbox due/lease fields, call deadlines, active reservations, device bindings and availability expiry based on actual query plans. Bound event/tombstone retention, list pagination and cleanup. Measure database lock waits, pool saturation and migrations against a representative 100,000-account dataset. Do not keep correctness tombstones forever or delete them before their stale-event/rejoin window is closed.
6. Scale media separately from API traffic. Use a supported distributed LiveKit deployment with Redis, room-aware placement and graceful node draining when measurements require multiple nodes. Verify pinned LiveKit compatibility before reusing Valkey. A room remains on one media node; adding nodes scales concurrent rooms and does not establish seamless survival when a room's node fails. Benchmark the actual two-person workload. See [distributed LiveKit](https://docs.livekit.io/transport/self-hosting/distributed/) and [LiveKit load testing](https://docs.livekit.io/transport/self-hosting/benchmark/).
7. Budget SFU/TURN networking explicitly. As an illustration, two 500 kb/s video publishers produce about 1 Mb/s of SFU video egress per call. At 1,000 such calls, that is about 1 Gb/s or 450 decimal GB/hour, before audio, overhead, retries and TURN effects. This uses the current configured video ceiling as an assumption, not measured usage or a machine-size recommendation.
8. Reuse FCM/APNs connections, enforce provider concurrency limits and backoff, and monitor invalid registrations without logging raw tokens. Add account/device/IP call-admission limits and load shedding that protects existing calls, answer/end actions and deadlines. Media, push and API saturation need separate controls.
9. Start in the region serving actual users. Use backups with tested restores, managed failover where selected, secret rotation and safe rolling deployment. Add regions or more complex orchestration only when latency, resilience or measured capacity requires them; 100,000 registered accounts alone does not require microservice decomposition.

### Proposed load scenarios and release gates

The following are **provisional benchmark scenarios**, not approved traffic forecasts or demonstrated capacity. Refine them using actual usage and the hosting budget. Foreground/socket sessions include users participating in calls; do not add those participants twice.

| Scenario | Seeded registered users | Concurrent foreground/socket sessions | Simultaneous two-person calls | Invitation-attempt burst |
|---|---:|---:|---:|---:|
| Initial | 100,000 | 1,000 | 50 | 1/second |
| Growth | 100,000 | 5,000 | 250 | 5/second |
| Qualification | 100,000 | 10,000 | 1,000 | 20/second |

Run a representative voice/video mix, call duration and answer/rejection ratio, plus a separate two-times burst/reconnect test. Use dedicated staging load generators and synthetic accounts; never generate bulk load against real user calls. Measure API/push work and SFU/TURN load independently, then together. A notification-only simulation cannot certify video capacity.

Proposed gates to confirm before testing:

- At selected sustained load: p95 create/accept API latency below 500 ms and p99 below 1 second, excluding phone radio/push transit and media establishment. Track failure rate separately and fail for lock/pool timeouts or duplicate reservations.
- p95 committed-invitation-to-first-provider-submission below 1 second; oldest eligible undelivered invitation below 2 seconds with healthy providers. Device presentation and answer-to-audio/video latency are measured separately on each OS and network.
- Deadline/terminal processing lag below 2 seconds with healthy dependencies. No unbounded retry growth, permanently busy reservations or stale calls resurrected by late events.
- A sustained run of at least one hour, followed by a longer soak at the chosen release tier. Include API restart, worker crash, provider throttling, missed webhooks, token rotation, database failover and a media-node loss exercise. Record expected interruption for calls on a failed media node.
- At least 30% headroom in measured CPU, network, database connections and provider concurrency at the selected sustained tier. Validate media packet loss, jitter, audio quality and video freezes; passing REST latency alone is insufficient.

Store the tested commit/artifact identities, hardware, region, database size, workload, provider limits, observed percentiles, failure behavior and estimated egress cost in the acceptance record. Only claim the measured tier. Review metrics before increasing admission; a plan for 100,000 registered users is not proof that any specific concurrency has already passed.
