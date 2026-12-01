# WI-029 — Studio mode shell: five tabs and the mini-player

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | D |
| Status | Ready |
| Depends on | WI-028 |
| Prompt | `../prompts/WI-029.prompt.md` |
| Related ADR | ADR-003 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Studio mode has its mini-player row above a five-tab bar in every state drawn on the Dock artboard, with swipe and tap behaviour, opening Now Playing.

## 2. Scope

**In scope**
- Mini-player: artwork, title, artist, progress line, play/pause, next; states playing, paused, empty, track change (S-31 B)
- Tabs: Home, Search, Library, Studio, You
- Tap → Now Playing (Hero); swipe left/right on the mini-player → next/previous

**Out of scope**
- Studio and You tab content (WI-040)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/app/shells/studio/** | New / Modify (path corrected 2026-12-01, owner decision in WI-027: the folder exists since WI-013) |
| test/app/shell/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-029/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests for each state, tab switching and swipe gestures.
- [ ] AC2 — Screenshots compared with `B-S31-Dock`.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-029: Studio mode shell: five tabs and the mini-player`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
