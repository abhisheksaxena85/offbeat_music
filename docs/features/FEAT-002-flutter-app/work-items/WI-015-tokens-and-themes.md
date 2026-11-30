# WI-015 — Design tokens, typography and themes

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Done |
| Depends on | WI-014; ADR-007 accepted |
| Prompt | `../prompts/WI-015.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

`lib/design/` holds the Lamplight tokens (colour, type, spacing, radius, motion) and dark and light `ThemeData`, with Bricolage Grotesque bundled, and tests prove the values match `design-direction.md`.

## 2. Scope

**In scope**
- Colour tokens dark and light (`design-direction.md` §2.1) as a `ThemeExtension` plus a `ColorScheme`
- Type scale (§3): eight styles with weight, size, line height, width axis (`FontVariation('wdth', …)`), letter-spacing, tabular figures where §3 says so
- Bundled Bricolage Grotesque variable TTF and its OFL licence (registered with `LicenseRegistry`)
- Spacing, radius (§4), elevation/blur, motion tokens (§6)
- Theme mode provider: system / dark / light (default dark)

**Out of scope**
- The accent from artwork (WI-016)
- Components (WI-017, WI-018)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/tokens/*.dart, lib/design/theme/*.dart | New |
| assets/fonts/BricolageGrotesque*.ttf, assets/fonts/OFL.txt | New |
| pubspec.yaml | Modify (fonts, assets) |
| test/design/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — Every colour value in `design-direction.md` §2.1 (dark and light) exists as a token with the same hex value; a test lists them all.
- [x] AC2 — Every row of the contrast table in `design-direction.md` §9 is asserted in a test (computed WCAG ratio ≥ the required ratio).
- [x] AC3 — The eight type styles render with the specified width axis; a widget test checks size, weight, height and the `wdth` variation of each.
- [x] AC4 — Dark and light themes switch at run time through the theme provider; default is dark.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: design layer added
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-015: Design tokens, typography and themes`

---

## 6. Before (filled when starting)

Baseline commit `eb535b0` (WI-014). Working tree clean.

| File | Now |
|---|---|
| `lib/design/` | Only `README.md` (placeholder: "Filled from WI-015 onwards"). No tokens, no theme |
| `lib/app/app.dart` | `OffbeatApp` (`ConsumerWidget`) builds `MaterialApp.router` with the router and localisation delegates; no `theme`, `darkTheme` or `themeMode`, so Material defaults (light, Roboto) apply |
| `pubspec.yaml` | No `fonts:` and no `assets:` section; `uses-material-design: true`, `generate: true` |
| `assets/` | Does not exist |
| `test/design/` | Does not exist. Only test file: `test/app/router_smoke_test.dart` (4 tests) |
| `docs/features/FEAT-002-flutter-app/prompts/WI-015.prompt.md` | Planned prompt; its file list does not include `lib/app/app.dart` or the screenshot folder |
| `docs/architecture/ARCHITECTURE.md` | v1; `design` module "Empty (WI-015 to WI-018)" |

Checks on the baseline (Flutter 3.47.2, Dart 3.13.2, on the owner's Mac):

- `dart format --set-exit-if-changed .`: 9 files, 0 changed, exit 0
- `flutter analyze`: No issues found (needs the `HOME` workaround from WI-014; see the execution log)
- `flutter test`: 4 tests, all passed

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Preconditions checked: no other WI In Progress; WI-014 Done; ADR-007 Accepted. |
| 2026-11-30 | The owner handed over this prompt in chat with two extra lines under "Files allowed to change": `lib/app/app.dart` (wire `theme`, `darkTheme`, `themeMode` from the theme provider) and `docs/features/FEAT-002-flutter-app/screenshots/WI-015/` plus those two lines in the repo copy of the prompt. Both lines applied to `prompts/WI-015.prompt.md` as part of this WI; §3 of this file is left as planned, this entry records the change. |
| 2026-11-30 | `flutter analyze` still fails on the owner's Mac because `~/.dartServer` is a macOS Alias file (same as WI-014). Left untouched; every analyze run in this WI uses `PUB_CACHE=$HOME/.pub-cache HOME=<session scratch folder> flutter analyze`. |
| 2026-11-30 | Font: `BricolageGrotesque[opsz,wdth,wght].ttf` and `OFL.txt` downloaded from `github.com/google/fonts`, `ofl/bricolagegrotesque`, pinned to commit `6ce172f74aa3` (latest touching that folder). Git blob hashes equal the ones GitHub lists. Bundled as `assets/fonts/BricolageGrotesque-Variable.ttf` (renamed only to drop the brackets; the licence reserves no font name). No `google_fonts` (ADR-007). No package added. |
| 2026-11-30 | Probe (throwaway test, deleted) with the real font on Flutter 3.47.2: `fontWeight` alone drives the `wght` axis, and an explicit `FontVariation('wght')` overrides `fontWeight`. So the styles set weight through `fontWeight` only and `copyWith(fontWeight:)` stays correct. `wdth` needs an explicit `FontVariation`. The engine does not set optical size from the font size (unset = `opsz` 12), while the browser that rendered the artboards does; the styles set `opsz` = font size (11 px `micro` clamps to 12) so the app matches the artboards. §3 names the axis but not this rule; recorded here. |
| 2026-11-30 | Interpretation of ADR-007's token row: colours (the values that change with the theme) are the `OffbeatColors` `ThemeExtension` + `ColorScheme`; spacing, radius, elevation and motion are `const` classes because they are the same in both themes. Glow is in the extension with a fixed brass fallback (dark `#3A2B0E` from §2.3 "Second Summer", whose accent is brass; light = brass at 55 %, the rule in `kit.js`); WI-016 replaces it from the artwork. Data tone stays with WI-016. |
| 2026-11-30 | Letter-spacing: §3 says "display sizes use −1 % to −2 %"; the exact values come from `kit.js` `T` (−2 %, −1.5 %, −1 % for display-xl, -l, -m). Tabular figures: §3 asks for them on "all times and counts"; `micro` (timestamps, badges) carries them, other styles get them with `withTabularFigures()`. |
| 2026-11-30 | `ColorScheme`: `primary` = brass (accent as a foreground), `onPrimary` = on-accent (dark) / Bone (light), `secondary` = accent-fill, `error` = danger with `onError` = bg, `surface` = bg, containers = surface-1…3, `outline` = line, `inverseSurface` = text-1 on bg, no surface tint. Every foreground/background pair used is a pair in §9. |
| 2026-11-30 | Licence registration needs a call at start-up. `lib/main.dart` is outside the file list, so `registerFontLicences()` is idempotent and `OffbeatApp.build` calls it (`lib/app/app.dart` is in the owner's added line). |
| 2026-11-30 | Discrepancies found, not fixed here (logged as Proposed in BACKLOG): (1) dock translucency is `surface-2` at 78 % in §4 but 80 % dark / 82 % light in `kit.js`; the token follows the document (0.78). (2) Light theme: the §2.1 table gives `accent-fill` `#F2C14E` for "filled chips and buttons", but the note under it and `kit.js` use an Ink fill with a Bone label; both values exist as tokens, WI-017 must pick. (3) ADR-007 names Noto Sans as script fallback; nothing is bundled, the platform's fallback is used. |
| 2026-11-30 | Screenshot: a temporary test (deleted, not committed) loaded the bundled font and rendered the type column of the Foundations artboard (`Main`) with the real tokens to `screenshots/WI-015/Main-type-dark.png` and `Main-type-light.png`. Compared with `FEAT-001…/design/previews/foundations.png`: same condensed display cuts (width 75), title at width 85, body styles at full width, same weights and colours. |
| 2026-11-30 | `flutter test`/`analyze` rewrote the three desktop plugin registrants again (adds `jni`, `shared_preferences` from WI-014). Restoring them was declined in this session, so they are left modified in the working tree and not staged; the WI-015 commit stages only this WI's files. |

## 8. After (filled when closing)

**Files created**

- `lib/design/tokens/colors.dart` — `OffbeatColors` (`ThemeExtension`), `.dark` and `.light`: bg, surface1…3, line, text1…3, brass, accentFill, onAccent, danger, ok, scrim, glow
- `lib/design/tokens/typography.dart` — `OffbeatType`: eight styles (display-xl … micro), `scale`, `textTheme`; `withTabularFigures()`
- `lib/design/tokens/spacing.dart`, `radii.dart`, `elevation.dart`, `motion.dart` — §4 and §6 tokens
- `lib/design/theme/offbeat_theme.dart` — `OffbeatTheme.dark` / `.light` (`ThemeData`), `colorSchemeFor()`
- `lib/design/theme/theme_mode.dart` (+ generated `theme_mode.g.dart`) — `themeModeControllerProvider`, default `ThemeMode.dark`, `set(mode)`
- `lib/design/theme/font_licences.dart` — `registerFontLicences()`
- `assets/fonts/BricolageGrotesque-Variable.ttf`, `assets/fonts/OFL.txt`
- `test/design/support.dart`, `colors_test.dart`, `contrast_test.dart`, `typography_test.dart`, `theme_test.dart`, `tokens_test.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-015/Main-type-dark.png`, `Main-type-light.png`
- `docs/architecture/history/ARCH-003-2026-11-30.md` (snapshot of v1)

**Files modified**

- `lib/app/app.dart` — `theme: OffbeatTheme.light`, `darkTheme: OffbeatTheme.dark`, `themeMode` from `themeModeControllerProvider`; calls `registerFontLicences()`
- `pubspec.yaml` — `fonts:` (family `Bricolage Grotesque`) and `assets:` (`OFL.txt`)
- `docs/features/FEAT-002-flutter-app/prompts/WI-015.prompt.md` — the owner's two "added" lines
- `docs/architecture/ARCHITECTURE.md` — v1.1; this file; `docs/work-items/BACKLOG.md`; `docs/changelog/CHANGELOG.md`

**Files deleted:** none (the probe and screenshot tests were temporary and never committed).

**Summary.** `lib/design/` now holds the Lamplight tokens and both themes. The app runs dark by default and switches to light or system at run time through the provider. The bundled variable font renders the condensed display cuts through `FontVariation('wdth', …)`.

**Verification** (Flutter 3.47.2, owner's Mac)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed .` | 25 files, 0 changed, exit 0 |
| `flutter analyze` (with the `HOME` workaround) | No issues found |
| `flutter test` | 129 tests, all passed (colors 20, contrast 74, typography 17, theme 9, tokens 5, router smoke 4) |

**Acceptance criteria evidence**

- AC1 — `test/design/colors_test.dart` lists all 14 rows of §2.1 with their dark and light hex values (and the 10 %, 55 %, 35 % alphas) and checks each against the token: 14 row tests pass, plus a row-count test.
- AC2 — `test/design/contrast_test.dart` holds all 73 rows of §9 (33 token pairs, 40 sample-sleeve pairs). Each test checks that the colours are the ones the row names, that the computed WCAG ratio is ≥ the ratio needed, and that it equals the printed ratio within 0.006: 73 pass, plus a count test.
- AC3 — `test/design/typography_test.dart`: for each of the eight roles, size, weight, line height (`height × size`), `wdth` and family match §3, both on the constants and on the `RenderParagraph` of `Text` rendered through the dark and light text themes (two widget tests). Also: the font asset's `fvar` table has `wght` 200–800, `wdth` 75–100, `opsz` 12–96; the font manifest maps the family to the asset; with the font loaded, `display-l` at width 75 lays out less than 90 % as wide as the same text at width 100.
- AC4 — `test/design/theme_test.dart`: the provider defaults to dark; the app starts dark even when the platform is light; `set(ThemeMode.light)` and back switches `Theme.of` (brightness and `OffbeatColors`) at run time; `ThemeMode.system` follows the platform brightness both ways. The font licence is registered exactly once.
- Screenshot — see the execution log; `screenshots/WI-015/Main-type-dark.png` matches the type column of the Foundations artboard.
