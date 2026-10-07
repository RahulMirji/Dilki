# Frndu --- Design System & UI Decisions

**Document:** `design.md`\
**Product:** Frndu --- mood-first social connection app\
**Version:** 1.0\
**Status:** Foundation / MVP\
**Design direction:** Warm, expressive, modern, human, social

------------------------------------------------------------------------

## 1. Design Philosophy

Frndu is not a generic chat app, dating app, or social-media feed.

The visual language should communicate:

-   Human connection
-   Emotion
-   Conversation
-   Safety
-   Playfulness without looking childish
-   Modern consumer-app quality
-   Indian-first accessibility with global visual polish

### Core visual principle

> **Cream is the world. Blue is connection. Coral is emotion.**

Use the palette consistently rather than decorating every screen with
every color.

### Design personality

Frndu should feel:

-   Warm, not clinical
-   Expressive, not chaotic
-   Friendly, not childish
-   Premium, not luxury
-   Playful, not cartoonish
-   Social, not dating-focused
-   Modern, not overly futuristic

------------------------------------------------------------------------

# 2. Color System

## 2.1 Core Brand Colors

### Cobalt / Cornflower Blue

``` text
Name: Frndu Blue
HEX: #5B7CFA
RGB: 91, 124, 250
Role: Primary interaction / connection
```

Use for:

-   Primary interactive elements
-   Selected states
-   Links
-   Active navigation
-   Focus states
-   Verification actions
-   Important icons
-   Progress indicators

Blue represents **connection, communication and trust**.

------------------------------------------------------------------------

### Coral Red

``` text
Name: Frndu Coral
HEX: #E94B4B
RGB: 233, 75, 75
Role: Emotion / action
```

Use for:

-   Primary CTA when the action is emotional or high-attention
-   Mood indicators
-   Destructive actions only when appropriate with darker semantic red
-   Notifications
-   Active emotional states
-   Important highlights
-   Brand accents

Coral represents **emotion, energy and human warmth**.

Do not use coral for every button.

------------------------------------------------------------------------

### Warm Cream

``` text
Name: Frndu Cream
HEX: #FFF4D6
Role: Primary application canvas
```

Use for:

-   Authentication backgrounds
-   Onboarding
-   Empty states
-   Mood-oriented screens
-   Large background surfaces

Cream represents **warmth and emotional safety**.

------------------------------------------------------------------------

## 2.2 Supporting Colors

### Deep Navy

``` text
Name: Frndu Navy
HEX: #10233F
Role: Primary text
```

Use for:

-   Headings
-   Important labels
-   User names
-   Primary navigation text
-   High-emphasis content

Avoid pure black (`#000000`) for normal UI typography.

------------------------------------------------------------------------

### Secondary Text

``` text
Name: Slate
HEX: #66758A
Role: Secondary / supporting text
```

Use for:

-   Descriptions
-   Helper text
-   Metadata
-   Subtitles
-   Timestamps
-   Supporting information

------------------------------------------------------------------------

### White

``` text
Name: Surface White
HEX: #FFFFFF
Role: Elevated surfaces
```

Use for:

-   Input fields
-   Cards
-   Bottom sheets
-   Dialogs
-   Pod cards
-   Chat surfaces

------------------------------------------------------------------------

### Soft Blue

``` text
Name: Blue Tint
HEX: #EAF0FF
Role: Blue background / selected surface
```

Use for:

-   Selected chips
-   Active states
-   Information banners
-   Light blue cards
-   Selected filters

------------------------------------------------------------------------

### Soft Coral

``` text
Name: Coral Tint
HEX: #FDE8E8
Role: Coral background
```

Use for:

-   Mood chips
-   Emotional highlights
-   Warning-adjacent UI
-   Coral selected states

------------------------------------------------------------------------

### Soft Cream

``` text
Name: Cream Surface
HEX: #FFF9EA
Role: Secondary warm surface
```

Use for:

-   Secondary cards
-   Story surfaces
-   Empty states

------------------------------------------------------------------------

## 2.3 Semantic Colors

``` text
Success:
#21A366

Warning:
#E6A21A

Error:
#D9363E

Info:
#5B7CFA
```

Semantic colors should not replace the brand palette.

Example:

-   Coral = brand emotion
-   Error red = actual error

These must remain visually distinguishable.

------------------------------------------------------------------------

# 3. Typography

## 3.1 Primary Font

### Recommended family

**Plus Jakarta Sans**

Use Plus Jakarta Sans across the application.

Reason:

-   Excellent readability on mobile
-   Modern consumer-app appearance
-   Strong numerical glyphs
-   Friendly rounded geometry
-   Works well for both headings and UI
-   Supports a wide range of weights

If unavailable:

**Fallback:**

``` text
Inter, system-ui, -apple-system, BlinkMacSystemFont, sans-serif
```

------------------------------------------------------------------------

# 4. Typography Scale

Use a consistent scale instead of manually choosing font sizes per
screen.

## Display

``` text
Font: Plus Jakarta Sans
Size: 36px
Weight: 700
Line Height: 44px
Letter Spacing: -0.8px
Color: #10233F
```

Use for:

-   Major onboarding statements
-   Large mood statements
-   Important hero messaging

------------------------------------------------------------------------

## H1

``` text
Size: 32px
Weight: 700
Line Height: 40px
Letter Spacing: -0.6px
Color: #10233F
```

Example:

> How should we reach you?

------------------------------------------------------------------------

## H2

``` text
Size: 26px
Weight: 700
Line Height: 34px
Letter Spacing: -0.4px
Color: #10233F
```

Use for:

-   Screen titles
-   Major sections

------------------------------------------------------------------------

## H3

``` text
Size: 22px
Weight: 700
Line Height: 30px
Letter Spacing: -0.2px
Color: #10233F
```

Use for:

-   Card titles
-   Pod names
-   Important subsections

------------------------------------------------------------------------

## H4

``` text
Size: 18px
Weight: 700
Line Height: 26px
Letter Spacing: 0px
Color: #10233F
```

Use for:

-   Smaller section headings
-   Conversation titles

------------------------------------------------------------------------

## Body Large

``` text
Size: 17px
Weight: 400
Line Height: 26px
Color: #66758A
```

Use for:

-   Onboarding descriptions
-   Explanations
-   Important supporting copy

------------------------------------------------------------------------

## Body

``` text
Size: 15px
Weight: 400
Line Height: 22px
Color: #66758A
```

Default body text.

------------------------------------------------------------------------

## Body Medium

``` text
Size: 15px
Weight: 500
Line Height: 22px
Color: #10233F
```

Use for:

-   User names
-   Important metadata
-   Secondary buttons

------------------------------------------------------------------------

## Label

``` text
Size: 14px
Weight: 600
Line Height: 20px
Color: #10233F
```

Use for:

-   Form labels
-   Small section labels
-   Category labels

------------------------------------------------------------------------

## Caption

``` text
Size: 12px
Weight: 500
Line Height: 18px
Color: #66758A
```

Use for:

-   Timestamps
-   Metadata
-   Supporting information

------------------------------------------------------------------------

## Button

``` text
Size: 16px
Weight: 700
Line Height: 22px
Letter Spacing: 0px
```

Primary button text:

``` text
Color: #FFFFFF
```

Secondary button text:

``` text
Color: #5B7CFA
```

------------------------------------------------------------------------

## Notice / Helper Text

``` text
Size: 13px
Weight: 400
Line Height: 19px
Color: #66758A
```

Use for:

-   OTP information
-   Privacy messages
-   Form validation
-   Small notices

------------------------------------------------------------------------

# 5. Font Weight Rules

Only use these weights:

``` text
400 — Regular
500 — Medium
600 — SemiBold
700 — Bold
```

Avoid 800/900 unless used intentionally for a major marketing/display
moment.

### Rule

Do not use bold everywhere.

Hierarchy should come from:

1.  Size
2.  Weight
3.  Color
4.  Spacing

Not from excessive bold text.

------------------------------------------------------------------------

# 6. Text Color Hierarchy

``` text
Primary:
#10233F

Secondary:
#66758A

Tertiary:
#8794A5

Disabled:
#B8C0CB

On Brand:
#FFFFFF

Link:
#5B7CFA

Error:
#D9363E

Success:
#21A366
```

Never use more than 3 text colors within one normal screen unless
semantic states require it.

------------------------------------------------------------------------

# 7. Spacing System

Use a 4px base grid.

``` text
4px
8px
12px
16px
20px
24px
32px
40px
48px
56px
64px
80px
```

### Common usage

``` text
4px  — icon/text micro gap
8px  — compact elements
12px — related content
16px — standard component spacing
24px — section spacing
32px — major section spacing
40px — screen-level separation
48px — hero spacing
64px — major visual separation
```

Avoid arbitrary values such as:

``` text
13px
19px
27px
31px
```

unless required by a specific visual component.

------------------------------------------------------------------------

# 8. Screen Margins

Standard mobile horizontal padding:

``` text
24px
```

Compact screens:

``` text
20px minimum
```

Never allow important content to touch the screen edge.

For authentication/onboarding:

``` text
Horizontal padding: 24px
```

------------------------------------------------------------------------

# 9. Border Radius

Frndu should use soft but controlled rounding.

``` text
Small:
8px

Medium:
12px

Standard:
16px

Large:
20px

Modal / Bottom Sheet:
24px

Pill:
999px
```

### Default

Inputs and primary buttons:

``` text
16px
```

Cards:

``` text
16px
```

Large feature cards:

``` text
20px
```

------------------------------------------------------------------------

# 10. Buttons

## Primary Button

Example:

``` text
GET OTP →
```

``` text
Background: #5B7CFA or #E94B4B
Text: #FFFFFF
Height: 56px
Radius: 16px
Font: 16px / 700
Horizontal padding: 20px
```

### Button selection rule

Use **Blue** when the action is:

-   Navigation
-   Verification
-   Connection
-   Confirmation
-   General primary action

Use **Coral** when the action is:

-   Emotion-oriented
-   Mood-related
-   Attention-heavy
-   Brand CTA

Do not use two competing primary buttons on the same screen.

------------------------------------------------------------------------

# 11. Button States

## Default

Full brand color.

## Pressed

Darken approximately 8--12%.

## Disabled

``` text
Background: #D8DDE5
Text: #FFFFFF
```

## Loading

Keep button dimensions unchanged.

Show:

-   Small spinner
-   Disable interaction

Never shift the button's layout during loading.

------------------------------------------------------------------------

# 12. Inputs

Default input:

``` text
Background: #FFFFFF
Border: #E2E7EF
Border width: 1px
Radius: 16px
Height: 56–60px
```

Text:

``` text
Color: #10233F
Size: 16px
Weight: 500
```

Placeholder:

``` text
Color: #9AA6B5
Weight: 400
```

### Focus

``` text
Border: #5B7CFA
Border width: 2px
```

### Error

``` text
Border: #D9363E
```

Error message:

``` text
13px / 500
#D9363E
```

------------------------------------------------------------------------

# 13. Cards

Default card:

``` text
Background: #FFFFFF
Radius: 16px
Padding: 16px
Border: 1px solid #EEF1F5
```

Avoid excessive shadows.

Preferred elevation:

``` text
0 4px 20px rgba(16, 35, 63, 0.06)
```

Cards should feel like surfaces, not floating boxes everywhere.

------------------------------------------------------------------------

# 14. Shadows

Use very subtle shadows.

### Small

``` text
0 2px 8px rgba(16, 35, 63, 0.05)
```

### Medium

``` text
0 6px 24px rgba(16, 35, 63, 0.08)
```

### Large

``` text
0 12px 40px rgba(16, 35, 63, 0.10)
```

Avoid dark or heavy shadows.

------------------------------------------------------------------------

# 15. Icons

Preferred icon style:

**Lucide Icons**

Characteristics:

-   Outline
-   Rounded
-   Minimal
-   Consistent stroke

Default:

``` text
24 × 24px
Stroke: 2px
```

Small:

``` text
20 × 20px
```

Navigation:

``` text
24px
```

Do not mix filled Material icons with outlined Lucide icons.

------------------------------------------------------------------------

# 16. Illustrations & Brand Shapes

Frndu's visual identity should use **organic conversation shapes**.

Primary motif:

> Two overlapping speech bubbles.

The two bubbles represent:

**Person A + Person B = Connection**

Use:

``` text
Blue bubble
+
Coral bubble
```

Optional overlap:

``` text
Warm Cream / translucent blend
```

### Background shapes

Use large organic blobs rather than generic circles.

Rules:

-   Low contrast
-   Large scale
-   Cropped by screen edges
-   Asymmetrical
-   Never interfere with content

The login and OTP screens establish this visual language.

------------------------------------------------------------------------

# 17. Logo

Temporary/working logo concept:

**Two smiling overlapping chat bubbles**

Colors:

``` text
Bubble 1: #E94B4B
Bubble 2: #5B7CFA
```

The logo should work in:

-   Full color
-   Monochrome
-   App icon
-   Small 24px mark

Do not make the logo overly detailed.

------------------------------------------------------------------------

# 18. Mood UI

Mood is a core product primitive.

Mood chips should be expressive but clean.

Example:

``` text
😌 Chill
🔥 Excited
😴 Bored
💬 Talkative
❤️ Lonely
✨ Happy
```

### Mood chip

``` text
Height: 40px
Padding: 12px 16px
Radius: 999px
Font: 14px / 600
```

Selected:

``` text
Background: #5B7CFA
Text: #FFFFFF
```

Alternative emotional selection:

``` text
Background: #E94B4B
Text: #FFFFFF
```

Avoid assigning random colors to every mood.

------------------------------------------------------------------------

# 19. Pod UI

Pods are live social spaces.

Pod cards should communicate immediately:

1.  What is happening?
2.  Who is there?
3.  What mood/topic?
4.  Can I join?

Example:

``` text
LIVE NOW

Late Night Talks

12 people listening

Chill · English
```

### Live indicator

Use a small coral indicator.

``` text
● LIVE
```

Do not use blinking animations.

------------------------------------------------------------------------

# 20. Chat UI

Chat should be visually lighter than traditional messaging apps.

### Sent message

``` text
Background: #5B7CFA
Text: #FFFFFF
```

### Received message

``` text
Background: #FFFFFF
Text: #10233F
Border: #EEF1F5
```

Bubble radius:

``` text
18px
```

Avoid excessive bubble tails.

------------------------------------------------------------------------

# 21. Navigation

Bottom navigation:

Maximum:

``` text
4–5 destinations
```

Example:

``` text
Home
Discover
Pods
Buddies
Profile
```

Active icon:

``` text
#5B7CFA
```

Inactive:

``` text
#8794A5
```

Labels:

``` text
12px / 600
```

Navigation should remain visually quiet.

------------------------------------------------------------------------

# 22. Authentication Screens

## Phone Login

Primary hierarchy:

``` text
Logo
↓
Brand tagline
↓
Headline
↓
Description
↓
Phone input
↓
Get OTP
↓
Privacy reassurance
↓
Legal
```

The background should use:

``` text
Cream
```

with subtle:

``` text
Blue top-right organic shape
Coral bottom-left organic shape
```

### Phone button

Use one primary CTA only.

------------------------------------------------------------------------

# 23. OTP Screen

Hierarchy:

``` text
Back
↓
Logo / brand
↓
Enter the OTP
↓
Phone number
↓
OTP inputs
↓
Resend
↓
Verify OTP
```

OTP boxes:

``` text
Width: ~48–52px
Height: ~56px
Radius: 14px
```

Focused:

``` text
Border: #5B7CFA
```

Entered:

``` text
Text: #10233F
Weight: 700
```

------------------------------------------------------------------------

# 24. Accessibility

Minimum touch target:

``` text
44 × 44px
```

Preferred:

``` text
48 × 48px
```

Text should remain readable in both light and dark environments.

Do not communicate information using color alone.

Example:

Bad:

> Red = error

Better:

> Red + error icon + message

Support:

-   Dynamic font scaling
-   Screen readers
-   High contrast
-   Reduced motion

------------------------------------------------------------------------

# 25. Motion Design

Animation should feel:

**soft + responsive + human**

Not:

**flashy + distracting**

Recommended duration:

``` text
Micro interaction:
120–180ms

Component transition:
200–280ms

Screen transition:
250–350ms
```

Use:

-   Ease-out for entrances
-   Ease-in-out for state changes

Avoid:

-   Excessive bounce
-   Constant floating animations
-   Infinite decorative animations
-   Blinking live indicators

------------------------------------------------------------------------

# 26. Loading States

Never freeze the UI.

Use:

-   Skeleton loaders
-   Button spinners
-   Shimmer only where useful

Skeleton color:

``` text
#E9EDF3
```

Avoid skeletons that look like actual content for too long.

------------------------------------------------------------------------

# 27. Empty States

Empty states should feel human.

Bad:

> No data found.

Better:

> No Pods are live right now.

Then:

> Start one and see who joins.

CTA:

``` text
Create a Pod
```

Use illustrations sparingly.

------------------------------------------------------------------------

# 28. Error Messages

Never blame the user.

Bad:

> Invalid input.

Better:

> That number doesn't look right. Check it and try again.

Bad:

> Network error.

Better:

> We couldn't connect right now. Try again in a moment.

------------------------------------------------------------------------

# 29. Microcopy

Frndu should sound conversational.

Prefer:

> How are you feeling?

> Who do you want to talk to?

> Someone's waiting to chat.

> Start a Pod.

> Find people like you.

Avoid corporate language:

> Discover social networking opportunities.

> Initiate a conversation.

> Submit your preferences.

------------------------------------------------------------------------

# 30. Content Density

Frndu should prioritize **one clear action per screen**.

Do not overload screens with:

-   Too many cards
-   Too many buttons
-   Long paragraphs
-   Multiple competing CTAs
-   Excessive metadata

### Rule

> If everything is emphasized, nothing is emphasized.

------------------------------------------------------------------------

# 31. Photography

If photography is used:

-   Prefer natural expressions
-   Avoid obvious stock photography
-   Avoid overly polished corporate portraits
-   Prefer candid social moments
-   Use rounded image containers

Image radius:

``` text
16px
```

Avatars:

``` text
40px
48px
56px
72px
```

------------------------------------------------------------------------

# 32. Profile Design

Profiles should remain lightweight.

Primary information:

``` text
Name
Age
Location (optional)
Mood
Languages
Interests
```

Avoid turning profiles into Instagram clones.

Do not prioritize:

-   Followers
-   Likes
-   Follower counts
-   Vanity metrics

The product is about **conversation**, not popularity.

------------------------------------------------------------------------

# 33. Safety UI

Safety controls must always be accessible.

Available actions:

-   Report
-   Block
-   Mute
-   Leave
-   Remove participant

Safety should be discoverable without making the interface feel
threatening.

Use semantic error red only for serious destructive states.

------------------------------------------------------------------------

# 34. Responsive Rules

Primary target:

``` text
Mobile
390 × 844
```

Also support:

``` text
360 × 800
412 × 915
430 × 932
```

Never design only for one device width.

### Layout rule

Use responsive constraints rather than hard-coded positioning.

Avoid:

``` text
absolute positioning for primary UI
```

Absolute positioning is acceptable for:

-   Decorative blobs
-   Floating illustrations
-   Background elements

------------------------------------------------------------------------

# 35. Design Tokens

Recommended implementation tokens:

``` text
colors.primary = #5B7CFA
colors.secondary = #E94B4B
colors.background = #FFF4D6
colors.surface = #FFFFFF
colors.textPrimary = #10233F
colors.textSecondary = #66758A
colors.textTertiary = #8794A5
colors.border = #E2E7EF
colors.success = #21A366
colors.warning = #E6A21A
colors.error = #D9363E

radius.sm = 8
radius.md = 12
radius.lg = 16
radius.xl = 20
radius.2xl = 24
radius.pill = 999

spacing.1 = 4
spacing.2 = 8
spacing.3 = 12
spacing.4 = 16
spacing.5 = 20
spacing.6 = 24
spacing.8 = 32
spacing.10 = 40
spacing.12 = 48
spacing.16 = 64

font.family = Plus Jakarta Sans

font.size.display = 36
font.size.h1 = 32
font.size.h2 = 26
font.size.h3 = 22
font.size.h4 = 18
font.size.bodyLarge = 17
font.size.body = 15
font.size.label = 14
font.size.caption = 12

font.weight.regular = 400
font.weight.medium = 500
font.weight.semibold = 600
font.weight.bold = 700
```

------------------------------------------------------------------------

# 36. Do / Don't

## DO

-   Use generous whitespace
-   Keep hierarchy obvious
-   Use cream as the visual canvas
-   Use blue for connection/interactions
-   Use coral for emotional emphasis
-   Keep components rounded
-   Use subtle shadows
-   Keep copy conversational
-   Make accessibility a default
-   Keep screens focused

## DON'T

-   Don't use gradients everywhere
-   Don't use every brand color on every component
-   Don't use heavy shadows
-   Don't use pure black text
-   Don't make every button coral
-   Don't make every screen card-based
-   Don't use random icon styles
-   Don't create Instagram-style vanity metrics
-   Don't overload screens
-   Don't use decorative elements that compete with content

------------------------------------------------------------------------

# 37. Golden Rules

### Rule 01

**One screen = one primary decision.**

### Rule 02

**One primary CTA per screen.**

### Rule 03

**Cream creates warmth.**

### Rule 04

**Blue communicates connection.**

### Rule 05

**Coral communicates emotion.**

### Rule 06

**Navy communicates hierarchy.**

### Rule 07

**Whitespace is a feature.**

### Rule 08

**Conversation comes before content.**

### Rule 09

**Safety should never be hidden.**

### Rule 10

**Frndu should feel human before it feels technological.**

------------------------------------------------------------------------

# 38. Reference Authentication Direction

The approved login/OTP visual direction establishes the baseline for the
product:

``` text
Warm cream canvas
+
Organic blue/coral corner shapes
+
Dark navy typography
+
White elevated inputs/cards
+
Blue/coral primary actions
+
Two-bubble Frndu identity
+
Large expressive typography
+
Generous whitespace
```

All future screens should feel like they belong to this same product.

------------------------------------------------------------------------

# 39. Product-Level Design Principle

The entire interface should reinforce one idea:

> **You came here because you feel something. Frndu helps you find
> someone who understands it.**

Every major interaction should make that journey easier:

``` text
FEEL
  ↓
DISCOVER
  ↓
TALK
  ↓
CONNECT
  ↓
RETURN
```

The design system should support this loop rather than distracting from
it.


# 40. Cross-Screen Design Consistency Rules

These rules are mandatory for every new screen, redesign, feature, component, and UI state.

## 40.1 Design in App Context

Every component must be designed **in the context of Frndu**, not as an isolated UI element.

Before designing a component, evaluate:

- Where does this component appear?
- What screen is it part of?
- What action is the user trying to complete?
- What components surround it?
- What is the visual hierarchy of the entire screen?
- How does it connect to the previous and next screen?
- Does it feel like the same Frndu product?

A button that looks good in isolation but feels inconsistent inside the application is considered a design failure.

> **Never optimize a component independently at the expense of the overall product experience.**

---

## 40.2 Reuse Before Creating

Before creating a new component:

1. Check whether an existing Frndu component already solves the problem.
2. Reuse it if possible.
3. Extend the existing component only when necessary.
4. Create a new component only when there is a genuine UX requirement.

Do not create:

- `ButtonV2`
- `NewCard`
- `BetterInput`
- `CustomButton`
- `SpecialPodCard`

just because a screen has slightly different content.

Prefer a single configurable component with consistent tokens.

---

## 40.3 One Component = One Source of Truth

Every reusable component must have one canonical design definition.

For example:

```text
PrimaryButton
InputField
Avatar
MoodChip
PodCard
UserCard
BottomSheet
TopBar
BottomNavigation
ChatBubble
```

The same component should not have five visually different implementations across the application.

If a component changes, the change should be reflected everywhere that component is used.

---

## 40.4 Component Variants, Not Random Redesigns

When a component needs different behavior, create a documented variant.

Example:

```text
Button
├── Primary
├── Secondary
├── Destructive
└── Ghost
```

Not:

```text
Button
Button2
ButtonFinal
ButtonNew
ButtonNew2
```

Variants must still follow:

- Same typography
- Same radius system
- Same spacing
- Same interaction behavior
- Same accessibility rules

---

## 40.5 Screen-Level Design Consistency

Every screen must inherit the global design system.

A new screen must not independently introduce:

- A new font
- A new primary color
- A new radius style
- A new shadow language
- A new button height
- A new icon style
- A new spacing system
- A new typography hierarchy

If something genuinely needs to change, update the design system first and then apply the change systematically.

---

## 40.6 Existing Screen Redesign Rule

When redesigning an existing screen:

### Step 1
Understand the current user flow.

### Step 2
Identify the purpose of the screen.

### Step 3
Preserve functionality unless the redesign explicitly changes product behavior.

### Step 4
Apply the current Frndu design system.

### Step 5
Compare the redesigned screen against neighboring screens.

### Step 6
Check spacing, typography, components, colors and interaction states.

### Step 7
Only then finalize the redesign.

> **A redesign should improve the screen without making it look like it belongs to another application.**

---

# 41. Component Scale Rules

All components must be designed relative to the **mobile application context**.

Do not choose dimensions because they look good in a design file alone.

Evaluate:

- Physical touch size
- Screen width
- Content density
- Text length
- Safe areas
- Keyboard behavior
- Device variations
- Accessibility

For example, a button that looks perfect at 390px width must still work at:

```text
360px
375px
390px
412px
430px
```

Components should scale through responsive constraints rather than arbitrary resizing.

---

## 41.1 Relative Scale

Maintain proportional relationships between:

```text
Heading
↓
Supporting text
↓
Input
↓
CTA
↓
Secondary information
```

Do not randomly enlarge individual components.

The visual weight of a screen should remain balanced.

---

## 41.2 Touch Targets

Interactive components should generally have:

```text
Minimum: 44 × 44px
Preferred: 48 × 48px
```

Even if the visible icon is only:

```text
20–24px
```

the interactive area should remain accessible.

---

# 42. Component Anatomy Must Stay Consistent

When a component is reused, its internal anatomy should remain predictable.

Example:

### Pod Card

```text
Status
↓
Title
↓
Description
↓
Participant information
↓
Mood / topic metadata
↓
Action
```

Do not randomly reorder these elements between screens unless there is a clear UX reason.

Consistency reduces cognitive load.

---

# 43. Hierarchy Before Decoration

When designing a screen, establish:

1. Primary task
2. Primary content
3. Secondary content
4. Supporting information
5. Decorative elements

Decorative elements must never compete with the primary task.

The user should understand:

> **Where to look → what to understand → what to do**

within a few seconds.

---

# 44. Visual Rhythm

Every screen should have a consistent vertical rhythm.

Use the spacing system rather than manually positioning every element.

Preferred rhythm:

```text
Micro relationship:
8–12px

Component relationship:
16–24px

Section relationship:
24–40px

Major section relationship:
40–64px
```

Related things should be closer together.

Unrelated things should have more separation.

---

# 45. Alignment Rules

Use strong alignment anchors.

Preferred:

```text
24px left/right screen margin
```

Major content should align to the same vertical axis.

Avoid:

- Random left offsets
- Different card margins
- Misaligned headings
- Buttons that don't align with inputs
- Text blocks with inconsistent edges

If the heading starts at 24px, the related form should generally start at the same 24px anchor.

---

# 46. Design Tokens First

Do not hard-code visual values when a design token exists.

Prefer:

```text
color.primary
spacing.4
radius.lg
font.size.body
font.weight.semibold
```

instead of:

```text
#5B7CFA
17px
16px
700
```

inside individual component implementations.

This makes global design evolution possible.

---

# 47. No One-Off Values Without Reason

A one-off value is acceptable only when there is a documented reason.

Examples:

- Device safe-area compensation
- Platform-specific behavior
- Complex illustration positioning
- Accessibility requirement
- Content-driven layout

Otherwise, use the existing design tokens.

---

# 48. Component State Completeness

Every interactive component must be designed for all relevant states.

At minimum consider:

```text
Default
Pressed
Focused
Disabled
Loading
Error
Success
Selected
Unselected
```

Not every component needs every state, but the applicable states must be defined.

Example:

### Input

```text
Empty
Focused
Filled
Error
Disabled
```

### Button

```text
Default
Pressed
Disabled
Loading
```

---

# 49. Content-Driven Design

Components must work with real content, not only ideal placeholder content.

Test:

- Short names
- Long names
- Long Pod titles
- Long messages
- Multiple languages
- Different phone numbers
- Long mood labels
- Missing profile photos
- Large numbers
- Empty states

Never assume that English text length represents all Frndu users.

---

# 50. Localization Rule

Frndu is designed for multilingual Indian users.

Therefore layouts must tolerate:

- English
- Hindi
- Kannada
- Telugu
- Tamil
- Malayalam
- Marathi
- Bengali

Text must never be positioned based on fixed assumptions about English word length.

Avoid:

```text
fixed-width text containers
```

when text can naturally expand.

Buttons should have enough horizontal padding to accommodate translated labels.

---

# 51. Responsive Behavior

Responsive design is not simply making everything smaller.

When screen width changes:

- Preserve hierarchy
- Preserve touch targets
- Preserve readability
- Allow content to wrap
- Adjust spacing where appropriate
- Reflow layouts when necessary

Do not shrink typography below readable sizes simply to fit a layout.

---

# 52. Keyboard-Aware Design

Every form screen must be tested with the keyboard open.

The design must ensure:

- Input remains visible
- CTA remains reachable
- Content scrolls naturally
- Keyboard does not cover important controls
- Focused field remains visible

This is especially important for:

- Phone login
- OTP
- Profile creation
- Search
- Chat
- Pod creation

---

# 53. Safe Area Rules

Never place essential UI under:

- Status bar
- Notch
- Dynamic Island
- Home indicator
- Gesture area

Decorative backgrounds may extend behind system UI.

Interactive content must respect safe areas.

---

# 54. Design for Real States

Every major screen must consider:

```text
Loading
Empty
Success
Error
Offline
Permission denied
No results
First-time user
Returning user
Returning user with data
```

A polished product is not just the ideal state.

---

# 55. Interaction Consistency

The same interaction should behave the same everywhere.

Examples:

### Back

Back should always behave predictably.

### Swipe

If swipe-to-dismiss is supported for one bottom sheet, use the same interaction pattern for other equivalent bottom sheets.

### Confirmation

Do not require confirmation for an action on one screen and silently perform the same action elsewhere without a reason.

---

# 56. Navigation Consistency

Do not create new navigation patterns for individual features.

Use established Frndu patterns:

```text
Push screen
Modal
Bottom sheet
Full-screen flow
Tab navigation
```

Choose based on the importance and context of the task.

---

# 57. Motion Consistency

Animations should use a shared motion system.

Do not give every screen its own animation style.

The user should feel:

> “Frndu is moving.”

not:

> “Every screen was made by a different designer.”

---

# 58. Accessibility Is Part of Design

Accessibility is not a final QA step.

Design every component with:

- Sufficient contrast
- Large touch targets
- Dynamic text support
- Screen reader labels
- Clear focus states
- Non-color-only status communication
- Reduced-motion support

---

# 59. Design Review Checklist

Before approving any new or redesigned screen, check:

### Brand

- [ ] Does it look like Frndu?
- [ ] Are brand colors used correctly?
- [ ] Is the logo/brand treatment consistent?

### Typography

- [ ] Correct font family?
- [ ] Correct size?
- [ ] Correct weight?
- [ ] Correct hierarchy?
- [ ] Correct line height?

### Components

- [ ] Are existing components reused?
- [ ] Are variants documented?
- [ ] Are dimensions consistent?
- [ ] Are component states covered?

### Layout

- [ ] Correct screen margins?
- [ ] Correct spacing tokens?
- [ ] Strong alignment?
- [ ] Good visual rhythm?
- [ ] No unnecessary clutter?

### Responsive

- [ ] Works at 360px?
- [ ] Works at 390px?
- [ ] Works at 430px?
- [ ] Handles long text?
- [ ] Handles keyboard?

### Interaction

- [ ] Touch targets ≥44px?
- [ ] Loading state?
- [ ] Error state?
- [ ] Disabled state?
- [ ] Focus state?

### Product Context

- [ ] Does it fit the user flow?
- [ ] Does it look consistent with adjacent screens?
- [ ] Does it reuse existing patterns?
- [ ] Does it solve the intended user problem?
- [ ] Is the primary action obvious?

---

# 60. The Consistency Principle

The most important rule in this document:

> **A new screen must feel like it was designed at the same time, by the same design system, for the same product.**

Do not design each screen as a separate artwork.

Frndu is **one product**, therefore:

```text
ONE DESIGN LANGUAGE
        ↓
ONE COMPONENT SYSTEM
        ↓
ONE TOKEN SYSTEM
        ↓
ONE INTERACTION LANGUAGE
        ↓
MANY SCREENS
```

The screens can have different purposes and content while still sharing the same visual DNA.

---

# 61. Final Design Decision

When there is a conflict between:

```text
Novelty
vs
Consistency
```

Prefer:

> **Consistency first.**

When there is a conflict between:

```text
Decoration
vs
Usability
```

Prefer:

> **Usability first.**

When there is a conflict between:

```text
Pixel-perfect concept
vs
Real-device usability
```

Prefer:

> **Real-device usability first.**

When there is a conflict between:

```text
A beautiful isolated component
vs
A coherent application
```

Prefer:

> **The coherent application.**
