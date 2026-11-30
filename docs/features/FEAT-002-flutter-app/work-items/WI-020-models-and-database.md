# WI-020 — Domain models and local database

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Ready |
| Depends on | WI-014; ADR-004 accepted |
| Prompt | `../prompts/WI-020.prompt.md` |
| Related ADR | ADR-004 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The domain models and the drift database exist with repositories and migrations for everything the screens need, tested against an in-memory database.

## 2. Scope

**In scope**
- Models: Track, Album, Artist, Genre, Folder, Playlist (+ ordered entries, cover, description), Like, PlayEvent (history), SmartPlaylistRule, TagOverride, EqPreset, LyricsCacheEntry, RecentSearch
- drift tables, indices, FTS5 virtual table for search (title, artist, album, lyrics)
- Repositories (interfaces in `domain/`, drift implementations in `data/`)
- Schema version 1 and a migration test harness

**Out of scope**
- Filling the database from the device (WI-022)
- Query features beyond basic CRUD (WI-023)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/library/{domain,data}/**, lib/features/playlists/{domain,data}/**, lib/features/history/{domain,data}/**, lib/core/database/** | New |
| test/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Every model in scope has a table and a repository with tests for create, read, update, delete.
- [ ] AC2 — Playlist entries keep their order through insert, move and delete (test).
- [ ] AC3 — Tag overrides are applied when a track is read (test: override title → read returns the override).
- [ ] AC4 — FTS5 search finds a track by a word in title, artist, album or lyrics (test).
- [ ] AC5 — A migration test opens schema v1 from scratch and validates it with drift's schema tools.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: database
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-020: Domain models and local database`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
