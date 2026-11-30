# WI-024 — Audio engine: background playback, media controls, lock screen

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | C |
| Status | Ready |
| Depends on | WI-022; ADR-006 accepted |
| Prompt | `../prompts/WI-024.prompt.md` |
| Related ADR | ADR-006 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

An `AudioHandler` built on audio_service and just_audio plays library tracks in the background with a gapless queue, shuffle and repeat, and shows title, artist, artwork and controls in the notification, lock screen and headset buttons, handling interruptions correctly.

## 2. Scope

**In scope**
- `OffbeatAudioHandler` (audio_service) owning a just_audio player with a concatenating playlist
- play, pause, seek, skip next/previous (previous restarts the track after 3 s), shuffle, repeat off/all/one, set queue, play from index
- Media item metadata with artwork URI (cached thumbnail file)
- audio_session configured for music: pause on calls and on headphones unplugged, duck or pause for other apps per platform convention
- Android: foreground service, media button receiver, notification icon; iOS: background audio mode
- Error handling: missing file → skip with a reported error event

**Out of scope**
- Queue editing UI, history, likes (WI-025)
- EQ, speed, normalise, crossfade (WI-041–WI-043)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/player/{domain,data}/**, lib/main.dart (handler init) | New / Modify |
| android/app/src/main/AndroidManifest.xml, android/app/src/main/res/drawable/** (notification icon) | Modify / New |
| ios/Runner/Info.plist | Modify |
| pubspec.yaml | Modify (just_audio, audio_service, audio_session) |
| test/features/player/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Handler unit tests with a fake player cover every command, shuffle and repeat semantics, previous-track rule, and missing-file skip.
- [ ] AC2 — Manual on both platforms: playback continues with the screen off for 10 minutes; lock-screen and notification controls work; unplugging headphones pauses; a phone call pauses and resumes (record results).
- [ ] AC3 — Gapless: two test tracks generated as a continuous sine wave split in two play without a click or gap (manual listening check recorded, plus a position-continuity test).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: audio layer
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-024: Audio engine: background playback, media controls, lock screen`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
