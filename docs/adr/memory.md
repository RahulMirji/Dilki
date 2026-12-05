# Frndu: architecture and decision log

| Field | Value |
|---|---|
| Status | Draft v0.1, created 2026-10-09 |
| Purpose | A short, dated record of decisions and the reasons for them, so the reasoning does not live only in table cells or chat. Open work is tracked in `tasks.md`, not here |
| Rules | Only decisions that were actually made or stated by the owner are recorded. A decision made by the owner is marked **Owner decision**. A documentation proposal that nobody has approved is marked **Proposed**. Nothing here means a service was bought, registered or deployed |
| Related | `adr/0001-launch-date-and-phase-naming.md`, `adr/0002-product-name-and-currency.md`, `adr/0003-repository-structure.md`, `launch_phase.md`, `architecture.md`, `env_setup.md`, `PRD.md`, `tasks.md` |

## Current state (2026-10-09)

- The project is in the documentation and planning phase. The local environment is not set up. No cloud project, paid plan, SMS registration or deployment exists.
- Stack in the documents: Flutter client, NestJS API on Cloud Run, Cloud SQL (PostgreSQL 16), Upstash Redis, GCS and Cloudflare R2 for storage, LiveKit Cloud for calls, Cloudflare at the edge. Agora, Supabase and AWS appear only as alternatives that were not selected.
- Branch `dev` holds the documentation changes made for PR #3 review findings. They are uncommitted in the working tree and not pushed.

## Decisions

Format: date, decision, status, reason, where it is written.

### 2026-10-09: Launch date and phase names
- **Decision:** Proposed public launch date is December 27, 2026 (a Sunday) on both stores. It is **Proposed, not Locked**, until the client signs off (`tasks.md` T-01). Phases are named Launch (Tier A, 51 screens), Retain (Tier B, 9) and Grow (Tier C, 16). Proposed windows: Oct 7 – Dec 27, Dec 28 – Mar 31, Apr 1 – Jun 30.
- **Status:** Owner decision on the target date and names; client approval not recorded. Milestones and buffer are proposed, not approved.
- **Reason:** The earlier "Locked" status and "before 2027-01-01" wording had no recorded sign-off. "Q1/Q2/Q3" collided with calendar quarters. "Public launch" is now defined in `launch_phase.md` §1.1.
- **Rejected:** keeping Q1/Q2/Q3; P1/P2/P3 (less descriptive); "before 2027-01-01".
- **Written in:** `adr/0001-launch-date-and-phase-naming.md`, `launch_phase.md` §1, `PRD.md` header, §4, §12.

### 2026-10-09: OTP
- **Decision:** Development uses Firebase Phone Auth (Auth Emulator and test numbers). Production uses server-managed OTP through an Indian SMS provider on the DLT system. The provider is not selected. DLT registration is planned to start Oct 9 and is **Not Started** until someone initiates it.
- **Status:** Owner decision on direction. Provider selection and registration pending (`tasks.md` T-04, T-05).
- **Reason:** Google lists India SMS at $0.07 per message (Identity Platform pricing, read 2026-10-09). The owner's planning estimate for an Indian provider is about ₹0.15 per SMS, which is not a contracted price. Secondary sources show ₹0.10–0.45.
- **Rejected:** Firebase Phone Auth in production on cost grounds.
- **Open:** the PRD's distinct "banned number" error versus enumeration protection (T-11).
- **Written in:** `architecture.md` §9.1–9.1.3, `launch_phase.md` §2.7, `PRD.md` Screen 02 and §16.2 D8.

### 2026-10-09: LiveKit plan
- **Decision:** A paid LiveKit Cloud plan (Ship, about $50 per month) is an approved **planned** expense. It has not been purchased. The hidden moderator counts as a billed connection. The earlier ₹8–10K self-hosting trigger is removed. Reassess by plan limits and margin per call-minute.
- **Status:** Owner decision (planned expense). Purchase pending (T-07).
- **Reason:** The free tier (Build) allows 100 concurrent connections; Ship allows 1,000; a video call with a moderator uses 3 connections. The 500-call six-month target exceeds Ship's cap, so a higher plan is a later decision. Facts read from LiveKit's pricing page on 2026-10-09 and must be re-checked at purchase.
- **Written in:** `architecture.md` §12.2–12.3, `launch_phase.md` §2.12.

### 2026-10-09: Google Cloud credit
- **Decision:** Plan to activate the Google Cloud free-trial credit (about $300, about 90 days) on Nov 23, subject to eligibility. The owner verifies Google's upgrade and credit-retention policy (T-08). The documents make no claim about credit after an upgrade.
- **Status:** Owner decision (planned). Not activated.
- **Reason:** The earlier text delayed the upgrade to avoid suspension and implied that credit survives an upgrade. That was not verified.
- **Written in:** `env_setup.md` §2, `architecture.md` §17.1.

### 2026-10-09: CI/CD and deployment security (documentation only)
- **Decision:** `dev` branch deploys to the non-production environment, `main` to production. Separate Workload Identity pool and provider per project; trust conditions on repository and branch or environment; separate deploy accounts `sa-deploy-stg` and `sa-deploy-prod` with least-privilege roles; GitHub Environments with required reviewers; branch protection; CODEOWNERS; actions pinned by SHA.
- **Status:** Planned. Nothing is configured (T-10). The environment is called "staging" in the documents; the owner calls it the "development environment". Naming to be confirmed (T-12).
- **Reason:** The earlier trust condition accepted any workflow in the repository.
- **Written in:** `architecture.md` §16.1, `env_setup.md` §5.2.

### 2026-10-09: Local object storage
- **Decision:** MinIO is not used. `fake-gcs-server` is **proposed** for all local buckets, pending verification (T-06). Images are to be pinned by digest. Digests are placeholders (`<PIN_AT_SETUP>`) until the images are pulled on a real machine.
- **Status:** Proposed.
- **Reason:** On 2026-10-09 Docker Hub returned HTTP 404 for `minio/minio` and `minio/mc`, and the GitHub repository is archived. Garage, SeaweedFS and RustFS were considered as S3-compatible options and were not individually verified.
- **Written in:** `env_setup.md` §4.1, §4.1.1.

### 2026-10-09: Moderation service settings
- **Decision (proposed):** Instance-based billing (no CPU throttling), a 3600-second request timeout, a concurrency value taken from spike 1, minimum 0 instances with pre-warm when a call starts ringing. Webhook handlers ignore `mod-*` participant events.
- **Status:** Proposed. Nothing deployed (T-35).
- **Written in:** `architecture.md` §9.8.1, `env_setup.md` §5.3.

### 2026-10-09: Edge routing facts
- **Decision:** None yet. Recorded that Cloud Run domain mapping is Preview, "not recommended for production" and not available in `asia-south1` (Google documentation read 2026-10-09). The routing choice is open (T-17).
- **Written in:** `architecture.md` §6, `env_setup.md` §5.4.

### 2026-10-09: PRD provenance and scope notes
- **Decision:** `PRD.md` states that PR #3 introduced it because the PRD on `main` was an empty file; "no requirement removed" is relative to `archive/PRD.full.md`. Phase-note rows added for Screens 11A, 30, 33, 51, 59, 65.
- **Written in:** `PRD.md` §5, §12.

### 2026-10-09: UI work split for three designers
- **Decision:** The 51 Launch screens are divided into three journeys of 17, one per designer (Imtiyaz: onboarding and host side; Girish: discovery, calls, chat, recharge; Abid: wallet and payouts, safety, settings, system). Six new screens are **proposed** (00 App Shell, 00.1 Side Drawer, 01.1 Language Sheet, 06.1 Under-18 Blocked, 34.1 Re-authentication Sheet, 40.1 Edit Profile), giving 19 each. User bottom bar has 4 tabs (Explore 13, Messages 27, Wallet 30, Profile 40). A left side drawer opens from the avatar on the Home Feed.
- **Status:** Split and tab/drawer structure follow the owner's request. The new screens, the layout constants and the drawer width are **Proposed** (T-38). The owner asked for a 25% drawer; the brief uses a 75% panel with a 25% scrim and flags why (97 px is too narrow for labels).
- **Written in:** `design_tasks/` (shared file and three briefs). GitHub issues #4 to #7 hold the backlog entries.

### 2026-11-19: Product name and currency
- **Decision:** The product is called Dilki. The currency is called diamonds. "Coins" is retired.
- **Status:** Owner decision. Client approval is not recorded. Renaming the existing code is not started.
- **Reason:** One name per concept before the first API field and the first store upload. The app, the PRD and the REST map already say diamonds.
- **Rejected:** Frndu as the product name; coins as the currency name; using both for a while.
- **Open:** the domain, the application ids and the regenerated design set. The ids must be decided before the first TestFlight or Play upload (`env_setup.md` §1.3).
- **Written in:** `adr/0002-product-name-and-currency.md`, `product/glossary.md`.

### 2026-11-19: Backend stack and hosting for the first build
- **Decision (proposed):** One modular NestJS codebase in two processes, on one VM running Docker Compose: the local Lima VM now and the Oracle Always Free VM later. PostgreSQL 18, Valkey 8.1, BullMQ, Prisma 7.10 on Node 24 LTS, pnpm. For the backend this replaces the choices of 2026-10-09 (Cloud Run, Cloud SQL on PostgreSQL 16, Upstash Redis, Drizzle, pg-boss).
- **Status:** Proposed. The direction (one codebase, one VM, LiveKit) is from the Q1 architecture plan of 4 Nov 2026, which is not in this repository. The versions and the rules are the proposals of the review. Not approved by the client or the team. `architecture.md` has a pointer to the new document and nothing else changed.
- **Reason:** PostgreSQL 16 stops getting fixes in Nov 2028. A move between hosts has to be a script, not a rewrite: it was rehearsed on a second blank VM, and the database and the queue were tested on the local VM.
- **Rejected:** Redis 7 (source-available licence; Valkey has the same protocol), Drizzle and pg-boss (the older architecture), PostgreSQL 16, Prisma 8 (still a release candidate).
- **Written in:** `backend-and-portability.md`, `01-local-vm.md`, `02-base-stack.md`, and the code in `infra/`.

### 2026-11-19: Repository structure
- **Decision (proposed):** One repository with `apps/`, `packages/`, `infra/`, `design/`, `docs/` and `tools/`. One backend package with two entrypoints. The API contract is generated from the backend and committed. `docs/` holds Markdown and images only. The design set is a pinned submodule. Repository rules are scripts that CI and `make` both run.
- **Status:** Proposed. The owner delegated the layout and asked for the industry-standard shape. The team has not reviewed it.
- **Reason:** See the ADR. In short: one history for changes that cross the app, the API and the contract, and a check that runs the same on a laptop and in CI.
- **Rejected:** separate repositories; Nx or Turborepo; `apps/api` plus `apps/worker`; the mock API as the contract.
- **Written in:** `adr/0003-repository-structure.md`, `engineering/repo-structure.md`.

### 2026-11-20: Domain
- **Decision:** The product's domain is `dilki.in`. The API will be `api.dilki.in` and staging `api-stg.dilki.in`.
- **Status:** Owner decision. The domain is bought. Nothing is configured on it yet: no DNS records, no certificates.
- **Reason:** It was the first thing the rename of the app was waiting for (ADR-0002). The reviewer of PR 14 asked for it to be decided this week.
- **Open:** the application ids (they must be fixed before the first TestFlight or Play upload), and the regenerated design set.
- **Written in:** `adr/0002-product-name-and-currency.md`.

### 2026-11-20: The existing code is renamed from Frndu to Dilki
- **Decision:** Every name in the code, the app, the configuration and the living documents is now Dilki, and the hosts use `dilki.in`. The application id is `in.dilki.mobile` on both platforms.
- **Status:** Owner decision on the rename and the domain (the instruction was to use Dilki instead of Frndu everywhere, with `dilki.in` as the domain). The application id follows the domain. That is a reading of the owner's reply "all I need is dilki.in", and it is not yet confirmed in so many words. Android: debug builds of all three flavors ran and were inspected. iOS was not built.
- **Reason:** The domain was the last thing the rename waited for among the items this repository controls (ADR-0002).
- **Rejected:** `app.dilki.mobile` for the ids (the shape of the old id), which the first version of the rename used. `in` being a Kotlin keyword is handled with backticks, as `flutter create` does.
- **Kept on purpose:** the design repository and the host that serves its images, this repository's own address, and the dated records.
- **Open:** the regenerated design set, the GitHub repository names, mailboxes and DNS records on `dilki.in`, and confirming the application ids before the first store upload.
- **Written in:** `adr/0002-product-name-and-currency.md`.

## Items deliberately not decided

Tracked in `tasks.md`: Cloud SQL high availability vs the 99.9% target (T-15), Cloud Run max instances (T-16), domain routing (T-17), Auth Emulator in `make up` (T-18), bootstrap gaps (T-19), refresh-token grace (T-20), ledger hot accounts (T-21), cash-out fraud controls (T-22), jobs and admin service split (T-23, T-24), store-policy risk (T-25), financial model (T-13), legal and tax opinion (T-14), DPDP flows (T-09).

## How to add an entry

Add a dated section. State the decision, who made it (Owner decision, Client decision, or Proposed), the reason with a source or date, what was rejected, and where it is written. If a decision changes, add a new entry and mark the old one as superseded; do not edit history.
