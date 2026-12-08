# Host dashboard reference redesign

The approved reference supplied on 28 November 2026 replaces screen 24's original SVG layout. This is a native Flutter screen; the screenshot and phone frame are not used as a background.

## Layout and behavior

At a 390 px viewport with 47 / 34 px safe areas, the screen uses 16 px content margins, a 48 px account avatar, a 160 px blue availability card, a Call Preferences heading above the separate Voice/Video panel, and four 78 px metric cards. The cream background has blue and coral glows with thin white arcs. The [app-wide responsive viewport](responsive-layout.md) now sizes the entire application; the dashboard distributes spare vertical space between sections and ends its content 16 logical pixels above the floating navigation. The floating navigation uses the approved blue accent and rounded glass surface only on the dashboard root. Other shell screens retain their existing appearance.

The header reads the account name and authenticated photo from the shell summary. Tapping the avatar opens the existing account drawer. Voice and Video switches use the existing server-confirmed preference writes. The visible Chat switch and Languages card are removed to match the reference. The heading keeps its left icon, centers the title vertically, and removes the helper line. The Voice/Video rows use centered titles without descriptions to match the supplied detail reference. The Go Online action still opens the permissions, languages, and terms checklist when requirements are missing. Existing lease ownership, reconnect, foreground renewal, background expiry, pending-write, and error handling remain connected.

The date is the current local date from the injectable clock. It is a label rather than an unimplemented date filter. The bell is decorative until a notification inbox exists; it has no invented unread badge or tap action.

The four metric cards show measured values only when `GET /host/stats` reports `available: true`. Until then they show em dashes and “Activity and earnings aren’t available yet.” Loading uses skeletons, and failed statistics offer retry. Sample numbers from the reference occur only in test fixtures.

## Online feedback

After this device's Online state is confirmed, a pale green gradient fills the action from left to right over 650 ms. The label remains Go Offline while online, using dark green text. Returning offline, losing connection confirmation, or another device owning presence drains the fill over 350 ms.

The headphone PNG makes one gentle, damped 1.1 second ring on entry to Online. It stays still on initial loading, heartbeat writes, and reconnects. The explicit successful Online action sends one native `HapticFeedback.lightImpact`; failed requests and blocked requirements stay silent. System Reduce Motion makes the fill immediate and keeps the headphones still. Haptic feel requires a physical phone.

## Artwork provenance

- Mode: built-in imagegen.
- Asset: [host_dashboard_headphones_v1.webp](../../apps/mobile/assets/art/host_dashboard_headphones_v1.webp).
- Transparent PNG, generated for the card; registered separately from the historical SVG asset registry.
- Input: the user-supplied dashboard screenshot, used as a style reference for the headphones and heart only.
- No external stock image or attribution requirement was introduced.

Generation prompt:

> Use case: stylized-concept. Asset type: small transparent 3D illustration for a Flutter mobile dashboard availability card. The attached image is a STYLE REFERENCE ONLY: reproduce only the pale lavender headphones-and-heart artwork in the upper right of its blue availability card. Generate a brand-new isolated front-facing pair of rounded over-ear headphones, thick softly inflated white/periwinkle ear cushions, smooth arch with a pale lavender outer rim and white inner rim, a small puffy white heart floating between the ear cups, and three short pale lavender emphasis strokes to the upper left. Soft polished clay-like 3D material, gentle highlights, no hard outlines, no floor shadow. Keep the arch opening and all surrounding areas genuinely transparent. Center the complete object on a square canvas with about 8 percent transparent padding. No text, no UI, no cards, no blue backdrop, no phone, no person, no logos. The reference has a cool white and lavender object intended to sit on saturated royal blue. Preserve that palette and silhouette.

## Verification

The [offline emulator capture](images/host-dashboard-native.png) and [Online capture](images/host-dashboard-online.png) show the development account with real shell identity and unavailable metrics. The Online capture shows the completed pale green fill. The account photo is existing account data, not part of the generated headphones asset.

The reference fixture in `apps/mobile/test/unit/host_dashboard_layout_test.dart` renders at 390 × 824, with safe areas, test identity, and either unavailable or measured sample metrics. It also covers all five locales at 320 × 568 with enlarged text, reconnect, other-device ownership, pending saves, loading, and retry. The test engine lacks the native emoji fallback; the Android emulator confirms the waving-hand emoji renders correctly.

Reproduce review images from `apps/mobile`:

```sh
DILKI_DASHBOARD_PREVIEW=/tmp/host-dashboard-live.png \
DILKI_DASHBOARD_REFERENCE_PREVIEW=/tmp/host-dashboard-reference.png \
flutter test --no-pub test/unit/host_dashboard_layout_test.dart --plain-name 'reference layout'
```

119 affected dashboard layout, readiness, controller, and history tests passed for this update, including animation timing, Reduce Motion, and haptic call counts. Earlier discovery, logout, and shared shell parity checks remain unchanged. Production Dart analysis and the content gate passed. The development debug APK built successfully.

Manual checks on the installed Android emulator confirmed Voice changes persist after force-stop/reopen, Go Online exposes missing permissions, granting permissions allows Online, Go Offline clears the state, and the account avatar opens the drawer. The updated action and compact preference layout were also reviewed on the emulator. Android vibration history recorded the native app haptic after successful Online confirmation; physical intensity remains device-dependent. The account was left offline with both Voice and Video enabled.

The former screen 24 SVG comparisons are obsolete for all dashboard states. No parity tolerance or mask was increased. Screen 25 and shared shell parity remain enforced against their unchanged references. Exact pixel parity requires an exported design source; the supplied raster reference guided the reconstruction and visual review.

Runtime artwork was losslessly repacked as WebP on 6 December 2026 for the 50,000,000-byte Android budget. Decoded RGBA pixels and dimensions are identical. Original PNGs remain in the ignored `.local/voice/leaderboard-art-history/` folder.
