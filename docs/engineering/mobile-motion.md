# Mobile motion polish — 15 December 2026

The owner approved the mobile motion pass and excluded sliding tab indicators, magnetic buttons, mouse spotlights, directional route slides and drag-and-drop. Those effects were not added. The existing navigation and route-transition files remain unchanged.

## Implemented behavior

| Motion | Current scope |
|---|---|
| Press feedback | Shared pill buttons, round call buttons and active-call controls shrink to 97.5% while pressed and return with a small spring-like overshoot. Layout and hit areas retain their original size. Scroll gestures, pointer cancellation and disabled states release the feedback. |
| Number counters | Wallet diamonds and host available, period and lifetime earnings interpolate between confirmed values. Initial values render immediately. Unit, account or reporting-period changes reset the relevant presentation instead of counting across unrelated values. |
| In-place expansion | The existing host-profile bio grows from its upper edge when Read more is selected. This preserves the current scroll position and existing profile layout. No card-to-route transition was added. |
| Icon transitions | Existing call-control glyphs crossfade as state changes, including mute and speaker/camera selection. Labels, semantics, callbacks and media state update immediately. |
| Expanding secondary action | Long-press or keyboard focus reveals the host-profile More label. Its trailing edge stays fixed. Ordinary taps retain the existing overflow action; primary call, recharge and withdrawal labels remain visible. |
| Sorting | Retained leaderboard rows below the podium move to their new vertical positions, including variable-height rows. Painting, hit testing and accessibility bounds use the same interpolated offset. Another update retargets from the currently displayed position. |
| Interruptibility | Press, number, size, icon, sorting and row-recovery transitions respond to replacement input without waiting for their previous animation to finish. |
| Animated Undo | Confirmed chat removal offers a five-second Undo window. The row leaves immediately and returns to its original slot when undone. Only an uncancelled intent reaches the existing deletion endpoint. API failure also restores the row. |

The new motion uses Flutter's existing animation APIs and adds no package, native library, image, shader or permission. Shared durations are 160 ms for feedback and 240 ms for size, count and sorting changes. Both Android's animation-removal setting and the iOS reduced-motion flag disable the new nonessential motion. Disabled motion renders final size directly to avoid an SDK `RenderAnimatedSize` zero-duration layout assertion.

## State and data boundaries

Counters only format presentation. Exact integer financial values, pricing, eligibility, checkout, billing timers and wallet requests remain authoritative. Screen subtrees reset on account changes, so neither old amounts nor departing conversation rows animate into another account.

Chat deletion is the only operation whose commit timing changes: it now waits five seconds for Undo. Confirmation remains required. Refresh and pagination exclude pending deletions; Undo and commit fence older responses. The deletion captures its original repository and generation. Leaving the list does not lose the in-process timer; changing accounts cannot restore an old row into the new list or substitute a new account's credentials. No durable background queue was added: terminating the app process before the window expires can leave the conversation undeleted on the server.

Departing rows have no input or accessibility actions. Their presentation expires after the brief exit even when offscreen. The existing lazy `ListView` remains responsible for chat layout; the animation layer does not eagerly build every conversation. Recovery and sorting use stable identities, and a reversing animation does not duplicate row state.

Call setup, call termination, microphone/camera controls, funded deadlines, top-up requests and withdrawal requests do not wait for animation completion. Native RTC surfaces remain owned by the existing media layer. No backend, contract, dependency, navigation or runtime configuration changed in this motion pass.

## Verification and handoff

The focused critical run passes 94 tests covering call controls and screens, Undo and motion primitives. New tests verify unchanged hit boxes, cancelled presses, immediate call actions, canonical amount semantics, rapid reversal, variable-height sorting and its painted hit positions, offscreen cleanup, five translated labels at increased text size, the Undo deadline, single commits, failed commits, stale refreshes, overlapping deletion recovery, list disposal and account replacement.

The final isolated mobile gate passes 2,066 tests, with 436 visual comparisons skipped because their reference PNGs are missing. Localization generation, localization/privacy contracts, static analysis, the bundled-content gate and all repository checks pass. The overlapping-deletion regression fails before the neighbor-based restoration fix and passes afterward.

Full-suite and exact APK results are recorded in the [size budget](mobile-size-budget.md) and [calling runbook](foreground-voice-calls.md). Independent before/after raster captures of resting shared buttons, active-call controls and the wallet are pixel-identical at 390 × 844. These captures compare this pass with a reconstructed pre-motion source snapshot; they do not replace the missing full-screen reference images.

Tests use a clean exported candidate excluding the twelve existing unfinished paths. Those paths, prior audit fixes, account data, sessions and runtime configuration remain preserved. The completed work is included in draft [PR #55](https://github.com/RahulMirji/Dilki/pull/55) into `dev`. The [branch guide](branch-context.md#local-changes-prepared-for-dev--16-december-2026) records the integration scope and preserved local files.

No device was connected during this task. Installation, physical frame-time measurements and two-phone media acceptance are not claimed. The earlier audit's backend rollout remains a separate pending handoff.
