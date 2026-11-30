# WI-050 — Home-screen widgets

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | G |
| Status | Ready |
| Depends on | WI-049 |
| Prompt | `../prompts/WI-050.prompt.md` |
| Related ADR | ADR-006 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Offbeat has home-screen widgets on Android and iOS: Simple users get the small widget, Studio users also get wide and large, showing the current track with play/pause and next, opening the app on tap.

## 2. Scope

**In scope**
- Data bridge (home_widget package or equivalent) updated on track and state changes
- Android: AppWidget (or Jetpack Glance) layouts for small, wide, large; button intents to the media session
- iOS: WidgetKit extension with App Group; App Intents for play/pause and next (iOS 17+), tap opens `offbeat://now-playing`
- Artwork thumbnail shared through the App Group / app storage

**Out of scope**
- Lock-screen widgets

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/widgets/** | New |
| android/app/src/main/** (widget providers, layouts, xml) | New / Modify |
| ios/OffbeatWidget/** (new extension target), ios/Runner.xcodeproj, entitlements | New / Modify |
| pubspec.yaml | Modify |
| test/features/widgets/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-050/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — On Android and iOS the widgets show the current track and controls work while the app is in the background (manual, recorded with screenshots).
- [ ] AC2 — Widget data updates within 2 s of a track change.
- [ ] AC3 — Screenshots compared with `A-S71-Widget` and `B-S71-Widget`.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: widget extension
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-050: Home-screen widgets`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
