# WI-051 — Light theme and accessibility pass

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | G |
| Status | Done |
| Depends on | WI-050 |
| Prompt | `../prompts/WI-051.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

Every screen works in the light theme and passes the accessibility floor: screen reader order and labels, text scale 2.0, contrast, 44 × 44 targets, reduce motion and reduce transparency.

## 2. Scope

**In scope**
- Audit of every route in both modes, dark and light
- TalkBack and VoiceOver walkthrough of first run, Home, Now Playing, Library, Settings in both modes
- Fixes found by the audit (within the existing screens)
- Script fallback check (owner decision 2026-11-30): a Devanagari and a Tamil track title shown on Android and iOS, in a list row and on Now Playing, rendered by the platform's font fallback (nothing bundled)

**Out of scope**
- New features

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/** (fixes only) | Modify |
| test/** (regression tests for each fix) | New / Modify |
| docs/features/FEAT-002-flutter-app/accessibility-audit.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-051/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — The audit document lists every route with result per check; every failure is fixed or logged as a `Proposed` BUG.
- [x] AC2 — Flutter's accessibility guideline tests (`meetsGuideline(androidTapTargetGuideline)`, `iOSTapTargetGuideline`, `textContrastGuideline`, `labeledTapTargetGuideline`) pass for every screen in both themes.
- [x] AC3 — Screenshots of every screen in light saved; `A-S76*` and `B-S76*` compared.
- [x] AC4 — A Devanagari and a Tamil track title render without missing glyphs (no boxes) on Android and iOS; screenshots saved as `script-fallback-<platform>.png` and the result recorded in the audit. If either fails, it is logged as a `Proposed` BUG (bundling Noto subsets needs its own WI; the fallback stays in this WI).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-051: Light theme and accessibility pass`

---

## 6. Before (filled when starting)

Started 2026-12-03 (session 1 of 4). No other WI In Progress; dependency WI-050 Done (2026-12-03); ADR-007 Accepted. Android only (ADR-009): iOS criteria are N/A.

**Test status before any change** (2026-12-03, emulator closed, `main` at `117e6c8`, tree clean):
- `flutter analyze` → "No issues found! (ran in 12.8s)", exit 0 (`~/.dartServer` is a plain folder: no temporary analyzer state needed).
- `flutter test` → "03:56 +3024: All tests passed!", exit 0.

**Files expected to change** (fixes, from the session-1 audit; final list in "After"):

| File | What it does now |
|---|---|
| `lib/design/components/controls/text_field.dart` and the fields in `lib/features/search/presentation/shared/search_parts.dart`, `lib/features/library/presentation/shared/playlist_editor.dart`, `lib/features/library/presentation/studio/studio_playlist_editor_view.dart`, `lib/features/library/presentation/shared/add_to_playlist.dart`, `lib/features/library/presentation/shared/tag_editor_page.dart` | Text fields whose semantics node is the 22 px text line, under 48 px (audit A1) |
| `lib/features/library/presentation/shared/album_parts.dart` | Album header meta line, 4.44–4.47:1 on the light tint (A2) |
| `lib/features/player/presentation/shared/equalizer_page.dart` (and its Studio view) | Band frequency labels at 2.06–2.68:1 (A3) |
| `lib/features/home/presentation/studio/studio_home_page.dart` | History button / "Recently played" reported by the contrast guideline; to triage (A4) |
| `lib/features/library/presentation/shared/track_info_page.dart`, `tag_editor_page.dart`, `lib/features/player/presentation/shared/lyric_share_page.dart` | Pages above the shell with no status-bar style of their own (A5) |
| `lib/l10n/app_en.arb` | Only if a fix needs a new label |
| `test/app/a11y/accessibility_guidelines_test.dart` (new, session 1) and regression tests next to each fix | — |
| `docs/features/FEAT-002-flutter-app/accessibility-audit.md` (new, session 1) | — |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-051/*.png` | — |

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Scope amended before execution (owner decision, BACKLOG Proposed table): keep the platform script fallback for now and check a Devanagari and a Tamil track title on both platforms here. Added to scope and as AC4, in this file and the prompt. Status stays Ready. |
| 2026-12-03 | Session 1 — started. Owner instructions (session brief): (1) record FEAT-002 Q1 as answered by the owner 2026-12-03, files on the phone only (ADR-008 hides streaming, accounts and downloads), in BACKLOG "Waiting for the owner" and in FEAT-002's `requirement.md` (§5 A1 and §6 Q1). `requirement.md` is outside this WI's file list: changed on the owner's explicit instruction (CLAUDE.md §6, exception recorded here). (2) Scope: the home-screen widgets stay dark in v1 (WI-050), not part of the light pass; the status-bar icons per theme are done by the shells (WI-028 / WI-029): checked, not redone. (3) Touch targets at least 48 × 48; Android only. |
| 2026-12-03 | Session 1 — audit. New `test/app/a11y/accessibility_guidelines_test.dart`: 62 routes (4 first run, 19 Simple, 39 Studio) × dark and light, each against `androidTapTargetGuideline`, `textContrastGuideline`, `labeledTapTargetGuideline`, the status-bar style at the top and build exceptions, on the seeded fictional library at 390 × 844 (6 tests, about 30–50 s). Results in `accessibility-audit.md` §3. Failures (§4): A1 text fields' tap area 22 px (24 route × theme checks); A2 album meta line 4.44–4.47:1 in light; A3 Equalizer frequencies 2.06–2.68:1; A4 Studio Home contrast hits, likely false positives (to triage); A5 Track info, Tag editor and Lyric share card set no status-bar style. Labels and build errors: none. S-01 Launch keeps light icons in the light theme by design (drawn on Ink; encoded in the test). The failures are listed in the test's `knownFailures`: each must keep failing until fixed (so the list stays honest); this is unfinished by design until sessions 2–3. No bug found outside this WI's scope, so no BUG logged. |
| 2026-12-03 | Session 1/4 done: WI-051 In Progress with "Before" filled; Q1 recorded as answered; accessibility-audit.md with every route in both modes and themes and the failures (A1–A5); guideline test for every screen, dark and light (known failures listed); `dart format .` 0 changed (707 files), `flutter analyze` no issues, `flutter test` +3030 all passed (emulator closed); nothing committed (one commit per WI, last session); next: session 2 — Fixes, dark theme |
| 2026-12-03 | Session 2 — fixes, dark theme. **A1 fixed** (text fields: tap area was the 22 px text line): `OffbeatTextField.textPadding` (new, `lib/design/components/controls/text_field.dart`) pads the input 14 px above and below so it fills the 52 px box inside its 1 px hairline (the `ShapeDecoration` insets its child by the outline: a first try with 15 px gave a 54 px box, caught by the existing 52 px test); used by `OffbeatTextField` and by Studio's `PlaylistLabelledField` (`studio_playlist_editor_view.dart`; playlist editor, tag editor, smart playlist). One-line fields look the same; Studio's multi-line Description grows by the padding rather than letting 3 lines touch the outline (intentional). **A5 fixed**: `track_info_page.dart`, `tag_editor_page.dart`, `lyric_share_page.dart` set the status-bar style from the theme (same pattern as `DockedShellFrame` / `NowPlayingFrame`). **A3 exempt**: the Equalizer's labels are `text2`; they fail only while it is off (bands at `opacity: .45`, sliders disabled: inactive controls, WCAG 1.4.3); switched on it passes both themes. **A4 false positive**: the hits were the "Recently played" header and its "History" link under the dock at the screen's bottom edge, not the clock button; scrolled into view Home passes both themes (checked with a temporary debug test, deleted, then made part of the audit as `#scrolled`). The audit test now also checks Home scrolled and the Equalizer on (asserted); the two exempt checks are in `_notAsserted` with their reasons; `knownFailures` holds only A2 (light only). Regression tests: `test/design/components/controls/field_and_bar_test.dart` (new test), `test/features/library/presentation/studio/playlist_labelled_field_test.dart` (new, both themes). Dark theme: every check passes. Verification: `dart format .` 0 changed (708 files), `flutter analyze` no issues, `flutter test` +3033 all passed (emulator closed). |
| 2026-12-03 | Session 2/4 done: dark-theme fixes (A1 text fields' tap area, A5 status bar above the shell; A3 and A4 triaged as exempt / false positive with asserted twins); format, analyze and test clean; nothing committed; next: session 3 |
| 2026-12-03 | Session 3 — no brief came with "continue with session 3"; recommended option taken (owner rule: decide easy questions, log them): session 3 = the light-theme fixes plus the checks that run as tests (text scale 2.0, reduce motion, high contrast); session 4 = the device work (light screenshots against `A-S76*` / `B-S76*`, TalkBack walkthrough, Devanagari / Tamil script fallback), then close. **A2 fixed**: the album details line is `text-2` in the light theme, `text-3` (as drawn) in dark (`AlbumHeader.detailsColor`, `album_parts.dart`); §9 of `design-direction.md` checks text over a glow only for `text-1` / `text-2`, so the global `text-3` token is unchanged; test `album_details_colour_test.dart`. **Text scale 2.0**: the audit runs every route at 2.0 on 360 × 640 (`<mode>@2x`): tap, label, status bar, overflow and build errors all pass. Contrast at 2.0 is recorded, not asserted (`_largeTextChecks`): the guideline uses the unscaled size (13 px, 4.5:1) for text drawn at 26 px (large, 3:1), and colour does not change with scale. Tried loading the app's real font into the audit: the contrast guideline turned noisy (antialiased glyphs, e.g. the open "Home" tab read below 1:1), so the audit stays on Ahem; with the real font, the 2.0 rows Ahem flags (Studio New playlist; Equalizer) pass contrast (temporary debug test, deleted). Rendering with the real font at 2.0 / 360 px showed two collisions the guidelines cannot see, both fixed: **A6** Studio dock names ran together ("HomeSearchLibraryStudio"): `StudioDock.tabLabelInset` 2 px a side (`lib/app/shells/studio/studio_dock.dart`); **A7** Equalizer frequencies ran together ("150400"): `EqualizerBands.labelInset` and scale-down to the slot (`studio_equalizer_view.dart`). Regression tests: names / frequencies at least 4 px apart at every size and scale (`studio_dock_test.dart`, `studio_equalizer_test.dart`); each was run once with its inset set to 0 (file backed up to the scratchpad, edited, run, restored and checked) and failed, then passed with the fix. **Reduce motion and high contrast**: reviewed, pass, no change (audit §5). Studio's "New play…" title next to "Create" at 2.0 is visibly shortened and read in full: accepted. No BUG found. |
| 2026-12-03 | Session 3/4 done: light-theme fix (A2), text scale 2.0 pass with two label collisions fixed (A6 dock, A7 Equalizer), reduce motion and high contrast reviewed (pass); `knownFailures` empty; `dart format .` 0 changed (709 files), `flutter analyze` no issues, `flutter test` +3039 all passed (emulator closed); nothing committed; next: session 4 — device pass (light screenshots vs `A-S76*` / `B-S76*`, TalkBack, script fallback), then close WI-051 |

| 2026-12-03 | Session 4 — device pass, Pixel_8 API 37 emulator (profile build; the app's data backed up first and restored after). **Light screenshots vs artboards (AC3)**: `A-S76a/b` (Simple) and `B-S76a/b` (Studio) taken on the device and compared; every difference intentional (owner decisions in WI-030, §2.2 accent on a selected chip, ADR-008 no Visualizer, data: last track in the queue, scan fixtures); audit §7. **Script fallback (AC4)**: Devanagari and Tamil titles draw in full in the track rows and on Now Playing through Android's fallback (`script-fallback-android.png`); test files removed from the emulator afterwards; iOS N/A (ADR-009). **TalkBack**: TalkBack 17 on, but its focus could not be moved from `adb` (injected swipes and Alt + → ignored); recorded as such. Walkthrough done on what it reads: every control of first run, Home, Now Playing, Library, Search and Settings in both modes labelled and ≥ 48 dp on the device (accessibility tree), and the reading order from Flutter's semantics traversal (temporary widget test, deleted). **A8 fixed**: Now Playing read the artist before the title (the artist's 48 px target reaches over the title line): `NowPlayingTitleBlock` orders title then artist (`OrdinalSortKey`), `now_playing_parts.dart` (+ `flutter/semantics.dart` import); test `now_playing_reading_order_test.dart` (failed at 1.0 before the fix). **BUG-014 logged** (`Deferred`): Studio's Track info draws every line in Flutter's fallback text style (yellow double underline): `StudioTrackInfoView` has no `Material` ancestor (WI-046); no guideline check fails, no AC blocked. Recommended (not done): one gesture walkthrough with TalkBack on a real phone before release. |
| 2026-12-03 | Session 4/4 done: device pass (AC3 comparison, AC4 script fallback, screen-reader walkthrough with A8 fixed), BUG-014 logged, audit / CHANGELOG / BACKLOG updated; `dart format .` 0 changed (712 files), `flutter analyze` no issues, `flutter test` +3045 all passed (emulator closed); committed as `WI-051: Light theme and accessibility pass`; next: WI-052 |
| 2026-12-04 | Light screenshots re-rendered during BUG-014 (owner decision): eight files under `screenshots/WI-051/` now show the app after FEAT-004 (effects, visualizer, cast, Storage label), and two visualizer screens were added. The renders from WI-051's close are in git history (commit 5117116). |

## 8. After (filled when closing)

Closed 2026-12-03 (4 sessions). Android only (ADR-009).

**Files modified (lib, fixes only):**
- `lib/design/components/controls/text_field.dart` — `OffbeatTextField.textPadding`: the input fills the 52 px box (A1).
- `lib/features/library/presentation/studio/studio_playlist_editor_view.dart` — `PlaylistLabelledField` uses the same padding (A1).
- `lib/features/library/presentation/shared/album_parts.dart` — `AlbumHeader.detailsColor`: `text-2` in light (A2).
- `lib/features/library/presentation/shared/track_info_page.dart`, `lib/features/library/presentation/shared/tag_editor_page.dart`, `lib/features/player/presentation/shared/lyric_share_page.dart` — status-bar style per theme (A5).
- `lib/app/shells/studio/studio_dock.dart` — `StudioDock.tabLabelInset` (A6).
- `lib/features/player/presentation/studio/studio_equalizer_view.dart` — `EqualizerBands.labelInset`, labels scale down to their slot (A7).
- `lib/features/player/presentation/shared/now_playing_parts.dart` — title before artist for screen readers (A8).

**Tests:** new `test/app/a11y/accessibility_guidelines_test.dart` (the audit), `test/app/a11y/routes.dart` (shared route list), `test/app/a11y/light_screenshots_test.dart` (light renders), `test/features/library/presentation/studio/playlist_labelled_field_test.dart`, `test/features/library/presentation/album_details_colour_test.dart`, `test/features/player/presentation/shared/now_playing_reading_order_test.dart`; modified `test/design/components/controls/field_and_bar_test.dart`, `test/app/shell/studio/studio_dock_test.dart`, `test/features/player/presentation/studio/studio_equalizer_test.dart`.

**Docs:** new `docs/features/FEAT-002-flutter-app/accessibility-audit.md`, `docs/features/FEAT-002-flutter-app/work-items/BUG-014-track-info-fallback-text.md`, `docs/features/FEAT-002-flutter-app/screenshots/WI-051/` (68 PNGs, 4.6 MB: 62 `light-*`, `A-S76a/b`, `B-S76a/b`, `script-fallback-android.png`, `BUG-014-track-info-fallback-text-android.png`); modified this file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/features/FEAT-002-flutter-app/requirement.md` (owner instruction, session 1). Deleted: none. Generated files: none regenerated. `ARCHITECTURE.md`: unchanged (no change of structure: fixes inside existing widgets, tests and docs).

**Exceptions:** `requirement.md` changed on the owner's instruction (session 1, logged above). No other file outside §3.

**Acceptance criteria:**
- AC1 ✔ — `accessibility-audit.md` §3 lists every route (62: 4 first run, 19 Simple, 39 Studio) × both themes with a result per check, §3.1–§3.2 after the fixes; failures A1–A8 in §4: A1, A2, A5, A6, A7, A8 fixed with tests; A3 exempt (inactive control, WCAG 1.4.3) and A4 a false positive (text under the dock), each with an asserted twin. Bug found outside the audit's checks: BUG-014, logged `Deferred` (owner rule 2026-12-01 replaces "`Proposed` BUG").
- AC2 ✔ — `accessibility_guidelines_test.dart`: `androidTapTargetGuideline`, `textContrastGuideline`, `labeledTapTargetGuideline` pass on every screen in both themes (`knownFailures` empty; two exempt checks in `_notAsserted` with reasons), plus status-bar icons and build errors, also at text scale 2.0 on 360 × 640 (contrast recorded there, see audit §3.2). `iOSTapTargetGuideline`: N/A (ADR-009).
- AC3 ✔ — 62 light renders of every screen (`light_screenshots_test.dart`); `A-S76a/b`, `B-S76a/b` taken on the emulator and compared (audit §7): all differences intentional.
- AC4 ✔ (Android) — Devanagari and Tamil titles render without missing glyphs in a list row and on Now Playing (`script-fallback-android.png`, audit §8). iOS: N/A (ADR-009).
- Screen-reader walkthrough (scope): TalkBack on the device for labels and targets, reading order from the semantics traversal; A8 fixed (audit §6). VoiceOver: N/A (ADR-009).

**Verification (2026-12-03, emulator closed):** `dart format .` → "Formatted 712 files (0 changed)"; `flutter analyze` → "No issues found!"; `flutter test` → "04:08 +3045: All tests passed!" (3024 before: 21 new tests).

**Residual:** BUG-014 (Deferred); a gesture walkthrough with TalkBack on a real phone is recommended before release (adb could not move TalkBack's focus on the emulator).
