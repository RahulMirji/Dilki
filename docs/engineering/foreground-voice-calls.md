# Foreground audio and video calls on the local Mac stack

## Public KVM TEST admission — 24 December 2026 UTC

The owner subsequently authorized direct signup for remote clients and TEST recharges, chat and calls. The [public TEST runbook](../infra/03-remote-test-server.md#public-test-client-access--24-december-2026-utc) records the deployed image and provider boundaries. The existing staging APK now loads wallet packages through KVM without a rebuild. Paid TEST call admission returns enabled and chat WSS authentication passes. Free-test mode flags remain off because these paths use automatic TEST wallet admission. Withdrawals remain disabled at the owner's direction pending RazorpayX TEST credentials.

The existing normal user remains signed in. KVM still needs an actual host to complete its normal video review, terms and online-presence steps before a real caller/receiver test can occur. No host or presence was invented. Two-device audio/video, background FCM delivery and physical camera acceptance remain pending.

## KVM staging APK opened in emulator — 24 December 2026 UTC

The owner requested a fresh APK connected to KVM 2 and installation on the emulator. The **49,743,727-byte** profile ARM64 APK is open as **Dilki Staging**, package `in.dilki.mobile.stg`, version `1.0.0`, code `2001`. The [size and build record](mobile-size-budget.md#kvm-staging-emulator-build--24-december-2026-utc) includes its hash, fresh AOT identity, build command and validation.

This package was absent before installation. It was installed alongside the existing Dev app without uninstalling or clearing either package. The installed base APK matches SHA-256 `16f6e20c6d4e0f7581f269407296650f6c441e19b8e2a7bc8b43bd5c18ffc0f7`. The existing Dev package's version and installation timestamps remain unchanged. The staging activity is foreground on the real phone-login screen, with no fatal startup error in its process log.

The actual APK contains the KVM API URL and staging Firebase configuration. The [KVM backend](../infra/03-remote-test-server.md#team-api-activation--23-december-2026-utc) reports healthy PostgreSQL and Valkey while the local VM remains stopped. Team login uses real SMS for the six admitted local-database numbers; remote accounts start fresh. Verification did not send an OTP, create an account or initiate a call or payment. Calling admission, wallet and payouts remain disabled pending their later setup. Push delivery and two-device media are not established by emulator startup.

## Motion APK opened in emulator — 15 December 2026

At the owner's request, the existing `Pixel_10_Pro_XL` emulator was started and updated with the 49,839,983-byte profile ARM64 APK using an update install. No native call service was active. The installed base APK matches SHA-256 `d934cfa79675a4da110511176d70299b1fd9a8b2f2e07909795bcdf27ef4a451`. All three readable encrypted-storage/preferences hashes remained unchanged before and after launch; first installation remains `2026-11-26 23:32:50`.

The normal `in.dilki.mobile.dev/in.dilki.mobile.MainActivity` is open. It currently shows the offline gate: the configured API remains `http://192.168.0.103:8080/v1`, while the current host network reports `10.149.163.125`. No local API listener was present and the existing database connection returned `ECONNREFUSED`. Runtime configuration, services and stored login were not reset or changed. Online navigation requires restoring local backend connectivity; this handoff does not claim that online screens or calling were exercised.

## Mobile motion handoff — 15 December 2026

The [approved mobile motion pass](mobile-motion.md) adds subtle press and icon feedback to existing calling controls. Call actions, track ownership, room teardown, the funded/control cutoff and the three balance reminders retain their current behavior. A callback runs immediately; it never waits for a visual transition. Selected glyphs can reverse while changing state. Reduced-motion settings render the final state directly, and hit areas retain their original size. The active controls also expose their action directly through their existing semantics wrapper.

The shared profile ARM64 APK measures **49,839,983 bytes**, package `in.dilki.mobile.dev`, code `2001`. The [size record](mobile-size-budget.md#mobile-motion-polish--15-december-2026) includes its hash, fresh AOT identity and gates. All 94 critical tests pass, including active-call controls, the three balance reminders, account replacement, Undo and animation reversals. The final full isolated mobile gate passes 2,066 tests with 436 missing-reference visual skips, plus localization, privacy, analysis and content checks. Repository checks pass. Independent resting control and wallet captures remain pixel-identical to the pre-motion version. The motion changes add no backend, native dependency, runtime setting or route transition.

No device was connected and no APK installation or live call was performed. Physical frame-time and two-device media acceptance remain pending. Existing sessions, account data, backend configuration and the twelve unfinished paths remain preserved. The previous realtime audit's backend rollout is still a separate pending handoff.

## Realtime audit and funded-time cutoff — 13 December 2026

The [realtime audit fixes](realtime-audit-fixes.md) strengthen paid cancellation, account ownership, request budgets, message reconciliation, history clearing, invitation deadlines, avatar cleanup, request pagination, socket liveness and call-attempt limits. Paid voice/video media now expires on an independent funded/control timer even if a heartbeat hangs. Backend exhaustion remains authoritative and closes the call with `BALANCE_EXHAUSTED`, clears participants and settles charges once. Already purchased seconds remain usable after the displayed wallet reaches zero.

The paying caller receives five-, three- and one-minute popups with a live minutes/seconds countdown and **Add diamonds now**, which opens the existing in-call store. Thresholds appear at most once per call; short calls start at the most urgent threshold. Popups dismiss cleanly at call end and avoid other modals, reconnecting media, background UI and PiP. All five locales are covered at increased text scale. The existing one-second backend sweep, provider latency and OS scheduling remain relevant to teardown timing; this is not a zero-latency guarantee.

The new profile ARM64 APK is **49,825,799 bytes**, package `in.dilki.mobile.dev`, code `2001`; the [size record](mobile-size-budget.md#realtime-audit-and-balance-reminders--13-december-2026) contains its hash, fresh AOT proof and lossless asset comparison. Validation passes 487 backend tests, 2,047 mobile tests (436 missing-reference skips), 25 native tests and 110 focused mobile regressions. Four targeted regressions fail on the original HEAD and pass with the fixes. Final asset conversion also passes the analysis/content/localization gates and all 50 Quick Match tests.

No device was attached, so this task did not install the APK or verify the current normal-user/host sessions, host availability or two-way physical media. The configured LAN API had no local listener when checked. No services were started, no application data or runtime settings were changed, and no backend was deployed. The additive index migration and backend changes require normal rollout before server fixes are live. Existing physical audio/video, background push/PiP, provider and iOS acceptance remain pending; the twelve unfinished paths remain unchanged.

## Approved KYC status redesign — 10 December 2026

The current profile ARM64 APK is **49,990,487 bytes**, package `in.dilki.mobile.dev`, code `2001`. The [size record](mobile-size-budget.md#approved-kyc-status-redesign--10-december-2026) records its fresh AOT identity and matching installed/download hashes. Zero calls were active before update installation. Encrypted login storage and the original first-install timestamp remain unchanged. The existing account is open on the redesigned KYC review screen. No approval, OTP, withdrawal, calling setting, provider mode or tax setting changed. Existing physical media, provider and iOS acceptance remains pending.

## Compact payout button centring — 10 December 2026

The current profile ARM64 APK is **49,978,655 bytes**, package `in.dilki.mobile.dev`, code `2001`. The [size record](mobile-size-budget.md#compact-payout-button-centring--10-december-2026) records its fresh AOT identity and installed hash. The compact Complete KYC label was verified in a rendered regression test before rebuilding; the shared default-height baseline is retained. Zero calls were active before installation, and login storage and the first-install timestamp were preserved. No calling, presence, tax or live-payment configuration changed. Existing physical media, provider and iOS acceptance remains pending.

## Approved Earnings redesign — 10 December 2026

The current profile ARM64 APK is **49,979,003 bytes**, package `in.dilki.mobile.dev`, code `2001`. The [size record](mobile-size-budget.md#approved-earnings-redesign--10-december-2026) records its fresh AOT identity and installed hash proof. The update implements the previously approved Earnings canvas and keeps recovery accessible through Withdrawal history. Zero calls were active before update installation; the first-install timestamp remains intact. No calling, presence, provider, tax or live-payment configuration changed. Existing physical two-device media, provider and iOS acceptance remain pending.

## Payout breakdown emulator handoff — 10 December 2026

The current profile ARM64 APK is **49,971,795 bytes**, package `in.dilki.mobile.dev`, code `2001`; the [size record](mobile-size-budget.md#payout-breakdown-emulator-build--10-december-2026) records its fresh AOT identity and matching installed/download hashes. The update preserved encrypted login storage and the first-install timestamp after a zero-active-call check. API liveness/readiness returned 200. The existing host remains signed in on Earnings; KYC and payout setup still gate withdrawal confirmation. Tax deductions and live payments remain disabled. No OTP, withdrawal or call was initiated, and no calling configuration changed. Existing physical-device and provider acceptance remains pending.

## Matching phone and OTP screens — 10 December 2026

The current profile ARM64 APK is **49,971,351 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `16b5e648d671d2a59ba07d84b725ab394441935f36ccae64eba3b9fea59be7b5`, fresh AOT ID `fa292fd0d166be4322eabed63320c482`. Size/freshness gates and installed-base hash verification passed. The update preserves emulator app data and its first-install timestamp, with zero active calls beforehand. API liveness/readiness returned 200.

The [matching auth screens](phone-login-redesign.md) share artwork, lavender panel and action placement. The active Get OTP action rejects invalid/empty numbers before requesting a code. OTP retains complete-code validation, resend deadlines, lockouts and single-request loading guards. Emulator checks confirmed empty-submit feedback and exact closed-state action alignment; OTP was opened using a normal restored route with a sample number, without requesting an SMS or verifying a code. Artwork, shared inputs/button, the OTP controller, unfinished paths and native libraries remain unchanged. Physical calling, actual OTP delivery/verification, docked-keyboard and iOS acceptance remain pending.

The final isolated mobile gate passed 1,982 tests with 436 missing-reference visual skips, plus localization, analysis and the content gate. Focused regressions cover invalid-number/no-request behavior, duplicate-send prevention, matching action positions, preserved code/focus and existing resend, lockout and loading guards.

## Image collapse and form retention — 10 December 2026

The current profile ARM64 APK is **49,972,883 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `8c5920d9320792739d3d5aa1e8b7d6e555e403e2ef5ff79d5ad93c8af0aca83b`, fresh AOT ID `fa292fd009484d2d22eabed6627b7762`. Size/freshness gates and installed-base hash verification passed. The update preserves emulator app data and its first-install timestamp; zero calls were active beforehand. API liveness/readiness returned 200.

The [login refinement](phone-login-redesign.md) deepens the panel's lavender and reclaims illustration space when the keyboard opens, retaining the heading and subtitle. All 76 focused checks, localization/privacy checks, analysis and the content gate passed. The artwork, shared controls, unfinished paths and nine non-Dart runtime libraries remain unchanged. No OTP send, call, purchase or withdrawal was initiated; physical media, provider and iOS acceptance remain pending as documented below.

## Lavender phone panel update — 10 December 2026

The current profile ARM64 APK is **49,971,023 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `8d9cef2d4f2fe1771474ed49dace81e496db095172e14de10db6aad87a71b331`, fresh AOT ID `fa292fd03c8dbd6522eabed6dd3d3155`. Size/freshness gates and installed-base hash verification passed. The emulator update preserves app data and its first-install timestamp, with zero active calls beforehand. API liveness/readiness returned 200.

Only the [phone panel color and closed-state heading](phone-login-redesign.md) changed. The original illustration and controls remain intact; the heading has no underline and hides during keyboard entry. All 76 focused checks, localization/privacy checks, analysis and the content gate passed. The existing native runtime libraries remain unchanged. No OTP send, call, purchase or withdrawal was initiated; physical media, provider and iOS acceptance remain pending as documented below.

## Native logo update — 10 December 2026

The current profile ARM64 APK is **49,970,075 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `51e52409d31ce577b3238ef27d4431dd1a958962e57c478fab53f291f5213a63`, fresh AOT ID `fa292fd0330a1fc322eabed685de022a`. The required size/freshness gates and installed-base hash comparison passed. The emulator update preserved app storage and the original first-install timestamp, after confirming zero active calls.

The approved [native brand exports](native-app-branding.md) replace the default Flutter launcher and startup logo. The new icon and native cold-start mark were observed on the emulator, followed by the existing login UI. The full isolated mobile gate passes 1,961 tests with 436 missing-reference visual skips. All nine non-Dart native runtime libraries match the previous APK byte-for-byte. No OTP send, call, purchase or withdrawal was initiated. Physical two-device media, background/PiP, phone installation, iOS native build/launch and provider acceptance remain pending as documented below.

## Form panel overlay update — 10 December 2026

The current profile ARM64 APK is **49,466,449 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `e26e71f1c796e33f32304aac099c4bef62738963d00f860d3fa6d7ab9ca18d37`, fresh AOT ID `fa292fd0b0842cdb22eabed61270ef30`. Size/freshness gates and installed-base hash comparison passed. App storage and first-install time remain intact, with zero active calls before updating.

The [phone form](phone-login-redesign.md) now overlaps a square image, with rounded corners on the top of the cream panel. Native presentation and 83 focused checks passed. Keyboard clearance remains 5 dp; no calling, native packaging or authentication behavior changed. No OTP send or call was initiated. Physical media, background/PiP and provider acceptance remain pending as documented below.

## Rounded login refinement — 10 December 2026

The current profile ARM64 APK measures **49,465,761 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `9191c5185ba74ae14e4d6914d26b51d80a82f81f26e61f7aa43a0d17b5ee621c`, fresh AOT ID `fa292fd00ef85cae22eabed668889c2d`. The required size/freshness gates and installed-base hash comparison passed. The emulator update preserved app storage and first-install time, after confirming zero active calls.

The approved [login refinement](phone-login-redesign.md) keeps the illustration visible while making room for the keyboard, with Get OTP 5 dp above it. The header now has smaller rounded lower corners and native theme colors; the closed form sits higher. Native startup and all 83 focused checks pass. The full mobile gate passes 1,961 tests with 436 missing-reference visual skips. Existing ARM64 calling libraries remain present; no call, OTP send, payout or purchase was initiated. Physical two-device media, background/PiP and provider acceptance remain pending.

## Collapsible login emulator update — 10 December 2026

The current profile ARM64 APK is **49,599,551 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `f8fc54cab4ff2481d12a9da81f6d80cb4d063209ae0b700280d5442a65819660`. Fresh AOT ID `fa292fd028a0bea522eabed6528838c8`, the independent size gate and the installed-base hash comparison passed. Zero calls were active before updating; first-install time and app data remain intact.

The [new phone entry](phone-login-redesign.md) combines the welcome and OTP-request screens, with the supplied artwork collapsing when the field receives focus. The full mobile gate passes 1,961 tests, with 436 missing-reference visual skips. The existing ARM64 calling libraries remain packaged. No call, OTP send, payout or purchase was initiated during installation. Physical two-device media, background/PiP and provider acceptance remain pending.

## TEST payout/KYC emulator update — 10 December 2026

The current profile ARM64 APK is **49,714,538 bytes**, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `8910a7742af038356cc0e0d408953beb62932a2a68aab77d3fff7c69489f5270`. The required clean helper, fresh AOT check and separate size gate passed. The installed base APK matches the published artifact. The update preserved the caller login and original first-install timestamp, with zero active calls before replacing the app or restarting the local API. Home loaded successfully. Flutter, WebRTC and LiveKit native libraries remain present; lossless verification artwork compression supplies the size saving.

Local API and worker now include TEST payout/KYC simulation for the existing selected test hosts. Live payments remain disabled. The [payout handoff](test-payouts-kyc.md#local-emulator-handoff--10-december-2026) records migration preservation and admission. No purchase, payout or call was initiated during this installation. This proves installation, retained login and startup; physical two-device audio/video, background/PiP and provider TEST acceptance remain pending.

## Treasure offer installation — 8 December 2026

The approved treasure popup is installed as a **49,988,334-byte** ARM64 profile APK, package `in.dilki.mobile.dev`, code `2001`; SHA-256 `5635974f5e52fd37246a4f38f6d0e7a8dcff95cbd813f3ee74b96709550f5c6f`, fresh AOT ID `fa292fd0d6f459f422eabed61ea3f1e3`. Published, installed and LAN-download hashes match. No call was active before installation; the user session and first-install timestamp were preserved. Native Home displayed the new ribbon/chest artwork with live prices and savings. Pay was not tapped. Calling, presence, safety, billing rates and background/PiP behavior are not changed by this presentation update; physical-device media and payment acceptance remain pending.

## Purchase sheet emulator update — 8 December 2026

The compact purchase confirmation is installed as a **49,728,821-byte** ARM64 profile APK, package `in.dilki.mobile.dev`, code `2001`. SHA-256 `d938533169818e70188bccf98828cc94a0a7a63ebab502afc4b33b12dabfd8d1`; fresh AOT ID `fa292fd09873676d22eabed6b5634b2a`. The installed hash matches the published artifact. The owner inspected 1.5× artwork and requested returning it to 1×. No active call existed before update installation; the existing account session and first-install timestamp were preserved. Pay was not tapped. This verifies presentation and startup; it does not provide new physical calling, background/PiP or payment acceptance.

## Text-chat integration handoff — 4 December 2026

The [durable text-chat slice](text-chat.md) now connects the in-call chat sheet to the same persistent conversation used by Messages. Accepting a call never accepts a pending chat request; host chat consent remains explicit. Offline chat does not acquire or renew a calling presence lease. Existing camera visibility, media, PiP and call lifecycle behavior remain covered by the focused call regressions.

The clean profile ARM64 candidate, including the final inbox/request redesign, is 48,453,609 bytes and passed the 50,000,000-byte size/freshness gate. It was installed as an emulator update without clearing data; installed/download SHA-256 matches are recorded in the chat handoff. No active call participants existed before installation. No physical phone was attached, so this handoff does not claim fresh two-phone calling, chat or FCM acceptance. Earlier sections below retain their dated snapshots; their disabled-chat descriptions are superseded by this update.


## Implemented scope

The normal app's host profile, outgoing ring, incoming ring, voice/video call and ended screens are wired to authenticated calling endpoints and self-hosted LiveKit. This slice is non-billable, restricted to explicit local/test accounts, and requires both apps to remain foreground. There is no account-login bypass or provider secret in the app.

Rahul deferred Safety to Imtiyaz; see the [Safety handoff](voice-calls-safety-handoff.md). Wallet deductions, earnings, Quick Match, ratings and native background/killed-app ringing remain separate work. The UI identifies this path as a test call without charges.

The earlier [local implementation plan](local-voice-call-implementation.md) proposed Socket.IO, outbox delivery and RTC webhooks. This implemented MVP instead uses authenticated HTTP polling and server-side provider reconciliation. It reuses the existing API/database and recovers missed state without an event replay service. Measure latency/request rates before selecting a production transport.

This runbook records the merged foreground foundation and its historical verification. The local `codex/android-background-calls` branch now adds a separately gated active-call service and development FCM delivery. See the [Android Firebase handoff](android-firebase-setup.md) and [background/PiP plan](android-background-calling-plan.md) for current gates. Native PiP, long-term background host availability and physical-device acceptance remain pending.

## Call UI redesign

The outgoing, incoming, connected voice, video request/offer, video and ended layouts use the existing cream, blue, coral, navy and white theme. Shared components in `call_design.dart` own the circular peer avatar and primary controls. Calling avatars use 160 dp when space permits, then 128 or 96 dp on compact screens. The non-billable ended summary uses a 176 dp avatar, 32 dp name and larger result/duration text when the content area permits, with its compact 112 dp identity retained on small screens. Both host and caller summaries keep their dismissal actions visible. The actual approved profile image loads through the authenticated API, with a useful initial/icon fallback while unavailable. There are no decorative waveforms or simulated audio activity; the speaking border follows the media participant state.

Outgoing ringing and connected voice share a white tray with 40 dp corners and six controls in two rows: Speaker / Video / Mute, then Emojis / Chat / End. During ringing the first five remain disabled and End cancels the call. Connected voice wires Mute, Speaker and End to the existing media/controller actions. The Video action is available to an eligible caller when the host has Video enabled. The caller grants camera permission before requesting; the host must explicitly accept after camera permission. Decline, cancellation or expiry leaves voice connected. The room and call timer survive the switch. Incoming calls use the same circular identity with separate Answer and Decline actions.

The video layout accepts real remote/local surfaces through its existing view API. Remote video fills the whole viewport behind safe-area overlays, with a floating self-preview, camera flip and a readable floating control dock. The peer name and timer sit directly over the video as white text with a soft shadow and fading navy top scrim; there is no white capsule behind the identity. The round Safety and future-minimize controls use translucent navy with white icons over video. The generic page back header is bypassed for call routes so it cannot shrink that video. The local LiveKit adapter now publishes and renders actual camera tracks, with a 640 × 480 capture target, 15 fps cap, 500 kbps target encoding and no simulcast. Camera off/on and front/back flip operate on the native track. Repeated server snapshots do not reopen a camera the user turned off.

The video dock is a white 44 dp capsule with five icon-only controls: Chat / Audio / Camera / Mute / End. Blue-tinted circles, fine blue borders and soft shadows distinguish each control; selected controls use the existing blue. End, Cancel and Decline use a flat circle in the existing red and a filled horizontal white hang-up handset, without the diagonal slash or raised rim. The handset is drawn as a small vector without an added font or image asset. Tapping the smaller video swaps the displayed participants without changing media settings or room state. Camera flip belongs to the local feed: inside the local preview's top-right corner, or below the header on the right when the local feed fills the screen. Tapping the main video or header background hides the header, dock and camera flip; tapping again restores them. Both feeds remain visible, with a compact lower-right preview while controls are hidden. Preview taps and control taps do not toggle the main-video chrome.

The top-right inward-arrow action reserves the future minimize interaction. It currently shows a localized message explaining that floating calls are coming soon and that Dilki must stay open. It does not navigate away, background the app or claim to start native picture-in-picture. Chat and Emojis open clearly marked future UI; the composer, send action and reaction choices remain disabled. No fake message or reaction delivery is shown. Native floating windows, background media survival, push ringing, vibration/ringtones and background host presence remain deferred. The current foreground-only cleanup still applies if the app leaves the foreground.

Tamil and Telugu control labels use 11.5 dp base text, compared with 13 dp for the other locales; system text scaling remains supported. Compact screens reduce circle diameter and tray spacing while keeping at least 48 dp touch targets. Layout checks cover all five locales at 320 × 640 and 1.3× text, including a fully visible avatar and reachable video-request cancellation above End.

Incoming calls retain real countdown, permission, acceptance and timeout behavior. Ended calls show the real peer, duration and result, with fixed visible dismissal actions. Call again appears only for a normal user when a fresh host profile permits the same non-billable call mode. Pending video-request details scroll independently of their Cancel action; End remains accessible in the voice dock. Paid/rating branches remain separate from local non-billable calls.

### UI review fixtures

These images are Flutter test renders using fixture identities and bundled preset avatars. The colored video surfaces demonstrate layout; they are not live camera footage. They are documentation assets and are not bundled into the APK.

| Voice controls | Video controls | Host ended summary |
|---|---|---|
| ![Voice call with six controls](images/calling-voice-controls.png) | ![Full-screen video layout with transparent identity header](images/calling-video-controls.png) | ![Host ended layout with enlarged circular identity](images/calling-host-ended.png) |

`GET /v1/calls/{id}/peer-photo` authorizes the original participant account, session and device, then derives the peer on the server. It serves only that peer's selected approved avatar or preset, with private/no-store WebP responses. Foreign accounts, other devices, rejected media and verification videos cannot use the route. The mobile app rebuilds this known path on its configured API origin rather than forwarding credentials to an image URL.

## Runtime flow

```mermaid
sequenceDiagram
    participant User as User app
    participant API as NestJS API
    participant DB as PostgreSQL
    participant Host as Host app
    participant RTC as Local LiveKit
    User->>API: POST /calls + stable Idempotency-Key
    API->>DB: Validate and reserve both participants; RINGING
    Host->>API: GET /calls/active while foreground
    API-->>Host: Incoming call with absolute ring deadline
    Host->>API: POST /calls/{id}/accept
    API->>DB: CONNECTING + durable deadline
    API->>RTC: Prepare room outside DB locks
    API-->>Host: Scoped microphone credentials
    User->>API: GET /calls/{id}
    API-->>User: CONNECTING + scoped credentials
    User->>RTC: Join and publish microphone
    Host->>RTC: Join and publish microphone
    API->>RTC: Verify expected participants and microphone publications
    API->>DB: ACTIVE + actual connected_at
    User->>API: POST /calls/{id}/end
    API->>DB: ENDED + cleanup intent; release reservations
    API->>RTC: Delete room; retry cleanup durably
    Host->>API: Poll authoritative ended state
```

Foreground discovery polls every three seconds; the in-call screen polls every two seconds. The worker wakes every second and reconciles persisted deadlines in bounded batches. Polling has a separate bounded request budget. Acceptance means `CONNECTING`; `ACTIVE` requires both expected participants and microphone publications. Role and duration come from the server, independently of prices. The ended view shows duration/reason without fabricated financial data or rating eligibility.

## Configure and start

1. Run `infra/scripts/voice-local.sh prepare` and `infra/scripts/voice-local.sh up`. The existing VM must already have the TCP 7880/7881 and UDP 7882 forwarding described in the earlier plan.
2. Run `pnpm --filter @dilki/backend migrate` for additive migrations `202611300001_foreground_voice_calls` and `202611300002_foreground_video_calls`. The first adds `call_sessions` and `call_participants` without changing existing accounts, profiles, media or wallet rows. The second adds voice/video mode columns and durable `call_video_requests`; existing calls default to voice.
3. Add these settings to ignored `apps/backend/.env`, using actual local account UUIDs for both participants:

```dotenv
LOCAL_VOICE_CALLS_ENABLED=true
LOCAL_VOICE_ACCOUNT_IDS=CALLER_UUID,HOST_UUID
LOCAL_VOICE_RTC_CONFIG_PATH=../../.local/voice/runtime.json
```

4. Start/restart API and worker with `pnpm backend:dev`. Run `infra/scripts/voice-local.sh relay` separately so the phone can reach the loopback API through the Mac's LAN address. App Check remains disabled only for local loopback development.
5. Build the **normal app entry point**, not the separate RTC probe. The helper creates a single-architecture profile APK and enforces the [50 MB download budget](mobile-size-budget.md):

```sh
# Repository root; prepare generates the ignored local defines, including DILKI_VOICE_CALLS=true.
infra/scripts/voice-local.sh build-apk
```

6. Install `.local/voice/dilki-voice-dev.apk` on the phone and emulator. Its application ID is `in.dilki.mobile.dev`. The old `in.dilki.mobile.dev.rtccheck` probe is separate and is no longer the product test path.

The build helper copies the APK to `.local/voice/dilki-voice-dev.apk` only after it passes the size gate. Run `infra/scripts/voice-local.sh apk` to serve only that file at `http://<MAC_LAN_IP>:8091/apk`. This owner-run download server has no pairing-code expiry; it runs until stopped. It exposes neither a directory listing nor backend credentials. Keep the LAN API relay running as well. Direct file transfer works without the download server.

Product calls use real account sessions, not pairing codes. Use a normal user and an approved, activated host. The host needs the selected Voice/Video channel enabled and a live Online lease owned by the current device/session. Creation and acceptance validate eligibility again.

If native packaging reports a missing `liblivekit_ffi.so`, run `flutter clean`, rebuild, and verify that the APK contains `lib/arm64-v8a/liblivekit_ffi.so`. If the Mac changes LAN address, rerun preparation/update LiveKit and rebuild; Android's development transport policy is generated for the build's actual LAN host.

## Emulator and phone acceptance

1. Keep Mac awake and phone on the Mac's Wi-Fi. Allow Android/macOS microphone access. Enable emulator host microphone with `adb -s emulator-5554 emu avd hostmicon`.
2. Sign into an approved host on one device. Enable Voice and go Online from the dashboard. Its existing presence owner retains/renews the lease across call routes.
3. Sign into a normal user on the other device. Open the host's real profile and tap Voice. Confirm outgoing and incoming ringing target the correct accounts.

The home feed's Voice shortcut also supports this path. Its `non_billable_voice` capability comes from the backend independently of `voice_rate`; a test call does not require a fabricated diamond price. Busy/offline hosts and non-allowlisted accounts remain disabled. If testing an earlier APK where the home shortcut is gray, open the host profile or install the current APK; the card wiring was corrected after the initial device handoff.
4. Accept and confirm audible speech in both directions. Test mute/unmute, speaker, duration, and hang-up from either side. Use headphones to avoid feedback.
5. Repeat decline, cancellation, unanswered ring, microphone denial, network interruption and background/resume. Backgrounding ends this foreground-only call; background delivery is not claimed.
6. Confirm another call succeeds and the host is no longer busy. Race two callers for one host. Test session expiry, API/worker restart and repeated commands.
7. Confirm no wallet changes or fabricated earnings/ratings. Safety acceptance remains pending the handoff.

Automated state tests and a published microphone track do not prove audible speech on the physical phone. Record real-device results separately.

## Operations and rollback

Keep API and worker running. PostgreSQL stores ring/connect/disconnect deadlines and reservations; timers only wake persisted scans. Ringing expires after 30 seconds, initial connection after 20 seconds, and lost/provider-unverifiable active media after a bounded 10-second recovery window. Worker leases recover abandoned work after restart.

Terminal transitions release reservations by call ID without renewing host presence. Network operations stay outside database locks. Initial join tokens last 30 seconds; ended-room cleanup accounts for refreshed tokens and retains failed cleanup durably. This is not a production token revocation guarantee; see the Safety handoff.

Rollback admission with `LOCAL_VOICE_CALLS_ENABLED=false`. Retain the RTC configuration path/credentials and keep the worker running until old calls/cleanup drain. Then deploy the previous application version if needed. Retain the additive tables; do not drop live records or rewrite the applied migration. No backfill or destructive contraction is required.

## Verification recorded on 30 November 2026

- Backend build and all 163 backend tests passed, including 20 calling integration cases using real HTTP authentication and PostgreSQL. Tests cover participant/device authorization, host eligibility, duplicate creation, conflicting reservations, preparation races, deadlines, provider failures, restart recovery, cleanup durability and disabled-admission recovery. The external RTC boundary is faked in these automated cases; token signing remains real.
- The 17 new mobile foreground/lifecycle tests passed. Another 99 existing call, host-discovery and localization tests passed. Focused analysis of the changed source passed, and the content gate passed.
- `make check` passed. The OpenAPI document and Dart transport were regenerated from the implemented endpoints. The new migration was applied to the existing local database.
- `make mobile-check` remains blocked by 18 existing analysis issues in the owner's already modified `test/unit/basic_profile_test.dart`, including removed live-photo localization getters and `RestoredAvatarDraft`. Those unrelated changes were preserved; a passing full mobile gate is not claimed.
- The normal ARM64 development APK built, included `lib/arm64-v8a/liblivekit_ffi.so`, and was installed over the existing emulator app without clearing its data. The saved manual-transfer artifact is `.local/voice/dilki-voice-dev.apk`.
- On the emulator, the existing Nidhi M host account went Online. An owner-run check used another existing local user's valid session through the real authenticated API, received the real incoming screen, tapped Accept, and verified the host's microphone publication in the authorized LiveKit room. Caller hang-up produced the real ended screen with `HUNG_UP`, zero connected duration and no charge. The check did not join caller media, so it did not establish `ACTIVE` or prove two-way speech.
- The owner confirmed working two-way voice before the UI redesign. The final redesigned APK still needs a repeat emulator/phone audio check. Safety, production calling, paid calls and other-platform acceptance remain pending as described above.

## Redesign verification on 30 November 2026

- All 123 focused mobile tests passed. The call suites cover outgoing/incoming routing, media controls, summaries, foreground/lifecycle races and UI layout. Additional language/navigation checks exercise safe areas and supported translations. The UI tests include full-viewport video bounds, fixed 112 dp round avatars, real image loading, disabled outgoing controls and accessible actions at 320 × 640 with 1.3× text in English, Hindi, Kannada, Tamil and Telugu.
- Screenshot exports under ignored `.local/voice/design-preview/` were visually reviewed. They are test renders with fixture participants; they do not represent working video media.
- Source analysis for the changed call code and focused tests, the content gate and repository checks passed. The full backend suite passed. The existing unrelated `basic_profile_test.dart` analysis failures still prevent a clean full mobile gate.
- A stale Gradle native merge was detected despite a successful incremental build. A clean rebuild replaced it, and the shared build helper now cleans generated output and rejects any packaged Dart library whose build ID differs from fresh AOT output. The current APK is 47,451,389 bytes (47.45 MB). The normal profile ARM64 APK was updated over the emulator app without clearing its data. Package ID `in.dilki.mobile.dev`, version code 2001, ABI, exact byte count and installed APK hash were checked. The authenticated Home screen reopened with the existing account.
- Install the same file on the host phone and repeat voice answer, speech in both directions, mute, speaker and either-side hang-up. Repeat direct video and consent-based voice-to-video switching, both camera directions, camera off/on, microphone and speaker controls, decline/cancel/expiry, remote hang-up and background cleanup.

## Live video implementation and acceptance

- A direct `POST /calls` with `mode: video` uses the same reservation, authentication, device binding and deadline rules as voice. The host must have Video enabled. Discovery exposes `non_billable_video` independently of any paid rate, and both the feed and profile use that capability. Both participants grant camera permission before publishing.
- Existing voice tokens permit only microphone publishing. Camera publishing is authorized after the host accepts the specific pending request. The backend updates connected participants through LiveKit and issues subsequent tokens scoped to microphone plus camera. Screen sharing and data publishing are not authorized.
- Video upgrade endpoints are `POST /calls/{id}/upgrade-video` and `/accept`, `/decline`, `/cancel` beneath that path. Creation requires a stable UUID Idempotency-Key. Answers include the exact `upgrade_id`, so a delayed command cannot accept a newer request. The database persists 15-second expiry, at most three requests per call and a 60-second cooldown after decline/timeout. Requests survive API/worker restart.
- Provider permission failures can be retried without tearing down the existing audio room. Missing peers keep permission synchronization pending; a later snapshot updates their grants after reconnection. Caller cancellation, timeout or an uncertain/failed request response retains local camera withdrawal across routes and retries the exact recovered request cancellation; even if host acceptance wins, the caller camera stays off until explicitly enabled. A call ended during provider I/O returns terminal state and no RTC credentials. Local end/logout/background cleanup retains the existing microphone/camera teardown and stale-response guards.
- The isolated native probe in `apps/mobile/tool/video_smoke.dart` runs only as explicit dev/profile `in.dilki.mobile.dev.rtccheck`, outside product accounts. On the ARM64 emulator it joined microphone-only first, switched within the same room after a server permission update, decoded a remote synthetic video surface, published 116 camera frames decoded by a Python peer at 480 × 640, confirmed that local withdrawal blocks automatic camera startup even after server video acceptance, preserved camera-off across a repeated snapshot, re-enabled/flipped the camera and disconnected with no remaining renderers. This is native media proof, not physical-phone acceptance or a production load test.
- The probe uses ignored room-scoped credentials with a ten-minute TTL. The synthetic peer and room were stopped after the check. Never include these credentials or probe defines in the normal app build.

For the normal app test, update both devices with the same APK. On the host dashboard enable Video, tap Go Online, and keep the app foreground. The normal user can tap Video on the host card/profile, or start Voice then tap Video and wait for the host's Accept video. Grant camera and microphone permissions on both devices. Decline/Keep voice must preserve audio, and End must release both cameras and microphones. Real physical-phone rendering/audio and network-loss behavior remain a manual acceptance item.

For rollback, disable admission and drain active calls before reverting application code. Retain the additive mode columns and request history. An older voice-only binary does not understand existing video sessions, so do not serve those sessions with the older binary during rollback.

### Live video checks recorded on 30 November 2026

- All 170 backend tests passed, including 27 call integration cases. Added proof covers direct-video channel gating and camera-scoped tokens, mode-aware idempotency, explicit host consent, stale request IDs, bounded attempts/cooldown, durable expiry, permission-provider retries, absent-peer grant recovery, and end winning during permission I/O.
- The affected mobile suites passed 145 cases across calls, foreground recovery, lifecycle, camera consent, redesigned layouts, Home and host discovery. A native check separately proved real encoded/decoded video and camera controls on the ARM64 emulator, including withdrawal preventing camera startup. These checks do not certify two physical phones, iOS, production capacity, billing or Safety.
- Changed-source analysis, content gate and repository checks passed. The full mobile gate still reports the owner's 18 unrelated existing `basic_profile_test.dart` issues. Those files were preserved.

- Final normal app artifact: 47,491,509 bytes (47.49 MB), profile ARM64, package `in.dilki.mobile.dev`, version code 2001. Fresh AOT/package and installed-base hashes were verified. SHA-256: `6cfdfaa901ef569ac282dbc76f30db9718c8f41c9c1bbd3f4c7a34de292fdc69`. The phone download route returns the same byte count.

### Updated control trays and future floating-call UI

- All 166 focused mobile cases passed, covering call controls, routing, foreground lifecycle, camera consent, LiveKit media behavior, Home/host discovery, localization and privacy contracts. New UI checks prove preview swapping, camera-flip placement, hiding/restoring chrome, disabled pre-answer actions, compact translated layouts and a complete visible avatar. Minimize, Chat and Emojis do not end the call or pretend to deliver unavailable functionality.
- Changed call-source/test analysis and the content gate passed. `make check` and whitespace checks passed. `make mobile-check` still stops at the same 18 pre-existing analysis issues in `test/unit/basic_profile_test.dart`; no full-suite pass is claimed. The backend and native media integration were unchanged in this UI slice.
- The exported voice, video, hidden-control and translated test renders under ignored `.local/voice/design-preview/` were visually reviewed. Colored video fixtures verify placement only. Physical-phone acceptance of this exact artifact remains pending; the host Shreya M had Voice and Video enabled but was offline during verification. No presence state was changed to manufacture an online host.
- Delivered `.local/voice/dilki-voice-dev.apk`: **47,517,233 bytes (47.52 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. Fresh AOT build ID `fa292fd008151b9422eabed6ae0f0e62` matches the packaged library. SHA-256: `98807dab44d1c00ddad4c4103125d4d6e6bdffa7daee1bf7532d4032581c4495`. No active call existed before the update install. The emulator's installed base APK and the complete HTTP `/apk` download match that SHA-256; app data was retained.
- To accept this version, update the host phone from `http://192.168.0.106:8091/apk`, enable the desired channel, tap Go Online and keep Dilki foreground. Repeat real voice/video, preview swap, camera flip/off/on, tap-to-hide, microphone/speaker controls, coming-soon sheets and either-side hang-up. Do not expect native floating windows or background incoming calls from this UI-only update.

### Filled hang-up button follow-up

- End, outgoing Cancel and incoming Decline now share the requested filled white handset in a flat theme-red circle. Only the shared button presentation changed; callbacks, disabled/busy states and touch targets are preserved. The white rim and raised shadow were removed from this red control; the other control circles keep their borders and shadows.
- The 82 existing call-layout, in-call and ringing tests passed. Focused source analysis, the content gate and whitespace checks passed. The rendered shared control was visually reviewed on the voice layout; no call/media behavior was changed.
- Current APK: **47,520,009 bytes (47.52 MB)**, profile ARM64, package `in.dilki.mobile.dev`, code 2001. SHA-256: `1916f90d0dbcb94e8f2ccbeb1fa31c40bd268c35fd22b27191054dc176f91e16`; fresh AOT build ID `fa292fd08877dfd722eabed6b8ac9bdc`. The size/freshness gates passed. No call was active before updating the emulator with account data preserved. Installed-base and full HTTP-download hashes match the shared artifact. Physical-device calling acceptance remains pending as above.

### Clear video header and enlarged ended identity

- The owner reported that direct video calling worked smoothly on two physical Android phones before this visual follow-up. That report confirms the tested call flow; it does not certify every failure, media-control or background scenario.
- Removed the white box behind the video-call name/timer. White text and a soft shadow sit over the full video with a fading navy scrim. Safety and future-minimize remain round, now with translucent navy backgrounds and white icons over video. Tap-to-hide and preview swapping retain their behavior.
- The non-billable ended identity now uses a 176 dp circular photo, 32 dp name, 18 dp result and 16 dp mode/duration when the content area has room. Host and caller share this treatment. Small layouts retain the 112 dp identity; bottom Done and eligible caller Call again remain reachable.
- All 60 focused layout, ended-call and in-call tests passed. Coverage includes both roles in all five locales at 390 × 844 and 320 × 640 with 1.3× text on the compact layout. Source analysis, content gate and whitespace checks passed. Test renders of the transparent video header and both enlarged summaries were visually reviewed.
- Current shared APK: **47,523,409 bytes (47.52 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256 `1f261d97fa462f6b49e5289b185d74b16a6662eedd97f17ca651f6554282a9c7`; fresh AOT build ID `fa292fd0bef10c9822eabed66458f01e`. Size/freshness checks passed. The emulator update preserved app data, followed a zero-active-call check, and its installed base hash matches the complete HTTP `/apk` download. Review this visual follow-up on the physical phones using the updated APK; floating/background behavior remains deferred.

### Foreground foundation PR validation

The final PR snapshot was checked in an isolated checkout without the unrelated local profile-test, mock-server, upload-formatting and generated admin edits. `make mobile-check` passed: 1,332 tests passed and 440 parity cases were skipped because reference PNGs were not present. Localization/privacy contracts, complete source analysis and the content gate passed. This supersedes the earlier full-gate limitation for the PR snapshot; the unrelated working edits were preserved separately.

The full backend suite passed all 170 cases using disposable test databases. The generated OpenAPI and Dart client remained current after those tests. The admin production build, production dependency audit, repository checks and staged-secret scan passed. The foreground ARM64 profile APK still passes size/freshness checks at 47,523,409 bytes. The [background/PiP plan](android-background-calling-plan.md) is documentation for the next implementation, not a claim that background calling is part of this PR.

### PR review follow-up

The external static review was checked against the implementation and failure-path tests. Confirmed issues were fixed in the same foreground foundation; this work does not implement background calling or PiP.

| Review finding | Resolution |
|---|---|
| Camera permission/hardware failure during a committed voice-to-video upgrade | Server mode and successfully applied camera mode are tracked separately. Failed camera startup remains retryable on the next snapshot; the UI applies authoritative video state and shows a failure notice while preserving audio. A host's accepted offer closes even if local capture fails. Repeated snapshots still preserve explicit camera-off. |
| Stale outbound or upgrade idempotency keys | One ringing-screen lifetime owns a dial attempt, so Retry retains its key and a later dial gets a fresh one. Definite rejections, successful cancellations and recovered terminal upgrade snapshots release the corresponding pending key. Late old responses cannot release a newer attempt. |
| Media join failure followed by a dead Retry action | An initial local join failure no longer ends or tombstones the server call before Retry. A fresh load reconciles the server connection deadline. Explicit Leave ends/disconnects the call, capturing the repository before route disposal can invalidate its provider. |
| Direct video performing redundant grant updates; passive recovery blocked by grant outages | Direct-video grants are ready at creation because scoped JWTs already permit camera. Passive GET/active snapshots retain status and fresh credentials during upgrade grant RPC failure; worker reconciliation retries it. Explicit host acceptance still exposes a retryable provider failure when applicable. |
| Expired room-preparation lease left CONNECTING stalled | GET and worker reconciliation can claim and retry abandoned preparation while the connection deadline remains valid. Lease fencing and terminal-state guards remain enforced. |
| Node/PostgreSQL clock skew in deadline checks | Session/deadline/cooldown checks and response times use PostgreSQL time rather than comparing database timestamps with the Node clock. |
| Background transition before the discovery poll knows the call | A repository-owned snapshot tracker observes create/accept/get responses immediately, including completions after pause. Foreground-only cleanup dismisses the correct call; terminal and superseded IDs are fenced. Invalidated repository responses cannot publish into the next account lifetime. |
| Host speaking-language source | Call peers prefer confirmed `host_profiles.languages` for hosts, with the existing user-language fallback. |
| Alleged host-device rotation race | Availability and call creation already share the host account row lock. A concurrency regression verifies serialization; a defensive session/device equality check was added. |
| Shared 90/min poll budget | The two steady pollers consume about 50/min for one device. No automatic flood or reproducible rate-limit defect was found, so the bounded budget was retained. |
| Pre-answer Mute/Speaker settings lost | The outgoing UI already disables these actions. Existing tests prove the first five controls are unavailable before answer. No pre-answer media preference is promised. |
| Provider failure treated as disconnection after ten seconds | This is the existing bounded fail-closed reconciliation policy, covered by tests. It remains unchanged rather than silently permitting an indefinitely unverified live room. |

New tests exercise failed camera permission and hardware startup against the same snapshot, camera-off preservation, host/caller upgrade recovery, failed-join Retry/Leave, delayed disposal, idempotency attempt ownership, immediate and late background responses, clock skew, abandoned preparation and device-rotation serialization.

Final review validation: `make mobile-check` passed with **1,355 tests passed and 440 reference-image parity cases skipped**. Full source analysis, localization/privacy contracts and content gate passed. The full backend suite passed **174/174** cases, with no generated OpenAPI/Dart-client drift. Repository checks and whitespace checks passed. A second focused review verified the disposal and superseded-call fences.

The rebuilt candidate is **47,528,433 bytes (47.53 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `ff1702c665a73f78c2de88c89d33a3b89911a0138fafb26ea21bb211ebf547ca`; fresh AOT build ID `fa292fd0299f9b1c22eabed62729785f`. The size and AOT-freshness checks passed before replacing the local phone download. The backend fixes are in the PR source; the owner's running local API was not restarted as part of this review. Retest camera failure/retry, abandoned dialing, Leave and immediate background cleanup on physical phones after updating the app and loading the reviewed backend. This does not claim native two-phone fault injection, production resilience or background calling acceptance.


## Development FCM candidate, 1 December 2026

The current local Android FCM build is **48,292,420 bytes (48.29 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `388a3411ca8b29c0ef67aab4d6e4632c5909dcdc07f46f03af25fc0f75bc5fda`. The size/freshness gates, emulator update install, cold start and installed hash comparison passed with app data preserved. The emulator remains signed in as the normal caller; no host session was substituted.

The additive call-push migration is applied locally. FCM sender impersonation passed a `validate_only` request with HTTP 200. Token registration/rotation/revocation, session-scoped native notifications and a transactional delivery worker are wired. Five push-specific Flutter tests, four native envelope tests and backend delivery/HTTP tests cover the main race and expiry paths. Full backend tests passed (179), focused calling tests passed (51), and localization/privacy tests passed (19). The full mobile analysis gate remains blocked by 18 pre-existing issues in the preserved profile test.

To exercise real delivery, update an allowlisted host Android phone, open Dilki and grant notifications. Enable the desired call channel and tap Go Online. Place a call from the separate caller device, then test an immediate background transition, vibration alert, Answer/Decline, expired/duplicate invitations and remote hang-up. Both notification actions open Dilki for authenticated validation; Answer uses the existing permission flow. This is not headless answering. The host's existing 45-second availability lease remains authoritative, so an idle background host will still become unavailable until the separate availability stage is implemented.

`DILKI_CALL_PUSH=false` disables Android call pushes; `CALL_PUSH_ENABLED=false` stops backend delivery. The active-call service still requires `DILKI_BACKGROUND_CALLS=true` and physical-device acceptance before rollout. Test foreground calling first and keep the ongoing-call background test separate from the incoming-alert test. Native floating video and iOS runtime work remain deferred.


## Development floating-call candidate, 1 December 2026

The next local profile ARM64 APK is **48,300,403 bytes (48.30 MB)**, package `in.dilki.mobile.dev`, version code 2001, SHA-256 `17404bc30b707e52e5b03c4a2069a0a5fb3ca93bf0146bbea5e6bb621493c152`. Native PiP, the compact video canvas and voice background minimization now reuse the app-owned LiveKit session. The local build explicitly enables `DILKI_BACKGROUND_CALLS`; the ordinary default remains off and production admission is unchanged.

Active video can use Minimize/Home for native PiP with Mute and End. Voice uses the ongoing notification. Hiding/stashing PiP or locking the screen pauses camera while retaining audio; restore does not silently enable camera. Unsupported PiP or a failed call service has a foreground fallback. The [floating-call handoff](android-floating-calls.md) defines the lifecycle and phone acceptance steps.

Ninety affected calling tests and eleven native tests passed, including compact/full-screen restoration, stale callbacks, delayed entry after end, camera visibility and existing call/FCM flows. Focused analysis and the content gate passed. Full mobile analysis retains the eighteen pre-existing profile-test issues. Rahul chose to connect the host phone later; this candidate does not claim actual two-way background media or physical PiP acceptance.

## Incoming design and screen-lock fix, 1 December 2026

The latest profile ARM64 APK is **48,310,823 bytes (48.31 MB)**, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `2f67b048fb4c2d110ad77e9e2f78c253a605ba69452b86fc0ff9c79311ab35cb`; fresh AOT build ID `fa292fd0730f6bbd22eabed6551db678`. The size-controlled helper published it after both gates passed. The emulator update and served download match its hash; existing app data was retained.

Incoming calls now show the approved cream identity layout and labeled Decline / Tap to answer pills. Answer gently pulses and wiggles, with one light haptic on a deliberate tap. Reduced motion, background, acceptance, permission overlays and timeout stop attention motion. Android 12+ uses system call-style alerts; the visible incoming page suppresses the matching duplicate banner, and a still-valid invitation can restore its native alert when backgrounded.

The source-confirmed screen-lock failure path was an application notification gate rejecting the microphone foreground service. That gate is removed; notification denial alone no longer makes a call foreground-only. Microphone consent, visible startup and native acknowledgement remain required. 159 affected Flutter tests, 15 native tests, focused analysis, localization generation and content checks passed. The original workspace still has 18 preserved profile-test issues, excluded from this PR. An isolated PR checkout passes the full mobile gate: 1,376 tests, with 440 missing-reference parity checks skipped. Only the caller emulator is attached: verify two-way audio while locking the actual caller phone before declaring physical acceptance. The [floating-call handoff](android-floating-calls.md) records the exact limits and device checklist.

## PR #39 review follow-up, 1 December 2026

The [review decisions](android-calling-review.md) record ten fixed defects and one retained foreground-authenticated Decline behavior. Fixes cover translucent-sheet camera visibility, independently dispatched and acknowledged push actions, relative/monotonic invitation lifetime, re-lock restoration, terminal PiP navigation, permission-resume ordering, ringing hosts without notification registration, bounded worker claims and package validation.

The current profile ARM64 APK is **48,314,487 bytes (48.31 MB)**, package `in.dilki.mobile.dev`, code 2001, SHA-256 `66f1843297e0feab54083b5a2be160cc385d8174f340922735885f3f3a5b5134`, fresh AOT build ID `fa292fd0a43d170822eabed648df43d6`. The isolated mobile gate passes 1,388 tests, with 440 missing-reference parity checks skipped; backend tests pass 181 and native tests pass 18. The local backend was rebuilt only after confirming zero active calls. The original workspace's 12 preserved edits and Firebase JSON exclusions remain intact. Native phone acceptance is still pending; these checks do not prove two-way background speech.

## Background availability and measured activity continuation

PR #39 is merged. The current Android continuation adds owner-approved 30-minute background availability, persisted host call history and measured Today activity. Declined and unanswered invitations both count as missed; unknown earnings remain unavailable. See the [implementation, rollout and acceptance handoff](background-availability-history.md). Two-phone acceptance remains pending.

## Custom incoming-call heads-up, 1 December 2026

Incoming FCM alerts keep Android `CallStyle`, the full-screen-intent path and the existing authenticated Answer/Decline actions. On API 24+, a native `RemoteViews` layout replaces the default heads-up content with Dilki branding, caller name, localized call type, and custom action buttons. When the device is unlocked, Android shows this heads-up view; lock-screen presentation remains system-controlled. API 23 retains the standard notification layout.

The push payload currently contains the caller name but no photo. The heads-up avatar therefore uses generated initials. Approved uploaded avatars are available only through an authenticated participant endpoint; do not add them to FCM or fetch them from native code without a call-scoped access design. Physical heads-up acceptance on the itel device remains pending.

## Incoming-call screen visual refresh, 1 December 2026

The Flutter incoming screen now places the caller name and call type above the portrait, shows a deadline-driven circular progress ring and seconds over the portrait, and uses equal Decline / Answer controls at the bottom. The portrait breathes between scale 1.00 and 1.015 while the screen is visible. The ring reads the same server-derived deadline and clock as before; controller, timeout, permission and call-action behavior are unchanged. Screen-reader countdown announcements remain at the existing intervals. Device call acceptance for this visual update remains pending.


## Quick Match device installation, 3 December 2026

The [Quick Match implementation](quick-match.md), recovery screens and filter-overlay fix are included in the latest clean profile ARM64 build: **48,382,585 bytes (48.38 MB)**, package `in.dilki.mobile.dev`, code `2001`, SHA-256 `18584d659f1df97fe73fb905b4d2f18a8346d8b96bb085dc560340459cca2b15`, AOT ID `fa292fd0b6cc710622eabed6674961b9`. The size/freshness gates passed, and update installation on both the itel S667LN and emulator preserved existing app data. Both installed APK hashes match the artifact. The emulator retains its signed-in user session. The phone initially showed OTP verification and, at the final check, was signed in to a host account and online. Local API readiness is healthy. No call was placed during this installation; physical two-device media acceptance remains pending.

## Local paid-wallet development — 4 December 2026

The `codex/razorpay-wallet` working branch adds explicit paid-test admission while retaining the existing non-billable path for other admitted accounts. See the [wallet local-testing runbook](razorpay-wallet-local.md) for temporary rates, exact subunits, host INR accrual, holds, daily chat quota, pauses and payment recovery. The six existing local call accounts are opted into this development mode. No historical free call is rebilled.

The current Mac LAN address is `192.168.0.103`; the previous `.106` configuration was unreachable. API/RTC/mobile defines and relay/download listeners were updated, preserving background-call settings. No call was active during restarts. Native Test-mode recharge and exact single credit were verified on the emulator. Only the emulator was connected during this handoff; physical paid-call/media/cutoff and background/PiP acceptance remain pending. Do not interpret provider track publication or mocked cutoff tests as proof of two-way audible media.

Add Friend and Add to Favorites on the call-ended screen, plus the host-profile heart, remain visible but grey and untappable until Q2. The former call-ended controls only changed local draft flags; the current backend does not persist friend/favourite relationships. Keep these actions disabled until their full server-backed feature is delivered. Call summary, rating and redial behavior retain their existing boundaries.

### Shared navigation presentation — 4 December 2026

The current local profile ARM64 package includes shared Home-style navigation fade/blur and restored Wallet/Earnings tab bars. Its exact **49,421,120-byte** measurement, SHA-256 and installed/download verification are recorded in the [size budget](mobile-size-budget.md#shared-navigation-blur-and-restored-tab-bars). Zero calls were active before update installation. The emulator retained its existing normal-user session. No call, host presence change, payment or financial write was used for this UI acceptance. Calling, safety, billing, background/PiP behavior and the pending physical-device acceptance remain unchanged.


### Cancelled wallet checkout follow-up — 4 December 2026

The latest local profile ARM64 APK is **49,426,752 bytes**, with its hash and fresh AOT identity recorded in the [size budget](mobile-size-budget.md#cancelled-payment-results-and-back-navigation). Update installation preserved the normal-user session and matched the served artifact. Zero calls were active before installation. Native test Checkout cancellation now reaches failure and Retry returns to Wallet. No payment was completed or wallet credit added. This follow-up does not change calling, host presence, safety or the outstanding physical-device media acceptance.


### Reference payment-failure presentation — 4 December 2026

The new failed-payment screen is included in the **49,671,855-byte** profile ARM64 package. Its hash, AOT identity and installed/download verification are recorded in the [size budget](mobile-size-budget.md#reference-payment-failure-redesign). Update installation retained the normal-user session after a zero-active-call check. This presentation change adds no calling, host-presence, safety, background/PiP or payment-state changes; existing physical-device media acceptance remains pending.


### Checkout recovery and automatic return — 4 December 2026

The latest local profile ARM64 APK measures **49,678,091 bytes**. Its hash, AOT identity and installed/download verification are recorded in the [size budget](mobile-size-budget.md#test-bank-error-recovery-and-successful-result-auto-close). The update preserves the user session after a zero-active-call check. Android test-bank rate-limit recovery and the 500-millisecond successful-result return are included. Payment confirmation remains server-owned; native acceptance preserved the legitimate test recharge credit. Calling, host presence, safety and the outstanding physical-device media acceptance are unchanged.

### Daily spin and recharge promotions — 5 December 2026

The latest local profile ARM64 APK measures **49,689,891 bytes**. Its hash, fresh AOT identity and installed/download verification are recorded in the [size budget](mobile-size-budget.md#daily-spin-and-app-open-recharge-promotions--5-december-2026). Update installation preserved the normal-user account after a zero-active-call check. The existing wheel and app-open popup now use server-owned rewards and discounted Test-mode checkout. A resumed ₹134.10 simulated payment credited the full ₹149 package once; exact test balance is 34,755 subunits, reserved funds zero. No calling, host-presence, safety, background/PiP or media behavior changed, and no call was used for this acceptance. Existing physical-device media acceptance remains pending.

### PR #44 billing and checkout review — 5 December 2026

The latest local profile ARM64 APK measures **49,692,315 bytes**; the [size budget](mobile-size-budget.md#pr-44-review-fixes--5-december-2026) records its matching published/installed/download hashes and fresh AOT identity. The update retained the existing signed-in account after confirming zero active calls. The [review audit](razorpay-wallet-local.md#pr-44-review-validation--5-december-2026) documents server-authoritative paid media readiness, symmetric free/paid admission, reserved-balance video checks, mobile billing snapshots and in-call recharge navigation fixes. Existing non-billable calling behavior, host presence, Safety and background/PiP requirements remain in place.

Automated backend, mobile and Android checks passed. Native acceptance covered Test Checkout cancellation and an existing receipt, without payment or a call. Published microphone/camera tracks prove server readiness, not physically audible two-way media. Physical two-device paid audio/video and the existing background/PiP/iOS acceptance remain required.

### Package purchase sheet — 6 December 2026

The latest ARM64 profile APK measures **49,853,271 bytes**. Its matching published, installed and LAN download hashes and fresh AOT identity are recorded in the [size budget](mobile-size-budget.md#package-purchase-sheet--6-december-2026). The update preserved the session after a zero-active-call check. Only package confirmation and read-only package usage metadata changed; the Wallet canvas and calling behavior remain unchanged. The [purchase-sheet record](diamond-purchase-sheet.md) describes validation. No call or native payment was made for this acceptance. Existing physical two-device, background/PiP and iOS acceptance remains pending.

### Home offer redesign and flush purchase sheet — 6 December 2026

The owner requested installing the previewed UI into the emulator. The latest ARM64 profile APK measures **49,988,183 bytes**; matching published, installed and LAN-download hashes and the fresh AOT identity are recorded in the [size budget](mobile-size-budget.md#home-offer-redesign-and-flush-purchase-sheet--6-december-2026). The update preserved the existing account session after a zero-active-call check. Native Home automatically displayed the redesigned offer popup. Wallet balances, reservations, orders, journals and sessions were preserved. No calling behavior, host presence, Safety or background/PiP rules changed. No call or payment was initiated, and the existing physical-device acceptance remains pending.

## Leaderboard photos and responsive Home header — 6 December 2026

The shared ARM64 profile APK is **49,869,969 bytes**. The [size record](mobile-size-budget.md#leaderboard-photos-and-responsive-home-header--6-december-2026) records matching served/installed hashes and fresh AOT identity. Zero calls were active before update installation; account data and the first-install timestamp remained intact. This slice fixes historical emulator-only preset image URLs, adds photo-based leaderboard medallions with a profile fallback, and lets the user Home header reflow around long names and large text. Existing calling, rates, presence, consent, Safety and background/PiP behavior were not changed.

Local/test leaderboard migration `202612060001_host_leaderboard_visibility` was applied after a private database backup. API, worker, LAN relay and download listener are healthy. No call, payment or two-device media acceptance was performed. The owner deferred the physical phone connection and will retest its photos/header using this APK.

## Shared navigation and leaderboard demo — 6 December 2026

The current local profile ARM64 APK is **49,868,337 bytes**, package `in.dilki.mobile.dev`, version code `2001`; SHA-256 `faba43543822c4bace6a6722ea79e66413c7052319ecd037f0b5d4255923cfbc`. No active call sessions existed before the API restart or emulator update. The session and original first-install timestamp were preserved, and installed/download hashes match. The API returned healthy PostgreSQL and Valkey checks after restart.

This update changes tab styling and leaderboard presentation, and adds explicitly labelled local `TEST` earnings for visual preview. It does not validate voice/video media, billing during calls, or background/PiP behavior. No call or payment was initiated. Physical two-device media acceptance remains pending.

The next ARM64 profile package is **49,868,573 bytes**, code `2001`, SHA-256 `6981142963a608c51a454c0fb1c64adbdf1ab68b82b234bb1b6cbe8bfdf86e7e`. It fixes host dashboard metric tiles at 88dp and removes paise/seconds from those summaries. Focused Dart analysis passed; no call or payment behavior was exercised. The physical host-device retest remains pending.
