# Pixel parity tests

Each test renders one design frame's state in Flutter at 390 x 844, device pixel ratio 3
(1170 x 2532, the frames' iPhone insets 47 / 34), and compares it with the PNG that
`tool/design/render_frames.mjs` renders from the frame's SVG. Fixture data that fills a screen
lives only in the test files; `lib/` never sees it.

```sh
node tool/design/render_frames.mjs --only 01 01.1 02 03   # reference PNGs -> build/parity/expected
flutter test test/parity                                   # fails when a frame is over the limit
PARITY_ENFORCE=0 flutter test test/parity                  # record only (calibration)
PARITY_REQUIRED=1 flutter test                             # also fails when a reference is missing
```

Outputs, all under `build/parity/` (git-ignored):

| Path | Content |
|---|---|
| `actual/<frame>.png` | The Flutter render |
| `diff/<frame>.png` | Red: pixel over the tolerance. Gray: within it (the frame, faded). Light blue: masked |
| `report.jsonl` | One line per run and frame: `differing_pct`, `mean_delta`, `p99_delta`, `compared` |

A frame without a reference PNG is skipped, not passed. Run the renderer first. On a clean
checkout every parity test skips (`~512` in the counter) and `flutter test` still ends
"All tests passed!"; run with `PARITY_REQUIRED=1` (a merge check, CI) to make a missing reference
fail instead.

## Missing-reference capture in CI

GitHub Actions sets `PARITY_CAPTURE_MISSING=0`. A frame whose reference is missing still runs its widget setup and layout/interaction assertions, then reports the same skipped comparison. The harness checks reference availability before raster capture and PNG encoding, avoiding hundreds of unused image exports. References that exist still receive the same pixel comparison and frozen threshold. `PARITY_REQUIRED=1` still fails for a missing reference.

Local runs keep missing-reference captures enabled by default. Explicit `PARITY_SIZE` exports always write their requested images, including when missing-reference capture is disabled. The workflow retains all four shards, fail-fast behavior, its ten-minute shard deadline and the required aggregate check; no skipped/cancelled shard counts as successful.

## Responsive catalog checks

`DILKI_RESPONSIVE_TEST=1` wraps each full-screen fixture's Navigator with production `AppViewport`. Combined with `PARITY_SIZE`, this renders every catalog state at the requested window size and exercises its layout assertions. It does not claim pixel parity with a differently sized reference. Component specimen sheets retain their export canvas. Captures include the complete viewport, while `frameContext()` remains inside the Navigator for modal interactions.

```sh
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=320x568 flutter test --no-pub test/parity
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=448x997 flutter test --no-pub test/parity
DILKI_RESPONSIVE_TEST=1 PARITY_SIZE=600x1024 flutter test --no-pub test/parity
```

See [the app-wide layout policy](../../../../docs/engineering/responsive-layout.md) for scaling, scrolling, safe areas, and regression coverage.

## Known: the brand name and the logo
The design set is pinned to a commit that still carries the old product name (78 of its 512 frames draw it in a text element) and still uses the older logo art. Until the set is regenerated, frames that draw either one differ from the app. Measured on the pilot frames (2026-11-20): the three 01 Splash frames and the four 01.1 Language Sheet frames are over the limit, with or without the rename, and the rename moves them by 0.1 to 0.44 percentage points. Do not tune the threshold or the app to hide this. Regenerate the design set (ADR-0002).

Screen 06 Profile Setup follows the user-supplied reference as of 26 Nov 2026: frosted pill fields, a rounded gradient action, an editable centered avatar, feedback above the title, label icons and responsive spacing replace the original frame geometry. Colors, typography, gradients and the background use the shared Dilki theme. Its original SVG references remain unchanged and differ intentionally; record-mode renders support visual review but do not prove pixel parity. `test/unit/profile_setup_layout_test.dart` checks field/action sizing, interaction callbacks, safe areas, keyboard access, translations and large text. Re-export the approved design references before enforcing pixel parity for the revised screen; no tolerance or mask was widened for this change.

Screen 68 Legal Viewer replaces the small centered `Updated Terms` top bar and removes the `We've updated our Terms` banner above the document: the top header centers the document's H2 title (`Terms of Service`) and version/effective-date subtitle alongside the back button above the reading progress bar, and the Hindi terms fixture translates all five Terms of Service sections cleanly for Dilki (`68_Legal-Viewer_Hindi`, `68_Legal-Viewer_Blocking-Unchecked`, `68_Legal-Viewer_Blocking-Checked`). Its original SVG references remain unchanged and differ intentionally.

## The frozen threshold

Frozen at Checkpoint A from the 30 pilot frames (01, 01.1, 02, 03). It holds for all four UI phases.

| Rule | Value |
|---|---|
| Pixel differs | Largest channel difference above **24 / 255** (`parityTolerance`) |
| Frame passes | At most **1.0 %** of the compared pixels differ (`parityMaxDifferingPct`) |
| Always masked | Status bar time `(30, 12, 60, 26)`, status icons `(284, 10, 82, 26)`, home indicator `(120, 820, 150, 16)` (logical px). The OS draws its own |
| Masked in Keyboard-Open frames | The drawn keyboard `(0, 553, 390, 291)` (`keyboardMask`). The OS draws its own |

Pilot result: worst frame 0.49 %, mean 0.25 %, p99 of the per-pixel difference 2 to 4 out of 255.
What is left is glyph anti-aliasing (Chrome and Flutter rasterize the same font slightly
differently) and the listed exceptions.

A mask or a per-frame limit (`maxDifferingPct:`) is allowed only for a deviation listed below,
with a comment at the call site that points here. The PR of the phase lists them again.

## Exceptions

| Frame | What differs | Why | Handling |
|---|---|---|---|
| 04 Gender artwork | Two detailed character portraits replace the old hero and choice thumbnails | Requested artwork refresh, 29 Nov 2026; see [assets and prompts](../../../../docs/engineering/gender-selection-illustrations.md) | Original SVGs are historical. Nine-state responsive renders and existing onboarding controller/interaction tests verify the update. The pre-change screen already differs from its cached SVG; no threshold or masks were widened |
| 40 Profile & Settings, 40.1 Edit Profile and 00.1 Side Drawer | Shared owner settings, wallet/history placement, avatar carousel, locked fields, compact editor, skeleton identity and compact drawer | Approved profile and drawer redesign, 29 Nov 2026 | Obsolete SVG comparisons are retired. `settings_a_test.dart`, `profile_design_test.dart`, `profile_edit_contract_test.dart`, `side_drawer_design_test.dart` and `profile_logout_test.dart` cover API contracts, layouts, localized/large text, loading/error states and interactions. Deletion and unchanged bottom-bar parity remain. Re-export approved references before adding new pixel comparisons; no tolerance or masks were widened |
| 24 Host Dashboard, all states and readiness sheets | Complete native reconstruction of the user-supplied image, real identity, Voice/Video preferences, honest metrics, scoped navigation and responsive readiness | Approved dashboard redesign, 28 Nov 2026; see [design and artwork provenance](../../../../docs/engineering/host-dashboard-design.md) | Obsolete screen 24 comparisons replaced by `test/unit/host_ops_dash_test.dart`, `host_dashboard_layout_test.dart`, and `host_discovery_test.dart`. Loading/Error have layout and retry coverage. Unchanged screen 25 and shared shell keep SVG parity. Re-export approved screen 24 references before enforcing new pixel parity; no tolerance or masks were widened |
| 10 Waiting, Taking-Longer, Offline; 11 Approved, Rejected and Permanent Rejection | Centered responsive status layouts, no guest exit, matching approval/retry illustrations, native success animation and explicit admin reasons | Requested host-completion and rejection redesign, 28 Nov 2026 | Obsolete frame comparisons replaced by layout, accessibility and API-flow tests in `test/unit/host_completion_test.dart` and `test/unit/host_rejection_test.dart`; banner parity stays covered |
| 02, 00C phone field | No chevron after the dial code | Sign-in is India only (product decision, 30 Oct 2026): the country segment shows +91 and opens nothing. Its space stays, so the number keeps the frames' x | Within the limit |
| 02 Country-Picker | Not built | Same decision: there is no country list | No test |
| 01, 01.1, 02, 03 | Centered groups move 1 to 3 px sideways: language pill, inline messages, the 02 notice row, button label with arrow | The generator centers with an approximate width table (`tw()` in `_gen/lib.py`); Flutter centers the real glyphs | Within the limit |
| 02 Blocked-Number | The message wraps after "contact" | The copy is 1.8 px wider than its 314 px box with real glyphs; the frame draws one line. The copy is a placeholder (PRD D8, `tasks.md` T-11) | Within the limit; recheck with the final copy |
| 03 Resend-Sending | "Sending a new code…" row is centered | The frame puts it at a fixed x (140 / 156), off center | Within the limit |
| 02 Keyboard-Open | Caret after the typed digits is a fraction of a px off | The frame places it with `tw()`; the app 2 px after the real glyphs | Within the limit |
| 00 Badge-2-Digits, Badge-99-Plus | The badge is 2 to 3 px wider and its text 1 px to the right | The generator sizes the badge with `tw()`; the app with the real glyphs. The bar is translucent, so the tab content behind it (13 in the frame, the plain background in the test) shows through too | Limit 1.25 % |

Deviations the goldens do not show (behavior, not pixels):

- 01.1 Hindi-Selected: the frame keeps "English" in the pill behind the sheet. The app shows the
  name of the current language there.
- 01 Low-Power: drawn like Ready. There is no animation asset yet, so both are static.
- 06 Photo-Sheet and 06 Crop: the avatar opens the
  app's own live camera (`LiveCameraView`), the shutter closes it with the photo, the shot
  is cut to its centered square without a screen or a button, and it is kept in memory only (no upload;
  the backend takes none yet). The widgets and their frames stay for 40.1 and 26 (Crop) and the component
  gallery.
- Status bar and home indicator come from the OS, on Android with different insets.

## Rendering rules that keep frames in parity

Follow these on every new screen; each fixed a measurable offset in the pilot.

- **Text** goes through `FText` (or `FText.rich`) with an `AppText` style. The forced strut puts
  each baseline at `top + (lineHeight - size) / 2 + 0.78 * size`, the generator's rule. SkParagraph
  then paints glyphs at the baseline rounded to a whole logical px; `FStyle.paintShift` moves the
  painted text back (a 16/22 label was 0.48 px high without it). Text drawn at an explicit
  baseline uses `BaselineBox`.
- **Text fields** wrap the `TextField` in `Transform.translate(Offset(0, style.paintShift))`, run
  with `showCursor: false` and draw `FieldCaret` (2 x 22, vertically centered in the field, 2 px
  after the text). Flutter's own caret sat 2.7 px higher.
- **Shadows** (`feDropShadow`) use `MaskFilter.blur(BlurStyle.normal, sigma)` with the SVG
  `stdDeviation` as sigma (`AppShadows`, `paintSvgShadow`), not `BoxShadow`.
- **Gradients** use `SvgGradient` (objectBoundingBox, so diagonals skew with the box as in SVG).
- **Art** is the PNG exported from the frames (`tool/design/export_art.py`), **icons** are
  `LucideIcon` with the frame's stroke width.

## Adding a frame

1. Render its reference: `node tool/design/render_frames.mjs --only <screen id>`.
2. Build the state from widget inputs and test fixtures, then call
   `expectParity(tester, '<frame file name without .svg>')`.
3. Look at `build/parity/diff/<frame>.png`, not only the number: a small but solid red shape is a
   real error even under the limit.

The reference PNGs depend on the Chrome version (`render_frames.mjs` prints it). After a Chrome
update or a design change, re-render with `--force` and rerun.
