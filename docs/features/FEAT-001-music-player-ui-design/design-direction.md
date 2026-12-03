# Design direction — "Lamplight"

**WI-002 · FEAT-001 · 2026-11-30** · Input: [`research.md`](research.md) (implications I-1 … I-17)

This is the single recommended design language for Offbeat. Both variants (A "Acoustic", B "Studio") use it unchanged; they differ in density, navigation and feature set only.

---

## 1. Concept

**A warm, quiet room, lit by whatever record is playing.**

The interface itself is neutral: warm charcoal at night, bone paper by day. It has no loud brand colour of its own. Colour arrives with the music: the artwork of the current track tints the primary action, the "current" markers and a soft glow behind the player. Change the track and the room changes colour.

Why this, and not a fixed brand colour:

- Every strong hue already belongs to a music service (research §6), so a fixed accent would read as "like X".
- The 2025–26 leaders all moved toward artwork-led colour (research §4). The complaints it drew were about text becoming hard to read (I-3). Lamplight keeps the idea and removes that problem: artwork colour never sits under text.
- Flutter can derive a harmonised scheme from an image (`ColorScheme.fromImageProvider`), so the idea is cheap to build.

### Signature elements

| # | Element | What it is | Why |
|---|---|---|---|
| 1 | **The Dock** | One floating, translucent bar at the bottom. It holds navigation and the player: a small spinning sleeve with a progress ring, plus play/pause. | Player always one tap away (I-6); saves a full row of chrome |
| 2 | **Colour from the music** | Accent and glow derive from the current artwork; a brass fallback when nothing plays | I-3, I-4 |
| 3 | **Square is music, round is control** | Artwork keeps crisp, near-square corners like a record sleeve. Everything you press is round. | Shape contrast makes controls findable (I-5, I-9) |
| 4 | **Condensed display type** | Titles are set in a condensed bold cut | Long track titles fit at large sizes without truncating |
| 5 | **Generated sleeves** | Two-colour geometric covers for mixes, playlists and tracks with no artwork | Local files often lack art; the library never shows grey boxes |
| 6 | **Off-centre player** | In Now Playing the next sleeve peeks in from the right edge | Shows that swiping skips; fits the name |

The one bold thing is element 1 + 2 together (the dock that carries the colour of the song). Everything else stays quiet.

---

## 2. Colour

### 2.1 Neutrals and fixed colours

| Token | Dark (primary) | Light | Use |
|---|---|---|---|
| `bg` | `#131110` Soot | `#EDEAE4` Bone | App background |
| `surface-1` | `#1C1917` | `#F6F4F0` | Cards, list groups, inputs |
| `surface-2` | `#272320` | `#FFFFFF` | Dock, sheets, menus |
| `surface-3` | `#35302B` | `#E2DED6` | Pressed, selected, tracks of sliders |
| `line` | `#F4EEE6` at 10% | `#171411` at 10% | Hairlines, outlines |
| `text-1` | `#F4EEE6` Paper | `#171411` Ink | Primary text and icons |
| `text-2` | `#B8AFA4` | `#575049` | Secondary text |
| `text-3` | `#988F84` | `#6F675E` | Meta, timestamps (still AA) |
| `accent` (fallback) | `#F2C14E` Brass | `#7A5A00` Brass deep | Used when nothing is playing or artwork is grey |
| `accent-fill` | same as `accent` | `#F2C14E` | Filled chips and buttons |
| `on-accent` | `#1B1505` | `#1B1505` | Text and icons on an accent fill |
| `danger` | `#FF7A6B` | `#B3261E` | Destructive, errors |
| `ok` | `#8FD9A8` | `#1A6E3D` | Success, downloaded |
| `scrim` | `#000000` at 55% | `#171411` at 35% | Behind sheets |

Notes

- Dark surfaces are warm charcoal rather than black: elevation stays visible and light text does not glare (I-2). Text is a soft paper white, not pure white.
- In the light theme the primary button is **Ink fill with Bone label**; accent is used as a deep tone for progress and selection so it stays visible on paper.
- Variant B adds a **True black** option (`bg` `#000000`, other surfaces unchanged) for OLED screens (I-2).

### 2.2 Colour from the music

For each track:

1. **Seed** = the most vivid dominant colour of the artwork.
2. **Accent (dark theme)** = seed hue, chroma limited to a mid range, lightness raised to tone ≈ 80. It always carries `on-accent` ink text.
3. **Accent (light theme)** = same hue at tone ≈ 40.
4. **Glow** = seed hue at tone ≤ 22, shown as a soft radial wash behind the top of the player and detail headers, at most 60% opacity, fading into `bg`.
5. **Grey artwork** (seed chroma very low) → fallback Brass.
6. The accent cross-fades over 600 ms when the track changes.

**Readability guard (I-3).** Text is never placed on artwork or on the accent tone 80 unless it is `on-accent` ink. Text over the glow must keep ≥ 7:1 for `text-1` and ≥ 4.5:1 for `text-2`; if a glow would break that, darken it. Lists, tracklists and lyrics always sit on `bg` or a surface.

**Where the accent may appear:** the play button, the dock's progress ring, the active tab, the seek bar's played part, the current track in a list, the current lyric line, a selected chip, the liked heart, the outline of a focused text field, the visualizer bars (S-39). Nowhere else.

### 2.3 Sample sleeve palette (used in the mock-ups)

Each generated sleeve uses two colours; the accent and glow are derived as above.

| Sleeve | Colour A | Colour B | Accent (dark) | Glow |
|---|---|---|---|---|
| Low Tide Radio | `#0F4C5C` | `#F2D0A4` | `#F2C9A0` | `#0E2A30` |
| Paper Lanterns | `#E4572E` | `#F7EBD5` | `#FF9F85` | `#3A1A10` |
| Night Bus to Nowhere | `#2B3FD6` | `#FFB8D1` | `#AEB8FF` | `#141A45` |
| Second Summer | `#E3A72F` | `#1D2A5B` | `#F2C14E` | `#3A2B0E` |
| Kitchen Dancing | `#1F5B3A` | `#F6E27F` | `#A8DDB5` | `#10281B` |
| Borrowed Sunlight | `#5B2A6E` | `#A7D8F5` | `#A7D8F5` | `#2A1533` |
| Half Past Blue | `#14213D` | `#FCA311` | `#FFC56B` | `#101A30` |
| Velvet Static | `#6B1E2E` | `#F3B6B6` | `#F5B5BC` | `#33111A` |
| Tin Roof Rain | `#3A4A54` | `#BEE9D7` | `#BEE9D7` | `#1A2227` |
| Small Hours | `#1A1A1A` | `#C7B6FF` | `#C7B6FF` | `#1F1A33` |

### 2.4 Accent alternatives considered

| Option | Verdict | Reason |
|---|---|---|
| Fixed acid lime on near-black | Rejected | The most common "dark + neon" look in current app concepts; reads close to an existing green music brand |
| Fixed violet / purple gradient | Rejected | The stock look of music-app concept shots; darker hue, so weaker contrast on dark |
| Fixed coral or orange | Rejected | Close to existing orange music brands |
| Fixed blue | Rejected | Existing brands; low luminance on dark surfaces |
| Fixed brass | Kept as **fallback** | Warm, highest-contrast family on dark, not owned by a major service |
| **Accent from the artwork** | **Chosen** | Unique per moment, follows where the leaders are heading, and implementable in Flutter |

### 2.5 Colour in charts: the data tone

Charts do not use the UI accent. The accent sits at tone 80 so that it can carry ink text; as a filled chart mark that is too pale, and on sleeves with little colour it reads as grey. Chart marks use a second tone derived from the same sleeve:

**Data tone** = the accent's hue, at OKLCH lightness 0.69, with chroma raised to at least 0.11 (kept as it is when already higher).

- Used for the bars of "This week" on You (S-15), the day columns and ranked bars in Listening stats (S-62), and the storage meter in Downloads (S-25). All three are Studio screens; Simple has no charts.
- One data tone per screen. It follows the playing track, like the accent.
- Numbers, labels and legends stay in the text tokens. The data tone is for marks only.
- A chart shows one measure in one tone. Two colours side by side in one bar were tried for storage and failed the palette check, so that figure is a single meter.

| Sleeve | Accent (dark) | Data tone |
|---|---|---|
| Low Tide Radio | `#F2C9A0` | `#C98D4B` |
| Paper Lanterns | `#FF9F85` | `#DB7F66` |
| Night Bus to Nowhere | `#AEB8FF` | `#8B94DF` |
| Second Summer | `#F2C14E` | `#C39302` |
| Kitchen Dancing | `#A8DDB5` | `#63AF79` |
| Borrowed Sunlight | `#A7D8F5` | `#4CA6D5` |
| Half Past Blue | `#FFC56B` | `#C79031` |
| Velvet Static | `#F5B5BC` | `#D67E8A` |
| Tin Roof Rain | `#BEE9D7` | `#49B18E` |
| Small Hours | `#C7B6FF` | `#A08DD8` |
| Marine Drive, 2 a.m. | `#FFA99B` | `#D78073` |
| Postcards from the B-Side | `#DCD78A` | `#A59F47` |

The rule is implemented in `design/gen/datatone.js`; all twelve tones pass the lightness-band and chroma-floor checks used for the charts (WI-006).

---

## 3. Typography

One family: **Bricolage Grotesque** (variable; axes: weight 200–800, width 75–100, optical size 12–96; SIL Open Font License; on Google Fonts, so usable in Flutter as a bundled variable font).

- It has visible character at large sizes and settles down at small sizes, which suits a product called Offbeat.
- Its **condensed width** is the display voice. Track metadata is long ("Title (feat. Someone) — Live"), and a condensed bold cut shows more of it per line.
- Script fallback: Noto Sans for scripts the family does not cover (for example Devanagari or Tamil titles).

| Role | Size / line | Width | Weight | Used for |
|---|---|---|---|---|
| `display-xl` | 44 / 44 | 75 | 800 | Onboarding headline |
| `display-l` | 34 / 36 | 75 | 800 | Screen titles, Now Playing title |
| `display-m` | 26 / 28 | 75 | 700 | Album and playlist titles |
| `title` | 20 / 24 | 85 | 700 | Section headers |
| `body-l` | 16 / 22 | 100 | 500 | Track names, primary rows |
| `body` | 14 / 20 | 100 | 400 | Secondary text |
| `label` | 13 / 16 | 100 | 600 | Chips, tabs, buttons |
| `micro` | 11 / 14 | 100 | 500 | Timestamps, badges (minimum size) |

Rules: sentence case everywhere; no all-caps labels; tabular figures for all times and counts; display sizes use −1% to −2% letter-spacing; text scales with the system font-size setting up to 200%.

---

## 4. Shape, spacing, elevation

**Shape by role** (not one radius for everything):

| Thing | Radius |
|---|---|
| Sleeve / artwork ≤ 64 px | 6 |
| Sleeve / artwork large | 10 |
| Tiles and cards | 14 |
| Inputs | 16 |
| Sheets (top corners) | 28 |
| Dock, buttons, chips, sliders | Full pill |
| Artist photos | Circle |

**Spacing:** 4-point grid — 4, 8, 12, 16, 20, 24, 32, 40, 56. Screen margin 20. Row height 60 in Variant A, 52 in Variant B. Touch targets at least 48 × 48 (I-5).

**Elevation:** on dark, depth comes from surface steps, a hairline and background blur behind floating surfaces; no drop shadows. On light, only the dock and sheets get a soft shadow (`0 8 24, Ink at 12%`).

**Translucency:** the dock and sheet headers use `surface-2` at 78% over a 24 px background blur (I-6). With "reduce transparency" on, they become solid.

---

## 5. Iconography

**Lucide** (open-source stroke icons, ISC licence): 2 px stroke, round caps and joins, 24 px grid. Outline by default; the same shape **filled** for the active state of an "on" control (liked, play and pause, skip). The active tab is marked by the accent colour and a tinted pill, not by a different icon. Lucide is published for Flutter as a community package; confirm the package when the implementation feature is planned.

---

## 6. Motion and feedback

| Token | Value | Used for |
|---|---|---|
| `motion-micro` | 120 ms | Presses, toggles |
| `motion-standard` | 220 ms, `cubic-bezier(.2, 0, 0, 1)` | Sheets, tab changes |
| `motion-emphasis` | 360 ms, same curve | Dock sleeve expanding into the player |
| `motion-colour` | 600 ms | Accent and glow cross-fade on track change |

Moves that carry meaning (I-15):

1. The sleeve in the dock **turns slowly while music plays** and stops when paused.
2. Opening the player **grows the dock sleeve into the large sleeve** (shared element).
3. Play ↔ pause **morphs the button shape** (circle when playing, rounded square when paused).
4. The seek bar **thickens under the finger** and shows the time above the thumb.
5. The current lyric line **slides to a fixed reading position**.

With "reduce motion" on: no spin, no morph; 120 ms fades instead.

Haptics: light tap on play/pause and like; selection tick on tab change and when a dragged row passes another.

---

## 7. UX principles

| # | Principle | Rule | From |
|---|---|---|---|
| P1 | The music supplies the colour | Accent and glow come from the artwork; chrome stays neutral | I-3, I-4 |
| P2 | Text never sits on artwork colour | Lists, lyrics and titles are on `bg` or a surface | I-3 |
| P3 | One primary action per screen, in thumb reach | The largest contained control is the primary action and sits in the lower half | I-5 |
| P4 | The player is always one tap away | The dock is present on every screen while a queue exists | I-6 |
| P5 | Queue and lyrics have fixed homes | Swipe up on the player; same two tabs in both variants | I-7 |
| P6 | Calm by default, depth on demand | Now Playing shows artwork, title, seek, transport; everything else is opt-in | I-8, I-11 |
| P7 | Same skeleton in both variants | Dock position and transport row never move | I-14 |
| P8 | Square is music, round is control | See §4 | I-9 |
| P9 | Motion explains | Only the five moves in §6 animate without being touched | I-15 |
| P10 | Both themes are first-class | Every text pair passes WCAG AA in dark and light | I-1, I-2 |
| P11 | The bar holds destinations only | No "create" or promo slots | I-16 |
| P12 | Adding and finding are forgiving | One-tap add to playlist; search keeps recent queries and accepts a lyric line | I-12, I-13 |
| P13 | Pinned first | The Library opens on the user's pins | I-10 |

---

## 8. Voice

Plain verbs, sentence case, no filler. Buttons say what happens ("Add to playlist", "Play next"). The same word is used all the way through a flow ("Download" → "Downloaded"). Empty screens say what to do next. Errors say what happened and how to fix it.

---

## 9. Contrast check (computed)

Computed with the WCAG 2.x formula by script on 2026-11-30. All 73 pairs pass. Body text needs 4.5:1; large text and UI parts 3:1; text over a glow is held to 7:1 for `text-1`.

| Theme | Pair | Foreground | Background | Ratio | Needs | Result |
|---|---|---|---|---|---|---|
| dark | text-1 on bg | `#F4EEE6` | `#131110` | 16.33:1 | 4.5:1 | pass |
| dark | text-2 on bg | `#B8AFA4` | `#131110` | 8.70:1 | 4.5:1 | pass |
| dark | text-3 on bg | `#988F84` | `#131110` | 5.91:1 | 4.5:1 | pass |
| dark | text-1 on surface-1 | `#F4EEE6` | `#1C1917` | 15.17:1 | 4.5:1 | pass |
| dark | text-2 on surface-1 | `#B8AFA4` | `#1C1917` | 8.08:1 | 4.5:1 | pass |
| dark | text-3 on surface-1 | `#988F84` | `#1C1917` | 5.49:1 | 4.5:1 | pass |
| dark | text-1 on surface-2 | `#F4EEE6` | `#272320` | 13.52:1 | 4.5:1 | pass |
| dark | text-2 on surface-2 | `#B8AFA4` | `#272320` | 7.20:1 | 4.5:1 | pass |
| dark | text-3 on surface-2 | `#988F84` | `#272320` | 4.90:1 | 4.5:1 | pass |
| dark | text-1 on surface-3 | `#F4EEE6` | `#35302B` | 11.32:1 | 4.5:1 | pass |
| dark | text-2 on surface-3 | `#B8AFA4` | `#35302B` | 6.03:1 | 4.5:1 | pass |
| dark | accent (brass) on bg | `#F2C14E` | `#131110` | 11.22:1 | 3.0:1 | pass |
| dark | accent (brass) on surface-2 | `#F2C14E` | `#272320` | 9.29:1 | 3.0:1 | pass |
| dark | on-accent on accent | `#1B1505` | `#F2C14E` | 10.82:1 | 4.5:1 | pass |
| dark | danger on bg | `#FF7A6B` | `#131110` | 7.40:1 | 4.5:1 | pass |
| dark | ok on bg | `#8FD9A8` | `#131110` | 11.35:1 | 4.5:1 | pass |
| light | text-1 on bg | `#171411` | `#EDEAE4` | 15.28:1 | 4.5:1 | pass |
| light | text-2 on bg | `#575049` | `#EDEAE4` | 6.60:1 | 4.5:1 | pass |
| light | text-3 on bg | `#6F675E` | `#EDEAE4` | 4.63:1 | 4.5:1 | pass |
| light | text-1 on surface-1 | `#171411` | `#F6F4F0` | 16.70:1 | 4.5:1 | pass |
| light | text-2 on surface-1 | `#575049` | `#F6F4F0` | 7.22:1 | 4.5:1 | pass |
| light | text-3 on surface-1 | `#6F675E` | `#F6F4F0` | 5.06:1 | 4.5:1 | pass |
| light | text-1 on surface-2 | `#171411` | `#FFFFFF` | 18.35:1 | 4.5:1 | pass |
| light | text-2 on surface-2 | `#575049` | `#FFFFFF` | 7.93:1 | 4.5:1 | pass |
| light | text-3 on surface-2 | `#6F675E` | `#FFFFFF` | 5.56:1 | 4.5:1 | pass |
| light | text-1 on surface-3 | `#171411` | `#E2DED6` | 13.68:1 | 4.5:1 | pass |
| light | text-2 on surface-3 | `#575049` | `#E2DED6` | 5.91:1 | 4.5:1 | pass |
| light | accent-deep on bg | `#7A5A00` | `#EDEAE4` | 5.32:1 | 4.5:1 | pass |
| light | accent-deep on surface-2 | `#7A5A00` | `#FFFFFF` | 6.38:1 | 4.5:1 | pass |
| light | on-accent on accent fill | `#1B1505` | `#F2C14E` | 10.82:1 | 4.5:1 | pass |
| light | bg label on ink button | `#EDEAE4` | `#171411` | 15.28:1 | 4.5:1 | pass |
| light | danger on bg | `#B3261E` | `#EDEAE4` | 5.44:1 | 4.5:1 | pass |
| light | ok on bg | `#1A6E3D` | `#EDEAE4` | 5.23:1 | 4.5:1 | pass |
| dark | accent #F2C9A0 on bg — Low Tide Radio | `#F2C9A0` | `#131110` | 12.23:1 | 3.0:1 | pass |
| dark | on-accent on #F2C9A0 | `#1B1505` | `#F2C9A0` | 11.80:1 | 4.5:1 | pass |
| dark | text-1 on glow #0E2A30 | `#F4EEE6` | `#0E2A30` | 13.08:1 | 7.0:1 | pass |
| dark | text-2 on glow #0E2A30 | `#B8AFA4` | `#0E2A30` | 6.97:1 | 4.5:1 | pass |
| dark | accent #FF9F85 on bg — Paper Lanterns | `#FF9F85` | `#131110` | 9.46:1 | 3.0:1 | pass |
| dark | on-accent on #FF9F85 | `#1B1505` | `#FF9F85` | 9.13:1 | 4.5:1 | pass |
| dark | text-1 on glow #3A1A10 | `#F4EEE6` | `#3A1A10` | 13.65:1 | 7.0:1 | pass |
| dark | text-2 on glow #3A1A10 | `#B8AFA4` | `#3A1A10` | 7.27:1 | 4.5:1 | pass |
| dark | accent #AEB8FF on bg — Night Bus to Nowhere | `#AEB8FF` | `#131110` | 9.95:1 | 3.0:1 | pass |
| dark | on-accent on #AEB8FF | `#1B1505` | `#AEB8FF` | 9.60:1 | 4.5:1 | pass |
| dark | text-1 on glow #141A45 | `#F4EEE6` | `#141A45` | 14.42:1 | 7.0:1 | pass |
| dark | text-2 on glow #141A45 | `#B8AFA4` | `#141A45` | 7.68:1 | 4.5:1 | pass |
| dark | accent #F2C14E on bg — Second Summer | `#F2C14E` | `#131110` | 11.22:1 | 3.0:1 | pass |
| dark | on-accent on #F2C14E | `#1B1505` | `#F2C14E` | 10.82:1 | 4.5:1 | pass |
| dark | text-1 on glow #3A2B0E | `#F4EEE6` | `#3A2B0E` | 11.89:1 | 7.0:1 | pass |
| dark | text-2 on glow #3A2B0E | `#B8AFA4` | `#3A2B0E` | 6.34:1 | 4.5:1 | pass |
| dark | accent #A8DDB5 on bg — Kitchen Dancing | `#A8DDB5` | `#131110` | 12.26:1 | 3.0:1 | pass |
| dark | on-accent on #A8DDB5 | `#1B1505` | `#A8DDB5` | 11.83:1 | 4.5:1 | pass |
| dark | text-1 on glow #10281B | `#F4EEE6` | `#10281B` | 13.58:1 | 7.0:1 | pass |
| dark | text-2 on glow #10281B | `#B8AFA4` | `#10281B` | 7.24:1 | 4.5:1 | pass |
| dark | accent #A7D8F5 on bg — Borrowed Sunlight | `#A7D8F5` | `#131110` | 12.36:1 | 3.0:1 | pass |
| dark | on-accent on #A7D8F5 | `#1B1505` | `#A7D8F5` | 11.92:1 | 4.5:1 | pass |
| dark | text-1 on glow #2A1533 | `#F4EEE6` | `#2A1533` | 14.53:1 | 7.0:1 | pass |
| dark | text-2 on glow #2A1533 | `#B8AFA4` | `#2A1533` | 7.74:1 | 4.5:1 | pass |
| dark | accent #FFC56B on bg — Half Past Blue | `#FFC56B` | `#131110` | 12.06:1 | 3.0:1 | pass |
| dark | on-accent on #FFC56B | `#1B1505` | `#FFC56B` | 11.64:1 | 4.5:1 | pass |
| dark | text-1 on glow #101A30 | `#F4EEE6` | `#101A30` | 15.03:1 | 7.0:1 | pass |
| dark | text-2 on glow #101A30 | `#B8AFA4` | `#101A30` | 8.01:1 | 4.5:1 | pass |
| dark | accent #F5B5BC on bg — Velvet Static | `#F5B5BC` | `#131110` | 10.95:1 | 3.0:1 | pass |
| dark | on-accent on #F5B5BC | `#1B1505` | `#F5B5BC` | 10.57:1 | 4.5:1 | pass |
| dark | text-1 on glow #33111A | `#F4EEE6` | `#33111A` | 14.74:1 | 7.0:1 | pass |
| dark | text-2 on glow #33111A | `#B8AFA4` | `#33111A` | 7.85:1 | 4.5:1 | pass |
| dark | accent #BEE9D7 on bg — Tin Roof Rain | `#BEE9D7` | `#131110` | 14.19:1 | 3.0:1 | pass |
| dark | on-accent on #BEE9D7 | `#1B1505` | `#BEE9D7` | 13.69:1 | 4.5:1 | pass |
| dark | text-1 on glow #1A2227 | `#F4EEE6` | `#1A2227` | 13.99:1 | 7.0:1 | pass |
| dark | text-2 on glow #1A2227 | `#B8AFA4` | `#1A2227` | 7.45:1 | 4.5:1 | pass |
| dark | accent #C7B6FF on bg — Small Hours | `#C7B6FF` | `#131110` | 10.37:1 | 3.0:1 | pass |
| dark | on-accent on #C7B6FF | `#1B1505` | `#C7B6FF` | 10.00:1 | 4.5:1 | pass |
| dark | text-1 on glow #1F1A33 | `#F4EEE6` | `#1F1A33` | 14.53:1 | 7.0:1 | pass |
| dark | text-2 on glow #1F1A33 | `#B8AFA4` | `#1F1A33` | 7.74:1 | 4.5:1 | pass |

---

## 10. Handing over to implementation (later feature)

- Colour tokens map to a Flutter `ColorScheme` plus a `ThemeExtension` for `surface-1…3`, `text-1…3` and the glow.
- Dynamic accent: `ColorScheme.fromImageProvider` (or a palette extraction package) with the tone rules in §2.2.
- Font: bundle the Bricolage Grotesque variable TTF; set width with `FontVariation('wdth', 75)`.
- Icons: Lucide (see §5).

These are notes, not decisions. Each becomes an ADR when the implementation feature is planned.

---

## Revision history

| Date | Section | Change | Previous value | Reason | WI |
|---|---|---|---|---|---|
| 2026-11-30 | §5, §10 | Icon family set to Lucide | Material Symbols Rounded, weight 400, outline with filled active states | The design canvas requires inline stroke icons, so the kit and every artboard use Lucide; the document now matches the designs | WI-008 |
| 2026-11-30 | §2.5 (new) | Added the data-tone rule for chart marks | Not covered: charts were not mentioned, and the first Studio charts used the UI accent | The chart rules ask for marks inside a lightness band and above a chroma floor; the pale accent failed both (deviation 2 in `variant-b-studio.md`) | WI-009 |
| 2026-11-30 | §2.2 | Added the liked heart and the outline of a focused text field to "Where the accent may appear" | "… the current lyric line, a selected chip. Nowhere else." | The artboards (Foundations, A-S63) and the WI-017 controls already use the accent there; owner decision 2026-11-30 | WI-018 |
| 2026-12-04 | §2.2 | Added the visualizer bars (S-39) to "Where the accent may appear" | "… the liked heart, the outline of a focused text field. Nowhere else." | WI-060 built the bars in the song's accent, as its scope and `B-S39` say, and recorded it as an exception; owner decision 2026-12-03: accepted | WI-062 (carry-over from WI-060) |
