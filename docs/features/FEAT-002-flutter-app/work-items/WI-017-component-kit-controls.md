# WI-017 — Component kit 1: controls (buttons, chips, rows, switches, fields)

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Done |
| Depends on | WI-015 |
| Prompt | `../prompts/WI-017.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

The control components every screen uses exist in `lib/design/components/`, look like their counterparts on the Foundations artboard, and are tested for size, semantics and states.

## 2. Scope

**In scope**
- Icon set decision (ADR-007: maintained Lucide package or `lucide-static` SVGs via `flutter_svg`) and an `OffbeatIcon` wrapper
- Pill button (primary on accent in the dark theme; in the light theme primary is an Ink fill (`text1`) with a Bone label (`bg`), owner decision 2026-11-30; secondary on surface), icon button (44 × 44 target), text link button
- Chip and chip row (selected uses accent; `accentFill` is used for selected chips only)
- Section header with optional link
- Segmented control (Theme: System / Dark / Light) and the compact mode switch (`K.modeSwitch` in `gen/kit.js`)
- Switch row, navigation row (icon, label, value, chevron), grouped list container, caption
- Text field (search) with icon and trailing action
- Top bar (back, title, right slot)

**Out of scope**
- Music-specific components (WI-018)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/components/controls/**, lib/design/icons/** | New |
| pubspec.yaml | Modify (icon package or flutter_svg + SVG assets) |
| assets/icons/** (only if SVGs are used) | New |
| test/design/components/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-017/*.png` | New |
| `lib/l10n/app_en.arb` and the generated `lib/l10n/app_localizations*.dart` (default labels such as "Back", "Mode", "Simple", "Studio") — added at hand-over | Modify |
| `docs/decisions/ADR-007-theming-typography-colour.md` (a note under Consequences only), `docs/features/FEAT-002-flutter-app/prompts/WI-017.prompt.md` (the hand-over changes only) — added at hand-over | Modify |

## 4. Acceptance criteria

- [x] AC1 — Each component in scope exists and is used by the gallery (WI-018) or a test.
- [x] AC2 — Every tappable component has a hit area of at least 44 × 44 (test with `tester.getSize` on the hit box) and a semantic label or role.
- [x] AC3 — Selected, pressed, disabled and focused states are visible and tested.
- [x] AC4 — The icon set choice and licence are recorded in ARCHITECTURE.md and ADR-007 (as a note under Consequences; the decision itself is unchanged).
- [x] AC5 — In the light theme the primary pill is an Ink fill (`text1`) with a Bone label (`bg`); `accentFill` appears only on selected chips. Tested in both themes.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: components
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-017: Component kit 1: controls (buttons, chips, rows, switches, fields)`

---

## 6. Before (filled when starting)

Recorded 2026-11-30 at commit `c7807ba` (WI-016), working tree clean.

| File / folder | Current state |
|---|---|
| `lib/design/components/controls/`, `lib/design/icons/` | Do not exist. `lib/design/` holds `tokens/`, `theme/`, `accent/` and a README; no widgets |
| `test/design/components/` | Does not exist |
| `pubspec.yaml` | No icon package; only `cupertino_icons` (template) and Material icons (`uses-material-design: true`). Fonts: Bricolage Grotesque; assets: `assets/fonts/OFL.txt` |
| `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`) | Three strings: `appTitle`, `routeNotFoundTitle`, `routeNotFoundBody` |
| `docs/decisions/ADR-007-theming-typography-colour.md` | Icons row: "a Lucide icon package if one is maintained, else `lucide-static` SVGs via `flutter_svg`. WI-017 checks and records which"; no icon note under Consequences |
| `docs/features/FEAT-002-flutter-app/prompts/WI-017.prompt.md` | Planned prompt, without the hand-over notes |
| `docs/architecture/ARCHITECTURE.md` | v1.3 (WI-016); `design` module lists "Components WI-017, WI-018" as not built |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-017/` | Does not exist |

Checks before any change:

- `dart format --set-exit-if-changed .`: 35 files, 0 changed, exit 0
- `flutter analyze`: No issues found
- `flutter test`: 210 tests, all passed

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Scope amended before execution (owner decision, BACKLOG Proposed table): light theme primary fill is Ink with a Bone label, not `accentFill`; `accentFill` stays for selected chips only. Added to scope and as AC5, in this file and the prompt. Status stays Ready. |
| 2026-11-30 | Started. The owner handed over the prompt in chat with a "Notes" block (light primary pill = Ink / Bone; icon packages to compare; screenshots from widget tests, the emulator run moves to WI-018), two "added" lines under "Files allowed to change" (`lib/l10n/app_en.arb` + generated localisations; ADR-007 Consequences note and the repo copy of this prompt) and a "changed" screenshot line in Verification. Applied to `prompts/WI-017.prompt.md` as part of this WI; §3 of this file gets the two added lines. Dependencies checked: WI-015 Done, ADR-007 Accepted, no other WI In Progress. |
| 2026-11-30 | Design built with `npm install` + `node gen/build.js all` (74 artboards; `lucide-static` 1.84.0). Every icon the generator renders was recorded by wrapping its `icon-nodes.json` lookup: **63 icons** (the `grep "ic('…'"` in the prompt finds only 25, because most names reach `ic()` through `iconBtn`, `pill`, `icon:` options and the dock tables). |
| 2026-11-30 | Icon packages checked on pub.dev: `flutter_lucide` 1.84.0 (2026-11-30, 160/160, MIT; icons ISC; tracks Lucide 1.84.0, the release the design uses; one 1 MB font) and `lucide_icons_flutter` 4.0.5 (2026-11-27, 160/160, MIT; Lucide 1.81.0; seven fonts, one per stroke weight). All 63 names exist in both. **Chosen: `flutter_lucide` 1.84.0** (same Lucide release as the artboards, one font). |
| 2026-11-30 | Gap found in ADR-007 as written: `design-direction.md` §5 asks for the **filled** shape for "on" controls (liked, play and pause, skip), and an icon font only draws outlines. The generator fills five glyphs: `play`, `pause`, `heart`, `skip-back`, `skip-forward`. Asked the owner (no second icon source without asking). **Owner decision 2026-11-30: font for outlines plus the five filled shapes painted from the Lucide 1.84.0 path data (ISC) in `lib/design/icons/`.** Recorded as a note in ADR-007 Consequences. |
| 2026-11-30 | Layout fix made while writing the kit: `OffbeatPressable` first centred its child, which loosened the constraints, so a pill in `Expanded` (the design's `flex:1` Cancel / Create) or a segment shrank to its text. The hit box now passes the parent's constraints with a 44 px minimum, and only controls whose visible part is smaller than the target (chip, mode-switch option, small icon button) centre it. The pill's content became a `Wrap` (a `Flexible` inside it would throw in an unbounded `Row`). Tested ("fills an Expanded parent"). |
| 2026-11-30 | Found by tests and fixed: (1) the search field's name sat on a separate semantics node from the text field; now merged, so the field reads "Search, Songs, artists or a lyric, text field". (2) At text scale 2.0 the top bar with the mode switch overflowed (by 132–202 px with the test font). Without a title the top bar now gives its right slot all the remaining width, and the mode switch wraps ("Mode" above the track, then the options) instead of overflowing. |
| 2026-11-30 | Icon check: the filled shapes are compared with the Lucide font glyph pixel by pixel at 96 px (outline inside the filled shape, give or take 1 px of anti-aliasing; same bounding box ± 2 px). A deliberate mutation (one arc of `play` drawn the other way) fails it (0.972 against 0.995); file restored. |
| 2026-11-30 | Screenshots: `test/design/components/controls/screenshots_test.dart` renders four groups with the bundled fonts and the Low Tide accent of the artboards, in both themes. It always runs with `flutter test` and writes PNGs only with `--dart-define=WRITE_SCREENSHOTS=true`. In the first render of the states sheet only the last pressed control looked pressed, because the test started all presses without pumping between them; pumping after each press fixed it. Two pressed controls at once work (checked in a throwaway probe). |
| 2026-11-30 | Three items for the owner logged as Proposed in BACKLOG: register the Lucide licence in `OffbeatApp` (outside this WI's files); 44 vs 48 px touch targets (`design-direction.md` §4 and `OffbeatSpacing.minTouchTarget` say 48, the artboards and AC2 say 44); the accent on the liked heart and the focused field outline, which §2.2 does not list. |
| 2026-11-30 | `npm install` for the design generator created `design/package-lock.json` (untracked, outside the file list); deleted before the commit. `flutter_lucide` has no native code, so the desktop plugin registrants did not change. Temporary probe tests under `test/_probe/` were deleted and never committed. |

## 8. After (filled when closing)

**Files created**

- `lib/design/icons/offbeat_icons.dart` — `OffbeatIcons`: the 63 Lucide icons the design renders, by name (`byName`)
- `lib/design/icons/offbeat_icon.dart` — `OffbeatIcon` (outline from the font, or the filled shape), `FilledGlyphPainter`
- `lib/design/icons/filled_glyphs.dart` — `FilledGlyphs`: heart, play, pause, skip back, skip forward from the Lucide 1.84.0 path data (ISC notice in the file), `LucideGrid`
- `lib/design/icons/icon_licences.dart` — `lucideLicenceText` (verbatim from `lucide-static` 1.84.0), `registerIconLicences()`
- `lib/design/components/controls/` — `controls.dart` (exports), `pressable.dart` (`OffbeatPressable`, `FocusRing`), `control_colors.dart` (`ControlColors`), `buttons.dart` (`OffbeatPillButton`, `OffbeatIconButton`, `OffbeatLinkButton`), `chips.dart` (`OffbeatChip`, `OffbeatChipRow`), `sections.dart` (`OffbeatSectionHeader`, `OffbeatCaption`, `OffbeatGroup`), `segmented.dart` (`OffbeatSegmentedControl`, `OffbeatModeSwitch`), `rows.dart` (`OffbeatSwitchTrack`, `OffbeatSwitch`, `OffbeatSwitchRow`, `OffbeatNavRow`), `text_field.dart` (`OffbeatTextField`), `top_bar.dart` (`OffbeatTopBar`)
- `test/design/components/icons_test.dart` (15 tests) and `test/design/components/controls/`: `buttons_test.dart` (18), `chips_test.dart` (7), `sections_test.dart` (4), `segmented_test.dart` (8), `rows_test.dart` (11), `field_and_bar_test.dart` (9), `layout_test.dart` (12), `screenshots_test.dart` (8); helpers `harness.dart`, `sheet.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-017/` — `Main-buttons-{dark,light}.png`, `A-S60-Settings-controls-{dark,light}.png`, `controls-other-{dark,light}.png`, `controls-states-{dark,light}.png` (2× pixels)
- `docs/architecture/history/ARCH-006-2026-11-30.md` (snapshot of v1.3)

**Files modified**

- `pubspec.yaml` — `flutter_lucide: ^1.84.0` with a comment; `pubspec.lock` follows (1.84.0)
- `lib/l10n/app_en.arb` — `controlBack` "Back", `modeSwitchLabel` "Mode", `modeSimple` "Simple", `modeStudio` "Studio", `modeSwitchTo` "Switch to {mode} mode"; `lib/l10n/app_localizations.dart`, `app_localizations_en.dart` regenerated
- `docs/decisions/ADR-007-theming-typography-colour.md` — a note under Consequences (package, version, licences, filled shapes); the decision is unchanged
- `docs/features/FEAT-002-flutter-app/prompts/WI-017.prompt.md` — the hand-over changes: the "Notes" block, two "added" file lines, the component wording of the widget-test line and the "(changed)" screenshot line
- `docs/architecture/ARCHITECTURE.md` — v1.4; `docs/work-items/BACKLOG.md`; `docs/changelog/CHANGELOG.md`; this file

**Files deleted:** none (temporary probe tests and `design/package-lock.json` were never committed).

**Summary.** The controls of `kit.js` exist as Flutter widgets with the artboards' sizes, built on one interaction shell (`OffbeatPressable`) that gives every control a hit area of at least 44 × 44, tap and keyboard activation, semantics, and pressed / focused / disabled / selected looks. Colours come from the theme: the primary pill and an "on" switch are the accent with on-accent ink in dark, Ink with a Bone label in light; selected chips use the accent fill in both themes. Icons come from `flutter_lucide` 1.84.0; the five filled shapes are painted. Nothing in the app uses the kit yet (gallery: WI-018).

Choices the design leaves open (made here, all tested):

- Pressed: `surface-3` for controls on `bg`, `surface-1/2` or without a fill (the §2.1 role of `surface-3`); the content colour at 12 % over a filled control. Fades over `motion-micro` (120 ms).
- Disabled: the control at 40 % opacity, not focusable, read as disabled.
- Focus: a 2 px `text-1` ring 2 px outside the control (inside, for rows in a group), shown only with keyboard focus highlights.
- Switch: the thumb slides over 120 ms; with reduce motion it fades between the ends (§6).
- Large text: labels wrap instead of overflowing (pills, segments, rows, mode switch); a navigation row's value takes at most 45 % of the row.

**Screenshot comparison** (widget-test renders measured against the contact sheets `previews/foundations.png` and `previews/acoustic-6-personal.png`, sizes cross-checked with the `kit.js` styles; logical px)

- `Main-buttons-dark`: Play 105 × 52 with the filled play icon, Shuffle 128 × 52, 12 apart; heart (filled, accent) and "more" (`text-2`) in 44 px circles; chips Playlists 88, Albums 81 × 36, 8 apart, 8 below the buttons — same as the artboard. No difference.
- `A-S60-Settings-controls-dark`: "Mode" at x 176, track 222–370 × 44 with 36 px pills; Theme segment 350 × 52, "Dark" 112 wide; switch tracks 52 × 32 at x 302; rows 56 tall; values end at x 357; captions at x 36 — same as A-S60.
- Differences, each intentional:
  1. Light theme: a selected chip is the accent fill with on-accent ink (`Main-buttons-light`, `controls-states-light`); `kit.js` draws it Ink with a Bone label. Owner decision 2026-11-30 / AC5.
  2. A-S60's "Settings" screen title is not drawn: screen titles are not part of the kit (Settings is WI-039).
  3. Section header link: the artboard aligns the link's baseline with the title's; here the link's 44 px box is centred on the title line, so the title position and header height stay exact without the link reaching into the margins; the link text may sit a few px off the title's baseline (not measured).
  4. Focus ring in `text-1` instead of the control's own colour (the design's `currentColor` would be on-accent ink, invisible around a primary pill on the dark background).
  5. Pressed and disabled looks (`controls-states-*`): the design has none; see the choices above (AC3).
  6. Text field placeholder in `text-2`; the artboard leaves it to the browser's default grey.
  7. Top bar title may take two lines before the ellipsis (the artboard cuts at one) and the mode switch wraps at large text sizes: the text scale 2.0 rule.

**Verification** (Flutter 3.47.2, owner's Mac)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed .` | 60 files, 0 changed, exit 0 |
| `flutter analyze` | No issues found |
| `flutter test` | 302 tests, all passed (210 before + 92 new) |
| `flutter test --dart-define=WRITE_SCREENSHOTS=true test/design/components/controls/screenshots_test.dart` | 8 passed, 8 PNGs written |

**Acceptance criteria evidence**

- AC1 — Every component in scope exists and is used by tests: `OffbeatIcon` / `OffbeatIcons` (icons_test), pill / icon / link button (buttons_test), chip and chip row (chips_test), section header, caption, group (sections_test), segmented control and mode switch (segmented_test), switch, switch row, navigation row (rows_test), text field and top bar (field_and_bar_test); all of them together in `layout_test.dart` and `screenshots_test.dart` (`sheet.dart`).
- AC2 — `layout_test.dart` "every tappable control has a 44 × 44 target" measures the render box of every `OffbeatPressable` in the full sheet (over 30): all ≥ 44 × 44. Per component: `tester.getSize(hitBoxOf(…))` (pill 52 / 48 / 44 tall, icon button 44 × 44 also with a 32 px circle, chip 44 with a 36 px pill and a tap 1 px inside the target edge, link 44, segment options 44, mode-switch options 44 with 36 px pills, switch 60 × 44, rows 56). "every tappable control has a label or a role" walks every hit box: each has a label and is a button or a link; icon buttons require `semanticLabel`; switches report toggled, segments checked in a mutually exclusive group, chips and the current mode selected; headers and captions are headers; the field is a named text field.
- AC3 — Each control's "AC3" test: **pressed** (the fill changes while a finger is down: `surface-2` → `surface-3`, `surface-1` → `surface-3`, transparent → `surface-3`, primary and selected fills darken by the 12 % overlay; link text turns `text-1`), **focused** (keyboard focus shows the ring; Enter activates), **disabled** (40 % opacity, taps ignored, semantics disabled), **selected** (chip accent fill, segment `surface-2`, current mode, liked heart filled, switch on, `surface-3` for a selected icon without a filled shape); text field focus turns the outline to the accent. Visible in `controls-states-dark.png` / `-light.png`.
- AC4 — ARCHITECTURE.md v1.4 §2 "Icons" row, §2.1 package row (`flutter_lucide` 1.84.0, MIT / ISC), §2.2 asset row, §3 structure, §5 convention; ADR-007 "Note (WI-017, 2026-11-30)" under Consequences.
- AC5 — buttons_test "AC5 dark / light": dark primary fill = `accentFill` with `onAccent` label (and follows a playing accent through `themeWithAccent`); light = `text1` (`#171411`) with `bg` (`#EDEAE4`) label, not `accentFill`. chips_test "AC3 / AC5 dark / light": selected chip = `accentFill` / `onAccent` in both themes. rows_test: a light "on" switch is Ink with a Bone thumb. layout_test "AC5 light": with a non-brass accent, no painted box of the whole sheet uses the accent fill until a chip is selected, which adds exactly one; "AC5 dark": selecting a chip adds exactly one.
