# WI-025 — Playback state, queue, history and likes

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | C |
| Status | Ready |
| Depends on | WI-024 |
| Prompt | `../prompts/WI-025.prompt.md` |
| Related ADR | ADR-002, ADR-006 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Riverpod providers expose now playing, position, playing state, queue and accent palette; queue edits (play next, add to queue, move, remove, clear) work; the last session is restored at launch; plays are recorded to history; likes are stored.

## 2. Scope

**In scope**
- Providers: currentTrack, playbackState, position (throttled for UI), queue, upNext, shuffle/repeat, accentPalette (from WI-016 for the current artwork)
- Queue operations and "saved queues" (Studio Up Next)
- Restore queue, index and position on launch (paused)
- History: a play counts after 30 s or 50% of the track, whichever comes first; play counts per track
- Likes and the "Liked songs" playlist

**Out of scope**
- UI

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/player/**, lib/features/history/**, lib/features/playlists/** | New / Modify |
| test/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Each queue operation is tested, including with shuffle on.
- [ ] AC2 — Kill and relaunch: the same track and position are restored, paused (integration or widget test with fakes + manual check).
- [ ] AC3 — History rule (30 s / 50%) is tested at the boundaries.
- [ ] AC4 — The accent palette provider updates on track change and is cached per album (test).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-025: Playback state, queue, history and likes`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
