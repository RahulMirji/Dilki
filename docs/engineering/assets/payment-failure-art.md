# Payment failure illustration

The owner supplied the payment-not-completed reference on 4 December 2026. The implementation uses live Flutter text, controls, background curves and icons; only the central 3D card, receipt and red cross are raster artwork.

- Generator: built-in `image_gen.imagegen`, transparent-background mode.
- Source: [payment-failure-source.png](payment-failure-source.png), 1,254 × 1,254 RGBA.
- Runtime: [payment-failure.webp](../../../apps/mobile/assets/art/payment-failure.webp), 768 × 768 RGBA, 246,166 bytes.
- The runtime resolution exceeds the illustration's native rendered size on the current ARM64 emulator. Lossless WebP encoding preserves the resized raster's alpha and all visible pixels. The larger source stays outside the APK.
- Registry: `PaymentResultArt`; the content gate explicitly permits this asset.

## Final prompt

Use case: background-extraction. Asset type: transparent high-quality mobile payment failure illustration. Input image 1 is the user's exact visual reference. Extract and faithfully recreate ONLY the central 3D illustration: tilted rounded blue-violet credit card with small gold chip behind a white curled receipt with three lavender lines and scalloped bottom, and glossy coral-red circular badge bearing a thick white X at the upper right. Keep this illustration's shapes, proportions, orientation, material, soft lighting, pastel blue-violet palette and restrained lavender ground shadow exactly as in the reference. One isolated centered composition, square canvas, illustration filling about 85% of the canvas. Transparent alpha background including all space around the ground shadow. No screen background, no typography, no buttons, no status bar, no phone frame, no decorative page curves. Preserve crisp, smooth polished 3D edges and a translucent soft shadow. Do not add any other objects or text.

## Product copy

The reference's automatic refund and five-to-seven-business-day guarantee is not asserted by this screen. Refunds remain deferred. The two reassurance rows describe the implemented automatic credit after confirmed payment and the rule that only confirmed payments add diamonds. Cancelled checkout, timeout, declined and other failures retain their existing status and navigation behavior.
