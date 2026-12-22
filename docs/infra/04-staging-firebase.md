# Staging Firebase and Android internal release

## Project and isolation

The owner authorized creating the staging project through the existing gcloud login. The new Firebase/Google Cloud project is [Dilki Staging](https://console.firebase.google.com/project/dilki-staging/overview), project ID `dilki-staging`, project number `1067436704959`. Its Android application is `in.dilki.mobile.stg`, Firebase app ID `1:1067436704959:android:65c52a1425ff2e02e2f20a`.

Billing is disabled. Firebase management and FCM APIs are enabled; Google Vision and paid services are not part of this setup. The previous `dilki-development` project and the local `in.dilki.mobile.dev` application remain available. No production project or production Play package was created or uploaded.

The staging `google-services.json` is saved in the git-ignored `apps/mobile/android/app/src/staging/` directory in both workspaces. It is excluded from commits and is distinct from the developer client configuration. Server credentials remain outside the repository and the AAB. Firebase recommends [separate projects per environment](https://firebase.google.com/docs/projects/dev-workflows/general-best-practices).

## Runtime configuration

The existing TEST VPS now uses `FIREBASE_PROJECT_ID=dilki-staging` and `FCM_ANDROID_PACKAGE=in.dilki.mobile.stg`. Its backend still uses `APP_ENV=test`; the Firebase project name does not change the server's admission or financial boundary. The database, users and sessions were not copied from the Mac.

A dedicated `dilki-stg-push` service account has only `roles/firebasecloudmessaging.admin` on the staging project. Its protected JSON credential is mounted read-only into the worker through `GOOGLE_APPLICATION_CREDENTIALS`. The previous server configuration and credentials are retained privately for rollback. The staging provider check passed with `validate_only=true`, including the staging package restriction. No notification was delivered by that check, and it does not establish physical-device delivery.

The [staging defines](../../apps/mobile/env/staging.json) select the HTTPS test API and explicitly enable voice, background calling and push. Dart and native Android capability gates now admit `dev` and `staging`; production and unknown flavors remain disabled. Individual feature switches and Android platform checks still apply. The application label is **Dilki Staging**. No account admission, presence ownership, camera consent or production backend guard was removed.

## Signed AAB

The signed release bundle is `/Users/apple/.local/share/dilki/releases/staging-1/dilki-staging-1.0.0-1.aab`, version `1.0.0`, version code `1`, package `in.dilki.mobile.stg`. It was built with the existing upload key through the release signing guard:

```sh
flutter build appbundle --release --flavor staging \
  --dart-define-from-file=env/staging.json \
  --build-number=1 --build-name=1.0.0 \
  --split-debug-info=/Users/apple/.local/share/dilki/releases/staging-1/symbols
```

The upload file is **110,044,480 bytes**. This is a multi-ABI AAB with bundle metadata, not a device APK download. Bundletool 1.18.3 estimates **33,619,713 bytes** for the recorded ARM64, Android 35, English, 420-dpi device specification. Actual Google Play download size remains pending upload. The shared 50,000,000-byte APK ceiling was not changed, and the previous shared APK was not replaced.

The release directory retains build logs, symbols, the signed manifest, derived device APKs and verification metadata. The bundle SHA-256 is `c8cf9499b8ab881eda55732aa53bd7fc380243dcc83f6702ea5fd5f9df84b8b5`. Bundletool validation, upload-signature validation and manifest checks passed for the staging package and enabled FCM service. The compiled Firebase resources were checked against the staging project and application ID. Native alignment checks and derived APK signature checks are recorded alongside the artifact.

The first Flutter build failed its final symbol check because the SDK command-line-tools symlink resolved to Homebrew's separate SDK directory, which had no build tools. An unmodified physical copy of the same tools version was placed inside the actual Android SDK and its `latest` link updated. The previous link is recorded for rollback and the Homebrew installation is unchanged. The unmodified analyzer then found the real symbol metadata, and `flutter build appbundle` completed successfully. No Flutter validation or signing check was bypassed.

The full Flutter suite passes 2,075 tests with the same 436 missing-reference visual skips. All 25 Android policy tests pass through `testStagingDebugUnitTest`; Flutter analysis, content checks and the focused production/staging capability tests also pass. All 18 bundled 64-bit native libraries meet 16 KB ELF load alignment, and the four derived device APKs pass signature and 16 KB ZIP alignment checks.

## Remaining internal-test handoff

Create a separate **Dilki Staging** app in Play Console and use its **Internal testing** track for this package. Add the developer team's Google account email addresses, upload this AAB, and distribute the resulting tester opt-in link. The first upload fixes the Play package identity. See [Google Play internal testing](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en).

The test API's public application routes still return HTTP 503. Explicit tester access must be configured before opening them; App Check is not implemented on the client yet. Photo moderation is also deferred while Vision billing is disabled. Do not replace it with automatic upload approval. These gates do not prevent preparing the Play release, but they prevent claiming that end-to-end account/call testing is already available.

No Android phone was connected during this handoff. A temporary read-only emulator accepted installation of the signed AAB-derived staging APKs and its launch command returned success, but stable startup could not be verified after local disk exhaustion stalled guest commands. The temporary emulator was stopped without saving the existing AVD state, its temporary storage was released, and this task's incomplete debug compilation was removed. Native tests passed on retry after space recovered. No app data was wiped and the signed AAB hash remains unchanged.

Installation, notification permission, foreground/background/locked-screen incoming calls, chat notification taps, media transport and real test-payment completion still need acceptance on the Play-installed build. The final production package `in.dilki.mobile` needs a separate Firebase configuration and its own internal release candidate before public launch.
