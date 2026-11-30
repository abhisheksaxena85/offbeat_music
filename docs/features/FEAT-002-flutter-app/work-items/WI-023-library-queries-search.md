# WI-023 — Library queries and search

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Done |
| Depends on | WI-022 |
| Prompt | `../prompts/WI-023.prompt.md` |
| Related ADR | ADR-004 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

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

- [x] AC1 — Each listing provider is tested with a seeded database of at least 200 tracks. (Session 1: 240 tracks, `test/features/library/data/library_providers_test.dart` and the drift query tests.)
- [x] AC2 — Search returns a top result and grouped results; a lyric match returns the line that matched (test). (Session 2: `test/features/search/domain/library_search_test.dart`, `search_text_test.dart`, `test/features/search/data/search_providers_test.dart`.)
- [x] AC3 — Search for 10 000 tracks returns in under 50 ms on a desktop test run (benchmark test, number in "After"). (Session 3: broadest query 31.9 ms median; see "After".)
- [x] AC4 — Recent searches keep order, dedupe and cap at 10 (test). (Session 3: `test/features/search/domain/recent_searches_test.dart`.)

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-023: Library queries and search`

---

## 6. Before (filled when starting)

Recorded 2026-11-30, session 1, at commit `6ee251c` (WI-022), clean tree.

**Checks at start:** `dart format --set-exit-if-changed .` → 190 files, 0 changed. `flutter analyze` → "No issues found!". `flutter test` → 772 tests, all passed (emulator closed).

**Files that will change and what they do now:**

| Path | Now |
|---|---|
| `lib/features/library/domain/**` | Models (`Track`, `Album`, `Artist`, `Genre`, `Folder`, `RecentSearch`, …) and one CRUD repository interface each (`save`, `byId`, `all` "in no particular order", `delete`); no sorted listing, no per-album / per-artist / per-genre / per-folder query, no pins |
| `lib/features/library/data/**` | `Drift…Repository` per model (CRUD), `DriftTrackSearchRepository` (FTS5 ids by bm25, every word quoted), `DriftRecentSearchRepository`; `source/` scanner (WI-022). No Riverpod provider |
| `lib/features/search/{domain,data}/**` | Do not exist |
| `test/features/library/**` | Model and CRUD repository tests (WI-020), scanner tests (WI-022); no listing tests, no seeded large library |
| `test/features/search/**` | Does not exist |
| `lib/core/database/tables/library_tables.dart`, `app_database.dart` (+ `.g.dart`) | Schema v2, 15 tables; no pins table (owner decision below adds one: v3) |
| `lib/core/database/database_provider.dart` (+ `.g.dart`) | Does not exist: no provider exposes the database (owner decision below) |
| `test/core/database/{migration_test.dart, app_database_test.dart, schemas/, generated/}` | Migration harness v1 → v2, schema dumps v1 and v2; `app_database_test.dart` asserts version 2 and the table list |
| `lib/features/library/README.md`, `lib/core/README.md`, `lib/features/search/README.md` | Folder READMEs (standing rule: kept current when code is added) |
| `ios/**` | N/A (ADR-009): not touched |

**Owner decisions carried in (2026-11-30):** pins in a new drift table (schema v3); `appDatabaseProvider` in `lib/core/database/`. See the execution log.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started (session 1 of 3: listings and sorting). No other WI In Progress; WI-022 Done. iOS steps and criteria are N/A under ADR-009; `ios/` is not touched |
| 2026-11-30 | Owner decisions (asked at the start of session 1, both outside the file list): **(1) Pins are stored in a new drift table** `pins` (schema v2 → v3, migration step, schema dump and verifier helpers regenerated, `migration_test.dart` and `app_database_test.dart` updated). **(2) `appDatabaseProvider` lives in `lib/core/database/database_provider.dart`** (+ `.g.dart`); it throws unless overridden (tests: in-memory database; WI-026: `AppDatabase.openDefault()`). Files allowed to change extended accordingly: `lib/core/database/{tables/library_tables.dart, app_database.dart, app_database.g.dart, database_provider.dart, database_provider.g.dart}`, `test/core/database/{migration_test.dart, app_database_test.dart, schemas/drift_schema_v3.json, generated/**}` |
| 2026-11-30 | Note carried from WI-022: folder paths start with the storage volume (`external_primary/Music/A`, `0b11-1d24/Music/A`). The folder tree starts at the volumes: one root per volume with a readable name (internal storage, or "SD card" for a removable volume, numbered if there are several), never the raw volume id; tested with two volumes holding the same relative path |
| 2026-11-30 | Session 1 design decisions. **(1) Sorts** (`LibrarySort`, `LibraryList.sorts`; Studio's sort button has no drawn menu, so these follow the WI's four words): *recent* = last played first, then never-played items newest added first (so a library with no plays reads as "date added"); for playlists, last changed (`updatedAt`), because a play does not record its playlist. *A–Z* by title / name. *artist* (songs and albums only; refused with `ArgumentError` for artists and playlists) = artist, album, disc, track number, title. *date added* = newest first (album / artist: its newest track; playlist: creation). Every order ends with the id. Default for every list: recent (Simple mode has no sort control). **(2) Text order in Dart, not SQL:** `COLLATE NOCASE` folds ASCII only ("Élan" would sort after "Zed"); `sortKeyOf` lower-cases and folds Latin-1 / Latin Extended-A accents; other scripts compare as written. **(3) Lists are streams** (drift `watch` over every table they read: tracks, overrides, play events, …), so screens refresh while a scan fills the library or after a play, like, rename or tag edit. **(4) "Popular"** (artist, genre) = most counted plays, then last played, then title; never-played tracks fill the rest A–Z. Artist albums = albums with a track by the artist (as `Artist.albumCount` counts them), newest year first. **(5) Folder tree:** one root per volume; `StorageVolume` gives the kind (internal = `external_primary`, removable otherwise) and a number only when there are two or more removable volumes (in id order). The domain carries no display text (strings belong in `app_en.arb`, outside this WI): the Folders screen (WI-045) turns kind + number into "Internal storage" / "SD card" / "SD card 2". "Below a folder" is a path range (`>= 'P/' AND < 'P0'`), so `Music/Demos 2` and `Music/Demos%` are not counted inside `Music/Demos` (tested). **(6) Pins:** table `pins` (kind, target id, pinned at; key kind + target), oldest first; pinning again keeps the place; pins whose target is gone stay stored but are not listed; Liked songs counts liked tracks in the library. No cap and no reordering (none drawn). **(7) Shared mapping:** track / override row mapping moved from `DriftTrackRepository` to `data/track_rows.dart`; `albumFromRow`, `artistFromRow`, `genreFromRow` made public; the scanner's `primaryVolume` now refers to `StorageVolume.internalId`. The playlist row → `Playlist` mapping is repeated in `drift_library_listings.dart` (`playlistSummaryFromRow`) because features never import each other's `data/` (ADR-001). |
| 2026-11-30 | Session 1 left for later by design: smart playlists list with no track count (`PlaylistSummary.trackCount` null) until WI-047 evaluates rules; the albums list does not apply album-title tag overrides (existing gap, WI-046); `ARCHITECTURE.md` (schema v3, `appDatabaseProvider`, the new library queries and providers) and the CHANGELOG are updated at close (session 3), snapshot first. Search (`lib/features/search/`) is sessions 2–3 |
| 2026-11-30 | Session 1/3 done: schema v3 (`pins` + migration, schema dump, migration and database tests), `appDatabaseProvider` (core), `LibrarySort` / `LibraryList` with accent-folding A–Z, `LibraryListings` (songs, albums, artists, playlists in every offered order; genres; recently added), `CollectionQueries` (album, artist albums + popular by play count + tracks, genre tracks / popular / new albums / artists), `FolderTree` (volume roots with typed readable names, tested with `Music/Demos` on two volumes and with three volumes), `PinRepository` + `PinnedItem`, all as drift-watched streams with Riverpod providers (`library_providers.dart`); tests on a seeded library of 240 tracks (every provider through a `ProviderContainer`), AC1 met. `dart format` 217 files 0 changed, `flutter analyze` no issues, `flutter test` 863 passed (772 before; emulator closed); next: session 2 — Search ranking and lyric matches |
| 2026-11-30 | Session 2 started (search ranking and lyric matches; WI-023 still In Progress, log ended "Session 1/3 done"). Scope this session: AC2 (top result, grouped results, lyric match with the matching line). Recent searches (AC4) and the 10 000-track benchmark (AC3) are left for session 3 |
| 2026-11-30 | Session 2 design decisions. **(1) Matching:** words are runs of letters, digits and marks (as FTS5 `unicode61` keeps them), compared by `sortKeyOf`; each word matches the start of a word ("tide" finds "Low Tide", not "Riptide"), every word must match, punctuation between words does not matter. Typed words go to FTS5 as quoted prefixes (`"low"* "ti"*`, FTS5 syntax stays text); ranking folds them in Dart. **(2) Tiers** (`MatchTier`, on the item's own name): exact > prefix (last word may be cut short while typing) > contains (the words together later in the name) > all words in any order > other (a song found only by its artist or album). Groups: songs by tier, plays, title; albums by tier, title; artists by tier, tracks in the library, name; playlists by tier, name. Albums match by title only (not by their artist). **(3) Top result rule** (no document defined one; owner may revise): the best tier among the first song, album, artist and playlist whose name matches; on an equal tier artist > album > playlist > song (the artboard's "low tide" opens the album, not its title track); no top result when no name matches (a lyrics-only search); the top result is not repeated in its group. **(4) Lyric matches:** the line holding the words together (highlight: one range), else the first line holding every word (one range per word); LRC time / metadata tags and enhanced-LRC word times are removed before matching, so a match in time tags only, or words spread over lines, is no lyric match; phrase lines first, then FTS5 rank; a song already found by title, artist or album is not repeated under lyrics. **(5) Structure:** `SearchIndex` (library domain, `DriftSearchIndex` in library data) reads candidates; `LibrarySearch` and the result types are pure Dart in `lib/features/search/domain/`; `search/data/search_providers.dart` composes them through `searchIndexProvider`, so `search` imports no other feature's data code beyond its providers. `TextOrder` moved to `library/domain/library_sort.dart` (pure; search ranks with it). The WI-020 `TrackSearchRepository` (whole words, ids only) is left as it is; its `rebuild()` still repairs the index |
| 2026-11-30 | Session 2 finding for session 3 (AC3): a rough timing on 10 000 tracks with 2 000 lyric texts (temporary test, deleted) gave 9–28 ms for typical queries ("low tide" 20, "salt" 28, "harbour" 24) but **66 ms for the one-letter query "s"**, which matches nearly every song (every candidate is read with its play count and ranked). Session 3 must bring broad queries under 50 ms in the benchmark (e.g. rank title matches in SQL before reading the rest, or read play counts only for kept songs) |
| 2026-11-30 | Session 2/3 done: search ranking (`MatchTier`: exact > prefix > contains > all words > artist / album only), top result rule (best tier; artist > album > playlist > song on a tie; none for lyrics-only), grouping by type (songs, albums, artists, playlists, lyrics) with limits, lyric matches returning the matching line with highlight ranges (LRC tags removed, words on one line required), FTS5 prefix candidates (`SearchIndex` / `DriftSearchIndex`), `LibrarySearch`, `searchIndexProvider`, `librarySearchProvider`, `searchResultsProvider`; tests on the seeded library plus search samples after the Results artboard, AC2 met. `dart format` 229 files 0 changed, `flutter analyze` no issues, `flutter test` 907 passed (863 before; emulator closed); next: session 3 — recent searches (AC4), 10 000-track search benchmark (AC3), close-out (After, ARCHITECTURE v1.10 with snapshot, CHANGELOG, commit) |
| 2026-11-30 | Session 3 started (log ended "Session 2/3 done"): recent searches (AC4), the 10 000-track benchmark (AC3), close-out |
| 2026-11-30 | Session 3, AC3 work (finding from session 2: one-letter queries took 66 ms). Profiled on 10 000 tracks: the song candidate read (11 ms for 5 176 rows) and title matching (10 ms, the Unicode regex) dominated. Changes: `SearchIndex.songs` split into `songsByTitle` and `songsByArtistOrAlbum` (songs found only by artist or album always rank below title matches, so they are read only when titles leave fewer than limit + 1); `SongCandidate` carries the title and plays only; `matchName` gives tier and sort key in one pass and the sort compares precomputed keys without allocating; `sortKeyOf` returns ASCII text lower-cased without per-character folding; `tokensOf` is a hand-written scanner (ASCII checked directly, the Unicode class test only for other characters). Tried and reverted: counting plays in one grouped subquery (slower: 34 vs 31 ms). Behaviour unchanged (the ranking tests passed before and after); A–Z ties inside one tier now compare the name's words without punctuation |
| 2026-11-30 | Session 3, AC4 design: the rules live in `RecentSearches` (search domain) over the WI-020 `RecentSearchRepository`, which gained `watchAll()`, `replace(search, removing:)` (one transaction) and `deleteAll()`. Newest first; a repeated query moves to the top; queries equal after `SearchQuery` keys (case, accents, punctuation, spacing) are one entry and the latest spelling is kept; spaces are trimmed and collapsed; text without words is not recorded; at most 10 stored and shown. Records made at the same moment can store one or two more for a moment; the list shows 10 and the next record trims (tested) |
| 2026-11-30 | Closed. Session 3/3 done: recent searches (AC4), search benchmark (AC3: broadest query 31.9 ms median of 7 on 10 000 tracks), close-out (ARCHITECTURE v1.10, snapshot `ARCH-012`; CHANGELOG; "After"; BACKLOG Done; BACKLOG's next ARCH id corrected from ARCH-009 to ARCH-013). Commit `WI-023: Library queries and search` |

## 8. After (filled when closing)

Closed 2026-11-30 after three sessions (session 1: listings and sorting; session 2: search ranking and lyric matches; session 3: recent searches, benchmark, close-out).

**Files created**

| Path | What |
|---|---|
| `lib/core/database/database_provider.dart` (+ `.g.dart`) | `appDatabaseProvider` (owner decision 2026-11-30) |
| `lib/features/library/domain/library_sort.dart` | `LibrarySort`, `LibraryList` (orders per list), `sortKeyOf`, `compareText`, `TextOrder` |
| `lib/features/library/domain/library_listings.dart`, `collection_queries.dart`, `folder_tree.dart`, `pin.dart`, `pin_repository.dart`, `playlist_summary.dart`, `search_index.dart` | Query interfaces and their value types |
| `lib/features/library/data/drift_library_listings.dart`, `drift_collection_queries.dart`, `drift_folder_tree.dart`, `drift_pin_repository.dart`, `drift_search_index.dart`, `library_query_support.dart`, `track_rows.dart` | drift implementations and shared SQL / mapping |
| `lib/features/library/data/library_providers.dart` (+ `.g.dart`) | Services and one provider per list (incl. `searchIndexProvider`, `recentSearchRepositoryProvider`) |
| `lib/features/search/domain/search_text.dart`, `search_results.dart`, `library_search.dart`, `recent_searches.dart` | Matching, results, ranking with the top result rule, recent searches |
| `lib/features/search/data/search_providers.dart` (+ `.g.dart`) | `librarySearchProvider`, `searchResultsProvider`, `recentSearchesProvider`, `recentSearchListProvider` |
| `test/core/database/schemas/drift_schema_v3.json`, `test/core/database/generated/schema_v3.dart` | Schema dump v3 and verifier helper (generated) |
| `test/features/library/data/` `seeded_library.dart`, `drift_library_listings_test.dart`, `drift_collection_queries_test.dart`, `drift_folder_tree_test.dart`, `drift_pin_repository_test.dart`, `drift_search_index_test.dart`, `drift_recent_search_repository_test.dart`, `library_providers_test.dart` | Seeded library (240 tracks) and the data tests |
| `test/features/library/domain/library_sort_test.dart`, `folder_tree_test.dart`, `pin_test.dart` | Domain tests |
| `test/features/search/search_samples.dart`, `search_benchmark_test.dart`, `domain/search_text_test.dart`, `domain/library_search_test.dart`, `domain/recent_searches_test.dart`, `data/search_providers_test.dart` | Search tests and the AC3 benchmark |
| `docs/architecture/history/ARCH-012-2026-11-30.md` | Snapshot of ARCHITECTURE v1.9 |

**Files modified**

| Path | Change |
|---|---|
| `lib/core/database/tables/library_tables.dart`, `app_database.dart` (+ `.g.dart`) | `pins` table; schema v3 with migration step (owner decision) |
| `test/core/database/migration_test.dart`, `app_database_test.dart`, `generated/schema.dart` | v3, upgrade v2 → v3 test, table list (owner decision) |
| `lib/features/library/data/drift_track_repository.dart` | Row mapping moved to `track_rows.dart` |
| `lib/features/library/data/drift_album_repository.dart`, `drift_artist_repository.dart`, `drift_genre_repository.dart` | Row mappers made public (`albumFromRow`, …) |
| `lib/features/library/domain/recent_search_repository.dart`, `data/drift_recent_search_repository.dart` | `watchAll`, `replace`, `deleteAll` |
| `lib/features/library/data/source/media_store_music_source.dart` | `primaryVolume` = `StorageVolume.internalId` (one constant) |
| `lib/features/library/data/source/library_rows.dart` | Comment: where read mapping lives |
| `lib/core/README.md`, `lib/features/README.md` | Folder READMEs (standing rule) |
| `docs/architecture/ARCHITECTURE.md` | v1.10 |
| `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md`, this file | Close-out |

**Files deleted:** none. **Files outside the original list:** the `core/database` and `test/core/database` files above, approved by the owner on 2026-11-30 (execution log); READMEs under the standing rule; generated files. `ios/` not touched.

**Summary.** The library, detail and search screens now have everything they list, as providers: sorted Library lists, recently added, album / artist / genre queries (popular by play count), the folder tree by storage volume, pins, a ranked search with a top result, grouped results and lyric lines, and recent searches. No screen uses them yet (WI-030 onwards).

**Acceptance criteria**

| AC | Evidence |
|---|---|
| AC1 | Seeded library of 240 tracks (`seeded_library.dart`); `library_providers_test.dart` reads every listing provider (songs / albums / artists / playlists in every offered order, genres, recently added, album, artist, genre, folders, pins) through a `ProviderContainer`; order details in the drift query tests |
| AC2 | `library_search_test.dart`: "low tide" (Results artboard) gives the album as top result, the title track first among songs, and "In the lyrics" with the line "Low tide radio, play it slow" (highlight "Low tide"), the spread line second, words on two lines left out; the top result rule cases; `search_text_test.dart` for the line rules |
| AC3 | `search_benchmark_test.dart`, 10 000 tracks, 2 000 lyrics, 5 000 plays; median of 7 after a warm-up, in the full `flutter test` run: "s" 31.9 ms, "a" 14.4, "tide" 13.4, "low tide" 3.9, "salt harbour" 17.7, "café" 14.7, "radio midnight paper" 17.0, "quiet hours small loose" 16.8 ms (all under 50 ms) |
| AC4 | `recent_searches_test.dart`: order and move-to-top, dedupe ignoring case / accents / punctuation / spacing, 12 records keep the 10 newest (stored and shown), repeat at the cap drops nothing, concurrent records, remove one, clear |
| iOS | N/A (ADR-009) |

**Verification (session 3, emulator closed):** `dart format --set-exit-if-changed .` → 233 files, 0 changed. `flutter analyze` → "No issues found!". `flutter test` → 922 tests, all passed (772 before WI-023). The WI-016 timing test passed in every run.

**Left for later:** smart playlist track counts (WI-047); album-title overrides in the albums list (WI-046); display names of storage volumes (WI-045); the top result rule may be revised by the owner; search results are read once per query (not watched).
