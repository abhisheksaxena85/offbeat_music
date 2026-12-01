# WI-055 — Record where each play started (album, playlist, Liked songs)

> **Android only (ADR-009).** No iOS step; `ios/` is not touched.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done |
| Depends on | WI-030, WI-033 |
| Related | BACKLOG "Proposed / parked" row of 2026-12-01 (from WI-030): taken into this WI |
| Prompt | `../prompts/WI-055.prompt.md` |
| Related ADR | ADR-005 (local data); ADR-004 (drift migrations) |
| Created | 2026-12-01 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Every counted play records where its queue was started from (an album, an artist, a playlist, Liked songs, or other), the queue keeps that source across a kill and relaunch, and Home's "Jump back in" lists the albums, playlists and Liked songs people actually started, falling back to WI-030's album-from-plays rule for plays that record no source (history from before this WI). The screens built next (WI-034 album and artist, WI-035 playlists) can pass their source from day one.

## 2. Scope

**In scope**
- Schema v5 (drift, ADR-004): nullable `source_kind` / `source_id` on `play_events` (old rows keep null = "other") and on `playback_sessions` (the queue's source); migration v4 → v5, schema dump, generated verifier helpers, migration test with real v4 data.
- `PlaySource` (history domain): album (`MediaId`), artist (`MediaId`), playlist (app playlist id), Liked songs, other; stored as kind + id text, "other" stored as null.
- The queue's source: owned by `OffbeatAudioHandler` (`queueSource`), set by every queue replacement (`setQueue(…, source:)`, default other), unchanged by shuffle, repeat, play next, add to queue, moves, removals, Clear and stall rebuilds. `QueueControls.playTracks(…, source:)` (default other); saved queues play as other.
- The session (WI-025): `PlaybackSession.source`, written by `PlaybackSessionKeeper` (a new source is a full write), restored by `PlaybackSessionRestorer`.
- `PlayHistoryRecorder` writes the source of the queue the play started in with each counted play; the 30 s / 50 % rule is unchanged. `PlayEvent.source`; `PlayEventRepository.record(…, source:)`; `update` keeps the source.
- `LibraryListings.recentSources`: sourced plays, newest first, one entry per source, leaving out deleted playlists and albums / artists no longer in the library. `recentlyPlayedAlbums` / `likedSongsLastPlayed` (WI-030's rule) count only plays with no source.
- Home's shared controller: "Jump back in" = recent sources (albums, playlists, Liked songs) merged with WI-030's rule over unsourced plays (one tile per album / playlist / Liked songs, newest first); a playlist tile (`HomePlaylistTile`) in both modes opening the playlist route.
- Existing queue starts pass their source: Home's "Recently played" rows (other), the Library's Songs list (other), Search's song rows (other) and top result (song: other; album: the album; artist: the artist), saved queues (other).

**Out of scope**
- The album, artist, playlist and Liked songs screens themselves and their play buttons (WI-034, WI-035).
- An artist tile in "Jump back in" (no design for one): artist-sourced plays are listed by `recentSources` but not shown on Home.
- History (S-26) and stats (S-62) showing the source.
- Any change under `lib/app/`.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| `lib/core/database/**` (tables, `app_database.dart` + `.g.dart`) | Modify |
| `test/core/database/**` (migration test, `schemas/drift_schema_v5.json`, `generated/schema*.dart`) | New / Modify |
| `lib/features/history/**` and `test/features/history/**` (**owner decision 2026-12-01, session start**) | New / Modify |
| `lib/features/player/**` and `test/features/player/**` | New / Modify |
| `lib/features/library/**` and `test/features/library/**` | New / Modify |
| `lib/features/home/**` and `test/features/home/**` | New / Modify |
| `lib/features/search/**` and `test/features/search/**` | New / Modify |
| READMEs of folders with code changed (standing rule) | Modify |
| This WI file, its prompt, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ snapshot `ARCH-035`) | New / Modify |

## 4. Acceptance criteria

- [x] AC1 — Migration v4 → v5 tested with data (real v4 rows in `play_events` and `playback_sessions` survive with a null source); a fresh v5 database matches its exported schema and works.
- [x] AC2 — Tests: a play started from a playlist appears as that playlist in "Jump back in"; from Liked songs as Liked songs; from an album as the album; old history (no source) still fills "Jump back in" as before; a deleted playlist disappears from it.
- [x] AC3 — A restored session keeps its source (kill-and-relaunch test on a database file, as WI-025's).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic (WI-030 tests whose expectation changes are named in §8)
- [x] ARCHITECTURE.md updated (snapshot first), CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-055: Record where each play started`

---

## 6. Before (filled when starting)

Started 2026-12-01. No WI or BUG In Progress (BACKLOG "Currently in progress": none); WI-033 Done (2026-12-01), WI-030 Done. ADR-005 Accepted. Android only (ADR-009).

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/core/database/app_database.dart` (+ `.g.dart`), `tables/history_tables.dart`, `tables/player_tables.dart` | Schema v4. `play_events`: id, track_id, played_at, listened_ms; no source. `playback_sessions` (one row): track ids, play order, current index, position, shuffle, repeat, saved_at; no source |
| `test/core/database/migration_test.dart`, `schemas/`, `generated/` | Dumps v1–v4; the current version is asserted to be 4; v3 → v4 tested with data |
| `lib/features/history/domain/play_event.dart`, `play_event_repository.dart`, `data/drift_play_event_repository.dart` | `PlayEvent(id, trackId, playedAt, listened)`; `record(trackId, playedAt, listened)`; `update` writes track, time and listened |
| `lib/features/player/data/offbeat_audio_handler.dart` | `setQueue(items, startIndex, startPosition, playOrder)`; the queue has no notion of where it came from |
| `lib/features/player/data/queue_controls.dart` | `playTracks(tracks, {startIndex})`; `playSavedQueue` plays through it |
| `lib/features/player/domain/playback_session.dart`, `data/drift_playback_session_repository.dart`, `data/playback_session_keeper.dart` | Session = queue ids, play order, current index, position, shuffle, repeat, saved at; the keeper writes the whole session when the queue, the shuffled order, shuffle or repeat change; the restorer rebuilds the queue paused |
| `lib/features/player/data/play_history_recorder.dart` | Records a counted play (30 s or half the track) with track, start time and heard time |
| `lib/features/library/domain/library_listings.dart`, `data/drift_library_listings.dart`, `data/library_providers.dart` (+ `.g.dart`) | "Jump back in" inputs: `recentlyPlayedAlbums` (every play counts toward its track's album), `likedSongsLastPlayed` (last play of a liked track); nothing about sources |
| `lib/features/library/presentation/shared/library_controller.dart` | `playSongs` (Songs list) → `playTracks` without a source. Album / artist / playlist rows only open their screens (no queue start) |
| `lib/features/home/presentation/shared/home_content.dart`, `home_controller.dart`, `home_tiles.dart`, `simple/simple_home_page.dart`, `studio/studio_home_page.dart` | `HomeTile` = album or Liked songs; `jumpBackInTiles(albums, likedLastPlayed)`; `playRecentlyPlayed` → `playTracks` without a source |
| `lib/features/search/presentation/shared/search_screen_controller.dart` | `playSongs` and `playTop` (song / album tracks / artist tracks) → `playTracks` without a source |

`grep -rn "playTracks(" lib`: `home_controller.dart` (2), `library_controller.dart` (2), `search_screen_controller.dart` (3), `queue_controls.dart` (definition, and `playSavedQueue`).

**Current results**

- `flutter analyze`: No issues found.
- `flutter test`: 1825 tests, all passed (emulator closed).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Start. **Owner decision (session start):** `PlayHistoryRecorder` writes through `PlayEventRepository` in `lib/features/history/`, outside the prompt's files; asked, answer "Allow history": `lib/features/history/**` and `test/features/history/**` added (§3), `PlaySource` lives in `history/domain/`. |
| 2026-12-01 | **Design choices (recommended, taken; none changes the architecture's module list, so no ADR):** (1) the queue's source is owned by `OffbeatAudioHandler` (`queueSource`), set inside the queue replacement just before the new `queue` is published, so every path that replaces the queue (screens, the session restore, the media session's `updateQueue`) sets it and the keeper and recorder see it with the new queue; `updateQueue` and play next / add into an empty queue start a queue from other. (2) "Other" is stored as null, the same as rows from before v5 (the prompt: null means other); anything unreadable reads as other. (3) The session gets the source too (`playback_sessions.source_kind` / `source_id`, same v5 step; from v3 or older the v4 step already creates the table with them). (4) The recorder takes the source when a play starts, so a play under way when a new queue comes keeps its old one. (5) `recentSources` lists artists too (the prompt's "one entry per source"); Home leaves them out (no artist tile), so an artist play shows on Home only through "Recently played". (6) WI-030's two queries (`recentlyPlayedAlbums`, `likedSongsLastPlayed`) now count only plays with no source, so a play from a playlist does not also bring back its track's album or "Liked songs". (7) Tiles merge to one per album / playlist / Liked songs at the newest play; on a tie album, then playlist, then Liked songs (WI-030 put the album before Liked songs). (8) A playlist tile has no cover yet (the tile's placeholder), as the Library's playlist rows (WI-033); the views' `onOpenPlaylist` is optional, so S-06's previews in `lib/app/first_run/` need no change. |
| 2026-12-01 | **Test-harness changes outside WI-055's own tests:** the per-step data tests of `migration_test.dart` (v1→2, v2→3, v3→4) validated against their step's version while the database migrates to the current one; drift's verifier ignores tables a later version adds but not columns, so with v5's new columns they failed. They now validate against `db.schemaVersion` (comment and ARCHITECTURE §5 updated). `app_database_test.dart` asserts v5. `drift_queue_storage_test.dart`'s session fixture now carries a playlist source (the round trip and `savePlace` now also check it). `RecordingHistory` in `play_history_recorder_test.dart` takes the new `source` parameter. `search_screen_controller.g.dart` was stale since WI-032 (its doc comment); `build_runner` brought it up to date. **WI-030 tests:** no expectation changed: the seed's plays record no source, so "old history" gives the same tiles (the 15 controller, 11 pure and 22 page tests pass untouched). Mutation checks: 12 of 12 caught (§8). `dart format` 0 changed; `flutter analyze` no issues; `flutter test` 1871 passed (emulator closed). |

## 8. After (filled when closing)

Closed 2026-12-01 (one session).

**Files created**
- `lib/features/history/domain/play_source.dart` (`PlaySource`, `PlaySourceKind`)
- `test/core/database/schemas/drift_schema_v5.json`, `test/core/database/generated/schema_v5.dart` (drift_dev)
- `test/features/history/domain/play_source_test.dart` (4)
- `docs/architecture/history/ARCH-035-2026-12-01.md`; this file and `../prompts/WI-055.prompt.md`

**Files modified**
- Database: `lib/core/database/app_database.dart` (v5 + migration step; `.g.dart`), `tables/history_tables.dart`, `tables/player_tables.dart`, `lib/core/README.md` (was still at v3)
- History: `domain/play_event.dart` (`source`), `domain/play_event_repository.dart` (`record(…, source:)`), `data/drift_play_event_repository.dart`
- Player: `data/offbeat_audio_handler.dart` (`queueSource`, `setQueue(source:)`), `data/queue_controls.dart` (`playTracks(source:)`, saved queues as other), `domain/playback_session.dart` (`source`), `data/drift_playback_session_repository.dart`, `data/playback_session_keeper.dart` (keeper writes it, restorer restores it), `data/play_history_recorder.dart`
- Library: `domain/library_listings.dart` (`recentSources`, `RecentSource` and its four kinds; docs of the two WI-030 queries), `data/drift_library_listings.dart`, `data/library_providers.dart` (+ `.g.dart`: `recentSourcesProvider`), `presentation/shared/library_controller.dart` (+ `.g.dart`), `README.md`
- Home: `presentation/shared/home_content.dart` (`HomePlaylistTile`, `jumpBackInTiles(…, sources:)`), `home_controller.dart` (+ `.g.dart`), `home_tiles.dart`, `simple/simple_home_page.dart`, `studio/studio_home_page.dart`, `README.md`
- Search: `presentation/shared/search_screen_controller.dart` (+ `.g.dart`), `README.md`; `lib/features/README.md`
- Tests: `test/core/database/migration_test.dart` (+3: two written, plus the loop's new "upgrade from v4 to v5"; step tests validate against the current version), `app_database_test.dart`, `generated/schema.dart`; `test/features/history/data/drift_play_event_repository_test.dart` (+3); `test/features/player/data/play_history_recorder_test.dart` (+5), `offbeat_audio_handler_queue_test.dart` (+4), `playback_session_test.dart` (+3), `drift_queue_storage_test.dart` (+2, fixture with a source); `test/features/library/data/drift_library_listings_test.dart` (+6); `test/features/home/presentation/shared/home_content_test.dart` (+5), `home_controller_test.dart` (+8), `simple/simple_home_page_test.dart` (+1), `studio/studio_home_page_test.dart` (+1); `test/features/library/presentation/simple/simple_library_test.dart` (one test checks the source), `test/features/search/presentation/simple/simple_search_test.dart` (+1, one test checks the source)
- Docs: `docs/architecture/ARCHITECTURE.md` (v1.33), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md`

**Files deleted:** none.

**Summary.** Each counted play now records where its queue was started from (album, artist, app playlist, Liked songs, or other), in a nullable source on `play_events` (schema v5; older plays and "other" are null). The audio handler owns the queue's source: every new queue sets it, edits, shuffle and repeat keep it, the session saves and restores it, and the recorder writes it with each play. `LibraryListings.recentSources` lists what was started last; Home's "Jump back in" (both modes) shows those albums, playlists and Liked songs, merged with WI-030's album-from-plays rule for plays with no source. Today's queue starts pass their source: Home's "Recently played", the Library's Songs list and Search's song rows are other; Search's top result plays an album or artist as that source. The album, artist, playlist and Liked songs screens (WI-034, WI-035) pass theirs with `playTracks(source:)`.

**Verification**
- `dart format --set-exit-if-changed .`: 0 changed (407 files). `flutter analyze`: No issues found. `flutter test`: 1871 passed (1825 before; +46), emulator closed (`adb devices` empty).
- Mutation checks (each reverted after): restorer drops the source → 2 tests fail; recorder records without it → 4; heard-time update drops it → 2; keeper ignores a new source → 1; handler never sets it → 4; `recentSources` keeps deleted playlists in SQL → 1; `recentlyPlayedAlbums` counts sourced plays → 7; `likedSongsLastPlayed` counts sourced plays → 4; Home ignores the sources → 6; Liked songs before playlists on a tie → 1; Search's top result without its source → 2; the v4 → v5 step skips the session columns → 2. 12 of 12 caught.

**Acceptance criteria**
- AC1 ✔ — `migration_test.dart`: "upgrade from v4 keeps plays and the session, with no source" (two v4 plays, a v4 session row with a shuffled order, a saved queue: all survive, sources null; a new row then takes a source) and the generic "upgrade from v4 to v5 matches the exported schema"; "a fresh v5 database stores a play with its source and a session with its source" and "a fresh database matches the exported schema of its version" (v5); upgrades from v1, v2 and v3 to v5 also validated.
- AC2 ✔ — `home_controller_test.dart` group "where plays started (WI-055, AC2)" on the seeded library: from a playlist → that playlist's tile first (its track's album and "Liked songs" not moved); from Liked songs → "Liked songs" first, once; from an album → the album first, once; old history → the seed's unchanged WI-030 tests (and the deleted-playlist test ends on exactly the seed's six tiles); a deleted playlist leaves "Jump back in"; also artists not shown, both sides merged, and one end-to-end test through the player (`playTracks(source: playlist)`, the recorder on the fake clock, 31 s heard → the playlist tile). Pure rules: `home_content_test.dart`; queries: `drift_library_listings_test.dart` group "recent sources (WI-055)"; the playlist tile opens `/s/home/playlist/<id>` and `/x/home/playlist/<id>` (page tests).
- AC3 ✔ — `playback_session_test.dart` "the queue keeps where it was started from (WI-055 AC3)": a database file, a queue started from a playlist with shuffle, killed (nothing flushed), relaunched → `queueSource` is the playlist; an edit keeps it, a new queue from an album replaces it, and the third launch restores the album. Also "a play after the relaunch is recorded with the restored source" (the recorder writes Liked songs into the file).

**Residual risks / follow-up**
- No device run in this WI: nothing on screen changes until a play is started from a playlist, and no screen starts one before WI-035. WI-034 / WI-035 pass `AlbumPlaySource` / `ArtistPlaySource` / `PlaylistPlaySource` / `PlaySource.liked` from their play buttons and song rows.
- A queue replaced within 2 s of the same track starting at the same queue index continues the play under way (WI-025's rule for one play), so that play keeps the earlier source. Rare; not logged.
- Artist plays are listed by `recentSources` but have no Home tile (no design for one).
