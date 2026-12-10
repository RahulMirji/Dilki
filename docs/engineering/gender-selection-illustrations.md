# Gender selection illustrations

On 29 November 2026, the gender-selection screen received two new adult character portraits, generated with the built-in imagegen tool to match the app's role-selection and verification illustrations.

## Assets and references

- [Male portrait](../../apps/mobile/assets/art/gender_male_v1.webp): warm skin, dark waved hair, light stubble and a periwinkle-blue shirt.
- [Female portrait](../../apps/mobile/assets/art/gender_female_v1.webp): warm skin, long dark wavy hair and a coral shirt.
- Style reference 1: [verification illustration](../../apps/mobile/assets/art/3.0x/hero_verify.webp).
- Style reference 2: [role-selection illustration](../../apps/mobile/assets/art/4.0x/hero_girl_clean.png).
- [Installed Android screen](images/gender-selection-native.png).

Both references supplied style guidance. The generated subjects are illustrated adults. The two outputs are 1254 × 1254 RGBA PNGs with real transparency, copied into the project without altering their generated pixels. Originals remain in the local image-generation archive.

The screen composes the two portraits in its existing 150 px hero slot and reuses them in the 56 px choice thumbnails. Native blue/blush circles and decorative strokes use the shared theme. Thumbnail decoding follows the current display pixel density. The existing selection, locked-state, confirmation and save controller remain connected.

The custom assets are registered in `GenderArt` and the content gate, separately from the generated historical SVG artwork registry.

## Male generation prompt

Use case: illustration-story. Asset type: transparent character portrait for the Dilki mobile gender-selection screen, reused in a 144-pixel hero and a 56-pixel choice thumbnail. Input image 1 and input image 2 are STYLE REFERENCES ONLY: match the polished adult Indian character illustration in these existing app assets. Style: premium warm editorial illustration, refined semi-realistic facial drawing, soft painted gradients, clear dark-brown expressive eyes, naturally proportioned adult face, carefully shaped hair strands, restrained dimensional shading, clean crisp silhouette. This is an illustration, not a photograph, not 3D plastic, not a flat emoji or childish mascot. Composition: square canvas, one front-facing adult head-and-shoulders bust, full head/hair visible with around 6 percent breathing room, head about 60 percent of canvas height, shoulders reaching near both side edges, upper chest visible, bottom bust ends in a smooth shallow curved silhouette. Eye level and frontal posture, relaxed welcoming closed-mouth smile. Transparent background throughout around the person, genuine alpha; no halo, no circle or rectangle, no props, hands, phone, symbols, decorations, UI, text, lettering, watermark or logos. Keep facial detail readable at thumbnail size and use the warm skin and dark navy/brown detail palette of the reference. Subject: one friendly adult Indian man in his late twenties, warm medium brown skin, short dark-brown softly waved hair with a tidy natural side sweep, subtle light stubble, gentle confident expression. Wear a plain periwinkle-blue crew-neck T-shirt, Dilki blue #5875FF. Match the age, finish and gentle illustrative treatment of the reference woman while clearly depicting a man. No other characters.

## Female generation prompt

Use case: illustration-story. Asset type: transparent character portrait for the Dilki mobile gender-selection screen, reused in a 144-pixel hero and a 56-pixel choice thumbnail. Input image 1 and input image 2 are STYLE REFERENCES ONLY: match the polished adult Indian character illustration in these existing app assets. Style: premium warm editorial illustration, refined semi-realistic facial drawing, soft painted gradients, clear dark-brown expressive eyes, naturally proportioned adult face, carefully shaped hair strands, restrained dimensional shading, clean crisp silhouette. This is an illustration, not a photograph, not 3D plastic, not a flat emoji or childish mascot. Composition: square canvas, one front-facing adult head-and-shoulders bust, full head/hair visible with around 6 percent breathing room, head about 60 percent of canvas height, shoulders reaching near both side edges, upper chest visible, bottom bust ends in a smooth shallow curved silhouette. Eye level and frontal posture, relaxed welcoming closed-mouth smile. Transparent background throughout around the person, genuine alpha; no halo, no circle or rectangle, no props, hands, phone, symbols, decorations, UI, text, lettering, watermark or logos. Keep facial detail readable at thumbnail size and use the warm skin and dark navy/brown detail palette of the reference. Subject: one friendly adult Indian woman in her late twenties, warm medium brown skin, long dark-brown softly swept wavy hair framing her face, expressive natural brows, gentle confident expression. Wear a plain coral crew-neck top, Dilki coral #FF5366. Match the premium illustrated woman already used in the role/verification references, with a fresh symmetrical frontal portrait made for the gender-choice pair. No other characters.

## Verification

47 focused onboarding, form-navigation and shared-viewport tests passed. All nine gender fixture states rendered without overflow at 320 × 568 and 448 × 997: unselected, each selection, each confirmation dialog, saving, locked re-entry, error and offline. Production Dart analysis, the content gate and the development debug APK build passed.

The APK is installed on the Android emulator. The updated hero and both option portraits were inspected on the actual unselected gender screen. No gender choice was confirmed during visual review.

The original screen 04 SVGs retain the old illustrations and earlier layout. They are historical references for this change. A diagnostic render of the pre-change `GenderView` already differed by 11.44% in the Nothing-Selected frame. The updated portrait renders support visual review and layout checks; they do not claim strict pixel parity with those obsolete SVGs. Existing thresholds and masks remain unchanged.

Runtime artwork was losslessly repacked as WebP on 6 December 2026 for the 50,000,000-byte Android budget. Decoded RGBA pixels and dimensions are identical. Original PNGs remain in the ignored `.local/voice/leaderboard-art-history/` folder.
