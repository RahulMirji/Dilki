# Host dashboard review findings

Follow-up audit of PR #27 against commit `06c907f`. Findings were checked against the implementation and verified with focused regression tests. Fixes stay at the responsible layer.

## Confirmed and fixed

| Finding | Resolution and evidence |
|---|---|
| Logout leaves host presence live | Both access-token and refresh-token logout clear only the owning device's presence and rotate its generation in the logout transaction. Database tests cover another device signing out, concurrent renewal, immediate Offline, and another device acquiring presence. |
| Prisma model and startup probe omit the new column | Added `presence_version` to `HostProfile` and a startup query. A database test temporarily renames the column and verifies startup fails. |
| Successful reconciliation loses rejection details | Preserve rejected requirements and combine them with `requirements.missing` for readiness and the checklist. Tests cover both successful and failed reconciliation and repairing permissions. |
| Heartbeats disable controls and lose user commands | Renewal no longer marks a user save as busy. User mutations supersede stale responses. Resume performs reconciliation even while an earlier heartbeat is pending. Controller tests cover these races. |
| Every heartbeat writes permissions | Renewals still check OS permissions, but unchanged permissions reuse the last successful synchronization. Explicit Online forces synchronization; changed or revoked permissions are sent. Channel-only writes skip it. |
| Another device's Online state counts as this device's success | Online reconciliation also requires device ownership. The failure remains visible. |
| Uncertain connections have no immediate retry | The availability button offers an immediate retry while connectivity is available. |
| Redundant viewport clouds and tablet seams | Routes own their canvas. The viewport uses neutral cream tablet margins and no extra cloud painter. |
| Transformed text-selection menu coordinates | The tablet test reproduced a misplaced Copy menu. Shared input controls now convert anchors and the follower offset into root-overlay coordinates. Phone and tablet tests verify placement and tapping Copy. |
| Cached feed misses reconnect behind another route | Foreground reconnect/resume refreshes the retained feed even while a profile covers it. Reconnect accepts the initial null lifecycle state. Integration coverage includes cached Offline data recovering behind a profile. |
| Host logout can open duplicate dialogs or become obscured | A guard spans the entire logout flow. Loading/error recovery content scrolls and reserves space above navigation. Tests cover loaded, loading and failed profiles at 320 × 568 with enlarged text. |
| Personal avatar errors do not retry promptly on reconnect | Connectivity recovery invalidates the retained avatar future. A failed-image test recovers without leaving the screen. |
| Dashboard repeats status copy | The availability card owns reconnect/other-device copy; redundant banners are removed. Other-device copy addresses the signed-in host. |
| Chat channel writes omit the generation and leave dashboard state stale | Read and submit the current lease token, then refresh an existing dashboard controller. The backend's ownership check remains authoritative. |
| Session loss retains local ownership flags | Clear ownership and expiry when the session loses host eligibility. Existing sign-out race coverage remains in place. |
| Non-English record headings shrink into one line | Updated localized recording titles and allowed unbroken text to wrap before shrinking. Added compact two-line coverage and retained first-line alignment tests. |
| Permission and terms changes leave inconsistent leases | Permission revocation and newly accepted host terms clear ownership and rotate the generation. Ineligible presence does not produce a false other-device conflict. Database tests cover both transitions. |
| Responsive documentation cites unrelated local failures | Replaced those claims with clean-checkout evidence and marked render directories as temporary output. |

## Claims that do not require the proposed fix

| Claim | Verdict |
|---|---|
| A duplicate timestamp prefix breaks Prisma migrations | Not a functional collision: Prisma identifies migrations by their complete directory names, which are distinct. The presence migration is already applied locally. Renaming it would change that identity, so the existing name is preserved. |
| `ScaffoldMessenger` outside the viewport paints snackbars across the window | Not reproduced. Snackbars are laid out by their descendant Scaffold inside the scaled pane. Tests at 448 × 997 and 1024 × 1366 verify bounds and the action's hit target. Moving the messenger is unnecessary. |
| Text-selection problems were only a hypothetical caution | Reproduced on the tablet viewport and fixed; the original review did not establish it with a test. |
| Missing `lease_id` bypasses backend device ownership | Ownership is checked independently of the optional token for legacy compatibility. The chat client now sends the token to reject stale writes as well. |
| Unused preview fields or localization keys are runtime bugs | Cleanup rather than a correctness failure. The preview query is still supported; removing additive API fields or unrelated strings is unnecessary for these fixes. |
| The PR should be split | Review and bisect advice, not a runtime defect. This follow-up preserves the existing PR and fixes its verified behavior. |

Regression coverage is in [backend account and discovery tests](../../apps/backend/test/users.test.ts), [dashboard tests](../../apps/mobile/test/unit/host_ops_dash_test.dart), [viewport tests](../../apps/mobile/test/unit/app_viewport_test.dart), [profile logout tests](../../apps/mobile/test/unit/profile_logout_test.dart), [discovery tests](../../apps/mobile/test/unit/host_discovery_test.dart), [photo tests](../../apps/mobile/test/unit/host_photo_test.dart), and [verification layout tests](../../apps/mobile/test/unit/video_layout_transitions_test.dart).
