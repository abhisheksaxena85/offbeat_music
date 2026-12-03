# WI-061 — Voice search (Studio)

> Platforms: Android only (ADR-009). Never touch `ios/`, `windows/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Paused (owner, 2026-12-03: "Let's skip the voice search for now"; not started; WI-062 no longer waits for it) |
| Depends on | WI-060 |
| Prompt | `../prompts/WI-061.prompt.md` |
| Related ADR | ADR-012, ADR-008 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

In Studio, a microphone button in the search field turns a spoken phrase into a search, using the phone's on-device speech recognition so no audio leaves the phone.

## 2. Scope

**In scope**
- `speech_to_text` (latest stable) with on-device recognition only (ADR-012); the mic button shows only when on-device recognition is available for the phone's language (Android 12+ on most phones).
- `B-S11-Search` voice button; listening state (pulsing ring, partial text in the field), stop on silence or tap; the final text runs the normal search (WI-032) and is saved to recent searches.
- Microphone permission (`RECORD_AUDIO`) asked on the first tap with a one-line reason; a refusal shows "Open settings" like Music access (WI-026); the manifest `<queries>` entry for the recognition service.
- Errors (no match, busy recognizer, timeout) as a short message under the field.

**Out of scope**
- Simple mode (Variant A has no voice button).
- Cloud recognition, wake words, voice commands.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| android/app/src/main/AndroidManifest.xml (permission, queries) | Modify |
| lib/features/search/** (voice controller, field button) | New / Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-061/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Controller tests with a fake recognizer: partial and final results, errors, permission states, hidden when on-device is unavailable.
- [ ] AC2 — Emulator: permission flow both ways; with the emulator's microphone (host audio) a spoken artist name finds it, or record that the emulator image has no on-device model and add the check to the phone list.
- [ ] AC3 — Screen matches `B-S11-Search` with the voice button and the listening state.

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
