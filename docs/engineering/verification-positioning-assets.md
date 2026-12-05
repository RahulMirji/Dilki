# Verification positioning guide assets

Generated on 26 November 2026 with the built-in imagegen tool, using the project owner's supplied AI woman as the identity reference. These are instructional examples, not live camera frames or automatic face-detection results.

| Example | Asset |
|---|---|
| Face centered | [position_correct.webp](../../apps/mobile/assets/verification/position_correct.webp) |
| Face outside the guide | [position_incorrect.webp](../../apps/mobile/assets/verification/position_incorrect.webp) |

Both assets were generated as 1536 × 1024 PNGs and converted to lossless WebP on 30 November 2026 to reduce the APK size. Decoded RGBA pixels and dimensions were verified identical before changing the asset paths. The application draws the dotted guide, vector check/cross, labels and controls separately so they remain sharp, responsive and localized. The content gate permits these two positioning examples alongside the approved host-status assets in `assets/verification/`.

The screen displays correct, incorrect, correct and incorrect for two seconds each after language and script setup. Skip and Replay remain explicit controls. Completion returns to the live camera without recording. The eight-second sequence pauses while hidden and restarts when visible again.

## Centered portrait prompt

Use case: identity-preserve. Produce a standalone AI-generated portrait asset for a mobile video-positioning tutorial using the supplied woman as the strict identity and appearance reference. Keep the SAME adult Indian woman, recognizable face, warm brown skin, long dark wavy hair, small gold earrings, plain coral crew-neck T-shirt, relaxed forward gaze and neutral expression. Preserve the refined semi-realistic style of this AI character and her natural adult proportions. Keep a softly lit beige-gray indoor wall backdrop. Render a WIDE 3:2 landscape image, about 1536x1024. Place her face exactly at the horizontal CENTER. Include full hairline and head with a little space above, chin, neck and upper chest; head height about 65 percent of image height. Eyes level, face straight toward camera. This is the CORRECT positioning example. IMPORTANT: remove ALL interface graphics from the reference: NO dashed face guide, NO timer, NO text, NO icons, NO checkmarks, NO phone frame, NO rounded border, NO screen or card. Full-bleed rectangular image edge to edge; the app will draw its own guide, check, timer and border. Do not change her shirt, identity, pose or hair styling, and do not beautify into a different person.

## Off-center portrait prompt

Use case: identity-preserve / precise-object-edit. Make the INCORRECT face-positioning companion to this approved AI portrait. Preserve this SAME adult woman, exact recognizable face, warm brown skin, hair, coral shirt, earrings, expression, frontal pose, size, lighting, wall background, rendering style and 3:2 landscape canvas dimensions. Change ONLY her horizontal position in the canvas: shift her entire head and torso far to the RIGHT, so the center of her face is at about 85 percent of the image width. Crop part of her right shoulder and right-side hair naturally at the right edge. Leave the left half of the image showing the SAME neutral wall, with its existing lighting. Her face should be clearly off center, demonstrating how a person can fall outside a centered face guide. DO NOT shrink her, zoom out, change expression, tilt her head, change clothing, move her vertically or alter her identity. No extra woman, no ghost/double face. NO UI, no dashed guide, no border, no icons, no check/cross, no timer and no text. Full-bleed standalone rectangular portrait asset. Match the approved source closely enough that alternating these two pictures reads as the same woman demonstrating correct and incorrect framing.
