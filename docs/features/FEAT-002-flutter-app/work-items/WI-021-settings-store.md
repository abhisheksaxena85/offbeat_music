# WI-021 — Settings store

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Ready |
| Depends on | WI-020 |
| Prompt | `../prompts/WI-021.prompt.md` |
| Related ADR | ADR-004 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

All user settings are stored with `shared_preferences` behind a typed repository and exposed as providers: app mode, first-run state, theme, appearance options, playback options, sleep-timer defaults, equalizer state per output, library folders.

## 2. Scope

**In scope**
- `AppMode { simple, studio }` and `firstRunComplete`
- Theme mode, colour source (artwork / fixed brass), true black, sleeve corner style (S-61)
- Playback: crossfade on/off and seconds, gapless, normalise, speed
- EQ: enabled, preset, band gains per output route id
- Folders included / excluded

**Out of scope**
- UI for any of these

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/settings/{domain,data}/** | New |
| test/features/settings/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Each setting has a typed getter, setter and provider; defaults match the artboards (dark theme, gapless on, crossfade on in Simple Settings as drawn — confirm against `A-S60-Settings`).
- [ ] AC2 — Values survive an app restart (test with `SharedPreferences.setMockInitialValues`).
- [ ] AC3 — Changing the mode notifies listeners once (test).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-021: Settings store`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
