# WI-066 — macOS playback and system media controls

> Platforms: Android and macOS (ADR-014, once Accepted); Windows withdrawn by the owner (2026-12-03). Never touch `ios/`, `windows/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-005 |
| Status | Paused (owner, 2026-12-04: "Skip the macos implementation for now"; not started) |
| Depends on | WI-065 |
| Prompt | `../prompts/WI-066.prompt.md` |
| Related ADR | ADR-014, ADR-006 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

Playback on macOS behaves like Android: gapless, crossfade, speed, ReplayGain, sleep timer and session restore, with the media keys, Now Playing and Control Center.

## 2. Scope

**In scope**
- `just_audio`'s native macOS backend (AVFoundation). Check it first with a short spike: gapless join, seek accuracy, which formats play (FLAC, Opus/Ogg, WAV, M4A/ALAC), two players at once for crossfade; record results in ADR-014. Formats it cannot play are skipped with a message, never silently.
- Handler parity (WI-024, WI-025, WI-042, WI-043): shuffle order, BUG-003's restored order, gain, speed, crossfade and gapless behave as on Android.
- System controls through `audio_service` on macOS: Now Playing, Control Center, media keys, artwork and metadata, play/pause/next/previous/seek.
- Pause when headphones or a Bluetooth output disappear, if macOS reports it; no phone-call logic.

**Out of scope**
- Equalizer and effects on macOS (hidden, ADR-014).
- Output device switching (system default output only).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| lib/features/player/** (macOS backend checks, handler parity) | New / Modify |
| lib/core/platform/** | Modify |
| macos/** (plugin setup only) | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-005-macos-app/screenshots/WI-066/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Handler tests run with the macOS profile (fake backend): gapless, crossfade, shuffle order kept, session restore, sleep timer.
- [ ] AC2 — macOS: media keys and Control Center control playback; a gapless album plays without gaps (owner listens); crossfade audible (recorded).
- [ ] AC3 — Spike results (formats, gapless, seek, two players) recorded in ADR-014 and the WI.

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
| 2026-12-03 | Planned in FEAT-005 (3 sessions). |

## 8. After (filled when closing)

_Not closed._
