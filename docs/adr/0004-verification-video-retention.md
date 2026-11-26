# ADR-0004: Delete verification videos seven days after review

| Field | Value |
|---|---|
| Status | Accepted by the project owner; implementation authorized on 26 November 2026 |
| Purpose | Minimize retention of host identity-verification video and make the privacy notice match deletion behavior |
| Related | [PRD](../product/PRD.md), [API guidelines](../engineering/api-guidelines.md), [backend operations](../../apps/backend/README.md) |

## Decision

Delete verification video seven elapsed days (168 hours) after `host_verifications.decided_at`, for approvals, rejections and permanent rejections. This supersedes the earlier 90-day verification-video period and 120-day lifecycle backstop in the architecture plan. It does not change unrelated moderation, financial or account-record retention.

Pending reviews remain available until decided; the existing two-hour review SLA and escalation logs still apply. Unsubmitted video uploads retain their existing 24-hour cleanup. Keep minimal review results, consent and reviewer audit records separately so video deletion does not undo host approval or rejection limits.

The worker removes the quarantine original and private processed object. `media_assets.purged_at` records successful completion only after both deletion calls succeed. A DELETED status blocks access but is not proof that physical cleanup completed. Failed deletions retry with backoff; structured error events report retry and overdue cleanup. Reviewer access is denied at expiry even if cleanup is delayed, and newly issued signed links cannot extend beyond the deadline.

## Rollout and rollback

Apply additive migration `202611260014_verification_media_retention`, build the API/worker/review tool, and run the read-only `host:review retention-preview` inventory before enabling the new worker. Existing reviewed clips older than seven days become eligible immediately. Preview output includes counts and sample identifiers, never video URLs, and removes no data.

Deploy the worker and confirm physical cleanup, retry handling and monitoring before publishing the seven-day UI notice. Reconcile published privacy/host terms through new legal-document versions; do not edit published legal history. Inspect production storage replicas, older object versions, exports and backups before claiming that all copies follow this policy. An upload-age lifecycle rule must not delete pending review files before a decision; the application deadline is decision-based.

The schema expansion can remain during code rollback. Deletion is irreversible: reverting code cannot restore removed video. After publishing this notice, stop a faulty worker and repair it rather than silently returning to 90-day retention. Track outstanding deletions and resume them after recovery.

## Validation

Required proof covers both review outcomes, the seven-day boundary, blocked expired playback, signed-link expiry, removal of both physical files, storage failures/retries, concurrent workers, unchanged verification/account evidence, migration preservation, and the complete notice in all supported languages on small screens with enlarged text. Production storage configuration requires a separate deployment check; local tests do not validate live R2 backups or external lifecycle settings.
