# App-wide responsive layout

The 28 November 2026 request applies to the entire app: user and host routes, onboarding, authentication, profiles, feeds, chat, wallets, settings, verification, safety, legal pages, and call UI. Responsive sizing is installed above the Navigator in `DilkiApp`, so routes and their overlays inherit it automatically.

## Shared sizing policy

`AppViewport` defines one consistent coordinate space for content and input:

- The reference viewport is 390 × 844 logical pixels.
- The visible app pane uses the available width, up to 600 dp. Wider tablet windows center that pane on the app background.
- Scale is `min(paneWidth / 390, windowHeight / 844)`, clamped from 1 to 1.25. Larger phones receive proportionally larger controls, type, spacing and artwork. Compact windows retain native touch-target sizes and reflow or scroll.
- The layout constraints, `MediaQuery.size`, pixel density, padding, view padding, keyboard insets, system gesture insets and display-feature bounds use the same coordinates. Flutter transforms painting, hit testing and semantics together.
- Keyboard changes and window resizing preserve the Navigator, current route, text controllers and focus. The existing 1.3× system text-scaling policy and portrait-only product setting remain in force.
- Dialogs scroll when their content exceeds the available area and clear the keyboard. Their shadows remain outside the scrolling content.

The shared onboarding form keeps actions directly after their fields, uses a bounded amount of additional top spacing on taller windows, and removes that extra spacing for the keyboard. Shared status pages use measured, scrollable flow on compact windows and with large text. Long lists and profiles retain their natural scrolling behavior.

`AdaptiveScrollBody` fills available height with naturally measured sections. Spare height goes between those sections; long content scrolls. The dashboard uses it with a bottom reservation computed from the actual navigation height, leaving its final note 16 logical pixels above the bar. It retains its confirmed availability, green fill, headphone animation, haptic feedback and heartbeat behavior.

The compact-screen audit also corrected fixed-size assumptions in search/filter recent chips and loading results, empty chat states, empty/error call history, and the video weak-connection notice. Recent chips scroll horizontally; loading results scroll vertically; centered spacers cannot become negative; the notice grows with its text.

## Review captures

- [Installed Android dashboard](images/app-responsive-dashboard.png): the former empty bottom area is distributed across the layout.
- [User profile/settings fixture](images/app-responsive-user-profile.png): the same global sizing applied to a normal-user route. Sample identity and values belong only to the test fixture.

## Verification

All 479 catalog states rendered successfully through the production viewport at each of these sizes:

| Window | Result |
|---|---|
| 320 × 568 | 479 passed after compact-layout fixes |
| 448 × 997 | 479 passed |
| 600 × 1024 | 479 passed |

These are layout/overflow checks and review renders, not pixel comparisons against differently sized SVG references. Catalog specimen sheets retain their export dimensions.

`app_viewport_test.dart` adds 15 checks across seven window sizes, including a 1024 × 1366 tablet window and a short resize. They verify constraint/MediaQuery agreement, actual hit targets and taps, native safe areas, keyboard placement, retained input/focus, route/sheet/dialog inheritance, compact scrolling, large dialog/status content and dashboard navigation clearance. The short resize verifies layout mechanics; the native app remains portrait-only.

The broad unit run passed 1,096 tests; the new viewport checks passed, and the final affected-feature run passed 272 tests. Production analysis, the content gate, vocabulary checks and the debug APK build pass. The updated APK is installed on the emulator; dashboard, profile and account-settings navigation were inspected with the global viewport active.

Existing verification limitations are separate from this layout change:

- `basic_profile_test.dart` has stale API/localization references and was excluded from the broad unit run.
- `mock_contract_test.dart` cannot start because its existing `tool/mock_api/server.mjs` is absent. Its setup fails before UI work runs.
- Cached SVG goldens for screens 16, 40.1 and 42 differ from the existing app. Representative Default states reproduce the same differences with `AppViewport` disabled: 1.19%, 8.00% and 12.51% respectively. The affected call, search, chat, call-history, account-settings and dialog reference checks remain below the existing threshold. No tolerance or mask was widened.

Reproduce the complete responsive catalog from `apps/mobile`:

```sh
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=320x568 flutter test --no-pub test/parity
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=448x997 flutter test --no-pub test/parity
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=600x1024 flutter test --no-pub test/parity
flutter test --no-pub test/unit/app_viewport_test.dart
```

Review images are generated under `build/parity/wide/`; archive that directory between sizes to retain each set. This session's reviewed sets are under `build/parity/responsive-320x568/`, `responsive-448x997/` and `responsive-600x1024/`.
