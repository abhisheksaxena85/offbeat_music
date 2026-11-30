# WI-018 — Component kit 2: music components and component gallery

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Done |
| Depends on | WI-016, WI-017 |
| Prompt | `../prompts/WI-018.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

The music-specific components exist (artwork, track row, tiles, cards, shelves, seek bar, sheets, empty state, the spinning dock disc), and a debug-only gallery shows every component in dark and light for review.

## 2. Scope

**In scope**
- Artwork widget: radius by size (6 ≤ 64 px, 10 large), circle for artists, placeholder, cached thumbnails
- Track row: 60 px (Simple) / 52 px (Studio), current-track state with animated equalizer bars in the accent, trailing action
- Tile, card, shelf (horizontal list with header)
- Seek bar: thickens under the finger, time label above the thumb, played part in accent
- Sheet scaffold: 28 px top corners, handle, translucent header with blur (solid when reduce transparency is on)
- Empty / error state block
- Dock disc: sleeve that turns while playing, conic progress ring in accent, stops when paused; no spin with reduce motion
- Glow background (radial wash, ≤ 60% opacity)
- Gallery route `/debug/gallery`, only in debug builds
- Hit areas of the WI-017 controls raised from 44 to 48 (visuals unchanged); Lucide licence registered (owner decisions 2026-11-30, added at hand-over)

**Out of scope**
- The docks themselves (WI-028, WI-029)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/components/music/** | New |
| lib/app/debug/gallery_page.dart | New |
| lib/app/router.dart | Modify (debug route) |
| lib/design/components/controls/** and their tests (hit areas 44 → 48 only) — added at hand-over | Modify |
| lib/app/app.dart (register the Lucide licence) — added at hand-over | Modify |
| lib/l10n/app_en.arb and the generated `lib/l10n/app_localizations*.dart` (copy for empty/error states and labels) — added at hand-over | Modify |
| docs/features/FEAT-001-music-player-ui-design/design-direction.md (§2.2 accent list and its revision table only), docs/features/FEAT-002-flutter-app/prompts/WI-018.prompt.md (the hand-over changes only) — added at hand-over | Modify |
| test/design/components/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-018/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Each component in scope exists, appears in the gallery, and has a widget test.
- [x] AC2 — The seek bar reports drag start, update and end and shows the time label while dragging (test).
- [x] AC3 — The disc animation stops when paused and is absent with `MediaQuery.disableAnimations` (test).
- [x] AC4 — Gallery screenshots in dark and light are saved and compared with the Foundations artboard; differences listed.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-018: Component kit 2: music components and component gallery`

---

## 6. Before (filled when starting)

Recorded 2026-11-30 at commit `3e5a60e` (WI-017), working tree clean.

| File / folder | Current state |
|---|---|
| `lib/design/components/music/` | Does not exist. `lib/design/components/` holds only `controls/` (WI-017) |
| `lib/design/components/controls/**` | WI-017 controls on `OffbeatPressable` with `minTarget` = 44: icon buttons, links, small pills, segment options, mode-switch options, chips and top-bar slots have 44 px targets; the switch has 60 × 44. `OffbeatIconButton.size` defaults to the target (44) |
| `test/design/components/controls/**` | Expect 44 px targets (`buttons_test`, `chips_test`, `field_and_bar_test`, `layout_test`, `rows_test`, `sections_test`, `segmented_test`) |
| `lib/app/debug/gallery_page.dart` | Does not exist |
| `lib/app/router.dart` | Three placeholder routes (`/start`, `/s/home`, `/x/home`) and an error page; no debug route |
| `lib/app/app.dart` | `OffbeatApp` registers the font licence only (`registerFontLicences()`); `registerIconLicences()` exists but is not called |
| `lib/l10n/app_en.arb` (+ generated) | Eight strings: `appTitle`, two route-error strings, five control defaults |
| `docs/features/FEAT-001-music-player-ui-design/design-direction.md` §2.2 | "Where the accent may appear": play button, progress ring, active tab, seek bar played part, current track, current lyric line, selected chip. "Nowhere else." |
| `docs/features/FEAT-002-flutter-app/prompts/WI-018.prompt.md` | Planned prompt, without the hand-over notes |
| `docs/architecture/ARCHITECTURE.md` | v1.4 (WI-017) |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-018/` | Does not exist |

Checks before any change:

- `dart format --set-exit-if-changed .`: 60 files, 0 changed, exit 0
- `flutter analyze`: No issues found
- `flutter test`: 302 tests, all passed

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. The owner handed over the prompt in chat with a "Notes" block (owner decisions 2026-11-30 on the three WI-017 questions: 48 × 48 touch targets, visuals unchanged, also for the WI-017 controls; the liked heart and the focused field outline may use the accent, to be added to `design-direction.md` §2.2; register the Lucide licence in `lib/app/app.dart`; the gallery shows every WI-017 control too), one added in-scope line, four "added" lines under "Files allowed to change" and "changed" lines in Constraints (48 × 48) and Verification (component and gallery tests, one device screenshot per gallery section). Applied to `prompts/WI-018.prompt.md` as part of this WI; §2 and §3 of this file get the added lines. Dependencies checked: WI-016 and WI-017 Done, ADR-007 Accepted, no other WI In Progress. |
| 2026-11-30 | Owner decisions recorded as decided in the BACKLOG Proposed table (48 × 48 targets, accent on the liked heart and focused field outline, Lucide licence in WI-018). `design-direction.md` §2.2 gained the two accent uses and a revision row. |
| 2026-11-30 | 44 → 48 hit areas. Flutter hit-tests only inside a widget's layout box (a child cannot take taps outside its parent's box), so a 48 px target is a 48 px box with the drawn part centred in it, as Material does. Drawn sizes are unchanged (pill 44, icon-button circle 44, chip 36, link pill 44, segment pill 44, mode-switch track 44, switch track 52 × 32). Where the kit owns the surrounding layout, its padding shrinks so drawn positions stay as on the artboards: top bar side padding 8 → 6, mode switch trailing 12 → 14, segmented track vertical padding 4 → 2 (track stays 52), search field padding with a trailing action 4 → 2, section header overhang follows the target. Where it does not (a chip row, loose icon buttons), neighbours move 2 px per side. All WI-017 tests updated to check both the 48 px target and the drawn size. |
| 2026-11-30 | Gap found: `design-direction.md` §4 asks for solid floating surfaces "with reduce transparency on", but Flutter 3.47 does not pass that setting to apps (`MediaQueryData` has `highContrast`, `disableAnimations`, `boldText`, … no transparency flag). `OffbeatFrostedSurface` uses `MediaQuery.highContrast` as the closest available setting (iOS "Increase contrast", Android "High-contrast text"). This changes no ADR; logged as Proposed in BACKLOG for the owner (native iOS reading or keep the stand-in). |
| 2026-11-30 | Glow: `design-direction.md` §2.2 and this WI's scope cap the wash at 60 % opacity; the dark artboards paint the glow colour at 100 % at its centre. Followed the document (`OffbeatGlow.maxOpacity` = 0.6); listed below as an intentional difference. |
| 2026-11-30 | Files outside the list, recorded as exceptions: `lib/app/router.g.dart` is regenerated by `build_runner` from `router.dart` (doc comment and source hash only; generated files are committed by convention). The gallery and licence tests live in `test/design/components/` (`gallery_test.dart`, `icon_licence_registration_test.dart`), inside the allowed test folder, rather than in `test/app/`. No other file outside the list changed; no package added. |
| 2026-11-30 | Found by tests and fixed: (1) a list row animated its padding and minimum height (one `AnimatedContainer`) when its trailing or density changed; now only the pressed colour animates. (2) Gallery panels with fixed heights overflowed with wrapped titles; they grow or clip now. (3) Found on screenshots: a disc without artwork showed the artist placeholder (a person) turning; it shows a disc now (`OffbeatArtwork.placeholderIcon`), with a test. The licence test was checked by temporarily removing `registerIconLicences()`: it fails without it (restored). |
| 2026-11-30 | Device run: iOS simulator iPhone 17 Pro (iOS, 402 × 874 pt) with `flutter run --route "/debug/gallery?section=…&theme=…"`; Android emulator Pixel 8 (API 37, 411 × 914 dp). On Android, `flutter run --route` breaks on the `&`: the tool passes the route to `adb shell am start` unquoted, so the shell splits the command and a system chooser opened instead (first three Android shots discarded). The installed debug APK was then started per state with `am start -S -n com.example.offbeat_music/.MainActivity --es route '<route>'`. No Flutter exception or overflow in either log (14 states each). The emulator was shut down afterwards; the simulator was already running and was left as it was. |

## 8. After (filled when closing)

**Files created**

- `lib/design/components/music/` — `music.dart` (exports), `artwork.dart` (`OffbeatArtwork`, `OffbeatArtworkShape`), `list_row.dart` (`OffbeatRowDensity`, `OffbeatListRow`, `OffbeatTrackRow`, `OffbeatTrackLead`, `OffbeatTrackTrailing`), `eq_bars.dart` (`OffbeatEqBars`), `tile.dart` (`OffbeatTile`), `card.dart` (`OffbeatCard`), `shelf.dart` (`OffbeatShelf`), `seek_bar.dart` (`OffbeatSeekBar`), `track_time.dart` (`formatTrackTime`), `frosted_surface.dart` (`OffbeatFrostedSurface`), `sheet.dart` (`OffbeatSheet`), `empty_state.dart` (`OffbeatEmptyState`, `OffbeatGhostSleeves`), `disc.dart` (`OffbeatDisc`), `glow.dart` (`OffbeatGlow`), `fade.dart` (`OffbeatFade`)
- `lib/app/debug/gallery_page.dart` — `GalleryPage` (seven sections: Buttons, Settings, Fields, Rows, Collections, Playback, Surfaces; dark / light; `?section=…&theme=…`), `GallerySection`, `galleryAccent` (Low Tide), `SampleSleeve` (the design's sample sleeves painted in code from `sleeves.js` geometry)
- Tests (148): `test/design/components/music/` — `artwork_test.dart` (9), `list_row_test.dart` (11), `collections_test.dart` (8), `seek_bar_test.dart` (11), `disc_and_bars_test.dart` (10), `surfaces_test.dart` (13), `screenshots_test.dart` (16), helper `support.dart`; `test/design/components/gallery_test.dart` (69); `test/design/components/icon_licence_registration_test.dart` (1)
- `docs/features/FEAT-002-flutter-app/screenshots/WI-018/` — 44 PNGs: widget-test renders `Main-components-{dark,light}.png` and `gallery-<section>-{dark,light}.png` (2× pixels, whole section); device shots `device-ios-<section>-<theme>.png` and `device-android-<section>-<theme>.png` (resampled to about 2×, 804 / 822 px wide; 11 MB in all, no PNG optimiser installed)
- `docs/architecture/history/ARCH-007-2026-11-30.md` (snapshot of v1.4)

**Files modified**

- `lib/design/components/controls/` — `pressable.dart` (`minTarget` = `OffbeatSpacing.minTouchTarget`, 48), `buttons.dart` (small pill and link pill drawn 44 in a 48 box; `OffbeatIconButton.defaultSize` 44), `chips.dart`, `segmented.dart`, `rows.dart` (switch target 60 × 48), `text_field.dart`, `top_bar.dart`, `sections.dart` (doc comments and the compensating paddings listed in §7); their tests `buttons_test`, `chips_test`, `field_and_bar_test`, `layout_test`, `rows_test`, `sections_test`, `segmented_test` (48 targets, drawn sizes and positions)
- `lib/app/app.dart` — `registerIconLicences()` next to `registerFontLicences()`
- `lib/app/router.dart` — `/debug/gallery` behind `kDebugMode`; `lib/app/router.g.dart` regenerated
- `lib/l10n/app_en.arb` — `trackNowPlaying`, `trackMoreOptions`, `seekLabel`, `seekValue`, `discOpenPlayer`, `emptyLibraryTitle`, `emptyLibraryBody`, `emptyLibraryFind`, `emptyLibraryScan`, `errorStateTitle`, `errorStateBody`, `errorStateRetry`; generated `app_localizations*.dart`
- `docs/features/FEAT-001-music-player-ui-design/design-direction.md` — §2.2 accent list and revision row
- `docs/features/FEAT-002-flutter-app/prompts/WI-018.prompt.md` — the hand-over changes
- `docs/architecture/ARCHITECTURE.md` (v1.5), `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, this file

**Files deleted:** none (temporary probe tests under `test/_probe/` were never committed).

**Summary.** The music parts of `kit.js` exist as Flutter widgets at the artboards' sizes, all built on the WI-017 shell (`OffbeatPressable`) where they are tappable, with 48 px targets, labels and roles, pressed and focus looks. The accent appears only on the current track's title and bars, the seek bar's played part and the disc's ring (§2.2). Movement follows §6: the disc turns every 9 s while playing and stops where it is when paused; the seek bar thickens over 120 ms; with reduce motion the disc and bars stand still and the seek bar changes at once. A debug-only gallery shows every WI-017 control and every WI-018 component in both themes; it was opened on the iOS simulator and the Android emulator.

Choices the design leaves open (made here, all tested): seek bar under the finger 10 px track and 20 px thumb; drag label `bg` on a `text-1` pill above the thumb; screen-reader and arrow-key step 10 s; card pressed = 12 % `text-1` overlay on the artwork; tile pressed = `surface-3`; error block = a 40 px icon in place of the ghost sleeves, heading announced (live region); generic error copy ("Something went wrong" / "Offbeat couldn't load this. Try again, or restart the app if it keeps happening." / "Try again") is new copy, not from an artboard; titles may take two lines from text scale 1.3; the sheet's bottom padding is the system inset, at least 16.

**Screenshot comparison** (`Main-components-*` measured against `previews/foundations.png` and the `kit.js` / `s_core.js` styles; the S31 disc against `previews/acoustic-4-playback.png`; logical px)

- Same as the artboard: pills 52 tall (Play 105, Shuffle 128); heart filled in the accent; chips 36 px pills; rows 60 tall, 48 px sleeves at x 20, text 12 after the sleeve, the current title in the accent; "3:42" ending 60 from the row edge and the 44 px "more" circle 12 from it; seek track 6 px with the played part at 38 % and a 16 px thumb, times in micro 25 under the track centre; disc 48 px with a 4 px ring from twelve o'clock and the 8 px hole.
- Differences, each intentional:
  1. Heart and "more" sit 4 px further apart, and 2 px further from Shuffle: their targets are 48 (owner decision 2026-11-30); the circles are 44 as drawn.
  2. The chip row is 2 px lower and leaves 2 px more below (48 px targets around 36 px pills).
  3. The seek bar's track is 2 px lower under the rows: the design overlaps the slider's 44 px box 12 px into the space above, the 48 px target needs 14 (`OffbeatSeekBar.hitOverhang`; screens take it from the space above).
  4. Gallery only: on the 402 pt iPhone the Foundations button row wraps the "more" button to a second line (the row needs 405 px with 48 px targets; the artboard's column is 410 wide).
  5. Dark glow at most 60 % at its centre (§2.2); the artboards paint the glow colour at 100 %.
  6. The disc keeps its angle when paused; the artboard's CSS drops the animation and resets to 0°. Stopping in place avoids a jump.
  7. The seek bar's thickening, its drag label and the error block have no artboard; see the choices above.
  8. Not built here: the docks (S31, WI-028 / WI-029; only their disc is), the play button's square-off morph and the 72 px rounded-square play in "Square is music, round is control" (WI-028 / WI-036), and the sheet's modal presentation (WI-038). No `A-S31-Dock.png` / `B-S31-Dock.png` is stored because those artboards are not implemented in this WI.
  9. Gallery samples only: sleeves are painted from the `sleeves.js` shapes (close, not pixel-identical to the SVGs); the sample "Track options" sheet uses list rows (12 px icon gap; S-34 uses 16, built in WI-038); the ghost sleeves' dashes are 6 / 4 px, an approximation of the browser's dashed border.
- Fixed: a disc without artwork showed a turning person icon; it shows a disc.

**Verification** (Flutter 3.47.2, owner's Mac)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed .` | 86 files, 0 changed, exit 0 |
| `flutter analyze` | No issues found |
| `flutter test` | 450 tests, all passed (302 before + 148 new), run twice |
| `flutter test --dart-define=WRITE_SCREENSHOTS=true test/design/components/music/screenshots_test.dart` | 16 passed, 16 PNGs written |
| iOS simulator (iPhone 17 Pro), `/debug/gallery` × 7 sections × 2 themes | 14 screenshots, no exception or overflow in the log |
| Android emulator (Pixel 8, API 37), same | 14 screenshots, `logcat -s flutter`: 0 exceptions or overflows |

**Acceptance criteria evidence**

- AC1 — Every in-scope component exists, appears in the gallery and has widget tests: artwork (`artwork_test`: radius 6 up to 64 px and 10 above, circle, placeholder while loading / on error / without image, thumbnail `ResizeImage` at size × DPR, one cache entry for three rows of the same album, semantics); track row (`list_row_test`: 60 / 52 px and 48 / 40 px sleeves, accent title and "Now playing" when current, number → bars, bars stop when paused, trailing positions, more button 48 × 48 named "More options for …", pressed `surface-3`, text scale 2); tile, card, shelf (`collections_test`); seek bar (`seek_bar_test`); sheet, frosted surface, empty / error block, glow, fade (`surfaces_test`); disc and bars (`disc_and_bars_test`). `gallery_test` checks that each section shows its components (`_shows` table), with no overflow at 360 × 640 and 430 × 932, text scale 1 and 2, both themes (56 cases), every `OffbeatPressable` ≥ 48 × 48 with a label and a button or link role, section / theme switching, row and seek taps, and the debug route with a query.
- AC2 — `seek_bar_test` "AC2: a drag reports start, updates and end, and shows the time above the thumb while dragging": one start (1:51 at the touch point), changes as the finger moves (2:46 at 75 %), one end with the last position; the label (`OffbeatSeekBar.dragLabelKey`) shows the dragged time above and centred on the thumb while dragging and is gone after release. Also: taps, clamping at the ends, thickening (120 ms, at once with reduce motion), semantics and swipe steps, arrow keys, disabled, zero length.
- AC3 — `disc_and_bars_test` "AC3: turns while playing" (1/3 turn in 3 s), "AC3: stops where it is when paused, and carries on" (no running animation, angle unchanged after 5 s, moves again when playing), "AC3: no rotation at all with reduce motion" (no `RotationTransition` in the disc, no running animation); the gallery's "Playing" switch settles all discs and bars (`gallery_test`).
- AC4 — Screenshots in dark and light saved in `screenshots/WI-018/` (renders and both devices) and compared with the Foundations artboard above; differences listed.
