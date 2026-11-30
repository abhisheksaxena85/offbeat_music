# WI-045 — Folders, genre and history

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Ready |
| Depends on | WI-044 |
| Prompt | `../prompts/WI-045.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Studio can browse by folder, by genre from local tags, and see listening history by day.

## 2. Scope

**In scope**
- Folders: breadcrumb path, subfolders, files, play folder, include/exclude folder
- Genre: header with genre colour, albums, top tracks in the genre
- History: tracks grouped by day, clear history with confirmation
- Hidden per ADR-008: editorial playlists on Genre

**Out of scope**
- Anything not listed above

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-045/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests for navigation, play folder, exclude folder (triggers library update), clear history.
- [ ] AC2 — Screenshots of the three artboards compared.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-045: Folders, genre and history`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
