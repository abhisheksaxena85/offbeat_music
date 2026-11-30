# WI-030 — Home: Simple and the shared parts

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Ready |
| Depends on | WI-028, WI-023 |
| Prompt | `../prompts/WI-030.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Simple Home shows the greeting, "Jump back in" tiles, one shelf and the recent list from real data, in dark and light.

## 2. Scope

**In scope**
- Greeting by time of day
- "Jump back in" (recently played albums/playlists)
- One shelf (recently added)
- Recent tracks list
- Shared Home controller used by Studio later

**Out of scope**
- Studio Home additions (WI-031)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-030/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests with a seeded library: all sections render; tapping a tile opens the album/playlist route; tapping a track plays it.
- [ ] AC2 — Empty library shows the empty state instead (link to WI-033's component if it exists, else a minimal version replaced there).
- [ ] AC3 — Screenshots compared with `A-S10-Home` and `A-S76a-LightHome`.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-030: Home: Simple and the shared parts`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
