# WI-028 — Simple mode shell: three tabs and the fused dock

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | D |
| Status | Ready |
| Depends on | WI-027, WI-025 |
| Prompt | `../prompts/WI-028.prompt.md` |
| Related ADR | ADR-003 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Simple mode has its dock: three tabs fused with the spinning sleeve, progress ring and play/pause in one translucent bar, in every state drawn on the Dock artboard, and tapping the sleeve opens Now Playing with the shared-element transition.

## 2. Scope

**In scope**
- Dock states: playing, paused, nothing playing, track changing (S-31 A)
- Tabs: Home, Search, Library with haptic selection tick
- Sleeve tap → Now Playing route (placeholder until WI-036) with Hero transition (360 ms)
- Translucent bar with blur; solid with reduce transparency

**Out of scope**
- Now Playing content

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/app/shells/simple/** | New / Modify (path corrected 2026-12-01, owner decision in WI-027: the folder exists since WI-013) |
| test/app/shell/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-028/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests for each dock state and tab switching (each tab keeps its stack).
- [ ] AC2 — The play/pause control is ≥ 44 × 44 and labelled "Play" / "Pause".
- [ ] AC3 — Screenshots of the dock states compared with `A-S31-Dock`.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-028: Simple mode shell: three tabs and the fused dock`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
