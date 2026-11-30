# WI-052 — Large-library performance, error states and integration tests

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | G |
| Status | Ready |
| Depends on | WI-051 |
| Prompt | `../prompts/WI-052.prompt.md` |
| Related ADR | ADR-004, ADR-006 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The app stays smooth with 10 000 tracks, handles broken files and lost permissions gracefully, and end-to-end tests cover the core flows on both platforms.

## 2. Scope

**In scope**
- A synthetic 10 000-track library generator for tests and profiling
- Profiling: scan time, cold start, Library scroll, search latency, memory
- Error states: file missing or unreadable (skip + message), permission revoked (banner + re-request), storage full for artwork cache
- integration_test flows: first run in each mode, play/pause/skip, mode switch during playback, create playlist and add a track, search and play

**Out of scope**
- New screens

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| integration_test/**, test_driver/** (if needed) | New |
| lib/** (performance and error-state fixes) | Modify |
| docs/features/FEAT-002-flutter-app/performance.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Library and track lists scroll at 60 fps on a mid-range Android emulator profile (frame build/raster p90 < 16 ms, from `flutter run --profile` timeline; numbers in `performance.md`).
- [ ] AC2 — Cold start to first frame < 2 s on the same profile with 10 000 tracks.
- [ ] AC3 — Integration tests pass on an Android emulator and an iOS simulator (playback steps with a fake source where the simulator has no library).
- [ ] AC4 — Each error state has a widget test.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-052: Large-library performance, error states and integration tests`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
