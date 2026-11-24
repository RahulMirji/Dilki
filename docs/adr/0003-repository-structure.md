# ADR-0003: One repository with apps, packages, infra, tools and docs

| Field | Value |
|---|---|
| Status | **Proposed.** The owner delegated the decision ("take your decisions carefully") and asked for an industry-standard structure. The team has not reviewed it |
| Date | 2026-11-19 |
| Decision owner | Project owner |
| Client approval | Not required: an internal engineering decision |
| Raised by | The owner, when the backend work started: the repository held a Flutter app and documents, with code mixed into `docs/` |
| Related | `engineering/repo-structure.md` (the layout and rules), `architecture/architecture.md` §4, `planning/ui_implementation_phases.md` UD-3 |

## Context

- The repository held the Flutter app in `apps/mobile` and 11 documents side by side in `docs/`. The design set sat in an untracked nested clone that CI and other developers could not reach.
- The backend, its database stack and the VM that runs it were being written, and they put scripts and Compose files in `docs/infra/`. The owner said that `docs/` must hold documents only.
- The first backend layout (`architecture.md` §4) listed `apps/api` and `apps/worker` as two packages and a pg-boss job runner. The backend plan has since moved to one modular codebase in two processes, on BullMQ.
- The Flutter app was built against a mock API. The owner said the real API must be designed properly and not copy the mock.

## Decision

1. **One repository** (a monorepo) with these top-level folders: `apps/`, `packages/`, `infra/`, `design/`, `docs/`, `tools/`, `.github/`.
2. **One backend package**, `apps/backend`, with two entrypoints (`main.ts` for the api, `worker.ts` for jobs), built into one image. Inside it, one folder per business module, each with `api`, `application`, `domain`, `infrastructure` and `jobs`. A module imports another module only through its `index.ts`, enforced by lint.
3. **The API contract is OpenAPI, generated from the backend code and committed** in `packages/contracts`, with generated clients committed beside it. CI checks that they are current, lints the spec, and fails on changes that break existing clients.
4. **`docs/` holds Markdown and images only.** Documents are grouped by topic and keep their file names. Code that was in `docs/` moves to `infra/`.
5. **The design set is a pinned Git submodule** at `design/`, so CI and every developer see the same frames.
6. **Repository rules are scripts** in `tools/`, called by thin CI workflows and by `make`, so the same check runs on a laptop and in CI.
7. **Conventions:** Conventional Commits with the scopes `mobile`, `backend`, `contracts`, `infra`, `design`, `docs` and `repo`. Branches `main` (production) and `dev` (integration), feature branches from `dev`. Environment variables are prefixed `DILKI_`.

## Rationale

- A small team that changes the app, the API and the contract in one step is better served by one history than by three repositories that must be released in step.
- The api and the worker share every module and the database layer. Two packages would need a third for the shared code, or would duplicate it, and both run from one image.
- Committing the contract turns "did the API change?" into a diff a reviewer can read, and lets the app build without a generator toolchain.
- A check that is a script can be run before pushing, and a workflow that only calls it cannot drift from it.

## Alternatives considered

| Option | Why not chosen |
|---|---|
| Separate repositories for app, backend and contracts | A contract change would need three pull requests in the right order, for a team of four |
| Nx or Turborepo | There are two toolchains (Flutter and Node) and nothing yet to cache between Node packages. `pnpm` workspaces and `make` are enough, and either tool can be added later without moving files |
| `apps/api` and `apps/worker` as two packages | See rationale. One package with two entrypoints can still be split later, because modules only meet through `index.ts` |
| Keep the generated clients out of git | The app would need the generator's toolchain to build, and a reviewer would not see what a change did to the client |
| Use the mock API as the contract | It was built beside the screens, not designed as an API. Its routes are judged one by one when each feature is built |
| Copy the design frames into the repository (about 9 MB) | Duplicates a repository that someone else maintains, and every update becomes a large diff here |
| Leave `docs/infra` as it was | Violates the owner's rule that documents hold no code |

## Consequences and risks

- **New clones need one more command**, `git submodule update --init design`, only to run the design tools. CI and the app build do not need it.
- **The design repository is public**, and the submodule points at it by HTTPS. If it is made private later, CI needs a deploy key.
- **Moving files changes paths.** All 11 moves are pure renames, so `git log --follow` keeps history. Source files that cited a document by path were updated. Documents cite each other by bare file name, which is unchanged.
- **The design clone had uncommitted work** (390 changes, including three new frames and edits to the generator) that is not in the pin. It stayed in the local clone and is not part of this change. The pin lacks `img/logo3.png`, which `export_art.py` needs to redraw the logo.
- **GitHub settings are not in git.** Branch protection, merge methods and secret scanning stay recommendations until the owner applies them (`repo-structure.md` §8).
- **Nothing here moves the backend forward.** The backend folders are planned. The structure only fixes where they go.
