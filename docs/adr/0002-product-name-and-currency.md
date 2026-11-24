# ADR-0002: The product is called Dilki and the currency is called diamonds

| Field | Value |
|---|---|
| Status | **Accepted** (owner decision). The existing code was renamed on 2026-11-20. Open: the design set, the GitHub repository names, and confirming the app ids |
| Date | 2026-11-19 |
| Decision owner | Project owner |
| Client approval | Not recorded |
| Raised by | Backend architecture review, `backend-and-portability.md` §8 (items 1 and 2) |
| Related | `product/glossary.md`, `architecture/backend-and-portability.md`, `adr/memory.md` |

## Context

- **Two product names are in use.** The VM, the infrastructure folder and the backend plan say `dilki`. The Flutter app, its package and bundle ids, the API host names in its environment files, the design set and most documents say Frndu.
- **Two names for the currency are in use.** The Flutter app, the PRD and `architecture.md` §7.1 say diamonds. The backend plan of 4 Nov 2026 says coins.
- **Both names end up in places that are costly to change.** API field names, database columns, store listings and application ids are fixed once users, a published API or a store listing depend on them.

## Decision

1. The product is called **Dilki**. One name, in code, copy, documents, infrastructure and store listings.
2. The currency is called **diamonds**. One word, in the API, the database, code and copy. "Coins" is retired.
3. **Everything uses the new names.** `tools/check-terms.sh` fails when "frndu" appears anywhere except the dated records, the two documents that describe the rename, and the names listed below. It fails when "coins" appears in the new code areas (`apps/backend`, `apps/admin`, `packages`, `infra`, `tools`) or in the app's text files (`apps/mobile/lib/l10n/*.arb`).
4. **The domain is `dilki.in`** (bought; decided 2026-11-20). The API will be at `api.dilki.in` and staging at `api-stg.dilki.in`.
5. **Renaming the existing code was a separate change**, made on 2026-11-20 after the domain was decided. A script did it, so the diff is one mechanical change (see "Consequences").

## Rationale

- One name per concept. Two names for one thing double the cost of every later rename and invite mistakes in field names.
- Diamonds is already the word of the app (734 matches of "diamond" in `apps/mobile/lib`, counting identifiers; 503 as a whole word), the PRD and the REST map. Coins exists in one planning document. Renaming a currency in a published API needs a versioned change. Choosing it before the first endpoint costs nothing.
- The product name is cheapest to change before the first store upload, because an application id cannot be changed once the app is published.

## Alternatives considered

| Option | Why not chosen |
|---|---|
| Keep Frndu | The owner chose Dilki |
| Call the currency coins | The app, PRD and REST map already say diamonds. Renaming those costs more than renaming one planning document |
| Use both names for a while | Doubles the later rename, and an API field would need an alias |

## Consequences and risks

**Size of the rename** (measured on 19 Nov 2026, tracked files, case-insensitive "frndu"):

| Area | What has to change |
|---|---|
| Dart code | 4,256 lines in 455 files (`lib` 3,336, `test` 829, `tool` 91). 3,026 imports of `package:frndu_mobile`. 27 class names that start with `Frndu` (`FrnduButton` is used 192 times). 6 Dart file names |
| App text | `brandName` exists in the ARB files, but the name is also written out in 31 lines of `app_en.arb` and in 27 lines of each of the Hindi, Kannada, Tamil and Telugu files |
| Android | Application id and namespace `app.frndu.mobile` (the dev and staging flavors add `.dev` and `.stg`), the Kotlin folder `app/frndu/mobile`, three app names in `build.gradle.kts`, the colour name `frndu_cream` |
| iOS | `app.frndu.frnduMobile`, the display name |
| Config | `FRNDU_FLAVOR` and `FRNDU_API_BASE_URL` in `env/*.json`, and the hosts `api.frndu.app` and `api-stg.frndu.app` |
| Package | `name: frndu_mobile` in `pubspec.yaml` |
| Documents | 254 lines in 13 files |
| Design set | The name is in the `<title>` of every frame and drawn as visible text in 85 of them. The logo image has no text |

**What the rename needed.** Each item is outside the code:

1. **The design set is regenerated** under the new name by its owner, so the frames the app is checked against match the app. **Still open.** The set lives in its own repository, and 78 of its 512 frames draw the name in a text element. Until then the parity tests compare the app with frames that say Frndu. Measured on 2026-11-20 with the pilot frames: seven of them already failed before the rename (the splash and language sheet, because the app uses a newer logo than the pin), and the rename moved those seven by 0.1 to 0.44 percentage points. No other pilot frame changed.
2. ~~**The domain is chosen**, because the API hosts are in the environment files.~~ **Done: `dilki.in`** (bought on 12 Nov 2026, decided 2026-11-20). The hosts in the environment files now use it.
3. **The application ids are fixed before the first store upload.** `env_setup.md` §1.3 requires this before the first TestFlight or Play upload, planned for about 23 Nov, because an app id cannot be changed after a store release. **The id is `in.dilki.mobile` on both platforms** (with `.dev` and `.stg` on Android): the reverse of the domain `dilki.in`, which is the usual convention. The first version of the rename used `app.dilki.mobile`, the shape of the old id. The owner then replied "all I need is dilki.in", which was read as asking for the id that follows the domain. That change is its own commit, so it is easy to undo. `in` is a Kotlin keyword, so the `package` line of `MainActivity.kt` is written with backticks. That is exactly what `flutter create --org in.dilki` generates. **Confirm the id before the first upload.** This is the nearest deadline.
4. **The GitHub repository is renamed** by its owner. GitHub redirects the old address. **Still open.** The design repository (`frndu-design`) is its own owner's to rename.

**How it was done.** One scripted pull request, so that history shows a single mechanical change: 4,941 replacements in 482 files, 7 file renames, and the package imports of 378 Dart files re-sorted, because `dilki_mobile` sorts differently from `frndu_mobile` and the project enforces `directives_ordering`. It was verified by `flutter analyze` (no issues), a clean regeneration of the localization files, the content gate, and the 843 tests that run without reference images. `tools/check-terms.sh` now checks the whole repository.

**Names that were kept on purpose**, because they are not this repository's to change: the design repository `imtiyazakiwat/frndu-design` (the `design/` submodule URL), the host `frndu-prototype.vercel.app` that serves the design images and that the render tool rewrites by exact URL, and this repository's own address `RahulMirji/Frndu`. Dated records keep the name of their time: `0001-launch-date-and-phase-naming.md`, the earlier entries of `memory.md`, `docs/archive/` and `docs/engineering/handoffs/`.

**Stored data.** The app keeps its session and settings on the device under keys that began with the old name (`frndu.access_token`, `frndu.refresh_token`, `frndu.locale`, `frndu.theme`, the caches). They are `dilki.*` now, and the application id changed too, so an existing development install starts fresh: signed out, with the default language and theme. Nothing is lost for users, because the app has never been published. A rename like this would not be safe after a release. No URL scheme, deep link or platform channel carried the old name.

**Tested and not tested.** Android: debug builds of all three flavors succeeded on 2026-11-20, and the identity was read out of each APK: `in.dilki.mobile.dev` ("Dilki Dev"), `in.dilki.mobile.stg` ("Dilki Stg") and `in.dilki.mobile` ("Dilki"). The compiled `MainActivity` is in package `in.dilki.mobile` and extends `FlutterActivity`. Not tested: a release build and its signing, installing and launching on a device or emulator, and iOS. This Mac has no full Xcode, so the Xcode project file was only checked to be a valid property list. Build the release bundle and the iOS app before the first upload.

**Risk.** If the first store upload happens before item 3 is confirmed, the app is published under an id that is wrong for good.

## Approval record

| Item | Value |
|---|---|
| Decided by (owner) | 2026-11-19, in answer to the open questions of `backend-and-portability.md` §8 |
| Approved by (client) | Not recorded |
| Domain | `dilki.in`, decided 2026-11-20 by the project owner |
| Application ids | `in.dilki.mobile`, following the domain. Read from the owner's reply "all I need is dilki.in". Not yet confirmed in so many words |
