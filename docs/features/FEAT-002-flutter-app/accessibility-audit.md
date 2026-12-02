# Accessibility audit — FEAT-002 (WI-051)

> Work item: `work-items/WI-051-light-a11y-pass.md`. Android only (ADR-009): `iOSTapTargetGuideline`, VoiceOver and the iOS script-fallback screenshot are **N/A (ADR-009)**.
> Touch targets: at least **48 × 48** (owner rule; where a document says 44, 48 applies).

| Session | Date | What this document holds after it |
|---|---|---|
| 1 / 4 | 2026-12-03 | Every route in both modes and both themes against Flutter's guidelines and the status-bar icons; failures listed (§4) |
| 2 / 4 | 2026-12-03 | Fixes, dark theme: A1 and A5 fixed (both themes: same code), A3 and A4 triaged as exempt with an asserted twin; dark theme passes every check (§3.1) |
| 3 / 4 | 2026-12-03 | Light-theme fixes (A2) and the checks that run as tests: text scale 2.0 on a 360 × 640 phone (A6, A7 fixed), reduce motion and high contrast reviewed (§5); every route passes in both themes at 1.0 and 2.0 (§3.2) |
| 4 / 4 | 2026-12-03 | Device pass on the Pixel_8 API 37 emulator: screen-reader walkthrough (§6, A8 fixed), light screenshots and the `A-S76*` / `B-S76*` comparison (§7), Devanagari / Tamil script fallback (§8); BUG-014 logged |

## 1. Scope notes

- **Home-screen widgets (S-71) stay dark in v1** (WI-050) and are not part of the light pass.
- **Status-bar icons per theme** were built by the shells (WI-028 `SimpleShell`, WI-029 `StudioShell` through `DockedShellFrame`, widget-tested in both themes). Checked here, not redone: the audit reads the style the platform gets at the top of every route (§3, column "Bar").
- Routes without a screen of their own (S-04, S-05, S-25, S-74 deferred by ADR-008; S-39 hidden; S-31 the dock; S-70, S-71 system surfaces; S-72, S-73, S-75 states; S-76 the light theme itself) are covered through the screens that contain them, as in WI-027's route table.

## 2. Method

Automated: `test/app/a11y/accessibility_guidelines_test.dart` (part of `flutter test`).

- The app runs on fakes with WI-023's seeded library (240 fictional tracks, playlists, plays, likes) and a queue of three tracks, in a 390 × 844 logical-px window (the artboards), once per mode and theme; it goes to every route of the mode (each tab, then every screen and its children below Home, with real seeded ids) and waits for it to settle. First run runs on its own with start-up held at S-01.
- On each route it records:
  - **Tap** — `androidTapTargetGuideline` (48 × 48 for every tappable semantics node);
  - **Contrast** — `textContrastGuideline` (4.5:1, 3:1 for large text);
  - **Label** — `labeledTapTargetGuideline` (every tappable node has a label);
  - **Bar** — the `SystemUiOverlayStyle` under the top centre, as `RenderView` picks it: dark icons on Bone (light), light icons on Ink (dark);
  - **Errors** — any exception thrown while building (overflow included).
- The failures found are listed in the test's `knownFailures` (by finding, §4): each must still fail until a later session fixes it and removes it; any other failing check fails the test.
- To regenerate the raw results: `flutter test test/app/a11y/accessibility_guidelines_test.dart --dart-define=A11Y_AUDIT_OUT=<file>` (JSON lines, one per route and theme).

Added by the later sessions: text scale 2.0 (§3.2), reduce motion and high contrast (§5, high contrast stands in for reduce transparency, ADR-009 note in BACKLOG), the TalkBack walkthrough (§6), light screenshots against `A-S76*` / `B-S76*` (§7), the Devanagari / Tamil script-fallback check (§8).

## 3. Results by route (session 1, 2026-12-03)

"Pass": all five checks pass. "✘ …": the checks that fail; details and finding IDs in §4. 62 routes (4 first run, 19 Simple, 39 Studio) × 2 themes = 124 checks of each kind.

### First run (`/start/…`)

| # | Route | Screen | Dark | Light |
|---|---|---|---|---|
| 1 | `/start` | S-01 Launch | Pass | Pass (drawn on Ink in both themes: light icons are right) |
| 2 | `/start/welcome` | S-02 Welcome | Pass | Pass |
| 3 | `/start/mode` | S-06 Choose your mode | Pass | Pass |
| 4 | `/start/access` | S-03 Music access | Pass | Pass |

### Simple (`/s/…`)

| # | Route | Screen | Dark | Light |
|---|---|---|---|---|
| 1 | `/s/home` | S-10 Home | Pass | Pass |
| 2 | `/s/search` | S-11 Search | Pass | Pass |
| 3 | `/s/library` | S-13 Library | Pass | Pass |
| 4 | `/s/search/results?q=salt` | S-12 Search results | ✘ Tap | ✘ Tap |
| 5 | `/s/home/album/ms:101` | S-20 Album | Pass | ✘ Contrast |
| 6 | `/s/home/artist/ms:1` | S-22 Artist | Pass | Pass |
| 7 | `/s/home/playlist/1` | S-21 Playlist | Pass | Pass |
| 8 | `/s/home/playlist/1/edit` | S-63 Edit playlist | ✘ Tap | ✘ Tap |
| 9 | `/s/home/new-playlist` | S-63 New playlist | ✘ Tap | ✘ Tap |
| 10 | `/s/home/settings` | S-60 Settings | Pass | Pass |
| 11 | `/s/home/now-playing` | S-30 Now Playing | Pass | Pass |
| 12 | `/s/home/now-playing/up-next` | S-32 Up Next | Pass | Pass |
| 13 | `/s/home/now-playing/lyrics` | S-33 Lyrics | Pass | Pass |
| 14 | `/s/home/now-playing/track/ms:1001` | S-34 Track options | Pass | Pass |
| 15 | `/s/home/now-playing/track/ms:1001/add-to-playlist` | S-35 Add to playlist | ✘ Tap | ✘ Tap |
| 16 | `/s/home/now-playing/sleep-timer` | S-36 Sleep timer | Pass | Pass |
| 17 | `/s/home/track/ms:1001` | S-34 Track options | Pass | Pass |
| 18 | `/s/home/track/ms:1001/add-to-playlist` | S-35 Add to playlist | ✘ Tap | ✘ Tap |
| 19 | `/s/home/sleep-timer` | S-36 Sleep timer | Pass | Pass |

### Studio (`/x/…`)

| # | Route | Screen | Dark | Light |
|---|---|---|---|---|
| 1 | `/x/home` | S-10 Home | ✘ Contrast | ✘ Contrast |
| 2 | `/x/search` | S-11 Search | Pass | Pass |
| 3 | `/x/library` | S-13 Library | Pass | Pass |
| 4 | `/x/studio` | S-14 Studio | Pass | Pass |
| 5 | `/x/you` | S-15 You | Pass | Pass |
| 6 | `/x/search/results?q=salt` | S-12 Search results | ✘ Tap | ✘ Tap |
| 7 | `/x/home/album/ms:101` | S-20 Album | Pass | ✘ Contrast |
| 8 | `/x/home/artist/ms:1` | S-22 Artist | Pass | Pass |
| 9 | `/x/home/playlist/1` | S-21 Playlist | Pass | Pass |
| 10 | `/x/home/playlist/1/edit` | S-63 Edit playlist | ✘ Tap | ✘ Tap |
| 11 | `/x/home/playlist/1/rules` | S-52 Smart playlist (rules) | Pass | Pass |
| 12 | `/x/home/new-playlist` | S-63 New playlist | ✘ Tap | ✘ Tap |
| 13 | `/x/home/new-smart-playlist` | S-52 Smart playlist (new) | Pass | Pass |
| 14 | `/x/home/genre/Jazz` | S-23 Genre and mood | Pass | Pass |
| 15 | `/x/home/folders` | S-24 Folders | Pass | Pass |
| 16 | `/x/home/history` | S-26 History | Pass | Pass |
| 17 | `/x/home/equalizer` | S-50 Equalizer | ✘ Contrast | ✘ Contrast |
| 18 | `/x/home/playback` | S-51 Playback | Pass | Pass |
| 19 | `/x/home/settings` | S-60 Settings | Pass | Pass |
| 20 | `/x/home/appearance` | S-61 Appearance | Pass | Pass |
| 21 | `/x/home/stats` | S-62 Listening stats | Pass | Pass |
| 22 | `/x/home/now-playing` | S-30 Now Playing | Pass | Pass |
| 23 | `/x/home/now-playing/up-next` | S-32 Up Next | Pass | Pass |
| 24 | `/x/home/now-playing/lyrics` | S-33 Lyrics | Pass | Pass |
| 25 | `/x/home/now-playing/lyrics/share` | S-38 Lyric share card | ✘ Bar | ✘ Bar |
| 26 | `/x/home/now-playing/track/ms:1001` | S-34 Track options | Pass | Pass |
| 27 | `/x/home/now-playing/track/ms:1001/add-to-playlist` | S-35 Add to playlist | ✘ Tap | ✘ Tap |
| 28 | `/x/home/now-playing/track/ms:1001/info` | S-54 Track info | ✘ Bar | ✘ Bar |
| 29 | `/x/home/now-playing/track/ms:1001/tags` | S-53 Tag editor | ✘ Tap, ✘ Bar | ✘ Tap, ✘ Bar |
| 30 | `/x/home/now-playing/sleep-timer` | S-36 Sleep timer | Pass | Pass |
| 31 | `/x/home/now-playing/output` | S-37 Output | Pass | Pass |
| 32 | `/x/home/track/ms:1001` | S-34 Track options | Pass | Pass |
| 33 | `/x/home/track/ms:1001/add-to-playlist` | S-35 Add to playlist | ✘ Tap | ✘ Tap |
| 34 | `/x/home/track/ms:1001/info` | S-54 Track info | ✘ Bar | ✘ Bar |
| 35 | `/x/home/track/ms:1001/tags` | S-53 Tag editor | ✘ Tap, ✘ Bar | ✘ Tap, ✘ Bar |
| 36 | `/x/home/sleep-timer` | S-36 Sleep timer | Pass | Pass |
| 37 | `/x/home/output` | S-37 Output | Pass | Pass |
| 38 | `/x/home/car-mode` | S-40 Car mode | Pass | Pass |
| 39 | `/x/home/car-mode/up-next` | S-32 Up Next | Pass | Pass |

**Totals:** Label 124 / 124 pass; Errors 124 / 124 pass (no overflow or build error at text scale 1.0); Bar 114 / 124 pass; Tap 100 / 124 pass; Contrast 118 / 124 pass. Status-bar icons are right on every route inside both shells, on Now Playing and its sheets, on Car mode and on first run.

### 3.1 After session 2 (2026-12-03)

The test now also audits Home of each mode scrolled up 300 px (`#scrolled`) and the Equalizer switched on (`#on`): 65 routes × 2 themes = 130 rows.

- **Dark theme: every check passes** on every route, except two checks that are exempt with a reason (A3, A4), whose asserted twins pass: Studio Home `#scrolled` and Equalizer `#on`.
- **Light theme:** the same, except A2 (album meta line, 2 rows), still open in the test's `knownFailures` for the light-theme fixes.
- Tap 130 / 130, Label 130 / 130, Bar 130 / 130, Errors 130 / 130.

### 3.2 After session 3 (2026-12-03)

The test also runs every route at **text scale 2.0 on a 360 × 640 phone** (`<mode>@2x`): 122 more rows (first run is covered by its own 2.0 tests, WI-026).

| Run | Rows | Tap | Label | Bar | Errors (overflow, build) | Contrast |
|---|---|---|---|---|---|---|
| 1.0, 390 × 844 | 130 | 130 pass | 130 pass | 130 pass | 130 pass | 126 pass; 4 exempt (A3, A4), their twins pass |
| 2.0, 360 × 640 | 122 | 122 pass | 122 pass | 122 pass | 122 pass | Not asserted (below); 116 pass as recorded |

- **Light theme: every check passes** (A2 fixed). `knownFailures` in the test is empty.
- **Contrast at 2.0 is recorded, not asserted.** The guideline judges text against its unscaled size (13 px → 4.5:1) while it is drawn at 26 px (large text → 3:1), and colours do not change with the scale, so the 1.0 run covers contrast. The 6 rows it flags at 2.0 (Studio New playlist; the Equalizer off, and on) were rendered again in the app's real font and pass contrast there; in the test font (Ahem, solid blocks, wider than the real letters) the "Create" button squeezes the title to an ellipsis and the frequencies sit under the dock's fade.
- **The test font stays Ahem.** Tried in session 3: with the app's real font, the contrast guideline turns noisy (antialiased glyphs; e.g. the open "Home" tab, brass on the dock, read below 1:1), so pixel-sampled contrast is only reliable on Ahem's solid glyphs.
- **Rendered with the real font at 2.0 / 360 px** (not visible to the guidelines, found by looking): two label collisions, A6 and A7, fixed with regression tests. The Studio editor's title shortens to "New play…" next to "Create": visibly shortened, read in full by TalkBack; accepted.

## 4. Failures (to fix in sessions 2–3, or log as BUGs)

| ID | Where | Check | Evidence | Suspected cause | Status |
|---|---|---|---|---|---|
| A1 | Search results (search field), New / Edit playlist (Simple: name; Studio: name and description), Add to playlist ("Find a playlist"), Tag editor (every field); both modes, both themes | Tap | Semantic rect of the field is the 22 px text line (e.g. 286 × 22, 316 × 22) | The field's semantics node is the inner `EditableText`, not the 48+ px decorated box people can tap | **Fixed (session 2)**: both fields' input now fills the box inside its hairline (`OffbeatTextField.textPadding`, 14 px above and below the 22 px line, used by `OffbeatTextField` and Studio's `PlaylistLabelledField`); a tap anywhere in the box focuses it. The box still draws 52 px for one line; Studio's multi-line fields (Description) grow by the same padding instead of letting 3 lines touch the outline. Tests: `field_and_bar_test.dart`, `playlist_labelled_field_test.dart`, the audit |
| A2 | Album (S-20), light, both modes | Contrast | Meta line "2010, 10 songs, 26 min", 13 px: 4.47 (Simple), 4.44 (Studio), needs 4.5 | `text3`-level colour on the album header's light tint | **Fixed (session 3)**: in the light theme the line is `text-2` (6.6:1 on Bone); dark keeps `text-3`, as drawn (`AlbumHeader.detailsColor`). `design-direction.md` §9 checks text over a glow only for `text-1` and `text-2`; the global `text-3` token is unchanged. Tests: `album_details_colour_test.dart`, the audit |
| A3 | Equalizer (S-50), Studio, both themes | Contrast | Band frequency labels ("60", "150", …), 11 px: 2.68 dark, 2.06 light | Labels drawn in a muted colour below the 4.5 floor | **Exempt (session 2)**: the labels use `text2` (about 9:1); they measure low only because the Equalizer opens **off**, where the bands are drawn at `opacity: .45` (the design) with disabled sliders, and WCAG 1.4.3 exempts inactive controls. Switched on, the screen passes in both themes (`#on`, asserted). Not asserted while off (`_notAsserted` in the test) |
| A4 | Studio Home (S-10), both themes | Contrast | "History" (icon-only button, 13 px reported): 1.15 dark / 1.28 light; "Recently played" header behind the dock (light): 1.28 | Likely guideline false positives: an icon-only button read as text, and a header under the frosted dock. To triage in session 2 | **False positive (session 2)**: both hits are one row, the "Recently played" section header and its "History" text link (not the clock button), at y 800–856 under the frosted dock on a 844 px screen; the guideline samples the dock. Scrolled 300 px up (row at y 544) Home passes in both themes (`#scrolled`, asserted). Not asserted unscrolled (`_notAsserted`) |
| A5 | Track info (S-54), Tag editor (S-53), Lyric share card (S-38); Studio, both themes | Bar | No `SystemUiOverlayStyle` at the top: the platform keeps whatever the last screen set | Pages above the shell (root navigator) without their own `AnnotatedRegion`; Now Playing and Car mode have theirs | **Fixed (session 2)**: `TrackInfoPage`, `TagEditorPage` and `LyricSharePage` wrap their view in `AnnotatedRegion<SystemUiOverlayStyle>` from the theme's brightness, as `DockedShellFrame` and `NowPlayingFrame` do. Test: the audit (Bar column) |
| A6 | Studio dock (S-31), every Studio screen; text scale 2.0 on 360 × 640 | Layout | The five tab names, each scaled down to fill its whole tab, touch: "HomeSearchLibraryStudio You" (real-font render) | `FittedBox` filled the tab width with no space kept between names | **Fixed (session 3)**: 2 px kept clear on each side of a name (`StudioDock.tabLabelInset`); unchanged at 1.0. Test: `studio_dock_test.dart` (names at least 4 px apart at every size and scale; fails with the inset at 0) |
| A7 | Equalizer (S-50), Studio; text scale 2.0 | Layout | Band frequencies run together: "150400" | Labels drawn `overflow: visible`, no room kept between slots | **Fixed (session 3)**: each frequency scales down to its slot less 2 px a side (`EqualizerBands.labelInset`); unchanged at 1.0. Test: `studio_equalizer_test.dart` (at least 4 px apart; fails with the inset at 0) |
| A8 | Now Playing (S-30), both modes, both themes | Reading order | A screen reader reads the artist before the title ("Mira Solanke", then "Salt No. 1"; semantics traversal order, session 4) | The artist link's 48 px target reaches up over the title's line, so ordered by position the artist came first | **Fixed (session 4)**: `NowPlayingTitleBlock` is one semantics container; the title (`OrdinalSortKey(0)`) comes before the artist (`OrdinalSortKey(1)`), then Like. Test: `now_playing_reading_order_test.dart` (fails at text scale 1.0 without the fix) |

No BUG logged in sessions 1–3: every failure is in WI-051's scope ("Fixes found by the audit") and is fixed or triaged in the next sessions. Session 4: A8 fixed in scope; **BUG-014** logged (`Deferred`, owner rule 2026-12-01): Studio's Track info (S-54) draws every line in Flutter's fallback text style (yellow double underline), a WI-046 page with no `Material` under it. No guideline check fails on it (it is decoration, not colour or size), so no AC of WI-051 is blocked; the light screenshots show it as it renders.

## 5. Reduce motion and high contrast (session 3, 2026-12-03)

**Reduce motion.** The app turns `MediaQuery.disableAnimations` on from the platform's "Remove animations" or its own "Reduce motion" setting (`lib/app/app.dart`). Review of every file in `lib/` that animates (37):

- **Movement** honours the flag in every case: the disc's turn (`disc.dart`), the playing bars (`eq_bars.dart`), the sleeve Hero (`sleeve_hero.dart`), the dock's play/pause morph and track swipe (`dock_parts.dart`, both docks), the seek bar, list rows, the sheets (Track options, Add to playlist, Sleep timer, Output), Up Next, Lyrics, Select mode, the route transitions (`router.dart`, `shell_routes.dart`), Choose your mode.
- **Colour and opacity changes only** (pressed fills, focus outlines, selected chips and segments, the Equalizer's off state): 28 `AnimatedContainer` / `AnimatedOpacity` / `AnimatedSwitcher` in 18 files, all over `motion-micro` (120 ms) with fixed geometry. A fade is what reduce motion uses in place of movement (`design-direction.md` §6), so these stay.
- Tests: 27 test files exercise reduce motion (11 tests named for it, e.g. the dock's "reduce motion: no morph" and "the track stays put, the swipe counts").

Result: **pass**, no change needed.

**Reduce transparency (high contrast).** Android has no "reduce transparency" setting; the app reads `MediaQuery.highContrast` instead (BACKLOG decision, 2026-11-30). The only blur in the app is `OffbeatFrostedSurface` (the docks and sheets), which turns solid with high contrast; tested in 3 files (e.g. the dock's "solid with reduce transparency (high contrast)"). Result: **pass**, no change needed.

## 6. Screen-reader walkthrough (session 4, 2026-12-03)

Pixel_8 emulator, API 37, profile build, light theme, the emulator's scanned library; first run, Home, Now Playing, Library, Settings (Search too) in both modes.

- **TalkBack 17.0** turned on (`enabled_accessibility_services`): it starts, focuses the first item of a screen (Back on Artist, green focus box) and speaks through Google TTS. Moving item by item could not be driven from `adb` on this emulator: injected swipes and TalkBack's keyboard shortcut (Alt + →) do not move the focus. So the walkthrough was done on what TalkBack reads, in two parts:
  1. **Labels and targets on the device**: the accessibility tree of each screen (`uiautomator dump`) with every clickable node checked for a label and a 48 dp target (126 px at 2.625): Simple Home (25 controls), Now Playing (25), Library (14), Search (19), Settings (17); Studio Home (29), Now Playing (18), Library (47), Settings (21). **No unlabelled control, no small target**; the only hit was Studio Library's "Folders" chip, cut by the screen edge of its scrolling chip row (full size once scrolled).
  2. **Reading order** from Flutter's semantics traversal order (the order Flutter hands TalkBack), on the seeded library in a widget test (temporary, deleted): first run (S-01 / S-02, S-06, S-07), Home, Now Playing, Library and Settings in both modes. Each reads top to bottom, start to end, the dock last (Simple: tabs, then the mini player; Studio: mini player, then tabs, as drawn). **One fault: A8**, Now Playing read the artist before the title; fixed and tested (§4).
- Not done: a person stepping through with gestures on a phone. Recommended once on a real phone before release (labels and order above are what it would read).
- VoiceOver: **N/A (ADR-009)**.

## 7. Light screenshots and the `A-S76*` / `B-S76*` comparison (AC3)

- **Every screen in light**: `test/app/a11y/light_screenshots_test.dart` renders every route of both modes and first run in the light theme (seeded library, the app's fonts, real shadows, 390 × 844); 62 PNGs in `screenshots/WI-051/light-*.png` (regenerate with `--dart-define=WRITE_SCREENSHOTS=true`). The test runs in `flutter test` without writing.
- **Against the artboards** (emulator, 540 px wide): `A-S76a-LightHome.png`, `A-S76b-LightNowPlaying.png` (Simple), `B-S76a-LightHome.png`, `B-S76b-LightNowPlaying.png` (Studio), compared with `A-S76a/b` and `B-S76a/b`. Surfaces (Bone, tiles, cards, the frosted dock with its light shadow), type, the Ink primary button with a Bone glyph, the status-bar icons (dark on Bone), the accent glow and seek bar all match. Differences:

| # | Where | Difference | Verdict |
|---|---|---|---|
| 1 | A-S76a Home | "Made for you" shelf → "Recently added" albums; list "Recently added" → "Recently played"; tiles are albums, not playlists | Intentional: owner decisions in WI-030 (mixes are Studio; plays record no playlist) |
| 2 | A-S76b / B-S76b Now Playing | No "Up next" bar and no next-sleeve peek on the device shots | Intentional (data): the device queue was on its last track; the test renders (`light-*-now-playing.png`) show both |
| 3 | B-S76a Home | The selected mood chip is accent-filled; the artboard draws it Ink | Intentional: `design-direction.md` §2.2 allows the accent on a selected chip |
| 4 | B-S76b Now Playing | No Visualizer | Intentional: ADR-008 |
| 5 | B-S76b Now Playing | Plain seek bar, not the waveform | Intentional (data): the 2-second scan fixtures have no waveform yet; the test render shows the waveform |
| 6 | All four | Sleeves, names, mood chip names, "See all", the accent green | Intentional (data): the emulator's scanned library (fictional) and the accent taken from its artwork |

Nothing to fix. Not visible on these four, found on Track info: BUG-014 (§4).

## 8. Script fallback (AC4, session 4, 2026-12-03)

Two MP3s tagged with a Devanagari title ("बारिश की शाम", Tara Ensemble) and a Tamil title ("மழை இரவு", Kavi Collective) in an album "Script check", scanned on the emulator (files removed afterwards). `screenshots/WI-051/script-fallback-android.png`: the album's track rows and Now Playing for each. Both scripts draw in full through Android's Noto fallback (conjuncts and vowel signs joined, no boxes) in the list row and in Now Playing's display-l title. **Pass on Android.** iOS: **N/A (ADR-009)**. Nothing bundled (owner decision 2026-11-30 stands).
