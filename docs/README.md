# Dilki documentation

Prose and images only. Code lives in `apps/`, `packages/`, `infra/` and `tools/`; the rule and its check are in [`repo-structure.md`](./engineering/repo-structure.md). Files are cited by bare name, and every file name here is unique.

## Start here

| If you are | Read first | Then |
|---|---|---|
| New to the project | [`PRD.md`](./product/PRD.md) §1 to §3, then [`glossary.md`](./product/glossary.md) | [`repo-structure.md`](./engineering/repo-structure.md) |
| Working on the app | [`handoff.md`](./engineering/handoffs/handoff.md), then the [app README](../apps/mobile/README.md) | [`ui_implementation_phases.md`](./planning/ui_implementation_phases.md) |
| Building the backend | [`backend-and-portability.md`](./architecture/backend-and-portability.md) | [API guidelines](./engineering/api-guidelines.md) and [endpoint file index](./engineering/api-endpoint-files.md) |
| Running the local VM and database | [`01-local-vm.md`](./infra/01-local-vm.md) | [`02-base-stack.md`](./infra/02-base-stack.md) |
| Planning or reviewing scope | [`launch_phase.md`](./planning/launch_phase.md) | [`tasks.md`](./planning/tasks.md) |
| Completing non-payout mobile API flows | [`non-payout-api-completion-plan.md`](./planning/non-payout-api-completion-plan.md) | [`account-deletion.md`](./engineering/account-deletion.md) |
| Tracking first-release implementation | [`launch-pending-features.md`](./planning/launch-pending-features.md) | [`handoff.md`](./engineering/handoffs/handoff.md) |
| Planning user wallet payments | [`razorpay-wallet-integration-plan.md`](./planning/razorpay-wallet-integration-plan.md) | [`wallet-commercial-questionnaire.md`](./planning/wallet-commercial-questionnaire.md) |
| Testing host payouts, financial KYC and withdrawal OTP | [`test-payouts-kyc.md`](./engineering/test-payouts-kyc.md) | [`razorpayx-payouts-kyc-plan.md`](./planning/razorpayx-payouts-kyc-plan.md) |
| Phone/OTP layout, supplied artwork and keyboard collapse | [`phone-login-redesign.md`](./engineering/phone-login-redesign.md) | [`mobile-size-budget.md`](./engineering/mobile-size-budget.md) |
| Launcher icons and native launch branding | [`native-app-branding.md`](./engineering/native-app-branding.md) | [`mobile-size-budget.md`](./engineering/mobile-size-budget.md) |
| Building paid wallet calls and chat | [`paid-wallet-feature-plan.md`](./planning/paid-wallet-feature-plan.md) | [`development-wallet-economics.md`](./planning/development-wallet-economics.md) |
| Testing the local paid wallet | [`razorpay-wallet-local.md`](./engineering/razorpay-wallet-local.md) | [`mobile-size-budget.md`](./engineering/mobile-size-budget.md) |
| Reviewing package purchase confirmation | [`diamond-purchase-sheet.md`](./engineering/diamond-purchase-sheet.md) | [`razorpay-wallet-local.md`](./engineering/razorpay-wallet-local.md) |
| Implementing host earnings leaderboard | [`host-leaderboard.md`](./engineering/host-leaderboard.md) | [`razorpay-wallet-local.md`](./engineering/razorpay-wallet-local.md) |
| Choosing development usage and host rates | [`development-wallet-economics.md`](./planning/development-wallet-economics.md) | [`wallet-commercial-questionnaire.md`](./planning/wallet-commercial-questionnaire.md) |
| Fixing security, safety and launch-blocking issues | [`security-audit-2026-12.md`](./engineering/security-audit-2026-12.md) | [`SECURITY.md`](../SECURITY.md) |
| Updating the working MVP diamond pricing and billing | [`diamond-wallet-mvp-update-plan.md`](./planning/diamond-wallet-mvp-update-plan.md) | [`development-wallet-economics.md`](./planning/development-wallet-economics.md) |

## What is where

| Folder | Holds | Files |
|---|---|---|
| [`product/`](./product/) | What the product is | `PRD.md`, `design.md`, `glossary.md` |
| [`architecture/`](./architecture/) | How it is built | `architecture.md` (Oct, GCP era, partly replaced), `backend-and-portability.md` (Nov, newer) |
| [`engineering/`](./engineering/) | How to work | `repo-structure.md`, `api-guidelines.md`, `api-endpoint-files.md`, `env_setup.md`, `handoffs/` |
| [`planning/`](./planning/) | Plans, costs and open work | `launch-pending-features.md`, `tasks.md`, `launch_phase.md`, `ui_implementation_phases.md`, `infra_cost_plan.md` |
| [`infra/`](./infra/) | Runbooks for the code in `infra/` | `01-local-vm.md`, `02-base-stack.md` |
| [`adr/`](./adr/) | Decisions and why | `0001-…`, `0002-…`, `0003-…`, and the log `memory.md` |
| [`archive/`](./archive/) | Full originals that the compact files replaced | `PRD.full.md`, `design.full.md` |

## Writing a document

- Start with a header table: Status, Purpose, Related. Say what is **Proposed** and what is an **Owner decision**.
- Use the words in [`glossary.md`](./product/glossary.md): Dilki, diamonds, host.
- A decision gets an ADR in `adr/`, numbered in order. If a decision changes, write a new record and mark the old one superseded. Do not edit history.
- Say what was run and what was not. "Tested" means someone ran it, and the document says when.
- Put commands in code blocks. Do not put code files here.
- Check before you push: `make check-docs` runs the folder rule, the unique-name rule and the link check.
