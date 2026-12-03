# WI-068 — macOS release build, signing notes and integration tests

> Platforms: Android and macOS (ADR-014, once Accepted); Windows withdrawn by the owner (2026-12-03). Never touch `ios/`, `windows/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-005 |
| Status | Paused (owner, 2026-12-04: "Skip the macos implementation for now"; not started) |
| Depends on | WI-067 |
| Prompt | `../prompts/WI-068.prompt.md` |
| Related ADR | ADR-014 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

A release build of Offbeat for macOS that passes the integration flows, with the owner's signing and notarization steps written down.

## 2. Scope

**In scope**
- Bundle id `com.invospec.offbeatmusic`, app name Offbeat, icon from WI-053's mark (macOS icon set), version from `pubspec.yaml`.
- Release entitlements reviewed (sandbox, user-selected read-only, app-scope bookmarks, audio input only if voice is on).
- `flutter build macos --release`; `integration_test` flows from WI-052 adapted to macOS (first run with folders, play/pause/skip, mode switch while playing, playlist, search) run with `-d macos`.
- README: Developer ID signing, notarization (`notarytool`) and DMG steps for the owner; nothing signed with real credentials by Claude.

**Out of scope**
- Mac App Store submission.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| macos/** (icons, entitlements, Info.plist, project settings) | Modify |
| integration_test/** | New / Modify |
| README.md | Modify |
| docs/features/FEAT-005-macos-app/screenshots/WI-068/ | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-005-macos-app/screenshots/WI-068/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — `flutter build macos --release` succeeds; the built app starts from Finder and plays (recorded).
- [ ] AC2 — Integration flows pass on macOS (output kept).
- [ ] AC3 — README signing and notarization steps present; owner checks listed.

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
| 2026-12-03 | Planned in FEAT-005 (2 sessions). |

## 8. After (filled when closing)

_Not closed._
