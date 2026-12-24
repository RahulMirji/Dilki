# Android download size budget

## KVM staging emulator build — 24 December 2026 UTC

The private staging profile ARM64 APK measures **49,743,727 bytes (49.743727 decimal MB)**, below the **50,000,000-byte** ceiling. Package `in.dilki.mobile.stg`, label **Dilki Staging**, version `1.0.0`, code `2001`; SHA-256 `16f6e20c6d4e0f7581f269407296650f6c441e19b8e2a7bc8b43bd5c18ffc0f7`. Fresh AOT ID `fa292fd05904fa5522eabed6361f2659` matches the packaged Dart library. APK signature verification and the independent published-artifact size/freshness check pass. This is a profile QA build; production release signing requirements remain unchanged.

Build it through the required helper:

```sh
VOICE_APK_FLAVOR=staging infra/scripts/voice-local.sh build-apk
```

The helper uses `apps/mobile/env/staging.json`, requires the KVM HTTPS endpoint, and publishes `.local/voice/dilki-voice-staging.apk` only after both size and freshness gates pass. The default invocation still builds the existing local dev flavor and preserves its download path. Staging symbols are outside the APK at `.local/voice/symbols/profile/staging/`.

The compiled app uses `https://api-stg.dilki.in/v1` and Firebase project `dilki-staging`; both were verified in the actual APK. All ten ARM64 native libraries are packaged, including Flutter, WebRTC and LiveKit. Analysis, localization/privacy checks, the content gate, shell checks and 93 focused mobile tests pass. No mobile application source or native dependency was changed.

The existing `Pixel_10_Pro_XL` emulator received this new staging package without wiping data or replacing `in.dilki.mobile.dev`. The installed base APK hash matches the published artifact. The activity launches successfully and shows the phone login screen without a fatal startup error. The existing Dev package's version and installation timestamps remain unchanged. See the [emulator handoff](foreground-voice-calls.md#kvm-staging-apk-opened-in-emulator--24-december-2026-utc). SMS delivery, push and two-device media still require acceptance; calls, wallet and payouts retain their separate backend enablement steps. This private APK does not require a second Play listing.

## Mobile motion polish — 15 December 2026

The owner subsequently requested opening this artifact in the emulator. The update installation and matching installed-base hash are verified in the [emulator handoff](foreground-voice-calls.md#motion-apk-opened-in-emulator--15-december-2026). Data and encrypted login storage remain intact. The running app shows its offline gate because local backend connectivity is unavailable; no physical-device or online-call acceptance is claimed.

The shared profile ARM64 APK measures **49,839,983 bytes (49.839983 decimal MB)**, below the **50,000,000-byte** limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `d934cfa79675a4da110511176d70299b1fd9a8b2f2e07909795bcdf27ef4a451`. Fresh AOT ID `fa292fd0f8d2a9ba22eabed661f7e102` matches the packaged Dart library. The required clean helper, separate published-artifact size/freshness check and APK signature verification passed. The local QA certificate and external symbol workflow remain intact; this is not a signed production release.

The [motion pass](mobile-motion.md) adds press feedback, confirmed-value counters, in-place profile bio expansion, call-icon transitions, a revealing secondary action, leaderboard row movement and animated Undo. The owner excluded sliding tab indicators, magnetic buttons, mouse spotlights, directional route slides and drag-and-drop. Those features were not added. No dependency, asset, native library, permission or build/signing setting changed.

All **94 critical tests** pass, including call actions, three balance reminders, Undo, account changes and interruptibility. Resting shared buttons, active-call controls and the wallet match the pre-motion source snapshot **pixel for pixel** in independent 390 × 844 captures. The comparisons cover 658,320 pixels; the broader missing-reference parity limitation remains. Source and test exports exclude the twelve existing unfinished paths and preserve their original hashes.

The final full isolated mobile gate passes **2,066 tests**, with **436 missing-reference visual skips**. Localization, privacy contracts, analysis, the content gate and repository checks pass. The candidate source and test files match the original workspace's approved changes; prior backend and contract files remain unchanged by this motion pass.

The APK is published at `.local/voice/dilki-voice-dev.apk`. No device was connected, so it was not installed. Physical frame-time measurement, two-way audio/video and background/PiP acceptance remain pending. Runtime settings, account data and sessions remain unchanged. The earlier realtime backend rollout remains pending independently of this frontend pass. APK download size does not represent installed storage.

## Realtime audit and balance reminders — 13 December 2026

The shared profile ARM64 APK measures **49,825,799 bytes (49.825799 decimal MB)**, below the **50,000,000-byte** limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `019d502e638599fdf80aa041aec0bcb7eae0b7cf0a57f12c4e5511fc885ecc27`. Fresh AOT ID `fa292fd051d34f3e22eabed69e177e2c` matches the packaged Dart library. The required clean helper and independent published-artifact size/freshness checks passed. APK signing verification passed with the existing local QA certificate; production upload-key requirements are unchanged. Matching symbols remain outside the APK in `.local/voice/symbols/profile`.

The first candidate measured **50,005,327 bytes** and failed without replacing the previous published APK. The four density variants of the radar orbit were then encoded as lossless WebP, saving **179,621 source bytes**. Every image retains its original dimensions and identical decoded RGBA bytes, including transparent pixels. The asset registry and design exporter agree on the new extension. PNG originals and the comparison report remain in ignored `.local/voice/realtime-audit-art-history/` and `.local/voice/realtime-audit-art-lossless.json`. All four final packaged images match the verified sources. No feature, language, native library, permission or signing guard was removed.

The [realtime fixes](realtime-audit-fixes.md) add funded/control deadline enforcement and five/three/one-minute recharge reminders, alongside the ten audit fixes. The full isolated mobile gate passed **2,047 tests**, with **436 missing-reference visual skips**; backend validation passed **487 tests**. The final reminder/account/history/media subset passed **110 tests**. Native Android tests passed **25 tests**. Contract regeneration is deterministic. After image conversion, localization, analysis and the asset/content gate passed again, together with all **50 Quick Match tests**. The twelve preserved unfinished paths and runtime configuration remain unchanged.

This task did not install the APK, start local services or deploy a backend. No device was connected; the configured LAN API had no local listener when checked. The APK is available at `.local/voice/dilki-voice-dev.apk`; it requires the corresponding backend rollout for server fixes. Physical two-device media, background/PiP, provider and iOS acceptance remain pending. APK size is download size, not installed storage.

## Approved KYC status redesign — 10 December 2026

The profile ARM64 APK measures **49,990,487 bytes (49.990487 decimal MB)**. Package `in.dilki.mobile.dev`, code `2001`; SHA-256 `67ddc368ce67359165e88b6160c4199320d022f699e1d079a5d448b9847c6a55`. Fresh AOT ID `fa292fd0b2c3422222eabed6c6789d55` matches the packaged Dart library. The required clean helper, independent size gate and installed-base/LAN-download hash checks passed. The emulator received an update install after a zero-active-call check; encrypted login-storage hashes and the original first-install timestamp remain unchanged.

This artifact implements the [approved three-state KYC design](test-payouts-kyc.md#approved-kyc-status-redesign--10-december-2026): compact centered steps, an integrated status/history card, the existing green success animation and localized rejection reasons with the matching correction action. Review status refreshes while visible and on resume. All three rendered states and button positioning were inspected before building. The actual emulator remains signed in on its existing in-review KYC record; no review decision, OTP or withdrawal was manufactured.

All 84 focused checks and the full isolated mobile gate passed, with **2,020 tests** and **436 missing-reference visual skips**. Localization, analysis and content checks passed. All **456 backend tests**, the admin production build, production dependency audit and repository checks passed. Backend validation used example defaults, disposable databases and fresh temporary signing keys; original runtime configuration was not changed. All 27 backend test source files matched the candidate. The twelve preserved unfinished paths remain excluded from the isolated candidate and byte-for-byte unchanged. Live payments and tax deductions remain disabled; financial and session data remain intact.

## Compact payout button centring — 10 December 2026

The profile ARM64 APK measures **49,978,655 bytes (49.978655 decimal MB)**. Package `in.dilki.mobile.dev`, code `2001`; SHA-256 `2ba89a52bccce724f41317a2b4a82052e261a07282b0a5e3ad312ac561d86557`. Fresh AOT ID `fa292fd0a374242d22eabed6a4548dd9` matches the packaged library. Size/freshness checks and installed-base hash verification passed. Update installation preserved encrypted login-storage hashes and the original first-install timestamp after a zero-active-call check.

The compact Complete KYC button now positions text and icons relative to its height. A bundled-font raster test caught the old 8.33 dp downward offset and verifies the corrected optical alignment for both 42 and 56 dp buttons. The rendered button was inspected before rebuilding. All 37 focused checks and the full isolated mobile gate passed, with 1,988 tests and 436 missing-reference visual skips; localization, analysis, content and repository checks passed. The twelve unfinished paths and disabled live-payment/tax boundary remain unchanged.

## Approved Earnings redesign — 10 December 2026

The profile ARM64 APK measures **49,979,003 bytes (49.979003 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, code `2001`; SHA-256 `066411a287262133d8d2c65f4f653b8b631c926de6fdac878569300d1282cc04`. Fresh AOT ID `fa292fd094f857df22eabed69dd16c0d` matches the packaged library. The required clean helper, independent size gate and installed-base hash comparison passed. The emulator update retained the original first-install timestamp after a zero-active-call check.

This artifact implements the [approved Earnings design](test-payouts-kyc.md#approved-earnings-screen-redesign--10-december-2026), replacing the earlier payout-only UI handoff below. It includes the profile/balance card, status rows, separate period card, shared language pill and compact activity/history. The history header retains withdrawal recovery. Backend tax deductions and live payments remain disabled. No dependencies, artwork assets, native permissions, signing rules or unfinished paths changed.

The isolated full mobile gate passed 1,986 tests, with 436 missing-reference visual skips. The final column-alignment refinement passed 18 focused tests and the complete localization/analysis/content checks. Physical media, provider and iOS acceptance remain pending.

## Payout breakdown emulator build — 10 December 2026

The clean profile ARM64 APK measures **49,971,795 bytes (49.971795 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `5e3ce49ab2940a7a488ea0b2e174baf9fc9af0eac5101120cc4fee75bc24ded5`. Fresh AOT ID `fa292fd0779d340322eabed66d20d86f` matches the packaged library. The required helper, independent size gate and installed-base/LAN-download hash comparisons passed.

The update preserved encrypted login-storage hashes and the original `2026-11-26 23:32:50` first-install timestamp. Zero calls were active before installation; API liveness/readiness returned 200. The app is open on the existing host's Earnings screen. Financial KYC and payout setup are incomplete, so the withdrawal confirmation remains gated; no approval, OTP or withdrawal was manufactured for inspection. The [payout guide](test-payouts-kyc.md#payout-breakdown-emulator-handoff--10-december-2026) records the handoff. Tax deductions and live payments remain disabled. All twelve unfinished paths and private runtime settings remain unchanged. Existing physical calling, provider and iOS acceptance remain pending.

## Matching phone and OTP verification — 10 December 2026

The clean ARM64 profile APK measures **49,971,351 bytes (49.971351 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `16b5e648d671d2a59ba07d84b725ab394441935f36ccae64eba3b9fea59be7b5`. Fresh AOT ID `fa292fd0d166be4322eabed63320c482` matches the packaged library. The required helper, independent size gate and installed-base hash comparison passed. The emulator update preserves app storage and the original `2026-11-26 23:32:50` first-install timestamp. Zero calls were active beforehand; API liveness and readiness returned 200.

The [phone/OTP layout](phone-login-redesign.md) now shares the existing illustration, stronger lavender panel and primary-action coordinates. Get OTP stays active before entry; empty and invalid numbers show validation without an auth request or navigation. Verify remains guarded by code completeness, server lockouts and loading state. Resend and Change number remain available above it. The code input keeps the same focused state and typed digits across keyboard transitions. Native inspection confirmed the active empty phone action, visible validation and identical closed-state Verify/Get OTP rectangles. OTP inspection used a restored visual route with a sample number; no SMS, verification request or account login was performed.

The artwork, shared phone/OTP inputs, primary button and OTP controller retain their original hashes. All twelve unfinished paths and nine non-Dart native runtime libraries remain unchanged. No dependency, permission, language, signing guard or live-payment setting changed. Physical-device OTP delivery/verification, docked-keyboard and iOS acceptance remain pending. Earlier artifact records below are historical.

The final isolated mobile gate passed **1,982 tests**, with **436 missing-reference visual skips**, current localization, analysis and the content gate. Regression coverage includes invalid empty submissions with zero auth calls, duplicate-send prevention, exact phone/OTP action alignment in all five languages and three viewport sizes, large-text keyboard input, code/focus retention, resend and lockout states, loading guards and missing OTP-length configuration. The new focus regression failed before the form subtree retained its key across keyboard layouts, then passed after the fix.

## Image collapse with an intact form — 10 December 2026

The clean ARM64 profile APK measures **49,972,883 bytes (49.972883 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `8c5920d9320792739d3d5aa1e8b7d6e555e403e2ef5ff79d5ad93c8af0aca83b`. Fresh AOT ID `fa292fd009484d2d22eabed6627b7762` matches the packaged library. The required helper, independent size gate and installed-base hash comparison passed. The emulator update preserves app storage and the original `2026-11-26 23:32:50` first-install timestamp. Zero calls were active beforehand; API liveness and readiness returned 200.

The [phone panel](phone-login-redesign.md) uses a slightly stronger lavender. On keyboard entry, its heading and subtitle remain in the form while the illustration area and its extra top spacing shrink. Localized text measurements reserve form space; small windows and large text use scrolling without removing the title. The original artwork, closed layout, shared controls, 32 dp corners and 5 dp action gap remain intact. Source artwork/control hashes and all twelve unfinished paths are unchanged. The nine non-Dart native runtime libraries match the preceding build.

All **76 focused authentication, startup, language, viewport and keyboard checks** passed. The regression failed against the previous keyboard-open implementation before passing with the retained title and smaller image area. Checks cover five languages at 1.6× text size and three phone sizes, including input visibility, focus/value retention and fixed keyboard clearance. Localization/privacy checks, analysis and the content gate passed. No OTP, call, purchase or withdrawal was initiated. Physical-phone acceptance remains pending; earlier records below are historical.

## Lavender phone panel and heading — 10 December 2026

The clean ARM64 profile APK measures **49,971,023 bytes (49.971023 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `8d9cef2d4f2fe1771474ed49dace81e496db095172e14de10db6aad87a71b331`. Fresh AOT ID `fa292fd03c8dbd6522eabed6dd3d3155` matches the packaged library. The required helper and independent size gate passed. Update installation preserves app storage and the original `2026-11-26 23:32:50` first-install timestamp; the installed base APK matches this hash. Zero calls were active before the update. API liveness and readiness both returned 200.

The [phone login panel](phone-login-redesign.md) now uses a pale lavender blend of the existing header tints. The large localized heading returns without an underline; it hides with the keyboard to retain the existing editing layout and 5 dp action gap. The illustration, crop, header geometry and shared input/button styles remain unchanged. The illustration region above the panel matched the pre-update screenshot pixel-for-pixel; source artwork and shared controls retain their hashes. All twelve unfinished paths remain intact.

All **76 focused authentication, startup, language, viewport and keyboard checks** passed, including closed-form scrolling into keyboard entry in all five languages at 1.6× text size and three phone sizes. Localization/privacy checks, analysis and the content gate passed. No dependency, native runtime library, permission, language or signing guard changed. No OTP send, call, purchase or withdrawal was initiated. Physical-device acceptance remains pending; earlier build records below are historical.

## Approved launcher and native launch logo — 10 December 2026

The clean ARM64 profile APK measures **49,970,075 bytes (49.970075 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `51e52409d31ce577b3238ef27d4431dd1a958962e57c478fab53f291f5213a63`. Fresh AOT ID `fa292fd0330a1fc322eabed685de022a` matches the packaged library. The required helper, independent size gate and installed-base hash comparison passed. Zero calls were active before the update. App data and the original `2026-11-26 23:32:50` first-install timestamp remain intact.

The owner-approved [chat-and-heart mark](native-app-branding.md) replaces the Flutter launcher icon and startup artwork. Android adaptive icons respect the central safe circle; day/night Android 12+ themes explicitly select the mark. Older Android launch windows and the iOS launch storyboard use a centered lockup on cream. iOS icon sizes and opaque RGB were checked; the machine has no usable Xcode SDK, so native iOS build/device acceptance remains pending.

The initial PNG-based build exceeded the cap and did not replace the published APK. Converting only the three new Android drawable exports to lossless WebP saved 194,310 source bytes; decoded RGBA pixels and dimensions are identical. The nine non-Dart native libraries match the preceding APK byte-for-byte. No dependency, permission, supported language, feature or release-signing guard was removed.

The full isolated mobile gate passed **1,961 tests**, with **436 missing-reference visual skips**, current localization, analysis and the content gate. Export verification and native XML/icon checks passed. Emulator recording showed the new launcher icon and actual native launch mark, followed by the existing login screen. No OTP, purchase or withdrawal was initiated. Physical phone installation and iOS launch acceptance remain pending; earlier build records below are historical.

## Rounded form over square artwork — 10 December 2026

The clean ARM64 profile APK measures **49,466,449 bytes (49.466449 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `e26e71f1c796e33f32304aac099c4bef62738963d00f860d3fa6d7ab9ca18d37`. Fresh AOT ID `fa292fd0b0842cdb22eabed61270ef30` matches the packaged library. The required helper, independent size gate and installed-base hash comparison passed. The update preserved app data and the original `2026-11-26 23:32:50` first-install timestamp; zero calls were active beforehand.

The owner replaced the rounded image corners with a square image and a cream form layered over it. The form alone has 32 dp upper corners, with 32 dp of image behind the curve. The [current login record](phone-login-redesign.md) covers the unchanged short header, shared pills and 5 dp keyboard gap. Native inspection confirmed this layering on the updated emulator. All 83 focused authentication/layout checks, analysis, the content gate and repository checks passed. The regression failed against the prior rounded image before passing after the change. No asset, dependency, permission, language, signing requirement or calling behavior changed. No OTP send, purchase or withdrawal was initiated; physical acceptance remains as recorded below.

## Rounded illustration refinement — 10 December 2026

The clean ARM64 profile APK measures **49,465,761 bytes (49.465761 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `9191c5185ba74ae14e4d6914d26b51d80a82f81f26e61f7aa43a0d17b5ee621c`. Fresh AOT ID `fa292fd00ef85cae22eabed668889c2d` matches the packaged library. The required helper and independent published-artifact size gate passed. The installed emulator base APK matches this hash. Zero calls were active before updating; the original `2026-11-26 23:32:50` first-install timestamp and app storage remain intact.

The owner refined the approved preview to use 25% less lower-corner curvature, shorter closed-keyboard artwork, tighter form spacing and the app's shared pill shapes. The [current login record](phone-login-redesign.md) describes the 60 dp lower image corners, 40%-height header capped at 350 dp, visible illustration with the keyboard open and exact 5 dp action gap. A 330,210-byte transparent foreground replaces the earlier 464,812-byte opaque image. It was edited with the built-in image tool, resized and encoded losslessly; decoded RGBA matches the resized edit exactly. The theme canvas, clipping and controls remain native Flutter UI.

All 83 focused authentication/layout checks passed. The full isolated mobile gate passed **1,961 tests**, with **436 missing-reference visual skips**, current localization, source analysis and the content gate. Native startup showed the full-bleed themed header, crisp rounded lower edge, higher form and shared pills. Existing Flutter, WebRTC and LiveKit ARM64 libraries remain packaged. All twelve unfinished files remain preserved. No OTP send, purchase or withdrawal was initiated for this visual check. Physical OTP/camera and two-device media acceptance remain pending. Earlier build records below are historical.

## Collapsible phone login — 10 December 2026

The clean ARM64 profile APK measures **49,599,551 bytes (49.599551 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `f8fc54cab4ff2481d12a9da81f6d80cb4d063209ae0b700280d5442a65819660`. Fresh AOT ID `fa292fd028a0bea522eabed6528838c8` matches the packaged library. The required helper, independent size gate and installed-base APK hash comparison passed. The first-install timestamp remains `2026-11-26 23:32:50`; update installation did not clear app data, and zero calls were active beforehand.

The owner's supplied login illustration is bundled as an uncropped 864 × 648 lossless WebP, 464,812 bytes. The four existing radar-base density variants were converted losslessly, saving 580,964 source bytes with identical RGBA pixels and dimensions. Generated asset references and the content gate were updated together. No native library, supported language, permission or release-signing guard was removed. See the [phone login record](phone-login-redesign.md).

The full isolated mobile gate passed **1,961 tests**, with **436 missing-reference visual skips**, current localization output, source analysis and the asset/content gate. All 94 focused authentication, layout, language and viewport checks passed. Native inspection confirmed the complete supplied image, direct phone entry, collapse on focus and visible Get OTP action. No OTP send or account sign-in was initiated for this visual check. Physical-device OTP, camera and calling acceptance remain pending. All twelve preserved unfinished files retain their hashes; live payments remain disabled.

## TEST payout/KYC emulator build — 10 December 2026

The clean ARM64 profile APK measures **49,714,538 bytes (49.714538 decimal MB)**, below the **50,000,000-byte** ceiling. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `8910a7742af038356cc0e0d408953beb62932a2a68aab77d3fff7c69489f5270`. Fresh AOT ID `fa292fd0f8b7f18422eabed6b561de77` matches the packaged library. The required build helper and independent published-artifact size gate passed. The emulator-installed base APK has the same hash.

The first payout candidate exceeded the cap at 50,342,438 bytes and did not replace the prior published APK. Converting the existing verification hero's four PNG density variants to lossless WebP saved 627,817 source bytes. Every decoded RGBA pixel and dimension matches its corresponding PNG, including transparency. The generator and generated registry now retain these WebP paths. The asset content gate, stable manifest regeneration, targeted art analysis and eleven verification-screen checks passed. Existing Flutter, WebRTC and LiveKit ARM64 libraries remain packaged; no permission, language or release-signing requirement was removed.

Update installation preserved the signed-in Shree Ram user account and original `2026-11-26 23:32:50` first-install timestamp after confirming zero active calls. Home loaded against the current local API. The API and worker use the backed-up, migrated local database and selected-host payout simulation described in the [TEST payout guide](test-payouts-kyc.md#local-emulator-handoff--10-december-2026). A host login is required to inspect the host payout/KYC screens. No purchase, KYC approval or withdrawal was initiated during installation. Provider TEST acceptance, physical OTP/camera acceptance and two-device media acceptance remain pending.

## Treasure Home offer — 8 December 2026

The clean ARM64 profile APK measures **49,988,334 bytes (49.988334 decimal MB)**, under the **50,000,000-byte** ceiling. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `5635974f5e52fd37246a4f38f6d0e7a8dcff95cbd813f3ee74b96709550f5c6f`. Fresh AOT ID `fa292fd0d6f459f422eabed61ea3f1e3` matches the packaged library. The required build helper and separate size gate passed. Published, LAN-download and emulator-installed base APK hashes match.

The approved transparent ribbon/chest replaces the previous floating gem. The original 1448 × 1086 PNG is retained locally; the app uses a mobile-sized 864 × 648 lossless WebP of 398,324 bytes. Decoded RGBA matches the resized source exactly, including transparency. No native library, permission, language or signing requirement was removed. The [offer record](diamond-purchase-sheet.md#treasure-home-offer--8-december-2026) documents live prices, actual savings, coded payment controls and 36 passing focused checks.

Update installation retained the existing signed-in user and original `2026-11-26 23:32:50` first-install timestamp after confirming zero active calls. Native Home automatically opened the new offer with actual backend values ₹149, ₹138.57, ₹10.43 and 7%. Pay was not tapped. Physical-device payment and two-device media acceptance remain pending.

## Compact purchase sheet and package artwork — 8 December 2026

The clean ARM64 profile APK measures **49,728,821 bytes (49.728821 decimal MB)**, under the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `d938533169818e70188bccf98828cc94a0a7a63ebab502afc4b33b12dabfd8d1`. Fresh AOT build ID `fa292fd09873676d22eabed6b5634b2a` matches the packaged library. The required build helper and separate size gate passed. The emulator-installed base APK matches the published artifact.

The owner requested loading the compact purchase sheet, previewed 1.5× package artwork, then reduced it by 0.5× to return to the compact 1× version. The emulator update retained the signed-in user and original `2026-11-26 23:32:50` first-install time. Zero calls were active before installation. The Diamond confirmation was inspected with 5,000 diamonds, ₹899, the matching chest illustration and the “Equivalent usage” label without tapping Pay. The restored layout already passed the 13 focused purchase checks and source analysis. No native library, asset resolution, language, permission or signing guard was changed. Physical-device purchase acceptance remains pending.

## What the budget measures

The direct-download ARM64 Android test APK must be at most **50,000,000 bytes (50 decimal MB)**. Aim for 40 MB as features grow. This is an APK file/download budget, not the app's installed storage, user data, cache or total device storage usage. MiB and MB are different units; the check uses decimal MB explicitly.

Debug builds are development tools and are excluded from this distribution budget. The [Flutter size guide](https://docs.flutter.dev/perf/app-size) explains why hot reload/debugging overhead makes debug size unrepresentative of a production download.

For Google Play, upload a properly signed release Android App Bundle and measure the actual device-specific download. The AAB's upload file size is not the end user's download size. Play can omit other CPU architectures and density/language splits. See [Android's size guidance](https://developer.android.com/topic/performance/reduce-apk-size). No production release or Play download measurement is claimed until signing and a real release build are configured.

## Measurements on 30 November 2026

| Artifact | Actual APK file size | Interpretation |
|---|---:|---|
| Previous normal-app debug APK | 210.75 MB | Contains hot-reload kernel, debug engine/validation code, additional native architectures and incremental packaging overhead |
| Initial single-ABI profile APK | 74.13 MB | AOT code and ARM64 only, before manual-download native compression |
| Profile APK with compressed native libraries | 50.48 MB | Just above the strict 50 MB gate, before asset conversion |
| Initial clean ARM64 profile APK with lossless WebP | **47.48 MB** | 47,481,169 bytes; passes the 50 MB budget; 45.28 MiB |
| Call UI redesign, clean ARM64 profile APK | **47.45 MB** | 47,451,389 bytes; passes the 50 MB budget; 45.25 MiB |
| Live-video APK before the updated control trays | **47.49 MB** | 47,491,509 bytes; passes the 50 MB budget; 45.29 MiB |
| Calling UI with clear video header and larger ended identity, clean ARM64 profile | **47.52 MB** | 47,523,409 bytes; passes the 50 MB budget; 45.32 MiB |
| Reviewed foreground call-recovery fixes, clean ARM64 profile | **47.53 MB** | 47,528,433 bytes; passes the 50 MB budget; 45.33 MiB |
| Development Android FCM integration, clean ARM64 profile | **48.29 MB** | 48,292,420 bytes; passes the 50 MB budget; Firebase Messaging included |
| Development Android PiP and call service enabled, clean ARM64 profile | **48.30 MB** | 48,300,403 bytes; passes the 50 MB budget; no additional SDK or ABI |

The initial debug APK included a 43.03 MB compressed Dart kernel, a 37.58 MB ARM64 debug Flutter engine, a 15.24 MB validation layer, and about 22.93 MB of other-architecture WebRTC/native libraries. The archive also contained a roughly 43 MB unused gap left by incremental packaging. A clean package prevents that stale container overhead from being distributed.

The two positioning examples originally occupied 4,138,537 bytes as PNGs. Lossless WebP occupies 2,509,660 bytes, saving 1,628,877 bytes. Dimensions and decoded RGBA pixels were compared and were identical. No language fonts, call functionality or screens were removed.

The final APK is about 77.5% smaller than the previous debug download. It was installed over the existing emulator app without clearing account data, and the normal authenticated Home screen opened. The extracted native-library directory contains Flutter, WebRTC and `liblivekit_ffi.so`. The 64 targeted positioning/layout tests and the content gate passed. Two-device speech has not been repeated on this exact optimized artifact; the host was offline during the post-install check. Retest real calling and camera verification on the physical phone before treating this artifact as accepted for distribution.

## Text-chat candidate — 4 December 2026

The clean development profile ARM64 APK containing durable text chat and the final inbox/request redesign is **48,453,609 bytes (48.453609 decimal MB)**. The required build helper verified its packaged Dart build ID against fresh AOT output and published `.local/voice/dilki-voice-dev.apk`. The independent 50,000,000-byte check passed. The normal application ID is `in.dilki.mobile.dev`, version code 2001; existing release signing guards are unchanged.

The reviewed build removes the reception toggle, keeps requests enabled by default, enlarges request avatars and uses a red Decline pill. It also includes the final draft/send recovery and clock-safe native chat notification fixes, replacing the earlier 48,435,653-byte artifact that predated draft-save hardening. The emulator received an update install with its original data and account session retained. Its installed base APK and the fixed LAN download have the same SHA-256 as the delivered artifact. The APK contains only `arm64-v8a` native libraries, including LiveKit. Physical two-phone chat/FCM acceptance and an iPhone runtime check remain pending. This measurement does not claim a production release or repeat two-way calling acceptance. See the [text-chat handoff](text-chat.md).

## Repeatable local build

From the repository root:

```sh
# Prepare local API/RTC addresses once or after a LAN IP change.
infra/scripts/voice-local.sh prepare

# Build the normal app, enforce the size gate, and atomically replace the downloadable APK.
infra/scripts/voice-local.sh build-apk

# Serve the fixed artifact to the physical phone on the same Wi-Fi.
infra/scripts/voice-local.sh apk
```

The build helper uses:

```sh
# apps/mobile
flutter build apk --profile --flavor dev \
  --dart-define-from-file=../../.local/voice/dev.json \
  --split-per-abi --target-platform android-arm64 \
  --split-debug-info=../../.local/voice/symbols/profile
```

Profile builds use ahead-of-time compilation and omit the debug hot-reload kernel. They are optimized local QA builds, not production release certification. Only ARM64 native libraries are delivered in this APK; other CPU architectures require their own build. Preserve the matching external symbol files for diagnosing a distributed build.

The `profile` variant compresses native `.so` files for manual download. Android extracts these at installation, so installed storage is larger than the APK and includes an additional native-library copy. This is a deliberate QA transfer-size tradeoff; release/app-bundle packaging retains its defaults. See the [Android packaging API](https://developer.android.com/reference/tools/gradle-api/8.3/com/android/build/api/variant/JniLibsApkPackaging) and [installed-storage caveat](https://developer.android.com/guide/practices/page-sizes).

Check any candidate APK separately:

```sh
python3 tools/check-apk-size.py .local/voice/dilki-voice-dev.apk --max-mb 50
```

The helper cleans Flutter/Gradle output before publishing builds, then also compares the packaged Dart library GNU build ID with the fresh Flutter AOT `app.so`. This catches stale merged native libraries that can otherwise produce a successful build containing old screens. The check rejected the previous installed APK and accepted the current clean artifact. The helper publishes only after both freshness and size checks pass. Oversized builds leave the previous downloadable artifact intact. If incremental packaging leaves unexpected dead space, run `flutter clean` from `apps/mobile` and rebuild. Do not manually rezip or modify a signed APK.

Per-ABI Flutter APKs use ABI-specific version codes. This ARM64 QA APK has version code 2001, while an earlier universal debug build had code 1. Android will reject an ordinary downgrade back to that older version code. Keep using the QA helper for manual updates; developers switching back to debug must handle the version-code transition deliberately without clearing user data unnecessarily.

## Production follow-up

- Configure the upload key through the existing `android/key.properties` workflow. Keep the current release-key requirement; do not replace it with a debug-signing fallback.
- Build a signed release AAB with Flutter/Android's existing release shrinking and tree shaking. Run `--analyze-size` on a dedicated measurement build, or use `--split-debug-info` for the distribution build; the pinned Flutter CLI does not permit both flags together.
- Verify a representative ARM64 Play download stays below 50 MB. Add a corresponding CI budget when the signed release pipeline exists. The local APK check does not certify every Play device configuration.
- Review actual packaged bytes after adding SDKs, languages, images or video. Prefer lossless compression first. Keep streamed tutorial/user media remote and cache it deliberately rather than bundling it into the base app.
- Retest startup, authentication, camera/video verification and real audio calling after changing build optimization, native packaging or assets.

## Reviewed foreground calling UI artifact

The reviewed calling APK is 47,528,433 bytes (47.53 MB), profile ARM64, package `in.dilki.mobile.dev`, version code 2001. Its SHA-256 is `ff1702c665a73f78c2de88c89d33a3b89911a0138fafb26ea21bb211ebf547ca`. Fresh AOT build ID `fa292fd0299f9b1c22eabed62729785f` matches the packaged library after stripping. This candidate fixes camera-upgrade retries, dial/video attempt ownership and foreground cleanup recovery, without adding an SDK, native architecture, bundled imagery or dependency. It was built from the reviewed PR checkout; matching external symbols remain outside the APK. The foreground calling runbook records verification and remaining device acceptance. Native picture-in-picture and background call processing remain deferred; the minimize button currently displays an explicit coming-soon message.


## Previous local Android FCM candidate

The 1 December 2026 local candidate is **48,292,420 bytes (48.29 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `388a3411ca8b29c0ef67aab4d6e4632c5909dcdc07f46f03af25fc0f75bc5fda`. Fresh AOT build ID `fa292fd019fc68ee22eabed65348e856` matches the packaged Dart library. The required build helper passed the 50,000,000-byte gate before publishing, and the final installed emulator APK matches this hash. App data and the existing caller session were retained.

This build adds Firebase Messaging and development incoming-call notifications. The existing active-call foreground service remains separately gated and disabled in the local defines. Native PiP and background host availability remain pending. See the [Android Firebase handoff](android-firebase-setup.md) for sender setup, verification and physical-host acceptance. No two-way background audio or actual host-device FCM receipt is claimed by this size measurement.


## Previous local Android PiP candidate

The enabled development PiP/background-call candidate is **48,300,403 bytes (48.30 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `17404bc30b707e52e5b03c4a2069a0a5fb3ca93bf0146bbea5e6bb621493c152`. Fresh AOT build ID `fa292fd0bb82bd2222eabed6b9a23b45` matches the packaged Dart library. The required build helper passed before publishing. PiP reuses the existing activity, room and tracks; no new media SDK or ABI was added.

The ignored local defines now enable `DILKI_BACKGROUND_CALLS` for the pending phone acceptance, while the ordinary feature default and production admission guards remain unchanged. Ninety focused calling tests and eleven native tests passed. Actual two-phone background audio, PiP video, lock-screen behavior and audio routing still require the host phone. See the [floating-call handoff](android-floating-calls.md).

## Previous incoming-call and screen-lock candidate

The 1 December 2026 profile ARM64 APK is **48,310,823 bytes (48.31 MB)**, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `2f67b048fb4c2d110ad77e9e2f78c253a605ba69452b86fc0ff9c79311ab35cb`. Fresh AOT build ID `fa292fd0730f6bbd22eabed6551db678` matches the packaged library. The required helper passed the size/freshness gates before publishing; the download and installed emulator APK match this hash. Update installation preserved app data and the caller session.

This adds native Android call-style alerts and lightweight Flutter incoming-call motion without another SDK, bundled image or ABI. Notification denial no longer rejects the active-call foreground service. 159 affected Flutter tests and 15 native tests passed. The isolated PR checkout also passes the full mobile gate: 1,376 tests, with 440 missing-reference parity checks skipped. The 18 preserved profile-test analysis issues remain only in the original workspace; those unrelated edits are excluded from the PR. Physical screen-lock audio and two-phone media acceptance remain pending. See the [floating-call handoff](android-floating-calls.md) and [incoming presentation update](android-firebase-setup.md#incoming-presentation-update-1-december-2026).

## Current PR #39 review-fix candidate

The profile ARM64 APK is **48,314,487 bytes (48.31 MB)**, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `66f1843297e0feab54083b5a2be160cc385d8174f340922735885f3f3a5b5134`. Fresh AOT build ID `fa292fd0a43d170822eabed648df43d6` matches the packaged library. The required size/freshness gates passed before publishing. No extra SDK, ABI or bundled image was added.

The isolated full mobile gate passes 1,388 tests (440 missing-reference parity checks skipped); backend tests pass 181 and native JVM tests pass 18. The original 12 unrelated edits remain excluded. The [review decisions](android-calling-review.md) distinguish ten fixed defects from the deliberate foreground Decline behavior. Physical-device calling acceptance remains pending.

## 1 December 2026 background availability and host history candidate

The local QA APK is **48,327,423 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `f9fbc607aa9c21c173a00ca9c6fa3d16f72437a8e17ee342315634fdc30d389d`. Fresh AOT build ID `fa292fd05f4864a022eabed6ca8e5e60` matches the packaged Dart library. The required build helper passed the 50,000,000-byte gate. Download and installed emulator APK match this hash.

This build adds a 30-minute, permission-gated Android background host availability session and persisted host call history/statistics. The live local API and worker use migration `202612010002_background_availability_history`. Backend tests pass 193; mobile tests pass 1,403, with 440 missing-reference parity checks skipped. The final history-layout adjustment passes 126 focused host-ops tests. Two-phone physical acceptance remains with the tester. See [background availability and host history](background-availability-history.md).

## 1 December 2026 availability badge-removal candidate

The local QA APK is **48,327,319 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `657ebb8e265eb989feb706fcbeeb29d77e7b5a91c8fce0e0b7c0c9b66969de84`. Fresh AOT build ID `fa292fd0005a4cdf22eabed66f4a891a` passed the required helper's freshness and 50,000,000-byte gates. The `/apk` download matches this file. It removes only the host-dashboard availability-expiry banner; the USB-connected phone was not updated.

Physical logcat confirms FCM delivery followed by a fatal `IllegalArgumentException` while posting `Notification.CallStyle`: the notification has neither a foreground-service flag nor a full-screen intent. The same failure occurred on voice and video invitations. The call-push delivery rows report `ACCEPTED_BY_FCM`. See Android's [API 33 notification-service check](https://android.googlesource.com/platform/frameworks/base/%2B/android-13.0.0_r83/services/core/java/com/android/server/notification/NotificationManagerService.java) and the [call notification guidance](https://developer.android.com/develop/ui/compose/notifications/call-style). The fix follows below.

## 1 December 2026 FCM call-alert fix candidate

The local QA APK is **48,327,891 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `a6bfaee804e272a282d138caf55936a031e9fabd18772dc1792e57688d7958e7`. Fresh AOT build ID `fa292fd0005a4cdf22eabed66f4a891a` passed the required helper's freshness and 50,000,000-byte gates. The `/apk` download and USB-connected host installation match this hash.

Incoming `CallStyle` alerts now include a full-screen intent when Android grants access. If access is unavailable or the platform rejects the style, the client posts a high-priority call notification with Answer/Decline actions instead. The existing onboarding already asks for notifications, microphone and camera before hosting. The host app updated without clearing its session and opened successfully. Two-device voice/video acceptance remains pending.

## 1 December 2026 custom incoming heads-up candidate

The local QA APK is **48,332,629 bytes (48.33 MB)**, profile ARM64, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `df21495e79b26cb2511661ae5e821ba40baace4f58fa8d7d8b454f34d1ebab07`. Fresh AOT build ID `fa292fd0005a4cdf22eabed66f4a891a` passed the required helper's freshness and 50,000,000-byte gates.

API 24+ incoming call heads-up alerts use a native custom `RemoteViews` card. It retains the CallStyle metadata, full-screen intent and existing Answer/Decline pending intents. The card shows a generated initials avatar because the FCM payload does not contain a caller photo and uploaded avatars require authenticated access. APK build and size checks passed, and the served `/apk` download matches this hash; physical FCM presentation and action acceptance remain pending.

## 1 December 2026 incoming-call screen refresh candidate

The profile ARM64 APK is **48,330,369 bytes (48.33 MB)**, package `in.dilki.mobile.dev`, version code 2001. SHA-256: `9ce97bbd3db4ebdcbca7885b83421a9599cbb131ef66a4c209e6362c9b135006`. Fresh AOT build ID `fa292fd0c68a781022eabed61bde0073` matches the packaged Dart library. The required helper passed freshness and 50,000,000-byte size gates. The served `/apk` download and USB-installed base APK match this hash. The update retained the existing app install and data. Incoming-call visual acceptance remains with the device tester.


## Quick Match and recovery build, 3 December 2026

The clean profile ARM64 APK measures **48,382,585 bytes (48.38 MB)**, below the 50,000,000-byte limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `18584d659f1df97fe73fb905b4d2f18a8346d8b96bb085dc560340459cca2b15`. The required build helper verified fresh AOT build ID `fa292fd0b6cc710622eabed6674961b9` before publishing `.local/voice/dilki-voice-dev.apk`.

An update install succeeded on the USB-connected itel S667LN (Android 13) and ARM64 Android 17 emulator. Both installed base APK hashes match the published artifact. Existing app-data inodes and first-install times remained unchanged. Both app processes launched without observed startup exceptions. The emulator retained its signed-in user Home session. The phone initially showed OTP verification and, at the final check, was signed in to a host account with availability online. No call was active before installation. Physical two-device Quick Match audio/video acceptance remains pending; installation is not proof of media acceptance.

## Razorpay wallet development build, 4 December 2026

The final clean profile ARM64 APK is **49,088,282 bytes (49.09 MB)**, below the 50,000,000-byte limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `6d3c11b11d47d0ea773341d713a98b7b82cdce52c03fe0f52c83d96713f94a9f`. Fresh AOT build ID `fa292fd0aa2ba03922eabed678ce3291` matches the packaged Dart library. The required `infra/scripts/voice-local.sh build-apk` helper passed freshness and size gates before publishing `.local/voice/dilki-voice-dev.apk`. The build includes `razorpay_flutter` 1.4.7 and retains the existing ARM64 Flutter, WebRTC and LiveKit libraries.

Local configuration now points to the Mac's current LAN address, `192.168.0.103`. The download listener serves `http://192.168.0.103:8091/apk`; the API relay uses port 8080. The background-calling define remains enabled. The API, worker and local RTC service were restarted while no call was active after applying the additive wallet migration and privately backing up PostgreSQL 18. Existing accounts, sessions and app data remain intact.

An update install on the ARM64 Android emulator retained its signed-in Home session. Home showed the `1/min` voice and `3/min` video diamond rates with offline controls disabled. Home `+` opened the catalog. A native Razorpay Test-mode ₹62 netbanking capture credited 6,200 subunits once, displayed as `≈20.67` diamonds; the balance survived process restart. See the [wallet verification record](razorpay-wallet-local.md#development-verification--4-december-2026) for API, ledger and recovery evidence. No real money or production release is involved.

No USB phone was connected at this handoff. Physical paid two-way voice/video, video upgrades, reconnect/cutoff latency, Checkout with Android background/PiP, and iOS native acceptance remain pending. Signed webhook delivery is deferred until the owner supplies its secret and a public development endpoint. Existing automated tests and emulator payment success do not establish those physical media behaviors.

Final verification passed: 302 backend tests, 108 generated-contract/call follow-up checks, the full mobile gate with 1,722 passing tests and 436 missing-reference visual skips, admin typecheck/build, and documentation/terminology gates. The final emulator-installed base APK and served `/apk` download both match the SHA-256 above. The session and `≈20.67`-diamond test balance survived the final update and restart.

## Wallet presentation build, 4 December 2026

The updated profile ARM64 APK is **49,104,182 bytes (49.10 MB)**, below the 50,000,000-byte limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `d3b6cb42232a7c76cc0fdbc93ef9b656651e66ddcdc855e45f6e33fd04820313`. Fresh AOT build ID `fa292fd0c39d282822eabed6110708d6` passed the required `infra/scripts/voice-local.sh build-apk` helper's freshness and size gates before publishing `.local/voice/dilki-voice-dev.apk`. The served `/apk` download and emulator-installed base APK match this hash. The first-install timestamp remains unchanged, with the user session and existing balance retained.

This update adds shared green success motion, a wallet confirmation timeline and finite confetti using Flutter drawing/widgets, with no new image/GIF bundle, SDK or ABI. Android calls the existing Razorpay SDK's optional resource preload through a method channel. The black processing toast is removed; transaction filters share a row and consumer screens hide order IDs. See the [wallet presentation record](razorpay-wallet-local.md#wallet-presentation-update--4-december-2026).

The full isolated mobile gate passed **1,734 tests**, with 436 missing-reference visual skips. The 51 focused wallet checks, source analysis and content gate passed. Native emulator inspection confirmed history/filter layout and the pending screen. Confirmed-credit celebration, reduced motion, small screens, enlarged text and all five locales passed widget checks and visual inspection. No additional provider payment or financial data write was used for the UI verification. Physical-device Checkout latency, calling/background/PiP and iOS acceptance remain pending as above.

### Even filter spacing follow-up

The transaction filter row now spreads its remaining width into equal gaps while preserving horizontal scrolling when labels cannot fit. The updated profile ARM64 APK measures **49,104,090 bytes (49.10 MB)**; SHA-256 `47ac2a96cb134cb48e692c3aaab1e5c2f6e496a5716a49e9b3812bc4ac93b713`. Fresh AOT build ID `fa292fd0cdec344322eabed6872cb01a` passed the required build helper. The 18 existing transaction/wallet redesign checks and targeted source analysis passed. No dependency or native code changed in this spacing adjustment; the pending physical acceptance above remains unchanged.

### Profile balance and Q2 action follow-up

The latest profile ARM64 APK measures **49,106,502 bytes (49.11 MB)**; package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`. SHA-256 `0673f7f1e19da8485167bf64a2c69dea0e36c3b9988828b0ff2c58ff403100e6`; fresh AOT build ID `fa292fd070e6162322eabed6c2ee1c9d`. The required build helper and exact published-artifact size check passed. The installed emulator base APK and served download match this hash. No dependency, bundled asset or ABI changed.

Profile now renders the wallet-backed shell balance, including fractional diamonds, and refreshes after returning from Wallet/history. The additive summary contract retains the whole-diamond field for older clients. The emulator's Profile, Home and Wallet all showed `≈16.52` against a live 4,955-subunit ledger balance with no reservation; no financial state was changed for this check. Add Friend/Add to Favorites after a call and the host-profile heart are grey and disabled until Q2.

Verification passed all 302 backend tests, contract regeneration, 151 focused mobile tests, the 25-test final shell follow-up, source analysis and the content gate. The focused mobile run includes fractional Profile rendering and balance refresh after returning from Wallet. The twelve unrelated preserved files remain unchanged. Physical-device calling/background/PiP and iOS acceptance remain pending as recorded above.

### Exact wallet reference follow-up

The final ARM64 profile APK is **49,323,792 bytes (49.32 MB)**, below the 50,000,000-byte cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `a4b0e569a328c7ff1dc3954be536f1ebda245175d71730ca989eee4901a2dac5`. Fresh AOT build ID `fa292fd0a883206922eabed65a008f09` passed the required clean build and packaged-library freshness checks. The installed emulator base APK matches this hash.

The wallet preview uses the supplied 857×1835 reference as source art and a 390×835 logical frame. Bundle labels now round to whole diamonds while checkout and ledger retain exact subunits. The dev catalog publishes Premium at ₹7,999 for 800,000 subunits through pricing version 2; the prior version and five pending order snapshots remain intact. Migration status is up to date. A local database dump was made before migration.

The 16 focused wallet/payment widget checks, targeted Flutter analysis, Prisma schema validation and documentation/terminology gates passed. The emulator launched the new APK but showed `No internet connection`; its backend route was unreachable during visual inspection, so the interactive live-catalog screen was checked through the widget preview. No checkout or wallet credit was created for this check.

### Wallet details and rounding disclosure

The revised ARM64 profile APK is **49,334,744 bytes (49.33 MB)**. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `f6c84463d0f94ea51a733479b5e4b59142945f829d0f8b891ad65600199fbc3d`. Fresh AOT build ID `fa292fd0be777f8722eabed69c6c919f` passed the required clean build and packaged-library freshness gate. The emulator-installed base APK and LAN `/apk` download match this hash. The first-install timestamp remains `2026-11-26 23:32:50`; update installation did not clear app data.

The balance jewel/text, compact exchange pill, information link and header History action follow the revised reference. The Wallet balance joins bundle totals in rounding to the nearest whole diamond for display. Exact fractions continue to determine credits and usage. The localized guide explains the rule, and immutable development Terms `3.2-diamonds` contain the same disclosure in the currently published English and Hindi translations. Prior legal documents and six existing acceptance records remain intact; the new version has no automatic acceptance.

Verification passed 24 focused Store/wallet/payment checks, targeted analysis, the 414-file content gate, backend build on Node 24.17.0 and documentation/terminology checks. A final footer-size adjustment passed the targeted wallet reference check before rebuilding. The legal publisher's repeated run is a no-op. Loopback and LAN APIs both serve the new Terms. The emulator opened the updated Terms, so native Terms content is verified while wallet appearance/navigation is covered by rendered widget checks. The new consent remains for the user to accept. No checkout or wallet credit was created; existing call/media physical-device acceptance remains pending.

### Shared Wallet header and Terms metadata correction

The final ARM64 profile APK measures **49,330,988 bytes (49.33 MB)**. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `980bb2fe1c0365f0435c973ebc97a8f2558e45e946f38794be4b34f62a7dd08d`. Fresh AOT build ID `fa292fd054f14d7a22eabed693e98f4f` passed the clean build's freshness and size gates. The installed emulator base APK and served `/apk` download match this hash. The original first-install timestamp remains unchanged.

Wallet now uses the shared registered Back control, putting Back, Wallet and History in one safe-area row. The generic fallback header is suppressed, so the Wallet background spans the screen continuously. A regression rendered through `PageBackFrame` reproduced the two-Back failure before the fix and passed afterward. All 44 focused wallet, Store, navigation-form and legal checks passed, as did targeted analysis. Native inspection through Home `+` confirmed one header, the continuous background and visible footer on the installed app with the retained account balance. No purchase was initiated.

The Terms of Service screen also hides the version/effective-date subtitle requested by the owner. Internal document versions and consent submission remain intact. Other legal document types retain their existing metadata. Physical-device acceptance of calling/media remains pending as documented above.

### Detailed host earnings and new PNG artwork

The ARM64 profile APK measures **49,396,684 bytes (49.40 MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `64ba66f69325574001c62c770f6a32439705a23f21bc6b4fa37665bcd56db286`. Fresh AOT build ID `fa292fd0d3e2ab1c22eabed6738117b1` passed the required clean build and packaged-library freshness check. The installed emulator base APK and served `/apk` download match this hash. Update installation retained the original first-install timestamp and app data.

Host earnings now show date-filtered credits, counterpart portraits/names, credit times, voice/video paid durations and message credits. The three summaries and glass activity cards follow the owner's reference. The newly generated 384 × 384 transparent wallet PNG adds **32,815 bytes**; its full-resolution 1254 × 1254 source stays outside the Flutter bundle. Reference portraits remain test-only. No SDK, ABI or financial schema was added for this report. See [art source and generation prompt](host-earnings-art.md) and [report semantics](razorpay-wallet-local.md#detailed-host-earnings--4-december-2026).

Verification passed 61 focused mobile checks, the final 12-check typography/spacing follow-up, 13 earnings/wallet backend checks, contract generation, targeted analysis and the 420-file content gate. All five locales fit enlarged text on small screens. Live backend readiness is healthy; a read-only actual host report reconciled ₹4.98 with 83 paid video seconds and a participant-photo route. The connected emulator retains a normal user account, so native host-screen and physical-device acceptance remain pending. Payouts and refunds remain deferred.

### Shared navigation blur and restored tab bars

The final ARM64 profile APK is **49,421,120 bytes (49.42 MB)**, below the **50,000,000-byte** limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `e55675f15775466c7c3dd10a65c923ce7916425b1cdd32abe6e04d57eb5d9546`. Fresh AOT build ID `fa292fd081f880d322eabed63364fac7` passed the required clean build and packaged-library freshness gate. Installed emulator and served `/apk` hashes match the published artifact. Update installation preserved the signed-in account, its existing balance and first-install timestamp `2026-11-26 23:32:50`.

Home's existing scroll-dependent top fade/blur and bottom edge treatment now live in the shared navigation viewport. Standard and custom headers stay sharp above scrolling content. The floating navigation capsule retains its original blur and animation. Wallet has its selected four-tab user bar from both direct tab and Home `+` entry. INR Earnings retains its selected five-tab host bar through loading and loaded states. See [shared behavior and scope](razorpay-wallet-local.md#shared-navigation-blur--4-december-2026).

The 93-file unit run passed 1,706 checks, with one outdated tutorial scroll-widget finder corrected afterward. The final 18-check shared-navigation/tutorial follow-up passed, completing verification of all 1,707 unit cases. The two preserved unrelated profile/mock test files were excluded. Source analysis, the 421-file content gate and documentation checks passed. Native emulator inspection confirmed Home, Wallet's direct and `+` entry paths, reachable extra bundles, Profile scrolling and History navigation under one header. The bar remains fixed while Wallet/Profile content passes behind the original fade. No checkout, account change, financial mutation or call was initiated. Native host-device and physical calling/background/PiP/iOS acceptance remain pending; no calling or payment backend behavior changed in this presentation work.

### Checkout admission recovery and stronger Wallet cards

The current profile ARM64 APK measures **49,412,404 bytes (49.41 MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `0e55c440254d2a18bf948c8171d17740946b47d4cd4357eedc7fe20a1797f2c1`. Fresh AOT build ID `fa292fd0d86faaf822eabed6392576f8` passed the required clean build and packaged-library freshness gate. Emulator-installed base APK and served `/apk` download match this hash. Update installation retained the signed-in account and first-install timestamp `2026-11-26 23:32:50`.

The checkout admission fix separates the 30-minute checkout lease from payment recovery, releases an unused slot after provider-confirmed dismissal, serializes admission per account and preserves genuine bank-pending/late-capture recovery. Specific localized purchase errors replace the generic response for recognized failures. The additive database migration preserves existing orders, attempts and ledger balances. See [checkout lifecycle, backup and rollback](razorpay-wallet-local.md#abandoned-checkout-recovery-and-wallet-footer--4-december-2026).

Regular bundle cards use 98%/92% white opacity. More bundles follows the first nine plans; the exchange pill and diamond guide follow all packages at the bottom. No SDK, native dependency, ABI or asset was added.

Validation passed 42 focused mobile checks, the final 12 backend wallet checks, source analysis, the 421-file content gate and documentation checks. The wider backend run passed 310 of 311 cases; its stale API operation-count expectation was updated from 92 to the verified 94 routes, and the affected schema/error-response contract check passed on rerun. The final wallet checks also cover resuming an order from an earlier day and counting a newly captured old order in the current recharge budget.

Native emulator verification selected ₹149 and observed Razorpay Checkout opening after a 200 order response. Dismissing Checkout sent the authenticated close request with status 200; the server retained the recoverable order, observed zero payment attempts and released its checkout slot. Exact balance remained **4,955 subunits**, reserved funds stayed zero and recharge credit count remained one. No payment was completed. Native scrolling confirmed stronger regular cards, all extra bundles before the exchange/guide footer and the fixed Wallet navigation. No active call was interrupted. Physical-device Checkout, late provider delivery, calling/background/PiP and iOS acceptance remain pending as previously documented.


### Cancelled payment results and Back navigation

The latest profile ARM64 APK measures **49,426,752 bytes (49.43 MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `aae09f18600fe3c09c22bac19c3a8877ce5541e9f3ed0fa342b3e02a5c2c92b9`. Fresh AOT build ID `fa292fd0e6ed234822eabed6ba33b63d` passed the required clean build and packaged-library freshness gate. The installed base APK and LAN `/apk` download match this hash. Update installation preserved the signed-in user and first-install timestamp `2026-11-26 23:32:50`.

Cancelled/expired unpaid checkout now displays failure in both the payment result and transaction history. Native error/dismissal waits for the close notification before result navigation, with an eight-second network bound. The server preserves genuine bank-pending attempts and accepts exactly one late captured credit. Android Back is enabled; direct-link Retry has a Wallet destination. Localized full/compact failure copy uses an optional compatible response flag. No SDK, ABI, native dependency, schema migration or asset was added for this follow-up.

Validation passed 54 focused mobile checks, 18 payment-result/SDK checks after lint fixes, 13 backend wallet checks and the API schema/error-response contract check. Source analysis, the 421-file content gate and whitespace checks passed. The emulator opened ₹149 and ₹62 Test-mode checkouts, dismissed both without paying, displayed the failure message and returned to Wallet using Retry and Android Back. Exact balance remained 4,955 subunits, reserved funds stayed zero and the historical recharge credit count stayed one. Native History showed Failed for the cancelled and expired unpaid checkouts. No active call was interrupted. Physical-device provider delivery, calling/background/PiP and iOS acceptance remain pending as previously documented.


### Reference payment-failure redesign

The latest profile ARM64 APK measures **49,671,855 bytes (49.67 MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `64b98b0ed435079b0db4548aa26f68f43248ff92360c24c8e0e1834578bc6ce7`. Fresh AOT build ID `fa292fd0fa172b2b22eabed6ef1492fe` passed the clean build and packaged-library freshness gate. Installed base APK and served LAN `/apk` download match this hash. Update installation preserved the signed-in user and first-install timestamp `2026-11-26 23:32:50`.

The failed result follows the owner's new reference with transparent 3D artwork, larger two-line heading, recovery/safety rows and saturated blue actions. The existing Back/Retry paths, confirmed-payment recovery and shared navigation blur remain in use. The reference's automatic-refund timeline is not asserted because refunds remain deferred. [Artwork provenance and final prompt](assets/payment-failure-art.md) record the 246,166-byte runtime WebP and its source outside the APK. No SDK, ABI, native dependency or backend behavior changed.

Validation passed 44 focused mobile checks, then all 30 payment-result/reference checks after the final illustration/arrow adjustment. Source analysis, the 424-file content gate and whitespace checks passed. Coverage includes both cancellation navigation paths, status-specific text, all five locales at enlarged type, reachable scroll actions, and preserved success/pending/history behavior. No active call was interrupted during installation. Physical-phone, iOS and the existing calling/background/PiP acceptance remain pending.


Native acceptance opened the ₹149 Razorpay test checkout and dismissed it without paying. The installed app displayed the new 3D failure hero, two-line heading, status-specific cancellation text, both reassurance rows and the saturated blue actions. The shared root Back header remained singular. Balance stayed at 4,955 subunits, reserved funds at zero and the historical recharge-credit count at one. The order remained recoverable with an expired checkout lease and zero payment attempts.


### Test-bank error recovery and successful-result auto-close

The latest profile ARM64 APK measures **49,678,091 bytes (49.68 MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `c2e718a66a42547764d9a3518c4761447268a57db91c31fc266db8ffd0b411df`. Fresh AOT build ID `fa292fd0fbcb47d322eabed63b084cfe` passed the required clean build and packaged-library freshness gate. Installed base APK and served LAN `/apk` download match this hash. Update installation preserved the signed-in user and first-install timestamp `2026-11-26 23:32:50`. Zero calls were active before installation.

The Android guard handles the observed Razorpay test-bank raw JSON rate-limit document through the SDK failure callback. It leaves live checkout and other bank origins alone. The mobile adapter clears loading, reports Checkout busy, pauses repeated attempts for one minute and requests native dismissal at the ten-minute watchdog deadline. Recovery remains server-owned. This fixes the stranded interface; it does not remove Razorpay's provider-side throttle. No payment SDK version, native dependency, schema or backend payment logic changed.

Successful result pages now return after 500 milliseconds. The congratulations dialog stays until dismissed; automatic return then uses the previous route or Wallet for a direct entry. Timing checks assert presence at 499 milliseconds and return at 500. Covering routes and disposed screens are protected. All 52 focused Flutter tests, three native policy tests, source analysis, the 424-file content gate and whitespace checks passed.

Native acceptance first confirmed the original raw provider error in the installed app. The revised guard was then exercised by locally replacing a separate unpaid test Checkout document with the observed error at its exact Razorpay test-bank path, without submitting another payment. Checkout closed and enabled Wallet cards returned. A normal ₹149 provider test payment also completed during acceptance and credited exactly one new 14,900-subunit journal; that legitimate test credit was preserved. The exact balance is 19,855 subunits, reserved funds zero and historical recharge-credit count two. The final success auto-return was checked using that existing owned successful order, without a new purchase. Physical-phone and iOS error-page acceptance, plus the existing calling/background/PiP acceptance, remain pending.

### Daily spin and app-open recharge promotions — 5 December 2026

The latest profile ARM64 APK measures **49,689,891 bytes (49.69 MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `73b60b1253268620f3cb0362d50ce3679042bc25c98468f3e31369bcf0400b9e`. Fresh AOT build ID `fa292fd09c1cdb5622eabed66470c11a` passed the mandatory clean build and packaged-library freshness gate. Installed base APK and served LAN `/apk` download match this hash. Update installation retained the existing user and first-install timestamp `2026-11-26 23:32:50`; last update is `2026-12-05 00:48:45`. Zero calls were active before installation.

Existing spin/offer designs now use real daily eligibility, persisted rewards, owned recharge quotes, capped discounts and original-order recovery. No asset, SDK, native dependency or ABI was added. Enlarged popup content scrolls safely in all five languages. Home keeps the daily spin entry above the host feed while eligible and hides it after use, as the owner confirmed.

Validation passed 119 focused Flutter tests, then eight offer checks after the final account-state change, source analysis and the 427-file content gate. The backend run passed 321 tests; its optional admin integration suite was exercised separately and passed all 22 tests. All 22 wallet tests passed again after the final additive migrations. OpenAPI/Dart generation, schema contracts, admin typecheck/build, preserved-file hashes and whitespace checks passed.

Native emulator acceptance displayed ₹134.10 for the ₹149 package after a 10% reward. Cancellation and resume retained one provider order. A simulated Razorpay bank Success credited exactly 14,900 subunits once, redeemed one reward and recorded 1,490 paise subsidy. Balance is now **34,755 subunits**, reserved funds zero and historical successful recharge count three. The Home balance updated to approximately 115.85 diamonds; the used spin entry disappeared. No live payment or call was made. Physical-phone/iOS and signed webhook delivery acceptance remain pending; the [wallet runbook](razorpay-wallet-local.md#daily-spinner-and-app-open-recharge-promotions--5-december-2026) records configuration, client-editable defaults and rollback.

### PR #44 review fixes — 5 December 2026

The latest profile ARM64 APK measures **49,692,315 bytes (49.69 MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `ec7420a78a3fb8126b685554e8309b9c0cc947a374ef7e23fcd91c053008abcf`. Fresh AOT build ID `fa292fd029c9d21422eabed677a48e08` passed the clean build and packaged-library freshness gate. Published, installed and LAN `/apk` hashes match. Update installation preserved the signed-in account and original first-install timestamp. No reference/source images were added to the APK; payment SDK, native dependencies, ABI and signing are unchanged.

The [review audit](razorpay-wallet-local.md#pr-44-review-validation--5-december-2026) records confirmed fixes and intentional policies. Verification passed 339 backend tests, 22 configured admin tests, the production admin build, the full mobile gate with 1,795 passing tests and 436 missing-reference parity skips, and 24 Android JVM tests. Native Test Checkout opened, cancelled into the failure screen and retained the existing receipt. Exact balances and reserved funds stayed unchanged. Zero calls were active before updating. Physical paid-call media, iOS Checkout and signed webhook acceptance remain pending.


### MVP pricing and billing update — 5 December 2026

The shared ARM64 profile APK measures **49,695,511 bytes (49.695511 decimal MB)**, below the **50,000,000-byte** limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `af6b08f6b02dbf42cddc5311a679f72f81018a3636f23b6201672f15fb7de308`. Fresh AOT build ID `fa292fd0da53a14c22eabed677784e4e` matches the packaged library. The required clean build helper and separate published-artifact size check both passed. Installed emulator and LAN `/apk` hashes match. First-install time and signed-in session remain unchanged. Native dependencies, ARM64 scope and signing requirements remain intact.

The [MVP runbook](razorpay-wallet-local.md#mvp-verification-and-local-publication) records the updated catalog, separate legacy/new funds, exact call arithmetic, delivered chat blocks, automated checks and remaining physical acceptance. The full mobile gate passed 1,795 tests with 436 missing-reference skips. No physical phone, two-device media, iOS Checkout or live-payment acceptance is claimed.


### Wallet presentation cleanup — 5 December 2026

The latest shared ARM64 profile APK measures **49,691,491 bytes (49.691491 decimal MB)**, below **50,000,000 bytes**. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `c589a006866c43fa5fd9789f087bb49d65ac5ac3ad9d1e614272ec702f6fd0b3`. Fresh AOT build ID `fa292fd0f5239b0422eabed68fca6921` matches the packaged library. The required helper, separate size check, LAN download and installed emulator hash checks passed. Update installation preserved the session and first-install timestamp.

This removes the Wallet approximation marker, funding breakdown rows and inline discounted-recharge resume shortcut. Financial state and recovery are unchanged. The [Wallet verification record](razorpay-wallet-local.md#wallet-presentation-cleanup--5-december-2026) records 43 passing focused tests, analysis, content checks and visual emulator acceptance.

### Package purchase sheet — 6 December 2026

The shared ARM64 profile APK measures **49,853,271 bytes (49.853271 decimal MB)**, below the **50,000,000-byte** limit. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `e0268070cf9ca72aea779994fde703da05675c0d3430c03795186a12bfdc4f9f`. Fresh AOT build ID `fa292fd0eeed95d222eabed6401614a1` matches the packaged library. The required clean helper and separate size gate passed. Installed emulator and LAN `/apk` hashes match. The update preserved the original `2026-11-26 23:32:50` first-install timestamp and signed-in session; no call was active before installation.

The [purchase-sheet record](diamond-purchase-sheet.md) documents the isolated visual changes, confirmation boundary, package-specific benefit metadata, transparent lossless hero asset and 108 passing focused tests. Native dependencies, ARM64 scope and signing requirements remain unchanged. Physical-device payment acceptance remains pending.

### Home offer redesign and flush purchase sheet — 6 December 2026

The latest shared ARM64 profile APK measures **49,988,183 bytes (49.988183 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `4b3f0fe829b8e05acb0482f6d20f502aa626b36cbc4bf9420a4f6b0f85d4ef04`. Fresh AOT build ID `fa292fd0a71a67c822eabed6dbdaab76` matches the packaged library. The clean helper and separate published-artifact size check passed. Installed emulator, published file and LAN `/apk` SHA-256 match.

The first candidate measured 50,002,591 bytes and was rejected without replacing the prior published artifact. The same generated hero was rendered at 480 × 360 from the original PNG and losslessly encoded, reducing that asset from 140,114 to 125,708 bytes. No native library, language, permission or screen was removed. The previous image variants remain in the ignored local artwork history.

Update installation preserved the signed-in account and original first-install timestamp after verifying zero active calls. Native inspection confirmed the new Home popup with real offer values. The [installation record](diamond-purchase-sheet.md#emulator-installation--6-december-2026) describes checks and remaining payment acceptance. The last focused Flutter run passed 45 tests; content checks passed again after asset sizing. Physical-device payment and two-device calling acceptance are not claimed.

### Leaderboard photos and responsive Home header — 6 December 2026

The requested clean ARM64 profile APK measures **49,869,969 bytes (49.869969 decimal MB)**, below the **50,000,000-byte** ceiling. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `68b15a4f33b525f9cdd7ba0662315252e4e4294e4620ac1b20f87bfac24758df`. Packaged Dart AOT build ID `fa292fd0b44f276122eabed690f01de5` matches the fresh output. The published file, LAN `/apk` download and installed emulator APK hashes match. APK: `.local/voice/dilki-voice-dev.apk`; local download: `http://192.168.0.103:8091/apk`.

The first candidate was **52,215,688 bytes** and failed the size gate without replacing the old download. Full-resolution crown/podium artwork, the two gender portraits and dashboard headphones were then encoded as lossless WebP. All five retain identical dimensions and decoded RGBA bytes; no resampling, native library, permission, feature or language removal was used. PNG originals and the comparison report remain in ignored `.local/voice/leaderboard-art-history/` and `.local/voice/leaderboard-art-lossless.json`.

The focused Flutter suite passed **118 tests**, including header reflow at four widths and large text in all five locales, photo transport/reconnect and leaderboard rendering. The isolated backend leaderboard suite passed **8 tests**. Changed source analysis, content checks and the post-conversion portrait preview passed. The update preserved the existing account and first-install timestamp after a zero-active-call check. Native Home displayed the full Shree Ram greeting, own preset portrait and host portrait. No payment or call was initiated. The owner chose to retest the physical phone separately.

### Shared navigation and leaderboard demo earnings — 6 December 2026

The latest clean ARM64 profile APK measures **49,868,337 bytes (49.868337 decimal MB)**, under the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `faba43543822c4bace6a6722ea79e66413c7052319ecd037f0b5d4255923cfbc`. Fresh AOT build ID `fa292fd0aec8646522eabed6fdda8acd` matches the packaged library. The build helper and separate size gate passed. The LAN `/apk` download and emulator-installed base APK match this hash.

Every user and host tab now gets the same blue filled active icon. Inactive tabs retain the translucent frosted circles from the reference. The leaderboard route uses its lavender canvas through the status area without a generic back header. The backend displays clearly labelled local `TEST` demo credits; no production or customer-spending ledger was changed. The [leaderboard runbook](host-leaderboard.md#local-leaderboard-preview-earnings--6-december-2026) records values and eligibility limits.

The focused Flutter suite passed **74 tests**, and the isolated leaderboard backend suite passed **9 tests**. The emulator update preserved its signed-in session and original `2026-11-26 23:32:50` first-install time. The LAN API health check passed; the emulator screenshot confirmed the blue active circle and frosted inactive circles. No call or payment was started. The physical phone was not connected for this retest.

### Fixed host dashboard metric tiles — 6 December 2026

The clean ARM64 profile APK measures **49,868,573 bytes (49.868573 decimal MB)**, below the **50,000,000-byte** cap. Package `in.dilki.mobile.dev`, version `1.0.0`, code `2001`; SHA-256 `6981142963a608c51a454c0fb1c64adbdf1ab68b82b234bb1b6cbe8bfdf86e7e`. Fresh AOT build ID `fa292fd0589e451122eabed64334b25d` matches the packaged library. The required build helper and separate size gate passed.

Host dashboard Today metrics now use equal fixed 88dp tiles. Earnings display whole rupees, and talk time omits seconds; typography and icon dimensions stay unchanged. Focused Dart analysis passed. No APK was installed on the emulator because its active account cannot open the host dashboard. Physical host-device acceptance remains pending.
