# Host earnings artwork

The owner requested a new high-quality PNG on 4 December 2026 because the small illustration extracted from the reference was unclear. The built-in image generation tool created the replacement; no API key or new app dependency was needed.

- Full-resolution transparent source: [1254 × 1254 PNG](assets/host-earnings-wallet-source.png).
- Bundled asset: [384 × 384 RGBA PNG](../../apps/mobile/assets/art/host-earnings-wallet.png), 32,815 bytes. It renders in a 68 × 75 logical-pixel slot, retaining more than enough resolution for a 3× display.
- Alpha is preserved. Resizing uses Sharp without changing the drawing. The full source stays outside Flutter's asset bundle.
- Production portraits come from the signed-in host and authenticated call/chat participant-photo routes. Reference portraits exist only in widget-test fixtures.

## Generation prompt

Use case: stylized-concept. Asset type: high-resolution mobile host earnings illustration, transparent PNG. Create one premium 3D wallet icon matching this visual description: an open small wallet in a three-quarter view, rounded glossy lavender body blending into periwinkle blue on the right, slightly tilted clockwise, a blue flap/strap across its right side with a small circular gold button; one large bright gold coin emerging from behind the wallet, coin has a simple embossed circular ring, a second very subtle rim behind it. Three small gold four-point sparkles surround the top corners. Soft rounded bevels, polished translucent glass-like purple material, gentle studio lighting from upper left, tasteful subtle ambient contact shadow only beneath the object, crisp silhouette and fine details. Match a pastel cream/lavender fintech app style. Isolated single object centred in a square canvas, fills 86% of canvas height, transparent alpha background, high resolution 1024x1024 or higher PNG, clean anti-aliased edges. No text, no letters, no rupee symbol, no logo, no frame, no UI, no background gradient, no ground plane, no texture noise. Strong visual clarity at 68 logical pixels.
