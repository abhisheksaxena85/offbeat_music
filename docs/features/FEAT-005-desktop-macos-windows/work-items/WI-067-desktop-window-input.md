# WI-067 — Desktop window, layout, mouse, keyboard and voice

> Platforms: Android, macOS and Windows (ADR-014, once Accepted). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-005 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-066 |
| Prompt | `../prompts/WI-067.prompt.md` |
| Related ADR | ADR-014 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

On a desktop the app is comfortable to use: a sensible resizable window, the phone layouts centred with the glow around them, hover and right-click, keyboard shortcuts, and voice search where the platform recognizes speech on the device.

## 2. Scope

**In scope**
- Window: default 430 × 900, minimum 360 × 640, size and position remembered (`window_manager` or equivalent, latest stable); title "Offbeat".
- Layout: content column capped at 520 px and centred; the background glow (WI-016) fills the rest; dock and mini-player stay in the column. No new desktop layouts (ADR-014).
- Mouse: hover states on pressables, right-click opens the same options sheet as a long press, wheel scrolling, drag-to-reorder with the mouse.
- Keyboard: Space play/pause, ←/→ seek 5 s, Cmd/Ctrl+F search, Cmd/Ctrl+, settings, Esc closes sheets; visible focus on every control; Tab order follows reading order.
- Voice search on desktop (ADR-012 rule: on-device only): macOS with `speech_to_text` on-device recognition (microphone entitlement and usage string); Windows with `speech_to_text_windows` if it recognizes offline, else hidden; recorded.
- Screen readers: VoiceOver (macOS) and Narrator (Windows) read labels as TalkBack does (spot check).

**Out of scope**
- Menu bar / tray mode, mini window, multiple windows.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| lib/app/** (window, shell column, shortcuts) | Modify |
| lib/design/components/** (hover, focus, right-click) | Modify |
| lib/features/search/** (voice on desktop) | Modify |
| lib/core/platform/** | Modify |
| macos/Runner/** (entitlements, Info.plist usage string) | Modify |
| windows/runner/** (window defaults) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-005-desktop-macos-windows/screenshots/WI-067/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Widget tests: right-click = long press; shortcuts; focus order; the column cap at 1200 px window width.
- [ ] AC2 — macOS screenshots of both modes at default and wide window sizes; window size remembered across restarts.
- [ ] AC3 — Voice search on macOS works on device or is recorded as hidden with the reason; Windows result recorded.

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
