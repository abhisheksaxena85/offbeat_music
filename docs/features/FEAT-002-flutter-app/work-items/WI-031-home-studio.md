# WI-031 — Home: Studio, with locally generated mixes

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Ready |
| Depends on | WI-029, WI-030 |
| Prompt | `../prompts/WI-031.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Studio Home adds mood chips, daily mixes, new releases and the stats teaser, all generated from the local library (FEAT-002 A6).

## 2. Scope

**In scope**
- Mix generator: up to 6 mixes from genres and play counts, 25 tracks each, stable for a day
- Mood chips mapped to genre groups (the mapping table is written in the WI)
- "New releases" = recently added albums
- Stats teaser from history (minutes this week)

**Out of scope**
- Listening stats screen (WI-048)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-031/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Mix generator unit tests: deterministic for a given day and library, no duplicates, respects minimum library size (fewer than 30 tracks → mixes section hidden).
- [ ] AC2 — Widget tests for each section; screenshots compared with `B-S10-Home` and `B-S76a-LightHome`.
- [ ] AC3 — Long playlist titles are never cut by less than a character: text either fits or ellipsises at a word boundary-safe width (regression for BUG-001 found on the canvas).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-031: Home: Studio, with locally generated mixes`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
