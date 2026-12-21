# Contributing

How to work in this repository. For what lives where, read [`docs/engineering/repo-structure.md`](docs/engineering/repo-structure.md).

## Set up

```bash
git clone --recurse-submodules https://github.com/RahulMirji/Frndu.git
cd Frndu
make doctor
```

`make doctor` lists what you have and what is missing. What each kind of work needs:

| Work | Needs |
|---|---|
| Everything | `git`, `make` |
| `make check` | `shellcheck`, `lychee`, `actionlint`, `gitleaks` (`brew install shellcheck lychee actionlint gitleaks`) |
| The app | Flutter 3.44.4 (pinned in `apps/mobile/.fvmrc`). Node 18 or later (tested on 22) and Chrome for the design tools |
| The local VM | Lima (`brew install lima`), see [`docs/infra/01-local-vm.md`](docs/infra/01-local-vm.md) |

## Branches

- `main` is production. `dev` is where work is integrated.
- Work on a branch from `dev`, named `type/short-name`: `feat/`, `fix/`, `chore/`, `docs/`, `refactor/`, `test/`.
- Open the pull request into `dev`. A release is a pull request from `dev` into `main`.
- Do not force-push a branch that someone else may have pulled.

## Commits and pull request titles

[Conventional Commits](https://www.conventionalcommits.org): `type(scope): summary`, in the imperative, under about 72 characters.

| Part | Values |
|---|---|
| Type | `feat`, `fix`, `docs`, `refactor`, `test`, `perf`, `chore` |
| Scope | `mobile`, `web`, `backend`, `contracts`, `infra`, `design`, `docs`, `repo` |

Examples: `feat(mobile): add the language sheet`, `fix(backend): reject a replayed webhook`, `chore(repo): add a root .gitignore`.

The pull request title follows the same form, because a squash merge uses it as the commit message. Use `type(scope)!:` and say why in the body for a change that breaks an API or a stored format.

## Before you open a pull request

1. `make check` passes.
2. If you changed the app: `make mobile-check`.
3. Documents that your change makes wrong are fixed in the same pull request.
4. One concern per pull request. A move and an edit of the same file are two commits.
5. Fill in the pull request template. Say what you ran and what you did not.

## What the checks enforce

| Rule | Check |
|---|---|
| `docs/` holds Markdown and images only, file names are unique, links resolve | `make check-docs` |
| The retired product and currency names stay out of the code and the text (`docs/product/glossary.md`) | `make check-terms` |
| Shell scripts pass ShellCheck, and the Compose files parse | `make check-shell`, `make check-compose` |
| Workflow files are valid | `make check-workflows` |
| No secrets in the history | `make check-secrets` |

## CI routing

Backend, admin and mobile build/test workflows run only for their code and build inputs, on pull requests and pushes to `dev`/`main`. Markdown-only changes skip those expensive workflows. Backend also watches contracts, shared preset media and bundled avatar copies; admin watches the Flutter fonts/logo it imports. Shared Node manifests, lockfile and runtime configuration run backend and admin checks. A workflow change validates its own pipeline.

Lightweight repository documentation/vocabulary, shell/Compose, workflow-lint and secret checks remain enabled on every pull request and integrated push. They protect shared repository rules without building the applications. A relevant mobile push runs the full Flutter suite; pull requests retain feature-based test selection. Before enabling branch protection, account for [required checks skipped by path filters](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/collaborating-on-repositories-with-code-quality-features/troubleshooting-required-status-checks).

## Where does it go

| You are adding | It goes in |
|---|---|
| A document | `docs/<topic>/`, see [`docs/README.md`](docs/README.md) |
| A decision | A new record in `docs/adr/`, numbered in order |
| A script that runs on a server | `infra/scripts/` |
| A check on this repository | `tools/`, called from `make` and from a workflow |
| A secret or a password | Nowhere in git. Use an env file that `.gitignore` excludes, and add a `.example` template |
| A generated file | Do not edit it. Change the source and regenerate |

## Reviews

[`.github/CODEOWNERS`](.github/CODEOWNERS) lists who reviews which folder. Keep a pull request small enough to review in one sitting. If a pull request moves files, say so at the top, so reviewers read it differently.

Report a security problem as described in [`SECURITY.md`](SECURITY.md), not in a public issue.
