# WI-060 — Visualizer screen (S-39)

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-059 |
| Prompt | `../prompts/WI-060.prompt.md` |
| Related ADR | ADR-011, ADR-008 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

Studio's full-screen Visualizer shows animated bars in the artwork's colours, in time with the music, with minimal controls, reached from the Studio tab and Now Playing's tools.

## 2. Scope

**In scope**
- `B-S39-Visualizer`: bars from WI-059's frames sampled at the screen's frame rate and eased; colours from the playing track's accent and glow (WI-016); minimal controls as drawn (play/pause, close, track line).
- Entry points that ADR-008 hid: the Studio tab's Visualizer tile (WI-040) and Now Playing's tools row (WI-036, if the artboard places it there).
- While frames are not ready: bars follow the waveform envelope (WI-036) at low height, then cross-fade to the spectrum.
- Keep the screen on while open (like Car mode, WI-044); reduce motion: bars update at most 4 times per second with fades; paused: bars settle to a low resting line.
- Battery: stop sampling when the screen is not visible.

**Out of scope**
- Other visual styles (one style, as drawn).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/player/presentation/** (or a new `visualizer/` folder)  | New / Modify |
| lib/app/routes/** (route for S-39) | Modify |
| lib/features/**/presentation/** (Studio tab tile, Now Playing tools) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| docs/features/FEAT-004-studio-extras/screenshots/WI-060/ | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-060/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Screen matches `B-S39-Visualizer` (render with fixed frames).
- [ ] AC2 — Widget tests: bars follow a fake frame stream; reduce motion path; paused state; fallback to the waveform before frames are ready.
- [ ] AC3 — Emulator: opens from the Studio tab and Now Playing, stays in sync over a 3-minute track (screen recording), screen stays on, frame build times recorded.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [ ] BACKLOG status = Done

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (2 sessions). |

## 8. After (filled when closing)

_Not closed._
