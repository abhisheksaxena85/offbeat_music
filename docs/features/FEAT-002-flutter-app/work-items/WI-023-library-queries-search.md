# WI-023 — Library queries and search

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Ready |
| Depends on | WI-022 |
| Prompt | `../prompts/WI-023.prompt.md` |
| Related ADR | ADR-004 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Providers deliver everything the library, detail and search screens list: albums, artists, genres, folders, tracks, playlists, pins, recently added, with sorting, and a ranked search across tracks, albums, artists, playlists and lyrics with recent searches.

## 2. Scope

**In scope**
- Listing providers with sort options from the Library artboards (recent, A–Z, artist, date added)
- Album, artist (albums + popular tracks by play count), genre, folder tree queries
- Pins (pinned items at the top of Library)
- Search: FTS5 query, ranking (exact title > prefix > contains; top result rule), grouping by type, lyric matches with the matching line
- Recent searches (last 10, clear one / all)

**Out of scope**
- Screens

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/library/{domain,data}/**, lib/features/search/{domain,data}/** | New / Modify |
| test/features/{library,search}/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Each listing provider is tested with a seeded database of at least 200 tracks.
- [ ] AC2 — Search returns a top result and grouped results; a lyric match returns the line that matched (test).
- [ ] AC3 — Search for 10 000 tracks returns in under 50 ms on a desktop test run (benchmark test, number in "After").
- [ ] AC4 — Recent searches keep order, dedupe and cap at 10 (test).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-023: Library queries and search`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
