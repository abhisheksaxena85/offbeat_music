# BUG-014 — Studio's Track info draws every line in Flutter's fallback text style (yellow double underline)

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-046 (Track info, where the page was built), WI-051 (found there) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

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

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — Track info shows no underline in either theme (device screenshot and the light test render).
- [ ] AC2 — A regression test fails on the fallback style (e.g. `DefaultTextStyle.of` under the view has no `TextDecoration.underline` / `decorationStyle: double`).

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Logged during WI-051 (owner rule 2026-12-01); WI-051's acceptance criteria are not affected (no audit check fails; the screenshots are saved as they render). |
