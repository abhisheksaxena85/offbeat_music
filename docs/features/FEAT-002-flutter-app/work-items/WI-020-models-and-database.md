# WI-020 — Domain models and local database

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Done |
| Depends on | WI-014; ADR-004 accepted |
| Prompt | `../prompts/WI-020.prompt.md` |
| Related ADR | ADR-004 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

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
| lib/features/player/{domain,data}/** (EqPreset model and, later, its table and repository) | New — **exception, owner decision 2026-11-30** (see Execution log) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — Every model in scope has a table and a repository with tests for create, read, update, delete.
- [x] AC2 — Playlist entries keep their order through insert, move and delete (test).
- [x] AC3 — Tag overrides are applied when a track is read (test: override title → read returns the override).
- [x] AC4 — FTS5 search finds a track by a word in title, artist, album or lyrics (test).
- [x] AC5 — A migration test opens schema v1 from scratch and validates it with drift's schema tools.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: database
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-020: Domain models and local database`

---

## 6. Before (filled when starting)

Recorded 2026-11-30, at commit `5ea21fd`, working tree clean.

**Dependencies:** WI-014 Done (2026-11-30); ADR-004 Accepted. No other WI In Progress.

**Files that will change and their current state**

| Path | Current state |
|---|---|
| `lib/features/library/{domain,data}/` | Does not exist. `lib/features/` holds only `README.md` ("No features yet; the first arrive with WI-020 and WI-021") |
| `lib/features/playlists/{domain,data}/` | Does not exist |
| `lib/features/history/{domain,data}/` | Does not exist |
| `lib/features/player/{domain,data}/` | Does not exist (exception, see log) |
| `lib/core/database/` | Does not exist. `lib/core/` holds only `README.md` ("Nothing here yet") |
| `test/features/`, `test/core/` | Do not exist. `test/` covers `app/` and `design/` only |
| `docs/architecture/ARCHITECTURE.md` | v1.6. §4 `features/*`: "None yet (first: WI-020, WI-021)"; §6: "Database schema (ADR-004): WI-020". `drift` 2.35.4 and `drift_dev` 2.35.3 are already pinned (WI-014) but unused: no tables, no database class |

**Baseline checks**

- `flutter analyze`: No issues found (8.9 s).
- `flutter test`: 450 tests, all passed.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Session plan from the owner: 1/4 domain models, 2/4 drift schema v1, then repositories and migration test, close-out and commit in the last session. |
| 2026-11-30 | **File-list exception (owner decision):** `EqPreset` has no home in the allowed folders (library, playlists, history, core/database); the equalizer belongs to the player (WI-024, WI-041). Owner chose `lib/features/player/{domain,data}/**`, added to §3. Placement of the other models: library = Track, Album, Artist, Genre, Folder, TagOverride, LyricsCacheEntry, RecentSearch, MediaId; playlists = Playlist, PlaylistEntry, SmartPlaylistRule, Like; history = PlayEvent; player = EqPreset. |
| 2026-11-30 | Session 1/4 done: pure Dart domain models with value equality (`==`/`hashCode`, no new package) in `lib/features/{library,playlists,history,player}/domain/`: `MediaId` (`<prefix>:<sourceId>`, `MediaSource.mediaStore` = `ms`, canonical non-negative MediaStore ids, `parse`/`tryParse`), Track (+`copyWith`), Album, Artist, Genre (keyed by tag name; `GENRE` has no row id on every API level), Folder (keyed by normalised relative path), TagOverride (+`applyTo`), LyricsCacheEntry (none / plain / synced, staleness by `dateModified`), RecentSearch, Playlist (description, cover, `isSmart`), PlaylistEntry (own id, gap-free positions), Like, SmartPlaylistRule (all / any, sealed conditions genre / year / plays / added within / liked, limit, sort), PlayEvent, EqPreset (7 bands ±12 dB, five built-ins from `gen/s_studio.js`). 43 unit tests in `test/features/**/domain/`. `dart format` clean, `flutter analyze` no issues, `flutter test` 493 passed. Unfinished by design: no database code, tables, repositories or migration test yet (AC1–AC5 open); next: session 2 — drift schema v1 |
| 2026-11-30 | Note for session 2: drift stores `DateTime` as Unix seconds by default, so the models' timestamps lose sub-second precision on a round trip; repository tests must use whole-second times or the schema must store dates as text. Decide in session 2 (a `build.yaml` option would be outside the file list → ask first). |
| 2026-11-30 | **`build.yaml` (owner approval 2026-11-30):** created in the project root with drift builder options only: `store_date_time_values_as_text: true`. Reason: drift's default stores `DateTime` as Unix seconds, so the models' timestamps would lose their milliseconds; ISO-8601 text is drift's recommendation for new databases and keeps milliseconds and the UTC/local flag. No other option in it without asking. To be recorded in ARCHITECTURE.md conventions at close. |
| 2026-11-30 | **Open question for the owner (blocks AC4, session 3):** drift only accepts an FTS5 virtual table (`CREATE VIRTUAL TABLE … USING fts5` in a `.drift` file) when the `sqlite_modules: [fts5]` builder option is set (`drift_dev` 2.35.3, `DriftOptions.effectiveModules`). That is a second `build.yaml` option, so it needs approval. Alternative without it: create the FTS5 table and its triggers with raw SQL in the migration, invisible to drift's generated code and schema checks (weaker: no typed queries, and the schema test would need to skip it). Recommended: approve the option. Schema v1 has no FTS5 table until then; it is added to v1 (not v2) because nothing is committed or shipped yet. |
| 2026-11-30 | Session 2 decisions: (1) all tables live in `lib/core/database/tables/` (not in each feature's `data/`), because playlist entries reference playlists across features and features must not import each other's `data/` (ADR-001); tables hold primitive columns only (media ids as `MediaId.value` text, durations in ms, enums by `name`, smart conditions and EQ gains as JSON text), so `core` imports no feature code and the repositories (sessions 3–4) map rows ↔ models. (2) No foreign key from track-pointing rows (overrides, lyrics, likes, entries, history) to `tracks`: a track missing from one scan must not delete the user's data; foreign keys with `ON DELETE CASCADE` only for playlist entries and rules → playlists, with `PRAGMA foreign_keys = ON` in `beforeOpen`. (3) `UNIQUE(playlist_id, position)`: SQLite checks it row by row, so the session-4 move must park shifted positions (negative) before writing the final ones. (4) Schema dumps in `test/core/database/schemas/`, generated verifier helpers in `test/core/database/generated/` (the usual root `drift_schemas/` is outside the file list); uses `drift_dev schema dump` / `schema generate`, not `make-migrations` (that one needs a `databases:` option in `build.yaml`). (5) Rule for the repositories: write every timestamp in UTC; text dates only sort correctly when they share the offset (and `toIso8601String` switches to 6 fraction digits when microseconds are set, so truncate to milliseconds). (6) `lib/core/README.md` still says "Nothing here yet" and is outside the file list: ask at close. |
| 2026-11-30 | Session 2/4 done: drift schema v1 in `lib/core/database/` (`app_database.dart` + generated `app_database.g.dart`, `tables/{library,playlist,history,player}_tables.dart`): 14 tables (tracks, albums, artists, genres, folders, tag_overrides, lyrics_cache, recent_searches, playlists, playlist_entries, smart_playlist_rules, likes, play_events, eq_presets) and 12 indices, `schemaVersion` 1, `AppDatabase.openDefault()` (app support folder, background isolate; not unit-tested, needs the device's `path_provider`); `build.yaml` (text dates); schema export `test/core/database/schemas/drift_schema_v1.json` + generated helpers; migration harness `test/core/database/migration_test.dart` (fresh v1 validated against the export and the generated code; upgrade test per older version, none yet; checked by hand that it fails when an index is removed) and `app_database_test.dart` (in-memory open with every table and index, foreign keys on, UTC and local `DateTime` with milliseconds round-trip as ISO-8601 text, cascade delete, unique entry position, track primary key). `dart format` 0 changed, `flutter analyze` no issues, `flutter test` 504 passed. Unfinished by design: no FTS5 table (owner question above), no repositories, AC1–AC4 open (AC5 harness in place); next: session 3 — Library repositories |
| 2026-11-30 | **FTS5 option (owner approval 2026-11-30):** the open question above is answered: approved. `sqlite_modules: [fts5]` added to the drift options in `build.yaml` (nothing else changed). Regenerated with `build_runner build -d` and re-dumped the schema: `app_database.g.dart` and `drift_schema_v1.json` came out byte-identical (no FTS5 table yet), migration test green. Session 4 builds the FTS5 table with this option. |
| 2026-11-30 | Session 3 decisions: (1) tag overrides are read and written through `TrackRepository` (`overrideFor` / `saveOverride` / `deleteOverride`), so `TagOverride`'s repository for AC1 is that interface; every track read (`byId`, `all`) left-joins `tag_overrides` and applies it with `TagOverride.applyTo`. (2) `save` is an upsert that writes every nullable column explicitly, so a rescan clears values that became null; a saved track keeps its override, and deleting a track keeps its override (no cascade, as decided in session 2). (3) Timestamps go through `storedDateTime` (`lib/core/database/stored_date_time.dart`: UTC, cut to whole milliseconds) and come back in UTC; durations keep whole milliseconds. (4) `all()` has no order (ordering and paging belong to WI-023). (5) Not done here: Riverpod providers for the database and repositories (first needed by WI-021 / WI-022), and applying an album-title override to the `albums` list (tag editor work, WI-046). |
| 2026-11-30 | Session 3/4 done: repository interfaces in `lib/features/library/domain/` (`TrackRepository` with tag overrides, `AlbumRepository`, `ArtistRepository`, `GenreRepository`, `FolderRepository`) and drift implementations in `lib/features/library/data/` (`Drift…Repository`, rows ↔ models, overrides applied on read); `storedDateTime` in `lib/core/database/`; `build.yaml` + `sqlite_modules: [fts5]` (owner approval). Tests: `test/features/library/data/drift_track_repository_test.dart` (track CRUD, null-clearing update, date and duration precision; AC3 override title → read returns it, all fields, `all()`, override CRUD, reset, kept across rescan and delete), `drift_collection_repositories_test.dart` (album, artist, genre, folder CRUD), `test/core/database/stored_date_time_test.dart`. `dart format` 0 changed, `flutter analyze` no issues, `flutter test` 535 passed. Unfinished by design: lyrics cache, recent searches, playlists, entries, smart rules, likes, history and EQ repositories, FTS5 table (AC1 for those models, AC2, AC4 open); next: session 4 — Playlists, user data, search table |
| 2026-11-30 | Session 4 started: WI-020 In Progress, log reads "Session 3/4 done". Scope: playlists (ordered entries), likes, history, smart rules, EQ presets, lyrics cache and recent searches repositories; FTS5 search table; FTS5 check on the Android emulator; close-out. |
| 2026-11-30 | Session 4 decisions: (1) FTS5 table `track_search` in `lib/core/database/search.drift` (included by `AppDatabase`), a regular FTS5 table (stores its own copy of the text) holding title / artist / album **with tag overrides applied** and the cached lyrics; tokenizer `unicode61 remove_diacritics 2`. (2) Kept in sync by nine triggers on `tracks`, `tag_overrides`, `lyrics_cache` (insert / update / delete) through the view `search_source`, so it holds whoever writes. (3) The FTS rowid is the track row's rowid, so triggers replace a row by key (`EXPLAIN QUERY PLAN`: FTS5 rowid lookup, no scan of the index); searches join on rowid **and** `track_id`, so a stale row never surfaces. `VACUUM` may renumber `tracks` rowids (text primary key): the app never runs it, and `TrackSearchRepository.rebuild()` repairs the index. (4) Search input is never passed raw to `MATCH`: `ftsQueryFor` quotes every word (inner quotes doubled), so `AND`, `NEAR(`, `*`, `:`, quotes are plain text; whole-word AND matching, best first by `bm25`; prefixes and ranking are WI-023's. (5) Playlist repository owns timestamps through an injected clock; every entry change sets the playlist's `updatedAt`; shifts park rows at `-2 - newPosition` (the moving entry waits at -1) because of the row-by-row unique check. Unknown playlist → `ArgumentError`, out-of-range position → `RangeError` (no drift exceptions leak). (6) Smart conditions ↔ JSON in `playlists/data/smart_condition_json.dart` (`type` tag; malformed → `FormatException`). (7) Likes, history and recent searches read newest first (their lists are time-ordered by nature); other `all()` reads have no order (WI-023). (8) `EqPresetRepository` does not seed the built-ins (WI-041). |
| 2026-11-30 | **Found and fixed during verification:** drift's schema validation (`drift_dev` 2.35.3, `isInternalElement`) skips every object whose name starts with `<virtual table>_`, treating it as an FTS5 shadow table. The view and triggers were first named `track_search_*`, so AC5's validation silently ignored them (a dropped trigger still validated). Renamed to `search_source` and `search_sync_<table>_<event>`; a migration test now drops a trigger, the view and the FTS table in turn and expects validation to fail. The naming rule is in `search.drift` and ARCHITECTURE.md §5. |
| 2026-11-30 | **FTS5 on Android (owner request):** a temporary entrypoint `lib/fts5_device_check.dart` (not committed, deleted after the run, nothing else changed) opened the real database through `AppDatabase.openDefault()` on the Pixel 8 emulator (Android 17, API 37, arm64-v8a, debug build) and ran the search through the repositories. logcat: `sqlite 3.53.4, ENABLE_FTS5=1, file /data/user/0/com.example.offbeat_music/files/offbeat.sqlite`, `search_sync triggers: 9`, PASS title "wiring", artist "quiet", album "tide", lyrics "lighthouse", accents "cafe" → Café, override "bloom" (overridden title "lanterns" → none), syntax `NEAR( "` → none; `RESULT ALL PASSED`. Run twice (before and after the rename above), same result. The database file was deleted afterwards. |
| 2026-11-30 | Session 4/4 done and WI closed. Not done here (outside the file list, owner to decide): `lib/core/README.md` still says "Nothing here yet" and `lib/features/README.md` says "No features yet" and lists `data/` as holding database tables (they live in `core/database/tables/`); logged as Proposed in BACKLOG. |

## 8. After (filled when closing)

Closed 2026-11-30.

**Files created** (all new in this WI; nothing modified or deleted outside the docs)

| Area | Files |
|---|---|
| Database (`lib/core/database/`) | `app_database.dart`, `app_database.g.dart` (generated), `search.drift`, `stored_date_time.dart`, `tables/{library,playlist,history,player}_tables.dart` |
| Library (`lib/features/library/`) | `domain/`: `media_id.dart`, `track.dart`, `album.dart`, `artist.dart`, `genre.dart`, `folder.dart`, `tag_override.dart`, `lyrics_cache_entry.dart`, `recent_search.dart`, `{track,album,artist,genre,folder,lyrics_cache,recent_search,track_search}_repository.dart`; `data/`: `drift_{track,album,artist,genre,folder,lyrics_cache,recent_search,track_search}_repository.dart` |
| Playlists (`lib/features/playlists/`) | `domain/`: `playlist.dart`, `playlist_entry.dart`, `smart_playlist_rule.dart`, `like.dart`, `{playlist,smart_playlist_rule,like}_repository.dart`; `data/`: `drift_{playlist,smart_playlist_rule,like}_repository.dart`, `smart_condition_json.dart` |
| History (`lib/features/history/`) | `domain/play_event.dart`, `domain/play_event_repository.dart`, `data/drift_play_event_repository.dart` |
| Player (`lib/features/player/`, owner exception) | `domain/eq_preset.dart`, `domain/eq_preset_repository.dart`, `data/drift_eq_preset_repository.dart` |
| Root | `build.yaml` (drift options; owner approvals 2026-11-30) |
| Tests | `test/core/database/`: `app_database_test.dart`, `migration_test.dart`, `stored_date_time_test.dart`, `schemas/drift_schema_v1.json`, `generated/schema{,_v1}.dart`; `test/features/value_equality.dart`; domain tests in `test/features/{library,playlists,history,player}/domain/` (+ `library/domain/fixtures.dart`); repository tests `test/features/library/data/drift_{track,collection_repositories,lyrics_and_recent_searches,track_search_repository}…_test.dart`, `test/features/playlists/data/drift_{playlist,smart_playlist_rule,like}_repository_test.dart`, `test/features/history/data/drift_play_event_repository_test.dart`, `test/features/player/data/drift_eq_preset_repository_test.dart` |
| Docs | this file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.7) + snapshot `docs/architecture/history/ARCH-009-2026-11-30.md` |

**Summary:** pure Dart domain models (session 1); drift schema v1 with 14 tables, 12 indices, the FTS5 search table, its view and nine sync triggers (sessions 2 and 4); a repository interface per model in `domain/` and a drift implementation in `data/` that returns domain models only (sessions 3 and 4); migration test harness on drift's schema tools (session 2, extended in session 4). Decisions are in the execution log.

**Acceptance criteria — evidence**

| AC | Result | Evidence |
|---|---|---|
| AC1 — every model has a table and a repository with CRUD tests | Met | Track + TagOverride (`TrackRepository`, `drift_track_repository_test.dart`, 16 tests); Album, Artist, Genre, Folder (`drift_collection_repositories_test.dart`, 12); LyricsCacheEntry, RecentSearch (`drift_lyrics_and_recent_searches_test.dart`, 8); Playlist + PlaylistEntry (`drift_playlist_repository_test.dart`, 14); SmartPlaylistRule (`drift_smart_playlist_rule_repository_test.dart`, 8, incl. JSON round trip and malformed input); Like (`drift_like_repository_test.dart`, 4); PlayEvent (`drift_play_event_repository_test.dart`, 4); EqPreset (`drift_eq_preset_repository_test.dart`, 4). Each covers create, read, update (incl. values that become null where nullable) and delete (incl. the "did not exist" result). `MediaId` is a value type inside those rows, not a stored entity |
| AC2 — playlist entries keep their order through insert, move, delete | Met | `drift_playlist_repository_test.dart` group "entries (AC1, AC2)": append, insert at start / middle / end, move down / up / to both ends / in place, remove first / middle / last, a mixed sequence checked after every step, positions always 0…n-1, ids and added times kept through moves, another playlist untouched, range and missing-playlist errors |
| AC3 — tag overrides applied on read | Met | `drift_track_repository_test.dart` (session 3): override title → `byId` and `all()` return the override; all fields; kept across rescan and delete; reset. The search index also uses the overridden tags (`drift_track_search_repository_test.dart` "the index follows a tag override") |
| AC4 — FTS5 search finds a track by a word in title, artist, album or lyrics | Met | `drift_track_search_repository_test.dart` (18 tests): one test per field ("wiring" title, "solanke"/"quiet" artist, "tide"/"harbour" album, "lighthouse"/"grey" lyrics); case and accents ignored; every word needed; the index follows overrides, rescans, lyrics added / changed / removed, deleted and returning tracks; FTS5 syntax in the input never throws; `rebuild`; a stale row never surfaces. **On Android:** emulator run in the log above, bundled SQLite 3.53.4 with `ENABLE_FTS5=1`, all eight checks passed |
| AC5 — a migration test opens schema v1 from scratch and validates it with drift's schema tools | Met | `migration_test.dart`: v1 has an exported schema; a fresh database passes `SchemaVerifier.migrateAndValidate` against `schemas/drift_schema_v1.json` and `validateDatabaseSchema()`; dropping a search trigger, the view or the FTS table each makes validation fail (covers the prefix gap found in session 4); an upgrade test per older version is generated as versions are added (none yet). `app_database_test.dart` lists every table, view, trigger and index |
| iOS criteria / steps | N/A (ADR-009) | — |

**Verification (2026-11-30, at close)**

- `dart format .` → 4 files reformatted (all new in this session); then `dart format --set-exit-if-changed .` → exit 0.
- `flutter analyze` → "No issues found!" (9.2 s).
- `flutter test` → **596 passed**, run twice (`00:35 +596` and `00:27 +596: All tests passed!`). Baseline at WI start: 450; after session 3: 535. One earlier full run, made while the Android emulator was still running, failed only `test/design/accent/accent_engine_test.dart` "a 3000 × 3000 artwork never blocks the UI isolate for a frame" (WI-016's wall-clock timing check, no code shared with this WI); it passed 3 of 3 runs alone and in both full runs once the emulator was stopped.
- Screenshots: the WI-020 prompt asks for none (no UI). The emulator check's screen is not kept in the repo; its logcat output is quoted in the execution log.
