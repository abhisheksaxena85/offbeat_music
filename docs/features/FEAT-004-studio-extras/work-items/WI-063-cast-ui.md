# WI-063 — Cast UI: devices in Output, casting state

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-062 |
| Prompt | `../prompts/WI-063.prompt.md` |
| Related ADR | ADR-013, ADR-008 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

Studio's Output screen lists Cast devices next to the phone's outputs, and the app shows clearly when and where it is casting.

## 2. Scope

**In scope**
- `B-S37-OutputDevice` cast targets section (hidden by ADR-008 until now): discovered devices with name and type, connect, disconnect, the remote's volume.
- Now Playing's output chip (WI-036) and the mini-player show the Cast device name while casting; Car mode and widgets show the remote state.
- States: searching, no devices (with a hint about Wi-Fi), connecting, connected, lost connection (falls back to the phone, paused).

**Out of scope**
- Group casting, multi-room.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (Output sheet, Now Playing chip, mini-player) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| docs/features/FEAT-004-studio-extras/screenshots/WI-063/ | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-063/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Screen matches `B-S37-OutputDevice` with cast targets (render with fake devices).
- [ ] AC2 — Widget tests for every state; TalkBack labels for devices and states.
- [ ] AC3 — Phone + Cast device check listed for the owner (connect, play, skip, disconnect, lost Wi-Fi).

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
| 2026-12-03 | Planned in FEAT-004 (1 session). |

## 8. After (filled when closing)

_Not closed._
