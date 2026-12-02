# WI-049 — Lyric share card

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-048 |
| Prompt | `../prompts/WI-049.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

People select lyric lines and share them as an image on a sleeve-coloured card in one of the drawn styles.

## 2. Scope

**In scope**
- Line selection from the lyrics sheet
- Card styles from the artboard; rendered with `RepaintBoundary` to PNG at 3×
- System share sheet

**Out of scope**
- Anything not listed above

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| pubspec.yaml | Modify (share_plus if not added yet) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-049/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget test renders each style to an image of the expected size; screenshot compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-049: Lyric share card`

---

## 6. Before (filled when starting)

Started 2026-12-03 (session 1 of 2: Card rendering). No other WI In Progress; dependency WI-048 Done (2026-12-03); ADR-001, ADR-002, ADR-003, ADR-007 Accepted. Android only (ADR-009): iOS criteria and steps are N/A (ADR-009).

Files that will change and what they do now:
- `lib/features/library/domain/library_listings.dart`, `data/drift_library_listings.dart`, `data/library_providers.dart` (+ `.g.dart`), `test/features/library/data/drift_library_listings_test.dart`: `listeningPerDay` (WI-040, time per local day) and its provider still exist with 5 tests; no screen reads them since WI-048 (You's week reads `listeningStatsProvider`). Owner decision 2026-12-03: remove them.
- `lib/features/player/presentation/shared/lyrics_parts.dart` (`LyricsView`, S-33, WI-037): the Lyrics tab's lines; synced lines seek on tap, plain lines are text only; Studio shows "Share lines" (`onShare`), which opens S-38. No line can be picked.
- `lib/features/player/presentation/shared/lyrics_controller.dart` (+ `.g.dart`): lines, current line, seek; no selection.
- `lib/app/routes/shell_routes.dart`: S-38 (`…/now-playing/lyrics/share`, Studio only, above the shell) builds `RoutePlaceholderPage`.
- `lib/l10n/app_en.arb`: only `lyricsShareLines` for S-38.
- `pubspec.yaml`: `share_plus` 13.3.1 is already there (WI-038), so no change expected.
- `test/features/**`; `test/app/routes/route_table_test.dart` if it expects the placeholder (standing approval 2026-12-02).

Baseline (2026-12-03, emulator closed, `adb devices` empty): `flutter analyze` → No issues found (12.4 s); `flutter test` → 2942 passed, 0 failed (03:43).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Started (session 1/2: Card rendering). Before recorded (analyze clean, 2942 tests passed). |
| 2026-12-03 | **Owner decision 2026-12-03 (clean-up, approval for these files only):** removed `listeningPerDay` (WI-040; no screen reads it since WI-048): the method from `LibraryListings` (`lib/features/library/domain/library_listings.dart`) and `DriftLibraryListings` (`data/drift_library_listings.dart`), `listeningPerDayProvider` from `data/library_providers.dart` (`library_providers.g.dart` regenerated), and its 5 tests (group "listening per day") from `test/features/library/data/drift_library_listings_test.dart`. Nothing else referred to it. |
| 2026-12-03 | Card: `presentation/shared/lyric_share_controller.dart`: `LyricCardStyle` (sleeve, reversed, night, paper: the artboard's four), `LyricCardFormat` (portrait 360 × 450, square 360 × 360, wide 640 × 360 logical; images 1080 × 1350, 1080 × 1080, 1920 × 1080 at `pixelRatio` 3), `LyricCardColors.of(style, palette)` (Sleeve = the song's glow with its accent, Reversed = the accent with on-accent ink, Night = Soot / Paper, Paper = Bone / Ink: tokens and the WI-016 palette, no hard-coded colour), `LyricShare.linesFor` (picked lines in song order; none picked: three from the line sung now, or the first three; breaks left out), `LyricShare.render` (`RepaintBoundary.toImage(pixelRatio: 3)` → PNG), `imageSharerProvider` (share_plus `XFile.fromData`, image/png; tests replace it). `presentation/studio/lyric_share_card.dart` `LyricShareCard`: the artboard's card (28 24 20 padding, lines in display-l 6 apart, 28 above the footer: 40 px sleeve, title in label, artist in micro at 80 %, "Offbeat" in title type), at its format's size, text scale off (an image of fixed size), lines that do not fit scaled down together, never cut. `presentation/studio/studio_lyric_share_view.dart` (`StudioLyricShareView`: bar with Close, "Share lines", primary Share pill; the preview: the card in its `RepaintBoundary` scaled into the width less 40 a side, corners 20; the four swatches as a radio group, ringed in text-1; Portrait / Square / Wide chips) and `presentation/shared/lyric_share_page.dart` (`LyricSharePage`: style and format state, the lines fixed at the line sung when it opened). Route `…/lyrics/share` builds it instead of the placeholder (`lib/app/routes/shell_routes.dart`); `test/app/routes/route_table_test.dart` expects `LyricSharePage` (standing approval 2026-12-02). 16 new strings. |
| 2026-12-03 | Line selection (Lyrics tab, Studio): `lyricsSelectionProvider` (`LyricsSelection` in `lyrics_controller.dart`: indexes, at most 6, breaks refused, empty again when the lyrics change); `LyricsView`: a long press picks or unpicks a line; while any is picked a tap does too (instead of seeking); plain lines are picked with a tap; a picked line sits on `surface-3` (corner 14, 8 past the words, nothing moves) in text-1; the button reads "Share 2 lines"; screen readers get a long-press action ("Picks this line for a share card") and the value "Picked for sharing". Simple unchanged. |
| 2026-12-03 | Decisions (owner instruction: recommended option taken, no question asked): (1) **Selection gesture** (none drawn): long press in the Lyrics tab, as above; options were a select mode behind "Share lines" or picking on S-38 itself, which would add a screen the artboard does not draw. (2) **No pick**: three lines from the line sung now (the artboard draws three), or the first three. (3) **Formats**: 4:5, 1:1, 16:9 at a fixed logical size, so the image is the same on every phone. (4) **Reversed** uses on-accent ink, not the artboard's dark sleeve colour: §2.2's readability guard (text on the accent is always on-accent). (5) **Every style shows the sleeve** (the artboard's footer is the same in all four). (6) **Square corners in the image** (the preview rounds them), so no transparent corners reach other apps. (7) **At most 6 lines**; more are refused. (8) A failed share shows "Couldn't share the card. Try again." in `danger` under the options (live region), as the tag editor does; the app uses no snack bars. |
| 2026-12-03 | Tests: `test/features/player/presentation/studio/lyric_share_card_test.dart` (23): **AC1: each of the 4 styles × 3 formats rendered through its `RepaintBoundary` at 3× to a PNG of 1080 × 1350 / 1080 × 1080 / 1920 × 1080** (IHDR read), its corner pixel in the style's background, the words in the style's colour, the card at its logical size; format sizes; each style's colours and another song's; lines (picked order, out-of-range, from the current line, first three, none); six long lines on a wide card scaled inside, not cut; text × 2.0 leaves the card unchanged; no artist. `lyrics_test.dart` +6 ("picking lines"): long press, tap while picking (no seek), unpick, count label, plain lines by tap, at most six and no break, dropped on the next song, semantics long-press action and value, Simple has none. Harness: `now_playing_app.dart` takes `overrides`. |
| 2026-12-03 | Verification (session 1, emulator closed): `dart format .` → 694 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 2966 passed, 0 failed (03:44; 2942 − 5 removed + 29 new). Unfinished by design: the share flow's page tests, screenshots, ARCHITECTURE / CHANGELOG and close-out (session 2). |
| 2026-12-03 | Session 1/2 done: `listeningPerDay` removed (owner decision); lyric share card in four styles and three formats rendered by `RepaintBoundary` at 3× (each style's image of the expected size, tested), line picking in Studio's Lyrics tab, S-38 page on its route; next: session 2 — Share and close |
| 2026-12-03 | Session 2/2 started (Share and close). |
| 2026-12-03 | Share: `LyricSharePage._share` renders the card's `RepaintBoundary` at 3× (`LyricShare.render`) and calls `imageSharerProvider` (share_plus `ShareParams(files: [XFile.fromData(png, mimeType: 'image/png')])`, file `offbeat-lyrics.png`); Share is off while sharing and with no lines; a failure shows "Couldn't share the card. Try again." (danger, live region), cleared by the next try. Tests: `test/features/player/presentation/lyric_share_test.dart` (23, in the app on fakes): picked lines with the song's title / artist / wordmark and the Sleeve colours from the song's accent; three lines from the line sung now, fixed while the song plays; plain lyrics; swatch → style, chip → format (preview keeps 16:9); swatches as a radio group for screen readers; **Share hands the sheet a PNG of 1080 × 1350 / 1080 × 1080 / 1920 × 1080 per format**; failed share and retry; Close back to the lyrics with the picks kept; no lyrics; 360 × 640 and 430 × 932 at text × 1.0 and 2.0 in each format (no overflow, card size unchanged, `androidTapTargetGuideline`, `labeledTapTargetGuideline`). |
| 2026-12-03 | **Defect found on the emulator and fixed before close (within this WI, not a logged bug: it was new code of this WI):** the first device screenshot showed every text on S-38 with the framework's yellow double underline, the card's too, so the shared image would have carried it: the page had no `Material` ancestor (the route gives none; tests passed because no test looked at text decoration). Fix: `StudioLyricShareView` sits on its own `Material` (`bg`), and `LyricShareCard` sets its own `DefaultTextStyle`, so the image never depends on where the card is shown. Regression tests: `lyric_share_test` (no text on the page underlined; fails without the fix, checked by reverting it once) and `lyric_share_card_test` (the card alone, with no Material around it, draws no underline). |
| 2026-12-03 | Screenshots: `lyric_share_screenshots_test.dart` (6) writes `screenshots/WI-049/B-S38-LyricShare.png` (Sleeve, portrait; artboard sample data, Low Tide), `B-S38-LyricShare-{reversed,night,paper,square,wide}.png`, and the shared images `card-{sleeve,reversed,night,paper}-portrait.png`, `card-sleeve-{square,wide}.png` (3×). Pixel_8 API 37 emulator (Studio, light, "Scan Song 0011" with its two synced lines): `device-S33-lyrics-picked.png` (a picked line on surface-3, "Share 1 line"), `device-S38-sleeve.png` (both lines, Sleeve, portrait), `device-S38-night-wide.png`, `device-S38-share-sheet.png` (Android's chooser "Sharing image" with the card; no exception in logcat). Emulator closed before the final run. |
| 2026-12-03 | Docs: ARCHITECTURE.md 1.53 → 1.54 (snapshot `history/ARCH-056-2026-12-03.md` first; `listeningPerDay` line, S-38 files, share_plus row); `lib/features/player/README.md` (S-38 section); CHANGELOG entry; BACKLOG row Done. Generated files committed with this WI: `lyrics_controller.g.dart`, `lyric_share_controller.g.dart`, `library_providers.g.dart`, `lib/l10n/app_localizations*.dart`. `pubspec.yaml` unchanged (share_plus 13.3.1 since WI-038). Test harness: `now_playing_app.dart` takes `overrides`. |
| 2026-12-03 | Final verification (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` → 696 files, 0 changed, exit 0; `flutter analyze` → No issues found; `flutter test` → 2996 passed, 0 failed (03:51). Closed: Done. Session 2/2 done: share flow, screenshots compared, docs; WI-049 committed. |

## 8. After (filled when closing)

Closed 2026-12-03 (2 sessions). Android only (ADR-009).

**Files created:** `lib/features/player/presentation/shared/lyric_share_controller.dart` (+ `.g.dart`), `shared/lyric_share_page.dart`, `studio/lyric_share_card.dart`, `studio/studio_lyric_share_view.dart`; `test/features/player/presentation/lyric_share_test.dart`, `lyric_share_screenshots_test.dart`, `studio/lyric_share_card_test.dart`; `docs/architecture/history/ARCH-056-2026-12-03.md`; 16 PNGs in `docs/features/FEAT-002-flutter-app/screenshots/WI-049/`.

**Files modified:** `lib/features/player/presentation/shared/lyrics_controller.dart` (+ `.g.dart`; `LyricsSelection`), `shared/lyrics_parts.dart` (picking), `lib/app/routes/shell_routes.dart` (S-38 → `LyricSharePage`), `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`), `lib/features/player/README.md`; owner clean-up: `lib/features/library/domain/library_listings.dart`, `data/drift_library_listings.dart`, `data/library_providers.dart` (+ `.g.dart`), `test/features/library/data/drift_library_listings_test.dart`; tests: `test/app/routes/route_table_test.dart` (standing approval), `test/features/player/presentation/lyrics_test.dart`, `now_playing_app.dart`; docs: this file, BACKLOG, CHANGELOG, ARCHITECTURE.md.

**Files deleted:** none.

**Summary:** S-38 is built: lines are picked in Studio's Lyrics tab (long press, then taps; plain lyrics too; at most 6; three from the line sung now when none is picked), shown on a card with the song's title, artist and sleeve in four styles (Sleeve and Reversed from the song's accent, Night, Paper) and three formats, rendered through a `RepaintBoundary` at 3× and handed to the system share sheet. `listeningPerDay` removed (owner decision).

**Verification:** `dart format --set-exit-if-changed .` exit 0 (696 files, 0 changed); `flutter analyze` no issues; `flutter test` 2996 passed, 0 failed (before: 2942; −5 removed, +59 new).

**Acceptance criteria:**
- AC1 ✔ — `lyric_share_card_test.dart` "render (AC1)": all 4 styles × 3 formats render through the `RepaintBoundary` at 3× to PNGs of exactly 1080 × 1350 / 1080 × 1080 / 1920 × 1080 (IHDR), corner pixel in the style's background, words in its colour; `lyric_share_test.dart` checks the same sizes for the PNG the share sheet receives. Screenshot compared: see below.
- iOS run: N/A (ADR-009).

**Comparison with `B-S38-LyricShare`** (`B-S38-LyricShare.png` vs the contact sheet `studio-4-playback.png` and the `.dc.html` values):
1. The card's words look smaller in the preview than on the artboard (the card is 360 logical wide, scaled to the 310 the screen has; the artboard's card is 310 wide at 34 px type, so its lines wrap sooner) — intentional (the shared image is the same size on every phone).
2. Preview height 387.5 at 390 wide vs the artboard's `min-height: 400` — intentional (the preview keeps the image's 4:5 shape).
3. Sleeve style background: the song's glow (tone ≤ 22, Low Tide `#0E2A30`) instead of the sleeve's colour A (`#0F4C5C`); text in the accent (`#F2C9A0`) instead of colour B (`#F2D0A4`) — intentional (the palette from WI-016 has no colour A / B; the owner asked for the song's accent).
4. Reversed style text is on-accent ink (`#1B1505`) instead of the sleeve's dark colour — intentional (§2.2 readability guard).
5. Close is a 48 px target (artboard 44), the format chips sit in 48 px targets (artboard 44) — intentional (owner decision 2026-11-30); the circles and chips are drawn at the artboard's sizes.
6. The title "Share lines" is centred between Close and Share rather than by `space-between` — intentional (no visible shift at 390 px: both read as centred).
7. Not drawn on the artboard, added: the picked-line look in the Lyrics tab, "Share 2 lines", the inline error, the no-lyrics message — intentional (see decisions in the log).
8. Yellow underlines on every text of S-38 on the first device run — fixed (own `Material`, card's own text style; regression tests).

