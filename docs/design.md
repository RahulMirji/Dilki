# Frndu Design System (Compact)

Version 1.0 · Status: Foundation / MVP · Companion to `PRD.md` · Full original: `docs/archive/design.full.md`

## 1. Brand Direction

| Item | Value |
|---|---|
| Product | Frndu, mood-first social connection app |
| Direction | Warm, expressive, modern, human, social |
| Not | Generic chat app, dating app, social feed |
| Must communicate | Human connection, emotion, conversation, safety, playfulness (not childish), modern consumer quality, Indian-first accessibility with global polish |
| Principle | **Cream is the world. Blue is connection. Coral is emotion.** Use the palette consistently; never decorate every screen with every color |
| Personality | Warm not clinical · Expressive not chaotic · Friendly not childish · Premium not luxury · Playful not cartoonish · Social not dating-focused · Modern not futuristic |
| Product idea | "You came here because you feel something. Frndu helps you find someone who understands it." |
| Loop | FEEL → DISCOVER → TALK → CONNECT → RETURN |

Golden rules: (1) one screen = one primary decision; (2) one primary CTA per screen; (3) cream creates warmth; (4) blue = connection; (5) coral = emotion; (6) navy = hierarchy; (7) whitespace is a feature; (8) conversation before content; (9) safety never hidden; (10) human before technological.

Priority order on conflict: Consistency > Novelty · Usability > Decoration · Real-device usability > Pixel-perfect concept · Coherent app > Beautiful isolated component.

Do / Don't: Do use generous whitespace, obvious hierarchy, cream canvas, rounded components, subtle shadows, conversational copy, default accessibility, focused screens. Don't use gradients everywhere, every brand color on every component, heavy shadows, pure black text, all-coral buttons, card-only screens, mixed icon styles, vanity metrics (Instagram-style), overloaded screens, decoration that competes with content.

## 2. Color Tokens

| Token | HEX | Usage |
|---|---|---|
| `colors.primary` Frndu Blue | #5B7CFA | Connection/interaction: primary actions, selected, links, active nav, focus, verification actions, key icons, progress. Info semantic |
| `colors.secondary` Frndu Coral | #E94B4B | Emotion/action: emotional or high-attention CTA, mood indicators, notifications, highlights, brand accents. Not for every button |
| `colors.background` Cream | #FFF4D6 | Main canvas: auth, onboarding, empty states, mood screens, large surfaces |
| `colors.textPrimary` Navy | #10233F | Headings, labels, user names, nav text. Never pure black `#000000` |
| `colors.textSecondary` Slate | #66758A | Descriptions, helper text, metadata, subtitles, timestamps |
| `colors.surface` White | #FFFFFF | Inputs, cards, bottom sheets, dialogs, pod cards, chat surfaces |
| Blue Tint | #EAF0FF | Selected chips/filters, active states, info banners, light blue cards |
| Coral Tint | #FDE8E8 | Mood chips, emotional highlights, warning-adjacent UI, coral selected |
| Cream Surface | #FFF9EA | Secondary cards, story surfaces, empty states |
| `colors.textTertiary` | #8794A5 | Tertiary text; inactive nav icon |
| Disabled text | #B8C0CB | Disabled text |
| Placeholder | #9AA6B5 | Input placeholder |
| `colors.border` | #E2E7EF | Input border |
| Card border | #EEF1F5 | Card/received-bubble border |
| Skeleton | #E9EDF3 | Loading skeleton |
| Disabled button bg | #D8DDE5 | Disabled button background (text #FFFFFF) |
| `colors.success` | #21A366 | Success |
| `colors.warning` | #E6A21A | Warning |
| `colors.error` | #D9363E | Real errors, serious destructive states only |
| Info | #5B7CFA | Info |
| On Brand | #FFFFFF | Text on filled brand buttons |
| Link | #5B7CFA | Links |

Rules
- Coral (brand emotion) and Error red (real error) must stay visually distinguishable.
- Semantic colors never replace brand palette.
- Max 3 text colors per normal screen unless semantic states require more.
- Text hierarchy: Primary #10233F > Secondary #66758A > Tertiary #8794A5 > Disabled #B8C0CB.

## 3. Typography

Font: **Plus Jakarta Sans** everywhere. Fallback: `Inter, system-ui, -apple-system, BlinkMacSystemFont, sans-serif`. Weights allowed: 400, 500, 600, 700 only (800/900 only for an intentional major display moment). Hierarchy comes from size, weight, color, spacing; do not bold everything.

| Style | Size | Weight | Line height | Letter spacing | Color | Use |
|---|---|---|---|---|---|---|
| Display | 36 | 700 | 44 | -0.8 | #10233F | Onboarding statements, hero |
| H1 | 32 | 700 | 40 | -0.6 | #10233F | e.g. "How should we reach you?" |
| H2 | 26 | 700 | 34 | -0.4 | #10233F | Screen titles, major sections |
| H3 | 22 | 700 | 30 | -0.2 | #10233F | Card titles, pod names |
| H4 | 18 | 700 | 26 | 0 | #10233F | Sub-headings, conversation titles |
| Body Large | 17 | 400 | 26 | 0 | #66758A | Onboarding descriptions |
| Body | 15 | 400 | 22 | 0 | #66758A | Default body |
| Body Medium | 15 | 500 | 22 | 0 | #10233F | Names, important metadata, secondary buttons |
| Label | 14 | 600 | 20 | 0 | #10233F | Form labels, category labels |
| Caption | 12 | 500 | 18 | 0 | #66758A | Timestamps, metadata |
| Button | 16 | 700 | 22 | 0 | Primary #FFFFFF; Secondary #5B7CFA | Buttons |
| Notice/Helper | 13 | 400 | 19 | 0 | #66758A | OTP info, privacy, validation, small notices |

Token sizes: display 36, h1 32, h2 26, h3 22, h4 18, bodyLarge 17, body 15, label 14, caption 12. Weights: regular 400, medium 500, semibold 600, bold 700.

## 4. Spacing

4px base grid: **4, 8, 12, 16, 20, 24, 32, 40, 48, 56, 64, 80**. Tokens `spacing.1=4, 2=8, 3=12, 4=16, 5=20, 6=24, 8=32, 10=40, 12=48, 16=64`. Avoid arbitrary values (13, 19, 27, 31) unless a specific component requires it.

| Value | Use |
|---|---|
| 4 | Icon/text micro gap |
| 8 | Compact elements |
| 12 | Related content |
| 16 | Standard component spacing |
| 24 | Section spacing |
| 32 | Major section |
| 40 | Screen-level separation |
| 48 | Hero |
| 64 | Major visual separation |

Vertical rhythm: micro 8–12 · component 16–24 · section 24–40 · major 40–64. Related items close, unrelated items farther apart.

## 5. Radius

| Token | px | Use |
|---|---|---|
| `radius.sm` | 8 | Small |
| `radius.md` | 12 | Medium |
| `radius.lg` | 16 | Standard: inputs, primary buttons, cards, images |
| `radius.xl` | 20 | Large feature cards |
| `radius.2xl` | 24 | Modal / bottom sheet |
| `radius.pill` | 999 | Pills, mood chips |

Component radii outside scale (documented): OTP box 14, chat bubble 18.

## 6. Components

Global: each reusable component has one canonical definition; variants, not copies. Sizes: touch target ≥44×44 (preferred 48×48) even if icon is 20–24.

| Component | Purpose | Dimensions | Radius | Type | Colors | States |
|---|---|---|---|---|---|---|
| Button (variants: Primary, Secondary, Destructive, Ghost) | Actions. One primary per screen; never two competing primaries | H 56, padding-x 20 | 16 | 16/700 | Primary bg #5B7CFA (navigation, verification, connection, confirmation, general) or #E94B4B (emotional, mood, attention, brand CTA); text #FFFFFF. Secondary text #5B7CFA. Destructive uses semantic error | Default; Pressed (darken 8–12%); Disabled (#D8DDE5 bg, #FFFFFF text); Loading (spinner, same size, no layout shift, interaction disabled) |
| Input | Text entry | H 56–60 | 16 | 16/500, text #10233F | Bg #FFFFFF, border 1px #E2E7EF, placeholder #9AA6B5 (400) | Empty; Focused (border 2px #5B7CFA); Filled; Error (border #D9363E, message 13/500 #D9363E); Disabled |
| OTP field | 6-digit entry | W ~48–52, H ~56 | 14 | Entered: #10233F, 700 | Focused border #5B7CFA | Empty; Focused; Filled; Error |
| Card | Surface | Padding 16 | 16 (feature cards 20) | n/a | Bg #FFFFFF, border 1px #EEF1F5, elevation `0 4px 20px rgba(16,35,63,0.06)` | Default; Pressed |
| Mood chip | Mood selection | H 40, padding 12×16 | 999 | 14/600 | Selected bg #5B7CFA + text #FFFFFF; alt emotional selection bg #E94B4B. Unselected uses tints (#EAF0FF / #FDE8E8). No random color per mood | Selected; Unselected; Pressed |
| Avatar | Identity | 40 / 48 / 56 / 72 | Round | n/a | n/a | Missing photo fallback |
| Pod card | Live space | Anatomy order fixed (below) | 16 | Title H3 | White card; coral "● LIVE" indicator (no blinking) | Live; Default; Loading skeleton |
| User card | Person summary | Reuse Card + Avatar | 16 | Name Body Medium | White card | Default; Pressed |
| Chat bubble | Messages | Radius 18; no excessive tails | 18 | Body | Sent: bg #5B7CFA, text #FFFFFF. Received: bg #FFFFFF, text #10233F, border #EEF1F5 | Default |
| Bottom navigation | Primary nav, 4–5 destinations (e.g. Home, Discover, Pods, Buddies, Profile) | Icons 24; labels 12/600 | n/a | 12/600 | Active icon #5B7CFA; inactive #8794A5; visually quiet | Active; Inactive |
| Bottom sheet | Contextual task; swipe-to-dismiss consistent across sheets | n/a | 24 | n/a | Bg #FFFFFF | Open; Dismissed |
| Dialog | Confirmation | n/a | 24 (modal) | n/a | Bg #FFFFFF | Default |
| Top bar | Screen header/back | n/a | n/a | H2/H4 | Navy text | Default |
| Icons | Lucide outline, rounded, consistent 2px stroke | 24 (nav 24, small 20) | n/a | n/a | Do not mix filled Material icons | n/a |
| Images | Photography | Image container | 16 | n/a | Natural, candid, no obvious stock | Loading; Missing |
| Skeleton | Loading | n/a | n/a | n/a | #E9EDF3; shimmer only where useful | Loading |
| Live indicator | Live state | n/a | n/a | n/a | Small coral "● LIVE"; no blink | n/a |

Pod card anatomy (do not reorder without UX reason): Status → Title → Description → Participant info → Mood/topic metadata → Action. Example: `LIVE NOW · Late Night Talks · 12 people listening · Chill · English`. Pod card answers: what is happening, who is there, what mood/topic, can I join.

Mood chips (example set): 😌 Chill · 🔥 Excited · 😴 Bored · 💬 Talkative · ❤️ Lonely · ✨ Happy.

Profile: show Name, Age, Location (optional), Mood, Languages, Interests. Do not prioritize followers, likes, follower counts, vanity metrics. Avoid Instagram-clone profiles.

Chat: visually lighter than traditional messaging apps.

Safety UI: actions Report, Block, Mute, Leave, Remove participant; always accessible, discoverable, not threatening. Semantic error red only for serious destructive states.

Logo: two smiling overlapping chat bubbles (working concept): Bubble 1 #E94B4B, Bubble 2 #5B7CFA; works in full color, monochrome, app icon, 24px mark; not overly detailed. Optional overlap: warm cream / translucent blend.

Auth screens
- Phone login hierarchy: Logo → Brand tagline → Headline → Description → Phone input → Get OTP (e.g. `GET OTP →`) → Privacy reassurance → Legal. Cream canvas, subtle blue top-right and coral bottom-left organic shapes, one primary CTA.
- OTP hierarchy: Back → Logo/brand → "Enter the OTP" → Phone number → OTP inputs → Resend → Verify OTP.

Components required by PRD but not yet specified in this file: see §16.

## 7. Component States

- Define applicable states per component: Default, Pressed, Focused, Disabled, Loading, Error, Success, Selected, Unselected (Input: Empty, Focused, Filled, Error, Disabled; Button: Default, Pressed, Disabled, Loading).
- Every major screen covers: Loading, Empty, Success, Error, Offline, Permission denied, No results, First-time user, Returning user, Returning user with data.
- Loading: never freeze UI; skeletons, button spinners, shimmer only where useful; skeletons must not resemble real content for long.
- Empty: human copy (e.g. "No Pods are live right now." + "Start one and see who joins." + CTA "Create a Pod"); illustrations sparingly.
- Error: never blame user. "That number doesn't look right. Check it and try again." / "We couldn't connect right now. Try again in a moment."
- Test with real content: short/long names, long titles, long messages, multiple languages, different phone numbers, long mood labels, missing photos, large numbers, empty states.

## 8. Layout Rules

| Rule | Value |
|---|---|
| Screen horizontal margin | 24 (20 minimum on compact); auth/onboarding 24 |
| Alignment | Strong anchors; headings, forms, inputs, buttons share the 24 edge; no random offsets or mismatched card margins |
| Hierarchy order | Primary task → primary content → secondary content → supporting info → decoration |
| Decoration | Never competes with task; absolute positioning allowed only for blobs, floating illustrations, background |
| Safe areas | No essential UI under status bar, notch, Dynamic Island, home indicator, gesture area; decorative backgrounds may extend behind |
| Keyboard | Every form screen tested with keyboard open: input visible, CTA reachable, content scrolls, focused field visible (phone login, OTP, profile, search, chat, pod creation) |
| Density | One clear action per screen; avoid too many cards, buttons, long paragraphs, competing CTAs, excess metadata |
| Proportion | Keep relative scale of heading/support text/input/CTA/secondary info; do not enlarge components randomly |

## 9. Responsive Rules

- Mobile first. Primary 390×844; also 360×800, 412×915, 430×932 (375 also checked).
- Use responsive constraints, not absolute positioning for primary UI.
- On width change: preserve hierarchy, touch targets, readability; allow wrap; adjust spacing; reflow when needed; never shrink type below readable size.
- Layouts tolerate English, Hindi, Kannada, Telugu, Tamil, Malayalam, Marathi, Bengali. No fixed-width text containers; buttons have padding for longer translations.

## 10. Accessibility

- Touch target ≥44×44 (preferred 48×48).
- Sufficient contrast; support high contrast.
- Dynamic font scaling; screen-reader labels; clear focus states; reduced motion.
- Never communicate state by color alone (error = red + icon + message).
- Readable in light and dark environments.

## 11. Motion

Soft, responsive, human; not flashy. Shared motion system across screens.

| Type | Duration |
|---|---|
| Micro interaction | 120–180ms |
| Component transition | 200–280ms |
| Screen transition | 250–350ms |

Ease-out for entrances; ease-in-out for state changes. Avoid excessive bounce, constant floating animation, infinite decorative animation, blinking live indicators. Respect reduced motion.

## 12. Visual Language

- Cream canvas; white elevated surfaces; dark navy type; blue/coral primary actions.
- Organic conversation shapes: large, low-contrast, asymmetrical, cropped by screen edges, never interfering with content (not generic circles). Login/OTP screens set this language.
- Two-overlapping-speech-bubbles identity (Person A + Person B = Connection): blue + coral.
- Minimal shadows: Small `0 2px 8px rgba(16,35,63,0.05)`; Medium `0 6px 24px rgba(16,35,63,0.08)`; Large `0 12px 40px rgba(16,35,63,0.10)`. No dark/heavy shadows; cards read as surfaces.
- Rounded UI, generous whitespace, large expressive type, expressive but mature.
- Approved reference: login/OTP direction (warm cream canvas + organic blue/coral corners + navy type + white inputs/cards + blue/coral actions + two-bubble identity). All screens must belong to it.

Microcopy: conversational, human. Prefer "How are you feeling?", "Who do you want to talk to?", "Someone's waiting to chat.", "Start a Pod.", "Find people like you." Avoid corporate language ("Discover social networking opportunities", "Initiate a conversation", "Submit your preferences").

## 13. Consistency Rules (mandatory)

- Design components in app context: where it appears, user action, surrounding components, screen hierarchy, previous/next screen.
- Reuse before creating: check existing component, reuse, extend only if needed, new only for genuine UX need. No `ButtonV2`, `NewCard`, `BetterInput`, `SpecialPodCard`.
- One source of truth per component (PrimaryButton, InputField, Avatar, MoodChip, PodCard, UserCard, BottomSheet, TopBar, BottomNavigation, ChatBubble); change propagates everywhere.
- Variants, not redesigns (same typography, radius, spacing, interaction, accessibility).
- New screens inherit the global system; no new font, primary color, radius style, shadow language, button height, icon style, spacing system or type hierarchy. To change: update system first, then apply systematically.
- Anatomy stays predictable when a component is reused.
- Use tokens (`color.primary`, `spacing.4`, `radius.lg`, `font.size.body`, `font.weight.semibold`), not raw values. One-off values only with documented reason (safe-area, platform behavior, complex illustration, accessibility, content-driven layout).
- Components scale across 360/375/390/412/430 via constraints.
- Same interaction behaves the same everywhere (back, swipe-to-dismiss sheets, confirmations).
- Navigation patterns limited to: push screen, modal, bottom sheet, full-screen flow, tab navigation.
- Shared motion system.
- Redesign procedure: understand flow → identify purpose → preserve functionality → apply system → compare with neighboring screens → check spacing/type/components/colors/states → finalize. A redesign must not look like another app.
- Principle: a new screen feels designed at the same time, by the same system, for the same product (one language, one component system, one token system, one interaction language).

## 14. Design Review Checklist

- Brand: looks like Frndu; colors correct; logo treatment consistent.
- Typography: family, size, weight, hierarchy, line height.
- Components: existing reused; variants documented; dimensions consistent; states covered.
- Layout: margins, spacing tokens, alignment, rhythm, no clutter.
- Responsive: 360 / 390 / 430; long text; keyboard.
- Interaction: targets ≥44; loading, error, disabled, focus states.
- Product context: fits flow; consistent with adjacent screens; reuses patterns; solves the problem; primary action obvious.

## 15. Implementation Tokens

```text
colors.primary=#5B7CFA  colors.secondary=#E94B4B  colors.background=#FFF4D6  colors.surface=#FFFFFF
colors.textPrimary=#10233F  colors.textSecondary=#66758A  colors.textTertiary=#8794A5
colors.border=#E2E7EF  colors.success=#21A366  colors.warning=#E6A21A  colors.error=#D9363E
radius.sm=8 md=12 lg=16 xl=20 2xl=24 pill=999
spacing.1=4 2=8 3=12 4=16 5=20 6=24 8=32 10=40 12=48 16=64
font.family=Plus Jakarta Sans
font.size: display36 h1 32 h2 26 h3 22 h4 18 bodyLarge17 body15 label14 caption12
font.weight: regular400 medium500 semibold600 bold700
```

## 16. Cross-Document Status (unresolved, no decisions changed)

PRD components with no definition here yet: host card, status badge (Online/Busy/Offline), diamond balance pill and diamond glyph, rating stars, level badge, persistent top banner, toast/snackbar, segmented tabs, switch, slider, stepper, timeline, progress ring, waveform, camera viewfinder, call controls/in-call overlays, incoming-call overlay, charts/heatmap, list row, date picker, dropdown, upload/attachment picker, accordion (FAQ), countdown, Lottie gift animation.

Design elements with no PRD counterpart: Pods / Pod card, Mood chips/Mood UI, Buddies tab, story surfaces, "Remove participant". See `PRD.md` §16 D1–D3.

Open design issues (facts; decision needed from designer/client):
- Contrast (computed): #FFFFFF on #5B7CFA 3.68:1; on #E94B4B 3.77:1; #5B7CFA text on cream 3.36:1, on white 3.68:1; #66758A on cream 4.28:1; #8794A5 on white 3.08:1; placeholder #9AA6B5 on white 2.47:1. 16px/700 button text is not WCAG "large text"; PRD NFR targets WCAG AA. Full validation requires manual testing with assistive tech.
- Plus Jakarta Sans covers Latin, Latin Extended, Cyrillic Extended, Vietnamese; it has no Devanagari. Hindi UI (PRD) and §9 Indic layouts need a paired Indic font; fixed line heights above may clip Indic scripts.
- Only a light palette is defined; PRD §4.3 requires Light/Dark with system default.
- Radii 14 (OTP) and 18 (bubble) are outside the radius scale (listed in §5).
- PRD status colors (Online green, Busy red, Accept green, Decline/End red, yellow low-balance banner, red Confirm Switch) are not mapped to tokens; coral vs error red separation applies.
- PRD Screen 16 has three bottom-bar CTAs (Message, Voice, Video) vs rule "one primary CTA per screen".
