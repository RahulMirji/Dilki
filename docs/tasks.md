# Frndu: Task and follow-up register

| Field | Value |
|---|---|
| Status | Draft v0.1, created 2026-10-09 while resolving PR #3 review findings |
| Scope | Documentation and planning phase only. Nothing in this file has been implemented, purchased, registered, approved or deployed unless the Status column says so |
| Owners | `Project owner`, `Client`, or `TBD`. No person has been assigned by this document. `TBD` means an owner must be named |
| Dates | Calendar dates, 2026 unless a year is shown. Every target date is **proposed** unless noted as "set by owner" |
| Related | `launch_phase.md`, `architecture.md`, `env_setup.md`, `PRD.md`, `adr/0001-launch-date-and-phase-naming.md`, `memory.md` |

Status values: `Not Started`, `In Progress`, `Open` (decision needed), `Blocked`, `Done`. A task is `Done` only when its evidence exists and has been checked.

## 1. Follow-up register

### 1.1 Schedule, scope and approval

| ID | Item | Findings | Owner | Target | Status | Dependency / notes |
|---|---|---|---|---|---|---|
| T-01 | Client sign-off on the Dec 27, 2026 public launch date, Launch scope, phase names and milestone dates. Record the approval in ADR-0001 | F-01 | Project owner (to obtain); Client (to approve) | Oct 16 (proposed) | Not Started | No approval has been recorded. Until then the date stays "Proposed" in every document |
| T-02 | Confirm team size and mix (the schedule assumes about 2–3 Flutter, 2 backend, 1 designer, 1 QA) | F-22 | Project owner | Oct 16 (proposed) | Open | Feeds T-26 |
| T-03 | Answer the scope questions: whether any Retain item must join Launch; fallback date if a store has not approved by Dec 22; who counts as "external testing"; organization or personal Apple and Google accounts | F-01, F-22 | Project owner with Client | Oct 16 (proposed) | Open | No fallback date is assumed in the documents |
| T-26 | Re-baseline the schedule once team size is known; consider keeping optional vendors out of Launch (BigQuery/Looker, R2 backup sync; see T-34) | F-22 | Project owner | After T-02 | Open | The reviewer's own suggestion was to treat an early-January public date as the base case. That is a client decision and is not assumed here |
| T-36 | Verify the Apple 2026 holiday notice (the Dec 23–27 window is taken from past years) | F-01 | Project owner | Before M8 (Dec 10 submission) | Not Started | Apple's notice for 2026 has not been checked |

### 1.2 External services and costs

| ID | Item | Findings | Owner | Target | Status | Dependency / notes |
|---|---|---|---|---|---|---|
| T-04 | Start production OTP registration on the Indian DLT system: Principal Entity registration, sender header, content templates, binding to the SMS provider | F-04 | Project owner | Start Oct 9 (set by owner) | **Not Started** | Becomes `In Progress` only after someone actually initiates it. Registration steps are in `architecture.md` §9.1.2. Entity documents depend on the legal entity (Client) |
| T-05 | Select the production SMS provider (Fast2SMS, MSG91 or another) from quotes and test sends | F-04 | Project owner | Nov 15 (proposed) | Open | Needs T-04 progress. Price points seen (about ₹0.10–0.45 per SMS) are unverified secondary sources. The owner's planning estimate (about ₹0.15) is not a contracted price |
| T-07 | Decide when to buy the LiveKit Cloud paid plan (Ship, about $50 per month, approved as a planned expense). Re-check the plan against the 500-call target, which exceeds Ship's 1,000-connection cap | F-05 | Project owner | Before internal testing needs more than the free tier (proposed: Nov 20) | Not Started | **Nothing has been purchased.** Plan facts were read on 2026-10-09 and must be re-checked at purchase. A hidden moderator counts as a billed connection |
| T-08 | Verify Google's free-trial eligibility, upgrade behavior and credit-retention policy | F-23 | Project owner | Nov 16 (proposed) | Not Started | Planned credit activation is Nov 23, subject to eligibility. The documents assume nothing about credit after an upgrade. **No credit has been activated** |
| T-13 | Financial and unit-economics model: diamond price to ex-GST, store fee, host payout, RTC, moderation, SMS and support cost; resolve PRD open item #6 (fiat rate); define a "margin per call-minute" launch gate | F-06 | Client | Oct 25 (proposed) | Open | Client supplies the numbers. GST treatment needs a qualified accountant. Also drives the LiveKit plan decision (T-07) |
| T-14 | Legal and tax opinion: DPDP, GST/TCS, TDS on payouts, RBI/payment questions. Name a legal owner | F-07 | Client (source of the opinion); legal owner TBD | Oct 25 (proposed) | Open | TDS rates and section numbers in the documents are from secondary sources and need confirmation |
| T-34 | Decide whether to keep the weekly R2 to GCS backup sync or keep originals in the private bucket for a fixed period | F-35 | Project owner | Before M1 (proposed: Oct 25) | Open | Option is to drop the sync for Launch |

### 1.3 Environment and tooling

| ID | Item | Findings | Owner | Target | Status | Dependency / notes |
|---|---|---|---|---|---|---|
| T-06 | Verify the local object-storage replacement (`fake-gcs-server` proposed) on a clean machine: resumable upload, signed URLs, the Flutter upload path. Pin image digests (placeholders `<PIN_AT_SETUP>` today) | F-02, F-14 | TBD (engineer doing the local setup) | Oct 19 (proposed, matches M2) | Not Started | No digest has been invented. MinIO is not selected. The `s3` driver stays covered by unit tests and staging R2 |
| T-18 | Add the Firebase Auth Emulator to the compose file and `make up`; document the macOS UDP caveat for LiveKit | F-14 | TBD | Oct 19 (proposed) | Open | Part of the local setup |
| T-19 | Fix bootstrap gaps: APIs needed for WIF and budgets, the org-policy route for public Cloud Run, `sa-worker`, the restore step that repoints the Cloud SQL attachment | F-15 | TBD | Before `frndu-stg` is created (proposed: Nov 20) | Open | Not executed or tested |
| T-10 | Implement the CI/CD security model: WIF per project restricted to repository and branch/environment, `sa-deploy-stg` / `sa-deploy-prod` with least-privilege roles, GitHub Environments with required reviewers, branch protection, CODEOWNERS, actions pinned by SHA | F-10 | TBD | After the repo exists and before the first deploy (proposed: Nov 20) | Not Started | **Documented only** (`architecture.md` §16.1, `env_setup.md` §5.2). Nothing is configured |
| T-12 | Naming: the `dev` branch deploys to the environment called "staging" (`frndu-stg`) in these documents. Confirm that this is what the owner means by "development environment", or rename | F-10 | Project owner | Oct 16 (proposed) | Open | Affects workflow and variable names |
| T-17 | Domain routing for Cloud Run in `asia-south1` (Cloud Run domain mapping is Preview and not available in that region; global external Application Load Balancer or another route) | F-13 | TBD | Oct 25 (proposed) | Open | Spike 6. Facts checked on 2026-10-09, in `architecture.md` §6 |
| T-27 | Redis (Upstash) plan and failure behavior per use; a prod-sized temporary stack for the 2x load test | F-24 | TBD | Nov 20 (proposed) | Open | Free-tier command limits were not re-priced here |

### 1.4 Architecture decisions still open

| ID | Item | Findings | Owner | Target | Status | Dependency / notes |
|---|---|---|---|---|---|---|
| T-15 | Cloud SQL high availability at launch, or formally revise the 99.9% availability target | F-08 | Project owner | Oct 25 (proposed) | Open | Current draft: HA off at launch. Cost impact not re-priced |
| T-16 | Cloud Run max instances (architecture says 10, env_setup says 5); derive from sockets and CPU, add a connection pooler plan | F-09 | TBD | Oct 25 (proposed) | Open | Spike 4 on a prod-sized configuration |
| T-20 | Refresh-token reuse: allow a short grace window before revoking the whole family | F-16 | TBD | Oct 25 (proposed) | Open | |
| T-21 | Ledger hot accounts (platform accounts): aggregate or shard instead of a locked running balance | F-17 | TBD | Nov 20 (proposed) | Open | |
| T-22 | Cash-out fraud controls: payout hold period, caps, host-to-caller linkage checks, who bears a chargeback loss | F-18 | Project owner with Client | Nov 20 (proposed) | Open | Today's draft holds payouts for 0 days |
| T-23 | Move `media.*` and `verification.*` jobs to a separate Cloud Run service from day one, or accept `ROLE=all` | F-19 | TBD | Oct 25 (proposed) | Open | |
| T-24 | Admin plane: separate service and hostname behind an access proxy, or keep `/admin/v1` in the main service | F-20 | TBD | Oct 25 (proposed) | Open | PRD asks for separate admin APIs |
| T-35 | Moderation service hosting model and concurrency value (`MOD_CONCURRENCY`) from spike 1 | F-03 | TBD | After spike 1 | Open | Cloud Run flags are proposals in `env_setup.md` §5.3. Nothing is deployed |
| T-28 | Moderation quality: candidate models and licences, a labelled evaluation set, precision targets for auto-action vs human queue, audio handling, appeals | F-25 | TBD | Nov 20 (proposed) | Open | |
| T-29 | SLOs and error budgets; source of call-quality metrics (client statistics, since LiveKit metrics export is Scale-only); name the ops and on-call owner and the monthly restore drill owner | F-26 | TBD | Before M10 go/no-go (Dec 22) | Open | |
| T-30 | App Check: monitor-only start, enforcement ramp, token lifetime, quota request; reconcile with the PRD ("after suspicious pattern") | F-27 | TBD | Nov 20 (proposed) | Open | |
| T-31 | "Nearby" tab and nickname/Host-ID search; ML-based contact masking vs the regex baseline | F-29 | Project owner | Oct 25 (proposed) | Open | Option: cut Nearby from Launch |
| T-11 | PRD Screen 02 shows a distinct "blocked/banned number" error. That conflicts with OTP enumeration protection | F-04 | Project owner | Oct 25 (proposed) | Open | PRD §16.2 D8. Options in `architecture.md` §9.1.1 |

### 1.5 Compliance and policy

| ID | Item | Findings | Owner | Target | Status | Dependency / notes |
|---|---|---|---|---|---|---|
| T-09 | Confirm DPDP data-rights and grievance flows (access, correction, erasure, data export) before the May 2027 date identified in the review. Screen 61 (data export) is moved to April in the Grow plan | F-07 | Client (legal opinion); owner TBD | Opinion by Oct 25 (proposed); flows before May 2027 | Open | Needs T-14. The date comes from secondary summaries of the notified Rules; the Gazette text was not read |
| T-25 | Store-policy workstream: UGC checklist (filter, report, block, published contact, SLA), age rating, wording of Quick Match and random-chat risk, contact with App Review, a memo on Apple's external-payment route (not relied upon for launch) | F-21 | Project owner | Oct 25 (proposed) | Open | |
| T-32 | Retention for chat messages and in-call moderation frames (90 days is proposed for frames) | F-33 | Client with legal owner TBD | Oct 25 (proposed) | Open | Needs T-14 |
| T-33 | Legal view on the self-declared date-of-birth 18+ gate and handling of residual minors' data | F-34 | Client with legal owner TBD | Oct 25 (proposed) | Open | Needs T-14 |

### 1.6 Housekeeping

| ID | Item | Findings | Owner | Target | Status | Dependency / notes |
|---|---|---|---|---|---|---|
| T-37 | After the documentation changes are pushed, replace the PR #3 description with the corrected text (prepared separately; not applied) | F-11, F-12, F-36 | Project owner | Only after push is authorized | Blocked | **No push and no remote edit has been made or authorized.** Command when authorized: `gh pr edit 3 --body-file <file>` |

### 1.7 UI design hand-off (added 2026-10-09)

| ID | Item | Findings | Owner | Target | Status | Dependency / notes |
|---|---|---|---|---|---|---|
| T-38 | Approve the proposed layout constants (top bar, back button, bottom action area, sheets, banners), the 6 new screens (00, 00.1, 01.1, 06.1, 34.1, 40.1), the drawer width and the host bottom-bar count. If approved, update `PRD.md` §5 and the screen counts in `launch_phase.md` (51 becomes 57) | none | Project owner | Before design work starts | Open | `design_tasks/00-shared-rules-and-navigation-map.md` §4. GitHub issue #4. Counts in the other documents are **not** changed yet |
| T-39 | Design brief for three designers: Imtiyaz (19 screens), Girish (19), Abid (19). Assign people, set dates, name the reviewer | none | Project owner | TBD | Not Started | GitHub issues #5, #6, #7 (label `design`, `backlog`). The briefs are on `dev` and not pushed. The issues point at files designers cannot see until the push is authorized |
| T-40 | Resolve the design-system gaps: Busy/Online colours, low-balance banner colour, large avatar, dark palette, Hindi font pairing; answer the question lists at the end of each brief | none | Project owner with designers | TBD | Open | `PRD.md` §16.3 |

## 2. PR #3 finding disposition

Reviewer: `imtiyazakiwat`, review state CHANGES_REQUESTED, 2026-10-09 (1 Blocker, 9 High, 17 Medium, 8 Low, 2 Nit). The review's severity and finding ids are kept as written.

Meaning of the status:
- **Addressed in docs**: the documentation change was made and re-read. This does not mean the underlying work (setup, purchase, approval, deployment) happened.
- **Partial**: the documentation was corrected or a plan was written, but a decision, verification, approval or action is still outstanding (see the T-id).
- **Open**: tracked only. No design decision was made in this change.

No finding is marked "resolved" in the sense of being approved by the reviewer. The reviewer has not re-reviewed and nothing is pushed.

| Finding | Severity | Status | What changed (evidence) | Still outstanding |
|---|---|---|---|---|
| F-01 | Blocker | Partial | Launch date is "Proposed" with date Dec 27, 2026; "Locked" removed; public launch defined; milestones M0–M12 and buffer shown as proposed; phases renamed Launch/Retain/Grow; ADR-0001 (Proposed) created. `launch_phase.md` §1, `PRD.md` header and §4/§12, `adr/0001-launch-date-and-phase-naming.md` | Client sign-off (T-01, T-03), Apple holiday notice (T-36) |
| F-02 | High | Partial | MinIO removed as the local store; options compared; `fake-gcs-server` proposed; images pinned by digest with `<PIN_AT_SETUP>` placeholders, no digest invented. `env_setup.md` §4.1, §4.1.1 | Verification on a clean machine (T-06) |
| F-03 | High | Partial | Moderation service configuration proposed (instance-based billing, 3600 s timeout, concurrency variable, min 0 with pre-warm). `architecture.md` §9.8.1, `env_setup.md` §5.3 | Hosting model and concurrency value from spike 1 (T-35). Nothing deployed |
| F-04 | High | Partial | Development uses Firebase Phone Auth; production uses an Indian SMS provider on DLT; Firebase India price ($0.07 per SMS, checked 2026-10-09) recorded; DLT steps and provider evaluation written. `architecture.md` §9.1–9.1.3, `launch_phase.md` §2.7 | DLT registration is **Not Started** (T-04). Provider not selected (T-05). Price not contracted |
| F-05 | High | Partial | Plan limits corrected (Build 100 connections, Ship 1,000, Scale 5,000); hidden moderator counted; ₹8–10K self-host trigger removed. `architecture.md` §12.2–12.3 | Purchase decision and re-check (T-07). 500-call target exceeds Ship. Margin model (T-13) |
| F-06 | High | Open | Pointers only (`launch_phase.md` §2.12) | Financial model (T-13) |
| F-07 | High | Partial | Data-export Screen 61, tickets and grievance tooling placed in April so they can be live before May 2027 (subject to legal confirmation). `launch_phase.md` §4.4 | Legal and tax opinion (T-14); DPDP flows (T-09) |
| F-08 | High | Open | Option recorded in `env_setup.md` §6.1 | HA vs 99.9% (T-15) |
| F-09 | High | Open | Inconsistency now listed | Instance caps (T-16) |
| F-10 | High | Partial | Deployment security model written: WIF per project, conditions on repository and branch/environment, separate deploy accounts, least-privilege roles, GitHub Environments. `architecture.md` §16.1, `env_setup.md` §5.2 | Documented only; not configured (T-10); naming (T-12) |
| F-11 | Medium | Partial | `architecture.md` and `env_setup.md` name LiveKit Cloud and Cloud SQL; Agora and Supabase appear only as alternatives | PR description still contains the old text (T-37) |
| F-12 | Medium | Partial | `PRD.md` §12 states that PR #3 introduced the PRD because the PRD on `main` was empty, and that "no requirement removed" is relative to `archive/PRD.full.md` | PR description (T-37) |
| F-13 | Medium | Partial | Verified facts recorded: Cloud Run domain mapping is Preview, not recommended for production, not available in `asia-south1`. `architecture.md` §6, `env_setup.md` §5.4 | Routing decision (T-17) |
| F-14 | Medium | Partial | Storage emulator proposal covers the resumable path (`env_setup.md` §4.1.1) | Auth Emulator in `make up` (T-18); verification (T-06) |
| F-15 | Medium | Open | Gaps listed in `env_setup.md` §10 | T-19 |
| F-16 | Medium | Open | | T-20 |
| F-17 | Medium | Open | | T-21 |
| F-18 | Medium | Open | | T-22 |
| F-19 | Medium | Open | | T-23 |
| F-20 | Medium | Open | | T-24 |
| F-21 | Medium | Open | Risk already listed in `launch_phase.md` §2.11 | T-25 |
| F-22 | Medium | Partial | Phases and schedule rewritten with a proposed (not approved) buffer. `launch_phase.md` §1.2 | Team size and re-baseline (T-02, T-26) |
| F-23 | Medium | Partial | Trial text rewritten: "about $300 for about 90 days", activation Nov 23 planned and subject to eligibility; no claim about credit after an upgrade. `architecture.md` §17.1, `env_setup.md` §2 | Owner verification of the policy (T-08). Credit not activated |
| F-24 | Medium | Open | | T-27 |
| F-25 | Medium | Open | | T-28 |
| F-26 | Medium | Open | Metrics-export limit noted in `architecture.md` §12.3 | T-29 |
| F-27 | Medium | Open | | T-30 |
| F-28 | Low | Addressed in docs | Diagram corrected so WebRTC goes directly to LiveKit and uploads go by signed URL. `architecture.md` §3 | |
| F-29 | Low | Open | | T-31 |
| F-30 | Low | Addressed in docs | Phase-note rows added for Screens 11A, 33/51, 59/65; Screen 30 store billing only. `PRD.md` §5 | |
| F-31 | Low | Addressed in docs | Webhook handling ignores `mod-*` participant events. `architecture.md` §9.8.1 | Implementation not started |
| F-32 | Low | Addressed in docs | The cancel-before-push race is a named case in spike 2 and the CallKit rule is stated. `architecture.md` §9.14 (CallKit rule), §19.1 spike 2 | Implementation and tests not started |
| F-33 | Low | Open | | T-32 |
| F-34 | Low | Open | | T-33 |
| F-35 | Low | Open | | T-34 |
| F-36 | Nit | Addressed in docs | Weekday note added (Oct 7, 2026 is a Wednesday); `memory.md` and `tasks.md` are now populated | PR description says "initialized" (T-37) |
| F-37 | Nit | Addressed in docs | "About 90 days" in `architecture.md` §17.1 and `env_setup.md` §2 | |

Summary: 37 findings. Addressed in docs: 6 (F-28, F-30, F-31, F-32, F-36, F-37). Partial: 13 (F-01 to F-05, F-07, F-10 to F-14, F-22, F-23). Open: 18 (F-06, F-08, F-09, F-15 to F-21, F-24 to F-27, F-29, F-33 to F-35).
