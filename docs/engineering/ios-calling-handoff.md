# Deferred iPhone calling implementation

## Status and scope

On 1 December 2026, Rahul chose to implement Android first and defer iPhone work. This document preserves the iOS requirements; it does not claim that background calls, native incoming calls or picture-in-picture already work on iPhones. No iOS runtime implementation is included in the Android change.

The shared [background-calling plan](android-background-calling-plan.md) remains the architecture and capacity reference. The target is **100,000 registered users**, with peak sessions, invitations and simultaneous calls sized and tested separately.

## Prerequisites

1. Install full Xcode and the selected iOS SDK. The current development Mac has Command Line Tools only; an iOS build has not been validated here.
2. Select the Apple Developer team and final environment-specific bundle IDs. The repository currently declares `in.dilki.mobile`; do not treat that as an approved production identity or automatically reuse the Android development suffix.
3. Create explicit App IDs and provisioning profiles with Push Notifications. Configure signing for each environment without committing certificates, profiles or private keys.
4. Create an APNs authentication key with the necessary VoIP topic/environment support. Record the Key ID and Team ID in server configuration. Keep the `.p8` key in secret storage, never in the mobile app or repository. Verify the current Apple portal options when provisioning.
5. Confirm the deployment minimum against Flutter, the installed pods and the chosen PiP capability. Existing project settings say iOS 13.0; that alone does not prove compatibility with the current dependencies.
6. Obtain two physical iPhones, with at least one testing against an Android peer. Simulator success is insufficient for PushKit, lock-screen calling and audio-route acceptance.

APNs delivery has no per-notification charge. Apple Developer membership and hosting are separate costs. Ordinary notification configuration in Firebase does not replace the direct APNs VoIP integration required for incoming CallKit calls.

## Implementation sequence

### 1. Prove foreground media and system audio ownership

Use the existing provider-owned LiveKit room. Preserve microphone/camera controls, voice-to-video consent, authentication, terminal tombstones and server deadlines. Do not introduce another call SDK or a second room.

Add a native CallKit bridge in the existing Runner. Preserve the verification-video integration in `AppDelegate.swift`. Add the appropriate background audio/VoIP modes, capabilities and entitlements only as the corresponding integration is implemented.

Map system Answer, End, Mute, audio activation, audio deactivation and reset callbacks to the same call owner. Coordinate `AVAudioSession` with CallKit activation before opening microphone audio. The pinned LiveKit dependency exposes external call-system audio management; prove its exact behavior with the pinned WebRTC version before relying on it.

An answered call must survive Home, another app and screen lock. Native call IDs must map deterministically to authenticated server call IDs. Reject stale actions after logout or a newer call. Persist only the minimal recovery state; never restart a microphone from an expired push or arbitrary process restart.

### 2. Add native video-call PiP

Use AVKit video-call PiP with the existing remote/local tracks. Investigate an `AVSampleBufferDisplayLayer` renderer and the pinned WebRTC sample-buffer integration. Flutter screen overlays do not provide native iPhone PiP.

Gate support by OS, runtime capability and device camera behavior. Video-call PiP requires iOS 15 or newer; multitasking camera access needs additional capability checks. Review entitlement requirements when supporting deployment targets below iOS 16. Keep the microphone call alive when video PiP or background camera access is unavailable. Do not silently reactivate a camera the user disabled. Native PiP does not support arbitrary Flutter controls.

### 3. Add PushKit incoming calls

Register and rotate a **VoIP token separately from ordinary notification tokens**. Reuse the authenticated device registration API and its device/session ownership rules. Clear or revoke the token on logout, account changes and invalid-token responses. A client-side registration failure must not falsely advertise background reachability.

Deliver genuine incoming invitations through APNs VoIP. Use the correct environment, `.voip` topic, push type, priority and a very short expiration aligned with the ring deadline. Push contains minimal identity and expiry data; it must never contain LiveKit join credentials or authorize camera activation.

Report the incoming call to CallKit promptly from native PushKit handling, before Flutter startup or a network validation round trip. Follow Apple's current reporting requirements even for duplicates or stale delivery; do not blindly discard a mandatory report. Then reconcile the call against the authenticated backend and end the system call if it is no longer valid. Ensure each completion handler finishes exactly once.

Do not send VoIP pushes for cancellation, presence heartbeats, generic notifications or background keepalive. Use the established connection, reconciliation and local deadline for cancellation. Handle expired invitations, duplicate delivery, simultaneous devices, token rotation and Answer/Decline races without reviving ended calls.

### 4. Add truthful background host availability

iOS cannot maintain the existing foreground heartbeat indefinitely while idle in the background. Separate socket presence, user intent to receive calls and verified push reachability. Do not extend the 45-second presence lease indefinitely or introduce a timer pretending the host is online.

Coordinate this API change with the Android implementation. A background call invitation must require a valid availability policy, an eligible device and an unexpired reservation. Account bans, logout, opt-out, notification preferences and token revocation must remove reachability promptly.

## Backend and scale requirements

Reuse the same call transaction, participant reservation and transactional delivery outbox for both platforms. Keep an APNs adapter beside the Android FCM adapter. Workers must claim bounded batches safely, deduplicate by call/device/event, retry with jitter only before expiry, and stop retrying invalid tokens.

Push acceptance is not device delivery. Measure invitation-to-ring latency, expiry, duplicate suppression, token churn and provider failures independently. Redact device tokens and credentials from logs.

Before claiming the 100,000-account target is supported, measure a realistic peak load. Replace broad foreground polling and per-call LiveKit participant polling with authenticated events, webhooks and bounded recovery. Verify database indexes and reservations under concurrency; size API, workers, PostgreSQL, SFU and TURN separately. Follow the proposed capacity tiers in the shared plan; none is an established production benchmark.

## Acceptance and rollout

- Prove two-way audio on two physical devices, including an Android/iPhone pair.
- Test Home, screen lock, another app, Bluetooth, wired audio, speaker changes, cellular/Wi-Fi transitions and system call interruptions.
- Verify Answer, Decline, Mute and End from native UI, plus remote hang-up, logout and server timeout.
- Test app launch from an incoming VoIP push, duplicate/stale pushes, failed authentication and token rotation. Document OS force-quit limitations instead of promising guaranteed wakeup.
- Verify supported PiP transitions, camera-off behavior and explicit unsupported-device fallback.
- Check release signing, sandbox/production APNs separation, backend test allowlisting and production admission guards.
- Keep native integration behind rollout controls until these checks pass. Preserve Android behavior and the existing app-owned room throughout.

## Primary references

- [Apple: Responding to VoIP notifications from PushKit](https://developer.apple.com/documentation/pushkit/responding-to-voip-notifications-from-pushkit)
- [Apple: Adopting picture-in-picture for video calls](https://developer.apple.com/documentation/avkit/adopting-picture-in-picture-for-video-calls)
- [Apple: CallKit](https://developer.apple.com/documentation/callkit)
- [LiveKit distributed deployment](https://docs.livekit.io/transport/self-hosting/distributed/)

Recheck platform requirements and dependency APIs when iOS implementation resumes.
