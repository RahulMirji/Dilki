# Dilki: repository structure

| Field | Value |
|---|---|
| Status | v0.1, 19 Nov 2026. **Proposed.** The owner delegated the layout and asked for the industry-standard shape. The team has not reviewed it. Change anything here in a PR |
| Purpose | Say what lives where, which rules keep it that way, and which of these folders exist today. The reasons and the rejected options are in `adr/0003-repository-structure.md` |
| Scope | This repository (`RahulMirji/Frndu`, to be renamed). The design set is a separate repository that this one pins (section 6) |
| Related | `CONTRIBUTING.md` (how to work), `architecture/backend-and-portability.md` (the backend rules), `adr/0002-product-name-and-currency.md` |

---

## 1. The layout

"Exists" means it is in the repository today. "Planned" means nothing is there yet.

```text
apps/
  mobile/          Flutter app for Android and iOS                      exists
  backend/         NestJS: the api and the worker, one package          planned
  admin/           React back-office panel                              planned
  web/             Public Next.js landing page, legal, support/contact    exists
packages/
  contracts/       The API contract (OpenAPI) and generated clients     planned
infra/
  local/           The local VM definition (Lima)                       exists
  stack/           Compose stack: PostgreSQL, Valkey, config, env template   exists
  scripts/         deploy.sh, db.sh and what they share                 exists
design/            The design set (SVG frames): a Git submodule         exists
docs/              Markdown and images only                             exists
tools/             Scripts that check this repository                   exists
.github/           CI workflows, CODEOWNERS, PR template, Dependabot    exists
```

At the root: `README.md`, `CONTRIBUTING.md`, `SECURITY.md`, `Makefile` (`make help`), `.editorconfig`, `.gitattributes`, `.gitignore`, `.shellcheckrc`, `.gitmodules`.

`apps/` holds things that are deployed or shipped. `packages/` holds code that two apps share. `infra/` holds what runs them. `tools/` holds scripts that act on the repository itself. `docs/` holds prose. A folder that does not fit one of these five does not get created at the root: add it here first.

## 2. Rules

1. **`docs/` holds Markdown and images only.** No scripts, no code, no data files. `tools/check-docs.sh` fails the build otherwise. A document may contain code blocks; a file of code does not belong in `docs/`.
2. **Documents cite each other by file name** (`architecture.md`, `tasks.md`), and every Markdown file name in `docs/` is unique, so a bare name always finds one file. The check enforces it. Use a path only where two files could be confused.
3. **No secrets in git.** Real values live in files that `.gitignore` excludes (`infra/stack/env/local.env`). What is committed is a template with the same names and no values (`local.env.example`). CI scans the full history with gitleaks.
4. **Configuration comes from the environment.** No host name, address or path in code (`backend-and-portability.md` §2).
5. **Generated files are committed only when listed here, and the aim is that CI proves each one is current.** Today: the Flutter localization output (`lib/l10n/app_localizations*.dart`), which the `mobile` workflow regenerates and compares, and the icon data (`lucide_data.g.dart`), which needs Python 3.12 and the design set and is not checked yet. Planned: `openapi.yaml` and the generated clients. Never edit a generated file by hand.
6. **One name per concept.** The product is Dilki and the currency is diamonds (`product/glossary.md`). The build fails on the old product name anywhere except the dated records and a few external names, and on "coins" in the new code areas and the app text. The list is in `tools/check-terms.sh`.
7. **Scripts find their files relative to themselves**, so they run from any directory, and they pass ShellCheck.
8. **A change that touches two areas says so in its PR**, and the PR title carries the scope (`CONTRIBUTING.md`).

## 3. The backend (planned)

One package, `apps/backend`, built into one image. It has two entrypoints that start different processes from that image: `main.ts` (the HTTP and WebSocket api) and `worker.ts` (queue jobs). They share every module and the database layer, which is why they are not two packages.

```text
apps/backend/
  src/
    main.ts, worker.ts      the two entrypoints
    platform/               configuration, logging, health, error format, OpenAPI setup, database client
    modules/
      <name>/               one folder per business area, for example auth, users, calls, ledger
        api/                controllers and request/response shapes: the HTTP surface only
        application/        the use cases: the rules of the feature
        domain/             entities, value objects, errors. No framework imports
        infrastructure/     repositories (SQL), adapters for outside services
        jobs/               queue processors that belong to this module
        index.ts            what other modules may use
  prisma/                   schema and migrations (plain SQL files)
  test/                     integration tests against a real PostgreSQL
```

Dependencies point one way:

- `api` calls `application`. `application` calls `domain` and the interfaces that `infrastructure` implements. `domain` imports nothing from NestJS or Prisma.
- **A module imports another module only through its `index.ts`.** A lint rule enforces it, added with the scaffold. This keeps one module from reaching into another's tables, and it is what would let a module move to its own service later without a rewrite.
- Each table is owned by one module. Other modules ask that module; they do not query its tables.

## 4. The contract (planned)

```text
packages/contracts/
  openapi.yaml       the contract, generated from apps/backend and committed
  .spectral.yaml     lint rules: names, error format, pagination, idempotency
  clients/dart/      generated client used by apps/mobile
  clients/typescript/ generated client used by apps/admin
```

The contract is written in the backend code and generated, so there is one source. It is committed so that every PR shows the change to the API as a diff. CI then:

1. regenerates the file and the clients and fails if the committed copies differ (freshness);
2. lints the spec with Spectral against the API guidelines;
3. compares the spec with `main` and fails on a change that breaks existing clients (oasdiff), unless the PR is labelled as a version bump.

The Flutter mock API in `apps/mobile/tool/mock_api` is **not** the contract. It shows what each screen needs and is deleted when nothing uses it (`backend-and-portability.md` §9).

## 5. Documents

| Folder | What goes there | Notes |
|---|---|---|
| `docs/product/` | What the product is: `PRD.md`, `design.md`, `glossary.md` | The PRD is the source for behavior |
| `docs/architecture/` | How it is built: `architecture.md`, `backend-and-portability.md` | The newer file wins where they differ |
| `docs/engineering/` | How to work: `env_setup.md`, this file, `handoffs/` | Handoffs are dated snapshots. They are not updated |
| `docs/planning/` | Plans and costs: `tasks.md`, `launch_phase.md`, `ui_implementation_phases.md`, `infra_cost_plan.md` | |
| `docs/infra/` | Runbooks for `infra/`, numbered in reading order | Code stays in `infra/` |
| `docs/adr/` | Decision records, `0001-…`, and the decision log `memory.md` | A decision that changes gets a new record. History is not edited |
| `docs/archive/` | Full originals that the compact files replaced | Read only |

Every document starts with a header table (Status, Purpose, Related). A decision made by the owner is marked **Owner decision**; a proposal nobody has approved is marked **Proposed** (`adr/memory.md`).

## 6. The design set

`design/` is a Git submodule of the design repository, pinned to one commit, so every developer and CI see the same frames. The frames are in `design/design/`.

- Fetch it: `git submodule update --init design` (or clone with `--recurse-submodules`). If you already have a folder named `design/` that git does not track, for example a design clone you moved there, move it away first or the fetch fails.
- Move the pin: `git -C design fetch && git -C design checkout <commit>`, then `git add design` and commit it with `chore(design): move the pin to <commit>`. Say in the PR why the frames changed.
- Do not edit design files from this repository. Change them in the design repository, then move the pin.
- CI does not fetch the submodule. Only the parity tools need it (`apps/mobile/test/parity/README.md`).

## 7. What CI checks

| Workflow, job | Runs | Protects |
|---|---|---|
| `checks`, `docs` | `make check-docs check-terms` | Rules 1, 2 and 6; links and anchors between documents |
| `checks`, `scripts` | `make check-shell`, and `tools/check-compose.sh --require` (it fails when Docker is missing, where `make check-compose` skips) | Rule 7; the Compose files still parse |
| `checks`, `workflows` | `make check-workflows` | The workflow files themselves |
| `checks`, `secrets` | `make check-secrets` | Rule 3, over the whole history |
| `mobile` (only when `apps/mobile` changes) | pub get with the lock file enforced, localization freshness, analyze, content gate, tests | The app |

The jobs are thin: each calls a `make` target, so the same command runs on a laptop. `make check` runs the first four groups. Tools are installed at pinned versions with checked hashes (`tools/install-ci-tools.sh`). Actions are pinned to a commit.

## 8. GitHub settings

Settings are not in git, so nothing here is applied. Read on 19 Nov 2026 with the API: all three merge methods are allowed, merged branches are not deleted, `main` and `dev` have no protection, and the Actions token is read-only by default (good).

Recommended, for the repository owner:

- Branch protection on `main` and `dev`: pull request required, the checks above required, no force pushes. Require the four `checks` jobs. Leave `mobile` out of the required list while it runs only for some changes, or a pull request that does not touch the app would wait for it forever.
- Merge: squash for feature branches into `dev`. Merge commit for `dev` into `main`, so the two branches keep a shared history. Turn off rebase merge. Delete branches after merge.
- Turn on Dependabot alerts and security updates. `.github/dependabot.yml` already asks for version updates.
- Turn on secret scanning with push protection if the plan includes it. The API showed no such feature for this repository today, so the gitleaks job is the only scan.
- Require actions to be pinned to a commit (the workflows already are).
