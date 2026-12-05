# App-wide responsive layout

The 28 November 2026 request applies to the entire app: user and host routes, onboarding, authentication, profiles, feeds, chat, wallets, settings, verification, safety, legal pages, and call UI. Responsive sizing is installed above the Navigator in `DilkiApp`, so routes and their overlays inherit it automatically.

## Shared sizing policy

`AppViewport` defines one consistent coordinate space for content and input:

- The reference viewport is 390 × 844 logical pixels.
- The visible app pane uses the available width, up to 600 dp. Wider tablet windows center that pane between neutral cream margins. Each route owns its canvas; the viewport does not repaint clouds behind it.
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

`app_viewport_test.dart` covers layout and editing across seven window sizes, including a 1024 × 1366 tablet window and a short resize. They verify constraint/MediaQuery agreement, actual hit targets and taps, native safe areas, keyboard placement, retained input/focus, route/sheet/dialog inheritance, compact scrolling, large dialog/status content and dashboard navigation clearance. The short resize verifies layout mechanics; the native app remains portrait-only.

The original PR snapshot passed the complete clean-checkout mobile gate: 1,167 tests passed, including `basic_profile_test.dart`; 479 reference-image tests skipped because their PNGs were not present. Localization, privacy, analysis and content checks passed. Earlier exploratory runs against unrelated local edits are not part of this evidence.

Follow-up regression coverage verifies that `ScaffoldMessenger` snackbars remain within the scaled pane. Text-selection menus use overlay-relative anchors and follower offsets so Copy/Paste stays aligned on 448 × 997 phones and 1024 × 1366 tablets. The shared input controls use the same toolbar builder.

The earlier complete catalog renders above are layout/overflow checks. They do not replace reference-image comparisons, and no golden tolerance or mask was widened.

Reproduce the complete responsive catalog from `apps/mobile`:

```sh
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=320x568 flutter test --no-pub test/parity
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=448x997 flutter test --no-pub test/parity
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=600x1024 flutter test --no-pub test/parity
flutter test --no-pub test/unit/app_viewport_test.dart
```

Review images are generated under `build/parity/wide/`; this is temporary build output. Archive it between sizes if you need to retain each render set.
