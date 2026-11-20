# ADR-0002: The product is called Dilki and the currency is called diamonds

| Field | Value |
|---|---|
| Status | **Accepted** (owner decision). The rename of existing code has **not started** |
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
3. **New code uses the new names from now on.** `tools/check-terms.sh` fails when "frndu" or "coins" appears in the new code areas (`apps/backend`, `apps/admin`, `packages`, `infra`, `tools`), and when "coins" appears in the app's text files (`apps/mobile/lib/l10n/*.arb`). It also reports how much "frndu" is left in the older areas.
4. **The domain is `dilki.in`** (bought; decided 2026-11-20). The API will be at `api.dilki.in` and staging at `api-stg.dilki.in`.
5. **Renaming the existing code is a separate change**, not part of this decision. It waits for the conditions in "Consequences".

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

**What the rename waits for.** Each item is outside the code:

1. **The design set is regenerated** under the new name by its owner, so the frames the app is checked against match the app. The set lives in its own repository.
2. ~~**The domain is chosen**, because the API hosts are in the environment files.~~ **Done: `dilki.in`** (2026-11-20). The hosts in the environment files move to it in the rename change.
3. **The application ids are fixed before the first store upload.** `env_setup.md` §1.3 already requires this before the first TestFlight or Play upload, planned for about 23 Nov, because an app id cannot be changed after a store release. This is the nearest deadline.
4. **The GitHub repository is renamed** by its owner. GitHub redirects the old address.

**How it will be done.** One scripted pull request, so that history shows a single mechanical change. It is verified by `flutter analyze`, the test suite, the content gate and `tools/check-terms.sh` in strict mode over the whole repository. It does not mix in other changes.

**Risk.** If the first store upload happens before item 3 is settled, the app is published under an id that is wrong for good. Item 3 is the date to watch.

## Approval record

| Item | Value |
|---|---|
| Decided by (owner) | 2026-11-19, in answer to the open questions of `backend-and-portability.md` §8 |
| Approved by (client) | Not recorded |
| Domain | `dilki.in`, decided 2026-11-20 by the project owner |
| Application ids | Not decided. They are fixed in the rename change, before the first store upload |
