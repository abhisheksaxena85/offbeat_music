# WI-066 — Desktop playback and system media controls

> Platforms: Android, macOS and Windows (ADR-014, once Accepted). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-005 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-065 |
| Prompt | `../prompts/WI-066.prompt.md` |
| Related ADR | ADR-014, ADR-006 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

Playback on macOS and Windows behaves like Android: gapless, crossfade, speed, ReplayGain, sleep timer and session restore, with the system's media keys and Now Playing / media flyout.

## 2. Scope

**In scope**
- macOS: `just_audio`'s native backend. Windows: choose between `just_audio_media_kit` (libmpv) and `just_audio_windows` (WinRT) by a short spike on the CI runner and the owner's PC: gapless join, seek accuracy, FLAC/Opus support, two players at once (crossfade), memory; record the choice in ADR-014.
- Handler parity (WI-024, WI-025, WI-042, WI-043): if the chosen backend ignores just_audio's shuffle order (media_kit does), the handler reorders the queue itself on that platform; BUG-003's restored order must still hold.
- System controls: macOS through `audio_service` (Now Playing, Control Center, media keys); Windows through an SMTC adapter (`audio_service_win` or `smtc_windows`, chosen in the WI by maintenance and behaviour), artwork and metadata, play/pause/next/previous.
- Audio focus equivalents: pause on device removal where the OS reports it; no phone-call logic on desktop.

**Out of scope**
- Equalizer and effects on desktop (hidden, ADR-014).
- Output device switching (system default output only).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| lib/features/player/** (backends, handler parity, SMTC adapter) | New / Modify |
| lib/core/platform/** | Modify |
| macos/**, windows/** (plugin setup only) | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-005-desktop-macos-windows/screenshots/WI-066/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Handler tests run per platform profile (fake backends): gapless, crossfade, shuffle order kept, session restore, sleep timer.
- [ ] AC2 — macOS: media keys and Control Center control playback; a gapless album plays without gaps (owner listens); crossfade audible (recorded).
- [ ] AC3 — Windows: the chosen backend passes the same checks on the owner's PC (listed as owner checks with steps) and CI tests pass.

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
