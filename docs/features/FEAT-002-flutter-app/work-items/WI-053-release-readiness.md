# WI-053 — Release readiness: identity, icon, splash, store builds

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | G |
| Status | Ready |
| Depends on | WI-052 |
| Prompt | `../prompts/WI-053.prompt.md` |
| Related ADR | ADR-001 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The app has its final identity and builds for release on both platforms: name, identifier chosen by the owner, icon, splash, permission texts, version, licences, README.

## 2. Scope

**In scope**
- Ask the owner for the app identifier (FEAT-002 Q3); apply it on Android and iOS
- App icon from the Offbeat mark on the Launch artboard (generated with `flutter_launcher_icons` or by hand)
- Native splash matching S-01
- Permission reason texts reviewed against `design-direction.md` §8 (voice)
- Release build configs; signing left to the owner (documented)
- README: what the app is, how to build, how the docs process works

**Out of scope**
- Publishing to the stores

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| android/**, ios/** (identity, icons, splash, configs) | Modify |
| pubspec.yaml | Modify |
| README.md | Modify |
| assets/branding/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — `flutter build appbundle --release` (unsigned or debug-signed) and `flutter build ipa --no-codesign` succeed.
- [ ] AC2 — No `com.example` remains anywhere (`grep -r com.example android ios` is empty).
- [ ] AC3 — Icon and splash screenshots on both platforms compared with `A-S01-Launch`.
- [ ] AC4 — README updated.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-053: Release readiness: identity, icon, splash, store builds`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
