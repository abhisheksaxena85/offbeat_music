# BUG-014 — Studio's Track info draws every line in Flutter's fallback text style (yellow double underline)

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done (bug-fix phase 1/16; option A) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-046 (Track info, where the page was built), WI-051 (found there) |
| Prompt | Owner's session prompt "Bug-fix phase 1/16 · BUG-014" (2026-12-04): option A |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

## 1. Objective

Track info (S-54, `B-S54-TrackInfo`, Studio; `ShellScreens.trackInfo`: `…/track/:trackId/info`, from a track's "More options" → "Track info", or Now Playing's "Track info" chip) draws its text in the kit's styles, without the yellow double underline, in both themes.

## 2. Steps to reproduce

1. Pixel_8 API 37 emulator (profile build), Studio mode, any theme.
2. Home → a "Recently played" row's "More options" → "Track info" (or Now Playing → the "Track info: …" chip).
3. Every line (title, artist, row labels and values, group headings) is underlined twice in yellow.

Also in the test render: `flutter test --dart-define=WRITE_SCREENSHOTS=true test/app/a11y/light_screenshots_test.dart` → `light-studio-home-track-ms1001-info.png`, `light-studio-home-now-playing-track-ms1001-info.png`.

## 3. Evidence (WI-051, 2026-12-03)

- Device: `docs/features/FEAT-002-flutter-app/screenshots/WI-051/BUG-014-track-info-fallback-text-android.png`.
- Test render: the two `light-studio-…-info.png` files above (same underline).
- Not seen by the accessibility audit: labels, targets and contrast pass (the guideline reads colours, the underline is decoration).

## 4. Suspected cause and options

- Cause: `StudioTrackInfoView` (`lib/features/library/presentation/studio/studio_track_info_view.dart`) paints its background with a `ColoredBox` and has no `Material` ancestor, so `Text` falls back to `MaterialApp`'s error `DefaultTextStyle` (yellow double underline); the other Studio pages of WI-046 (tag editor `studio_tag_editor_view.dart`, lyric share) use `Material(color: t.bg)`.
- Options: (A) replace the `ColoredBox` with `Material(color: t.bg)` as the tag editor does (smallest change); (B) wrap the view in a `DefaultTextStyle` with the kit's body style; (C) give every shell route a `Material` in the page builder (wider change, ADR-worthy). Recommended: A, with a test that no `Text` in the view resolves to the fallback style.

## 5. Acceptance criteria (confirmed 2026-12-04, owner's session prompt; they replace the draft below)

- [x] AC1 — No text on S-54 has the fallback style (test fails before the fix): every `Text` under `StudioTrackInfoView` resolves to no decoration and the kit's font, in dark and light.
- [x] AC2 — Light and dark renders match `B-S54-TrackInfo`; emulator screenshot saved (`docs/features/FEAT-002-flutter-app/screenshots/BUG-014/`), WI-051's light Track info renders re-rendered.

Fix chosen by the owner: option A (`Material(color: t.bg)` in place of the `ColoredBox`, as the tag editor does). Files allowed to change: `lib/features/library/presentation/studio/studio_track_info_view.dart` and its tests; this file, BACKLOG, CHANGELOG; ARCHITECTURE.md only if the structure changes.

Draft (2026-12-03, superseded): AC1 — Track info shows no underline in either theme (device screenshot and the light test render). AC2 — A regression test fails on the fallback style.

## 6. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no new issues, `flutter test` green (except BUG-007's known load-sensitive benchmark, which passes alone)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

---

## 7. Before (filled when starting, 2026-12-04)

- Files and their current behaviour:
  - `lib/features/library/presentation/studio/studio_track_info_view.dart`: `StudioTrackInfoView.build` returns `ColoredBox(color: t.bg, child: ListView(…))`. Track info is a shell route above the tabs with no `Scaffold` / `Material` between it and `MaterialApp`, so every `Text` (title, subtitle, row names and values, "Credits", "Your listening") merges its kit style (`OffbeatType.*`, which sets the font and colour but no decoration) into `MaterialApp`'s error `DefaultTextStyle` and inherits its yellow double underline. Evidence: `docs/features/FEAT-002-flutter-app/screenshots/WI-051/BUG-014-track-info-fallback-text-android.png` (API 37, light) and WI-051's `light-studio-home-track-ms1001-info.png` / `light-studio-home-now-playing-track-ms1001-info.png`. WI-046's comparison render (`track_info_screenshots_test.dart`) did not show it because `pumpControl` puts a `Material` above the view.
  - `test/features/library/presentation/studio/studio_track_info_test.dart`: covered the ways in, values, Back / Edit tags, a gone song and layout; nothing checked the resolved text style.
- Current test status (unfixed code, with the new regression test added first): `flutter analyze` no issues; `flutter test` +3309 −2, the two failures being the new BUG-014 tests (dark and light): `"Salt No. 1" is underlined` (Expected `TextDecoration.none`, Actual `TextDecoration.underline`). So the test fails before the fix (AC1).

## 7b. After (2026-12-04)

- Files modified: `lib/features/library/presentation/studio/studio_track_info_view.dart` (the view's background is a `Material(color: t.bg)`, comment cites BUG-014); `test/features/library/presentation/studio/studio_track_info_test.dart` (helper `_expectKitText` and two tests, dark and light: every `Text` under the view resolves, via `DefaultTextStyle.of(…).style.merge(text.style)`, to no decoration, no double decoration style and `OffbeatType.fontFamily`, at the top and after scrolling to "Added").
- Files created: `docs/features/FEAT-002-flutter-app/screenshots/BUG-014/` — `B-S54-TrackInfo-dark-android.png`, `B-S54-TrackInfo-light-android.png` (emulator), `light-test-render-track-info.png`, `light-test-render-now-playing-track-info.png` (test renders). Re-rendered: WI-051's `light-studio-home-track-ms1001-info.png` and `light-studio-home-now-playing-track-ms1001-info.png`.
- Comparison with `B-S54-TrackInfo` (WI-046's comparison render): same top bar (Back, tag button), 64 px sleeve with display-m title and body subtitle, three groups (file, "Credits", "Your listening") with `text-2` names and right-aligned `text-1` values; no underline in either theme. Rows shown differ only by the song's data (no Bitrate / Size in the seeded test library).
- Architecture: unchanged (no ARCHITECTURE.md edit).
- Verification: `dart format --set-exit-if-changed .` 0 changed (782 files); `flutter analyze` no issues; `flutter test` (emulator closed) +3310 −1 — the one failure is `search_benchmark_test.dart` "AC3: search over 10 000 tracks returns in under 50 ms" (known load-sensitive, BUG-007); run alone: +1, all passed. The BUG-014 tests and `track_info_screenshots_test.dart` pass (+12).

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Logged during WI-051 (owner rule 2026-12-01); WI-051's acceptance criteria are not affected (no audit check fails; the screenshots are saved as they render). |
| 2026-12-04 | Started (bug-fix phase 1/16). Owner's prompt confirmed the acceptance criteria and option A. Regression test written first; fails on the unfixed view in both themes. |
| 2026-12-04 | Fix: `ColoredBox` → `Material(color: t.bg)`, as `StudioTagEditorView` does. Regression tests pass; WI-046's B-S54 comparison test still passes. |
| 2026-12-04 | Re-rendered WI-051's light screenshots (`light_screenshots_test.dart`, `WRITE_SCREENSHOTS=true`): the two Track info renders now show no underline (also copied to `screenshots/BUG-014/`). The same run rewrote eight other WI-051 light renders (they now include FEAT-004's later changes) and added two new ones (`light-studio-home-visualizer.png`, `light-studio-home-now-playing-visualizer.png`); these are outside BUG-014's scope, putting the old ones back was not permitted in this session, so they are left uncommitted in the working tree for the owner to decide. |
| 2026-12-04 | Emulator check (Pixel_8 API 37, profile build, Studio; Now Playing → "Track info" chip, song "Scan Song 0004"): dark and light, no underline, layout as `B-S54-TrackInfo`. App data backed up with `run-as … tar` before, restored after; `md5sum` of `offbeat.sqlite` and the shared prefs match the backup. Emulator closed before `flutter test`. |

