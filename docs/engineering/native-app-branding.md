# Native app branding

| Field | Detail |
|---|---|
| Status | Owner-approved chat-and-heart logo applied on 10 December 2026. |
| Purpose | Replace the default Flutter launcher and launch-window artwork with Dilki branding. |
| Related | [Phone login design](phone-login-redesign.md), [size budget](mobile-size-budget.md), [calling handoff](foreground-voice-calls.md) |

## Approved artwork

The owner selected the clean coral/periwinkle speech bubbles with a heart opening, from the attached brand board. This selection supersedes the later male/female profile exploration. The source mark is [dilki-mark-v2.png](../../apps/mobile/assets/logo/dilki-mark-v2.png), with real transparent alpha outside the mark and inside the heart. The cream canvas is `#FFF4D6`; the wordmark uses the app's bundled Plus Jakarta Sans Bold in navy `#10233F`.

The source stays outside Flutter's asset bundle. Flutter loads the smaller lossless [dilki-brand-mark-v2.webp](../../apps/mobile/assets/art/dilki-brand-mark-v2.webp). Existing illustrations and historical artwork remain available; this change covers the launcher, native launch windows and Flutter startup brand.

## Reproduce exports

The deterministic [exporter](../../apps/mobile/tool/export_native_branding.py) requires Python 3.12+ and Pillow. It writes Android legacy launchers, the adaptive foreground, native launch artwork, every existing iOS AppIcon entry, three iOS launch-image scales and the Flutter mark. It uses the source alpha bounds for placement and preserves the mark's colors and transparency.

```sh
python3 apps/mobile/tool/export_native_branding.py
python3 apps/mobile/tool/export_native_branding.py --check
```

Android 12+ explicitly selects the mark in both day and night launch themes. Its 288 dp canvas keeps visible artwork inside the 192 dp safe circle. The adaptive icon uses a 108 dp layer with artwork inside its central 66 dp circle. These constraints follow the [Android splash specification](https://developer.android.com/develop/ui/views/launch/splash-screen) and [adaptive icon specification](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive). Older launch windows show the centered mark and wordmark on cream. iOS icons are opaque RGB; its launch storyboard centers a 192-point aspect-fit lockup on cream.

Android drawable exports use lossless WebP. The exporter verifies identical decoded RGBA pixels and dimensions after encoding. These three files use 380,614 bytes, saving 194,310 bytes against their PNG equivalents without reducing resolution or changing the artwork.

## Image provenance

The source was extracted from the owner's approved board using the built-in image generation tool, in `background-extraction` mode with `transparent_background: true`. The fallback CLI was not used. Final prompt:

> Use case: background-extraction. Prepare the EXACT APPROVED Dilki chat-and-heart symbol as a production asset.
>
> Extract ONLY the large symbol at the upper left of the supplied brand board. Preserve its exact outline, proportions, subtle color shading, coral left speech bubble, periwinkle blue right speech bubble, two small chat tails, and central heart-shaped negative space. The symbol has NO human profiles or faces. Do not redesign or add detail.
>
> Remove all cream background, the Dilki wordmark, all labels, app icon boxes, miniature marks and mockups. The output is ONE isolated chat-and-heart symbol, centered on a transparent square canvas, occupying about 90% of canvas width. Actual transparent alpha outside the symbol AND inside the heart opening. No white or cream fill inside the heart. Crisp clean edges, no shadows, no border, no rounded-square backing, no text. Match the approved reference exactly. This will become the Android/iOS launcher and launch-screen logo.

## Validation boundary

On 10 December 2026, export verification passed for 27 unique files, including Android safe-area alpha bounds and lossless WebP pixel comparisons. All native XML parsed, both Android 12+ theme variants explicitly selected the mark, and all 19 iOS icon entries matched their declared dimensions with opaque RGB.

The isolated full mobile gate passed 1,961 tests, with 436 visual checks skipped because their reference images are absent. Localization, analysis and the content gate passed. The required APK helper and independent size gate passed at 49,970,075 bytes. The installed emulator base APK matched the delivered hash; the original first-install timestamp remained intact. A cold-start recording showed the updated launcher icon and native Dilki launch mark before the existing phone login appeared. The nine non-Dart native runtime libraries match the previous APK byte-for-byte. No account reset, OTP send, purchase or withdrawal was performed. The size budget and calling handoff record the artifact and remaining physical-device acceptance.

The machine has no usable Xcode SDK or Interface Builder compiler. iOS asset and storyboard checks do not establish an iOS build or device launch; that acceptance remains pending.
