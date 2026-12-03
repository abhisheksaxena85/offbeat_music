# WI-064 — macOS foundation: platform capabilities and first run

> Platforms: Android and macOS (ADR-014, once Accepted); Windows withdrawn by the owner (2026-12-03). Never touch `ios/`, `windows/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-005 |
| Status | Paused (owner, 2026-12-04: "Skip the macos implementation for now"; not started) |
| Depends on | WI-063 |
| Prompt | `../prompts/WI-064.prompt.md` |
| Related ADR | ADR-014 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

The app builds and starts on macOS, hides what macOS cannot do, and first run asks for music folders instead of Android's music access.

## 2. Scope

**In scope**
- A `PlatformCapabilities` provider (Android, macOS) used everywhere a feature is platform-specific: equalizer and effects, loudness enhancer, widgets, cast, car mode, waveform and visualizer (Kotlin decoder), voice search (paused, WI-061), output switcher. Hidden, never broken.
- macOS first run: S-01, S-02, S-06 as on Android; S-03 becomes "Choose your music folders" (same layout, macOS copy, "Choose folder" button opening the system folder picker; suggest the user's Music folder). No artboard: follow S-03's layout and the voice rules.
- macOS: deployment target 12.0, sandbox on with user-selected read-only files and app-scoped bookmarks entitlements (ADR-014).
- Build checks: `flutter build macos` locally on the owner's Mac. Android build unchanged. The `windows/` folder stays untouched (Windows withdrawn, 2026-12-03).

**Out of scope**
- Scanning, playback and window behaviour (WI-065 to WI-067).
- Windows, Linux and web.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| macos/** (Runner entitlements, Info.plist, deployment target, Podfile/SwiftPM) | Modify |
| lib/core/platform/** (capabilities) | New |
| lib/app/** (first run, router guards) | Modify |
| lib/features/**/presentation/** (hide by capability) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-005-macos-app/screenshots/WI-064/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Capability tests: each hidden feature is absent on macOS and present on Android (widget tests with an overridden platform).
- [ ] AC2 — macOS: the app starts, first run reaches "Choose your music folders", the picker opens (screenshots).
- [ ] AC3 — Android: `flutter test` and `flutter build appbundle --release` unchanged.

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
