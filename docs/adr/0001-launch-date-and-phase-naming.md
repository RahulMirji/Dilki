# ADR-0001: Proposed launch date and release phase names

| Field | Value |
|---|---|
| Status | **Proposed.** Not approved |
| Date | 2026-10-09 |
| Decision owner | Project owner |
| Client approval | **Required. Not recorded.** Responsible for obtaining it: Project owner (name to be recorded here) |
| Raised by | PR #3 review, finding F-01 (Blocker) |
| Related | `launch_phase.md` §1, `tasks.md` (T-01 to T-03), `PRD.md` §4 and §12 |

## Context

- The source PRD (`archive/PRD.full.md`, header) gave the target release as "Q1 2027" in calendar terms.
- Earlier drafts of this work set the target as "before 2027-01-01" and called the three release phases Q1, Q2 and Q3, where Q1 meant Oct 7 – Dec 31, 2026. That collided with calendar Q1 2027 and left no specific launch date.
- The launch document was marked "Locked" while client sign-off was not recorded.
- The review also noted that the schedule has no recorded buffer for testing, store review and rejection fixes.

## Decision (proposed)

1. **Proposed public launch date: December 27, 2026** (a Sunday), on both the Apple App Store and Google Play.
2. **Public launch** means the app is available to end users in India on the production tracks of both stores, after Apple App Review and Google Play review have approved it. It is a target, not a guarantee, because it depends on external approvals.
3. **Launch scope** is the existing Launch-phase (Tier A) scope: the 51 screens and the backend and admin scope in `launch_phase.md` §2. No feature is added or removed by this ADR. Whether any Retain item must join Launch is an open question.
4. **Phase names** are **Launch**, **Retain** and **Grow** (formerly Q1, Q2, Q3). They are release phases, not calendar quarters. Calendar quarters are written with a year, for example "calendar Q1 2027".
5. **Proposed windows:** Launch Oct 7 – Dec 27, 2026; Retain Dec 28, 2026 – Mar 31, 2027; Grow Apr 1 – Jun 30, 2027.
6. **Required milestones** (all proposed; see `launch_phase.md` §1.2 for the full table): Launch feature freeze Dec 1; internal and external testing complete Dec 7; store submission Dec 10; review, rejection-fix and resubmission buffer Dec 10 – 22; go / no-go Dec 22; public availability Dec 27.
7. **Status of the launch document** changes from "Locked" to "Proposed" until the client approval below is recorded.

## Rationale

- A specific date is testable. "Before 2027-01-01" was not.
- Putting the target on Dec 27 leaves the days of Apple's historical holiday window (past notices: new apps and updates not accepted Dec 23 – 27, Pacific) as a stated risk, not as working time. The 2026 notice has not been verified.
- Submission on Dec 10 gives a 12-day window that fits about two review-and-fix cycles, using Apple's stated review times as a reference. This buffer is a recommendation. It has not been approved.
- Launch / Retain / Grow names describe intent and cannot be confused with calendar quarters.

## Alternatives considered

| Option | Why not chosen (or still open) |
|---|---|
| Keep "before 2027-01-01" | Not a date. Hid the holiday-window risk |
| Target Jan 1, 2027 or early January | The project owner set Dec 27, 2026 as the target |
| Keep Q1 / Q2 / Q3 | Collides with calendar quarters |
| P1 / P2 / P3 | Valid (suggested in review) but less descriptive |

## Consequences and risks

- Hardening time between the Dec 1 freeze and Dec 10 submission is nine days. If it proves too short, the ordered cut rules in `launch_phase.md` §2.9 apply, and the client must approve any cut.
- A personal Google Play account needs a closed test with 12 testers for 14 continuous days, so testing must start by Nov 23. Organization accounts are exempt. Account types are not yet confirmed.
- Store approval may fall outside the team's control. A fallback date is not defined here and must be agreed with the client.
- Team size is unknown. The plan assumes roughly 2–3 Flutter, 2 backend, 1 designer and 1 QA, plus reviewers and support.
- Manual operations (payouts, KYC review, disputes, appeals, support) add load around launch.

## Approval record

| Item | Value |
|---|---|
| Approved by (client) | Not recorded |
| Date approved | Not recorded |
| Approved date, scope and milestones | Not recorded |
| Fallback date if stores have not approved by Dec 22 | Not agreed |

Until this table is filled in, every document must call the date and phases "proposed".

## Open questions

1. Who at the client signs off, and by when? (Proposed: Oct 16.)
2. What is the fallback date?
3. What is the real team size and mix?
4. Must any Retain feature join the Launch scope?
5. Are the Apple and Google accounts organization or personal?
6. Who counts as the "external testing" audience?

## Follow-up

Tracked in `tasks.md` as T-01 (client sign-off), T-02 (team size), T-03 (scope questions).
