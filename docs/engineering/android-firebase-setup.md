# Android Firebase setup and calling handoff

## Staging update — 21 December 2026 UTC

The owner authorized separate staging Firebase project `dilki-staging` for package `in.dilki.mobile.stg`. Its billing is disabled; the remote TEST VPS now sends through its dedicated FCM-only identity. Dev configuration below remains the local development setup. The [staging Firebase and AAB handoff](../infra/04-staging-firebase.md) records the signed internal-release artifact, ignored client configuration and outstanding device acceptance. Dart and Android gates now support explicitly enabled dev and staging builds; production remains disabled. A validation-only FCM request passed for staging without delivering a notification.

## Cloud resources

Configured on 1 December 2026 using the authenticated `gcloud` account `developers@dilki.in`:

| Resource | Value |
|---|---|
| Existing Firebase/Google Cloud project | `dilki-development` |
| Project number | `131490913081` |
| Android app | `Dilki Android Development` |
| Application ID | `in.dilki.mobile.dev` |
| Firebase App ID | `1:131490913081:android:52f9d44a0bc511218c66e8` |
| Sender service account | `dilki-call-push@dilki-development.iam.gserviceaccount.com` |
| Sender project role | `roles/firebasecloudmessaging.admin` |

The Firebase Management and FCM APIs were already enabled. The Android app and a dedicated FCM service account were created. The service account has the FCM API role, not Project Editor or Owner. IAM Credentials was enabled for keyless local impersonation. `developers@dilki.in` has `roles/iam.serviceAccountTokenCreator` on this dedicated service account only. No service-account key was created. No billing account was attached; billing remains disabled. The global gcloud default project was left unchanged; commands must explicitly select `dilki-development`.

These are development resources. Production and staging need deliberate environment registration and credential separation. Do not register the separate `.dev.rtccheck` probe in place of the normal product app.

## Android configuration file

The downloaded `google-services.json` was copied from the repository root to `apps/mobile/android/app/src/dev/google-services.json`. Its project ID, project number, Android package and Firebase App ID match the registered development app above. The destination matches the original byte-for-byte, and both files are ignored by git. The root download was preserved.

To download a replacement:

1. Open [Firebase project settings](https://console.firebase.google.com/project/dilki-development/settings/general).
2. Under **Your apps**, select **Dilki Android Development** (`in.dilki.mobile.dev`).
3. Download **google-services.json**.
4. Place it at `apps/mobile/android/app/src/dev/google-services.json`. Keep the filename unchanged.

The repository ignores `google-services.json`. Do not substitute a service-account JSON file: that is a server credential and must never enter the APK. The mobile configuration is project/app metadata, not permission to send notifications.

The Android FCM integration now uses this file for the normal development app. The Google Services Gradle plugin processes the ignored configuration when present; a clean checkout without it still builds with push unavailable. RTC probes skip the configuration. The Firebase Messaging dependency is pinned through BoM 34.7.0; Analytics is not added. Physical-device delivery and call acceptance remain required.

## Sender authentication

The dedicated service account is ready for a backend runtime identity. Use Application Default Credentials with an attached service account or workload identity in deployment. Local development may use explicitly configured service-account impersonation with a narrowly scoped impersonation grant. The existing gcloud CLI login does **not** automatically configure the backend's ADC credentials.

Local backend configuration now uses `FCM_LOCAL_GCLOUD=true`, `FIREBASE_PROJECT_ID=dilki-development` and `CALL_PUSH_ENABLED=true`. This local-only adapter uses the existing gcloud login to impersonate `dilki-call-push@dilki-development.iam.gserviceaccount.com`; short-lived access tokens stay in process memory. The previous global ADC credential lacked FCM permission and was left unchanged. A dry run with the dedicated identity returned HTTP 200. No notification was sent by that dry run.

For deployment, set `FCM_LOCAL_GCLOUD=false` and use ADC with an attached runtime identity or workload identity. The CLI adapter refuses to run outside `APP_ENV=local`. Store server configuration outside git; never copy sender credentials into mobile assets, Dart defines or the Google Services file.

## Android implementation status

The local branch includes the first active-call lifetime slice:

- An Android microphone foreground service, ongoing notification and actions for mute, end and return.
- Retention of the existing Flutter engine and LiveKit room while an acknowledged service owns the call.
- Startup/teardown identity checks, cancellation guards and controller lifetime across route disposal.
- Background camera suspension. Returning to the app does not silently enable the camera.
- Foreground-only fallback with a localized notice if the service cannot start. Notification denial alone no longer rejects the microphone service; Android still receives the required foreground-service notification.

This code is gated by `DILKI_BACKGROUND_CALLS=true`, in addition to the existing development voice-call gate. It defaults to **false**. The latest local development candidate now explicitly opts into call lifetime and native PiP; see the [floating-call handoff](android-floating-calls.md). The service starts from a visible activity after microphone permission; it is not a mechanism for starting microphone access from arbitrary push/background execution.

Android FCM registration and incoming-call delivery are now implemented below. Native PiP is now implemented in the local development candidate; physical acceptance and background host availability remain outstanding. The existing 45-second foreground presence policy remains in force. The Android and [deferred iOS](ios-calling-handoff.md) work share the [implementation and capacity plan](android-background-calling-plan.md).

## Build and acceptance

Use `infra/scripts/voice-local.sh build-apk` and the mandatory 50,000,000-byte gate from [rules.md](../../rules.md). Preserve app data, account sessions and the previous published APK until a new candidate passes.

Before enabling the feature for testing, verify two allowlisted accounts on two physical phones. Test Home, screen lock, notification actions, return to the call, remote hang-up, logout, service loss, Bluetooth and network transitions. Test a cancelled join and a rejected service start. Confirm the notification and microphone end together, and that a stale action cannot affect a newer call.

Process death, force-stop and OEM battery restrictions do not guarantee continued media or future push delivery. Backend deadlines remain cleanup authority. A compiled service or published microphone track is not proof of two-way background audio.

### Android FCM delivery

- The development app enables push under `DILKI_VOICE_CALLS=true`; `DILKI_CALL_PUSH=false` disables it. The Android manifest carries the same admission gate, so retained preferences cannot reactivate disabled push after an app update. Active-call background survival remains controlled separately by `DILKI_BACKGROUND_CALLS`. The latest local development candidate opts in for phone acceptance; the ordinary feature default remains off.
- An authenticated, approved host registers its real FCM token with `POST /devices`. Token rotation, language changes and permission changes update registration. Unchanged registration does not produce repeated API writes. Resume and a 30-second foreground timer retry failed registration. Notification permission uses the existing primer/settings flow; registration never prompts silently.
- `push_token: null` now explicitly revokes an FCM token. Omitting `push_token` preserves it for older clients. `POST /devices` additionally returns the authenticated `session_id`; native preferences hold that non-secret scope, never access or refresh tokens. Logout clears native ownership and the existing server logout clears token storage.
- Creating the call atomically creates one durable `incoming` delivery intent in `call_push_deliveries`. Accept/end creates a deduplicated `cancel` intent. The worker claims bounded batches with `SKIP LOCKED`, uses leased attempts and four concurrent provider requests, retries transient failures with jitter only before expiry, and purges completed delivery records after one day. Invalid-token responses clear only the matching old token, preserving a concurrent rotation.
- High-priority, data-only incoming messages carry schema, call ID, recipient session, mode, caller display name, ring expiry and sender timestamp. They contain no RTC credentials, access tokens, photos or join authorization. FCM acceptance is recorded as `ACCEPTED_BY_FCM`, never as proof of device delivery. Cancellation uses normal priority and is best effort; local expiry and server reconciliation remain the fallback.
- Native delivery works without starting Flutter or microphone capture. A private, vibration-first notification shows localized Answer/Decline controls. Duplicate and cancelled invitations are suppressed, wrong-session and expired invitations are rejected, and a notification action requires its per-invitation nonce. Android 8+ uses the system notification timeout; Android 7 uses a best-effort process timer and every stale tap is still rejected. System notification settings can suppress alerts or vibration.
- Both notification actions launch the app directly. Decline synchronizes rejection after authenticated validation; Answer reuses the existing incoming controller, mode and microphone/camera permission checks. There is no headless background acceptance or microphone startup. Account/session mismatch, ended calls and expiry cannot authorize media.
- A host's currently ringing, undisposed invitation is no longer automatically ended merely because the app pauses, including when notification permission/registration is unavailable. This does not extend the host's availability lease or make an idle background host discoverable indefinitely.

See the [PR review decisions](android-calling-review.md) for verified defects, protocol/lifecycle fixes and the deliberate foreground Decline behavior.

### Incoming presentation update, 1 December 2026

[Rendered incoming screen](images/android-incoming-call.png) uses synthetic test identity and a still frame with reduced motion.

The incoming page now follows the approved cream/blue/coral design: caller identity and avatar rings, the existing server-derived countdown, and labeled Decline / Tap to answer pills. Answer gently pulses and wiggles over a 2.8-second cycle. A deliberate tap emits one light haptic and disables both decisions until the controller resolves. Motion stops during acceptance, timeout, a permission overlay, app pause, reduced-motion mode or route disposal. Failed permission/accept attempts can return to the same ringing decision without creating another call.

Android 12/API 31+ uses the system `Notification.CallStyle` incoming-call template with caller initials and blue/coral button color hints. Older Android retains localized notification actions. Android controls the final layout, labels and colors; the system heads-up banner does not run Flutter animation. Incoming notification vibration remains controlled by its existing channel and device settings.

The visible incoming page suppresses its matching native alert. If the host locks/backgrounds that page while the call still rings, native presentation restores the alert for its remaining deadline. Session identity, nonce, cancellation tombstones and expiry remain required. Open/Answer retain the hint for re-lock, including cold starts. Native pending-action reads require acknowledgement after handling and expose a boot-scoped, monotonic remaining lifetime. Registration HTTP does not gate dispatch; transient failures retry without discarding the tap. Successful acceptance, declining, timing out or leaving the page retires the invitation, so a later lifecycle callback cannot revive it.

### Rollout and rollback

Deploy the additive `202612010001_android_call_push` migration before the API/worker. Startup checks that the table exists. Keep the existing account allowlist and local/test calling admission guard. The sender refuses enabled call push outside `APP_ENV=local/test`; the gcloud adapter is local-only. Apply the migration and start the existing worker, not a second in-memory queue.

Rollback: set `CALL_PUSH_ENABLED=false` and `DILKI_CALL_PUSH=false`, then roll back code if needed. Retain the delivery table and its data. Older clients can continue posting devices without `push_token`; the omission-preservation path is covered by HTTP tests. Do not drop tables or clear device/session data as part of rollback.

### Verification recorded on 1 December 2026

- All 51 focused calling tests passed, including five FCM registration/action tests. The 19 localization/privacy checks passed. Tests cover registration, rotation/revocation, logout during an in-flight registration, stale and expired actions, duplicate Decline, and Answer with granted/blocked microphone permission. Existing call lifecycle tests also pass.
- All seven native unit tests passed, including four new push-envelope tests. Cases include current/other-session invitations, malformed identity, expiry, unreasonable deadlines and cancellation after expiry. Kotlin compilation and the size-controlled profile build pass.
- All 179 backend tests passed under Node 24.17.0, including 36 calling tests. HTTP/database tests cover transactional deduplication, concurrent worker claims, expiry/cancellation, retries, token rotation during an invalid-token response, registration scope and explicit token revocation. REST serialization tests verify data-only messages, package restriction and short TTL.
- The local database migration is applied. Dedicated sender authentication passed FCM `validate_only` with HTTP 200. Google Services resources are built from the validated development config.
- Only an Android emulator is attached, currently signed in as a caller. No host session was replaced for this task. End-to-end host token registration, real incoming push display, vibration and two-phone media remain physical-device acceptance items. A successful dry run is not proof of device receipt.
- Full mobile analysis still reports the 18 existing issues in the preserved `test/unit/basic_profile_test.dart`. All 12 unrelated unfinished files remain byte-for-byte preserved. Focused analysis, localization/privacy checks, content gate and documentation checks are recorded separately.

These checks cover the local development candidate, not a production release or the proposed 100,000-user capacity target. The final profile ARM64 APK measured 48.29 MB (below 50,000,000 bytes). Exact bytes, installed-artifact hash and final proof are recorded in ignored `.local/voice/fcm-proof.json`.

## Primary references

- [Firebase Android setup](https://firebase.google.com/docs/android/setup)
- [Firebase project-management API](https://firebase.google.com/docs/projects/api/workflow_set-up-and-manage-project)
- [Android foreground-service types](https://developer.android.com/develop/background-work/services/fgs/service-types)
- [Android FCM message handling](https://firebase.google.com/docs/cloud-messaging/android/receive-messages)
