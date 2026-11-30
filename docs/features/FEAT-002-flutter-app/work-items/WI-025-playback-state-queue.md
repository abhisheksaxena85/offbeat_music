# WI-025 — Playback state, queue, history and likes

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | C |
| Status | Done |
| Depends on | WI-024 |
| Prompt | `../prompts/WI-025.prompt.md` |
| Related ADR | ADR-002, ADR-006 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Riverpod providers expose now playing, position, playing state, queue and accent palette; queue edits (play next, add to queue, move, remove, clear) work; the last session is restored at launch; plays are recorded to history; likes are stored.

## 2. Scope

**In scope**
- Providers: currentTrack, playbackState, position (throttled for UI), queue, upNext, shuffle/repeat, accentPalette (from WI-016 for the current artwork)
- Queue operations and "saved queues" (Studio Up Next)
- Restore queue, index and position on launch (paused)
- History: a play counts after 30 s or 50% of the track, whichever comes first; play counts per track
- Likes and the "Liked songs" playlist

**Out of scope**
- UI

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/player/**, lib/features/history/**, lib/features/playlists/** | New / Modify |
| test/** | New |
| `lib/core/database/tables/player_tables.dart`, `lib/core/database/app_database.dart` (+ generated) — saved queues and playback session, schema v4 (owner, 2026-12-01, session 2) | Modify |
| `lib/features/library/data/library_providers.dart` (+ generated) — `trackRepositoryProvider`, `artworkCacheProvider` (owner, 2026-12-01, session 2) | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — Each queue operation is tested, including with shuffle on.
- [x] AC2 — Kill and relaunch: the same track and position are restored, paused (integration or widget test with fakes + manual check). *Automated part met here; the manual check moved to WI-026 (owner decision 2026-12-01, see §8).*
- [x] AC3 — History rule (30 s / 50%) is tested at the boundaries.
- [x] AC4 — The accent palette provider updates on track change and is cached per album (test).

## 5. Definition of done

- [x] All acceptance criteria met with evidence (AC2's manual part moved to WI-026 by the owner)
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-025: Playback state, queue, history and likes`

---

## 6. Before (filled when starting)

Started 2026-12-01 (session 1 of 3). No other WI In Progress; dependency WI-024 Done (2026-12-01), BUG-002 Done; ADR-002 and ADR-006 Accepted. Android only (ADR-009): iOS steps skipped, iOS criteria recorded "N/A (ADR-009)".

**Owner decision 2026-12-01:** the BACKLOG `Proposed` item from BUG-002 ("a seek that runs into a stall on a deleted file never completes") is fixed in this WI, first: a seek must always complete; when the stall watchdog rebuilds the playlist, pending seeks finish (no exception) and the position reported is where playback really is.

Files that will change (all inside the allowed list):

| File | Now |
|---|---|
| `lib/features/player/data/offbeat_audio_handler.dart` | The only engine caller (WI-024, BUG-002). `seek`, skips, `playFromIndex` and the engine-error skip await `PlaybackEngine.seek` directly; just_audio 0.10.6 never answers a seek into a file deleted after the queue was set once the watchdog releases that player, so those futures stay pending. The play order is not exposed (needed for Up Next). |
| `lib/features/player/domain/playback_engine.dart` | `seek` documented as "moves to …"; nothing says it may never complete. |
| `lib/features/player/data/media_items.dart` | `MediaItem.extras` carries only the URI; nothing identifies the album artwork for a per-album accent cache. |
| `lib/features/player/data/audio_providers.dart` | Only `audioHandlerProvider` (throws unless overridden). No playback, position, queue or accent providers: screens would have to read the handler. |
| `lib/features/player/**` (new files) | — (providers and their value types; later sessions: queue operations, session restore, history, likes) |
| `lib/features/history/**`, `lib/features/playlists/**` | Repositories for play events, likes and playlists (WI-020); nothing records plays or offers "Liked songs" yet (sessions 2–3). |
| `test/features/player/support/fake_playback_engine.dart` | A seek always completes, even into a stalled item. |
| `test/**` (new) | — |
| `lib/features/README.md` (standing rule) | Player row describes WI-024 / BUG-002. |

Current results (2026-12-01, before any change): `dart format --set-exit-if-changed .` 267 files, 0 changed; `flutter analyze` no issues (9.8 s); `flutter test` **1059 passed** (run with the owner's emulator `Pixel_8` still open; later runs are made with it closed).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/3 done: seek fix first (owner decision, BACKLOG `Proposed` item from BUG-002 marked done by WI-025): `OffbeatAudioHandler` sends every engine seek (seek, skips, jump, play from index, error skip, replay after the end) through `_seekEngine`, which completes when the engine answers or when the handler replaces or releases the playlist the seek was made in (new queue, stall rebuild, stop, dispose; the waiting seeks complete after the new state is published, and seeks made during the swap wait for the new playlist); a late error of a dropped seek is ignored. Fake engine: a seek into a stalled item never answers (as just_audio). 8 handler tests + 1 provider test; mutation check: with `_seekEngine` waiting for the engine only, 7 of the 8 handler tests fail (the 8th, a slow file, waits either way). Providers (`data/playback_providers.dart`, `data/accent_providers.dart`; domain `PlaybackStatus` / `PlayerPhase`, `PlaybackProgress`, `RepeatMode`, `TransportRules.upNextIn`; `PlayQueue` / `QueueEntry`; `OffbeatAudioHandler.playOrder`; `OffbeatMediaItems.artworkIdKey` / `artworkOf`): current track, playback status, position (200 ms UI tick while playing, auto-disposed, clock injectable), queue, up next (play order, wraps with repeat all), shuffle / repeat, `playerControlsProvider`, accent palette (cached per album; unreadable artwork gives Brass uncached; keeps the previous palette while loading). **AC4 met** (7 accent tests; mutation: without the cache shortcut the per-album test fails). Not done here by design: the "One fixed colour" setting is applied where the theme is built (WI-039), not in `accentPaletteProvider`; ARCHITECTURE.md (with snapshot) and CHANGELOG are updated once, at the close of WI-025 (session 3), since sessions 2–3 change the structure again. Verification (emulator closed for the test run, `adb devices` empty, restarted afterwards): `dart format --set-exit-if-changed .` 280 files, 0 changed; `flutter analyze` no issues; `flutter test` **1113 passed** (1059 before, 54 new; the WI-016 timing test passed). Next: session 2 — Queue operations and session restore |
| 2026-12-01 | Session 2 started (queue operations and session restore). **Owner decisions (2026-12-01), asked before any storage was built:** (1) saved queues and the last session are stored in **drift, schema v4**: `saved_queues` + `saved_queue_entries` and a one-row `playback_session` in `lib/core/database/tables/player_tables.dart`, with `app_database.dart` (v4 + migration step), generated files and the schema dump / migration test; (2) **two library providers** are added, `trackRepositoryProvider` and `artworkCacheProvider` in `lib/features/library/data/library_providers.dart` (+ generated file, test), so restored and added items are built from the current library; (3) restore is **built and tested here and wired at start-up in WI-026** (when `main.dart` opens the database); AC2's manual kill-and-relaunch check moves to WI-026 (listed under BACKLOG "Open device checks"). Exception to §3 (CLAUDE.md §6): these `lib/core/database/**` and `library_providers.dart` files are added to this WI's allowed files by the owner. Defaults chosen (no owner question): "Play next" puts items right after the current one in play order; "Add to queue" puts them at the end of the queue and, with shuffle on, at the end of the play order; "Clear" removes everything except the current item; a move in Up Next moves in play order (with shuffle off, play order is queue order). |
| 2026-12-01 | Session 2/3 done: queue operations and session restore. **Storage** (owner decision 1): schema v4 (`saved_queues`, `saved_queue_entries` with key (queue, position), one-row `playback_sessions` with `CHECK (id = 0)`, track ids and play order as JSON), migration step, schema dump `drift_schema_v4.json` + regenerated verifier helpers, migration test (v3 → v4 keeps data, one-row check) and `app_database_test.dart` updated; `DriftPlaybackSessionRepository` (load / save / `savePlace` / clear; an unreadable row reads as none), `DriftSavedQueueRepository` (newest first with counts, save in order, rename, delete with cascade). **Library providers** (owner decision 2): `trackRepositoryProvider`, `artworkCacheProvider`, and a small `albumArtworkFinderProvider` (+ `AlbumArtworkFinder` typedef) in the same approved file, because the player cannot name `ArtworkSize` without importing `library/data/source` directly (README rule); test in a new file. **Engine:** `PlaybackEngine.insertSources` / `removeSources` / `moveSource` / `setPlayOrder` (just_audio in-place playlist edits; the play order goes in through `StartFirstShuffleOrder.next`, dropped after each edit). **Handler:** `playNext`, `addToQueue` (files checked, unopenable ones reported, empty queue → `setQueue`), `moveUpNext` (positions in Up Next; shuffle on: play order only; shuffle off with repeat all: the rotation that is one queue move), `removeQueueItemAt` (audio_service's override; not the current item), `clearUpNext`, `setQueue(playOrder:)`; queue changes (new queue, edits, stall rebuild) run one at a time in the order asked, each checking its files inside its turn (found by a test: a short check could overtake a long one); engine states are held back during an edit and published once (the notification never shows another item while indices move); kept failure indices are remapped. **App layer:** `QueueControls` (tracks → items with each album's artwork looked up once; saved queues in play order; a saved queue's tracks gone from the library are left out), `PlaybackSessionKeeper` (writes nothing at start, whole session on queue / mode / order changes, place on skips and on seeks or pauses while not playing, position every 10 s while playing, failed writes retried with the next change) and `PlaybackSessionRestorer` (same queue, track, position, shuffle order and repeat, paused; tracks gone from the library left out; a gone current track → the next in play order from its start); `playbackSessionProvider` restores then keeps (WI-026 reads it at start-up, owner decision 3). **Device check (API 37 emulator, release, `playback_harness.dart` new case "queue edits (WI-025)"):** first run showed that a move in Up Next with shuffle on did not reach ExoPlayer: just_audio 0.10.6's `shuffle()` sends a new order to nested playlists, not the player's own; `setPlayOrder` now sends it with a move of the current item onto its own place. Second run showed the same defect in WI-024's `JustAudioEngine.setShuffle` (turning shuffle on mid-queue: Up Next showed a10, ExoPlayer moved to a5); **owner decision (2026-12-01): fixed in WI-025**, `setShuffle(true)` sends the new order the same way. Third run: **8/9 PASS**, "queue edits" PASS (every edit 151–157 ms with playback ready and playing throughout; at each item end ExoPlayer moved to the item Up Next showed first, also right after shuffle was turned on); the 9th, "check 1000 content URIs", needs `CHECK_URIS` and was not given, as in WI-024 and BUG-002. **AC1 met:** `offbeat_audio_handler_queue_test.dart` (26 tests: every operation with shuffle off and on, refusals, no break in playback, notification, order of changes, restore order). **AC2:** automated part met (`playback_session_test.dart`: kill and relaunch on a database file, paused at the same track and position with queue, shuffle order and repeat; killed while playing → within 10 s; edits restored; gone tracks; emptied queue); manual part moved to WI-026 (BACKLOG "Open device checks"). Mutation checks: without the hold-back during edits, the notification test fails; without the one-at-a-time order, the interleaving test fails; without the periodic save or the restored order, their AC2 tests fail. Note on the file list: `test/** \| New` is read by its path, as earlier WIs did; existing test files under `test/` were changed where the code they test changed (player tests, fake engine, database tests). Verification: see the next line. Next: session 3 — History and likes, close-out |
| 2026-12-01 | Session 2 verification (emulator closed for the test run, `adb devices` empty and no emulator process; started again afterwards): `dart format --set-exit-if-changed .` 294 files, 0 changed; `flutter analyze` no issues; `flutter test` **1177 passed** (1113 after session 1; 64 new; the WI-016 timing test passed). Not committed (one commit per WI, at the close). ARCHITECTURE.md (with snapshot; schema v4, new engine methods, queue and session providers) and CHANGELOG are written at the close in session 3. |
| 2026-12-01 | Session 3/3 done: history and likes, close-out. **History:** `PlayCountRule` (history/domain: 30 s or half the track, whichever first; unknown length 30 s; `counts` at ≥), `PlayEventRepository.watchPlayCount`, `history_providers.dart` (`playEventRepositoryProvider`, `playCountProvider`). `PlayHistoryRecorder` (player/data, beside the session keeper, since it follows playback; reads history only through its providers file): time heard while playing and ready at the playback speed, a 1 s tick, one record per play with the play's start time, the heard time written to the event when the play ends (and at dispose), a new play on another entry or on a jump back to ≤ 0.5 s after ≥ 2 s (repeat one, previous restarting, seek to the start), items with a non-`MediaId` id ignored, a failed record retried on the next tick; `playHistoryRecordingProvider` (WI-026 reads it at start-up with `playbackSessionProvider`; BACKLOG device-check note updated). **Likes:** `LikeRepository.watchAll` / `watchIsLiked`, `like_providers.dart` (`isLikedProvider`, `likedSongsProvider`: likes newest first mapped to tracks through `trackRepositoryProvider`, gone tracks left out, likes kept; `LikeControls` like / unlike / toggle). Tests: rule boundaries (8), recorder (14), providers end to end (play count from a recorded play on a database file), likes (4), play count (1). Mutation checks: `>` instead of `≥` in the rule fails 17 tests; counting paused time fails the pause test; no restart detection fails the repeat-one and previous tests. Close-out: §8 After, CHANGELOG, ARCHITECTURE.md v1.13 with snapshot `ARCH-015`, features README, BACKLOG Done (next ARCH id ARCH-016). |
| 2026-12-01 | Final verification (emulator closed for the test run: `adb devices` empty, no emulator process; started again afterwards): `dart format --set-exit-if-changed .` 304 files, 0 changed; `flutter analyze` no issues (after making one test item `const`); `flutter test` **1205 passed** (1059 before WI-025; 146 new; the WI-016 timing test passed). |

## 8. After (filled when closing)

Closed 2026-12-01 after three sessions. Android only (ADR-009): no iOS step was run; iOS criteria and steps are N/A (ADR-009).

**Summary.** The application layer between the audio handler and the screens: playback-state providers (current track, status, a position throttled for the UI, queue and Up Next in play order, shuffle, repeat, controls) and the accent palette of the current artwork (WI-016, cached per album); queue edits without a break in playback (play next, add to queue, move in Up Next, remove, clear; with shuffle on they keep and place items in the shuffled order), one queue change at a time; Studio's saved queues; the last session kept while the app runs and restored paused; plays recorded at 30 s or half the track with play counts per track; likes and the "Liked songs" list. Fixed on the way, by owner decision: a seek into a deleted file now always completes (BUG-002 follow-up), and turning shuffle on mid-queue now reaches Android's player (WI-024 defect: just_audio 0.10.6's `shuffle()` does not send the order to the player itself; the order now goes with a no-op move).

**Owner decisions (2026-12-01):** seek fix first (session 1); drift schema v4 for saved queues and the session, two library providers, restore built here and wired in WI-026 with AC2's manual check (session 2); the WI-024 shuffle defect fixed in this WI (session 2). Additions made inside approved files and recorded in the log: `albumArtworkFinderProvider` (session 2). `test/** | New` was read by its path, as earlier WIs did (existing tests under `test/` changed with the code they test).

**Files created**
- `lib/features/player/domain/`: `playback_status.dart`, `playback_progress.dart`, `repeat_mode.dart`, `playback_session.dart`, `saved_queue.dart`
- `lib/features/player/data/`: `play_queue.dart`, `playback_providers.dart` (+ `.g.dart`), `accent_providers.dart` (+ `.g.dart`), `queue_controls.dart`, `queue_providers.dart` (+ `.g.dart`), `playback_session_keeper.dart`, `play_history_recorder.dart`, `drift_playback_session_repository.dart`, `drift_saved_queue_repository.dart`
- `lib/features/history/domain/play_count_rule.dart`, `lib/features/history/data/history_providers.dart` (+ `.g.dart`)
- `lib/features/playlists/data/like_providers.dart` (+ `.g.dart`)
- `test/core/database/schemas/drift_schema_v4.json`, `test/core/database/generated/schema_v4.dart`
- `test/features/player/data/`: `playback_providers_test.dart`, `accent_providers_test.dart`, `play_queue_test.dart`, `offbeat_audio_handler_queue_test.dart`, `queue_controls_test.dart`, `playback_session_test.dart`, `drift_queue_storage_test.dart`, `play_history_recorder_test.dart`; `test/features/player/domain/playback_values_test.dart`; `test/features/player/support/fake_playback_clock.dart`
- `test/features/history/domain/play_count_rule_test.dart`, `test/features/history/data/history_providers_test.dart`, `test/features/playlists/data/like_providers_test.dart`, `test/features/library/data/library_service_providers_test.dart`
- `docs/architecture/history/ARCH-015-2026-12-01.md`

**Files modified**
- `lib/features/player/data/offbeat_audio_handler.dart` (seeks always complete; queue edits; one change at a time; `setQueue(playOrder:)`; `playOrder`), `just_audio_engine.dart` (edits, play order sent with a no-op move, `setShuffle` fix), `start_first_shuffle_order.dart` (`next`), `media_items.dart` (`artworkIdKey`, `artworkOf`); `lib/features/player/domain/playback_engine.dart` (edit methods, seek note), `transport_rules.dart` (`upNextIn`)
- `lib/core/database/tables/player_tables.dart`, `app_database.dart` (+ `.g.dart`): schema v4
- `lib/features/library/data/library_providers.dart` (+ `.g.dart`): three providers
- `lib/features/history/domain/play_event_repository.dart`, `data/drift_play_event_repository.dart` (`watchPlayCount`); `lib/features/playlists/domain/like_repository.dart`, `data/drift_like_repository.dart` (`watchAll`, `watchIsLiked`)
- `lib/features/README.md` (player, history, playlists rows)
- `test/core/database/{app_database_test.dart, migration_test.dart, generated/schema.dart}`; `test/features/player/{support/fake_playback_engine.dart, data/offbeat_audio_handler_stall_test.dart, data/media_items_test.dart, data/start_first_shuffle_order_test.dart, domain/transport_rules_test.dart, device/playback_harness.dart}`
- `docs/architecture/ARCHITECTURE.md` (v1.13), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md`, this file

**Files deleted:** none.

**Evidence per acceptance criterion**

| AC | Result | Evidence |
|---|---|---|
| AC1 — each queue operation tested, also with shuffle on | **Met** | `offbeat_audio_handler_queue_test.dart` (26): play next and add to queue with shuffle off and on (placement in play order), empty queue, unopenable items, refused items; move in Up Next with shuffle off, off with repeat all (one queue move), on, on with repeat all, refusals; remove (before / after current, shuffle on, refusals, notification never shows another item); clear (off and on); changes in order (an edit during a new queue's check, overlapping edits with the engine held, a stall check during an edit); restore order. `queue_controls_test.dart` (6). Device: playback harness "queue edits (WI-025)" PASS on the API 37 emulator (§7, session 2). Mutations: no hold-back → notification test fails; no ordering → interleaving test fails |
| AC2 — kill and relaunch restores the same track and position, paused | **Met (automated); manual check moved to WI-026** | `playback_session_test.dart`: a database file outlives one container, handler and engine (no flush on the way out) and a new run restores the same queue, current track, position 1:23, shuffle order and repeat, paused, with no play; killed while playing → back to 0:20 after 25 s; edits restored; a gone current track → the next one from its start; an emptied queue or no track left → nothing. Keeper rules on a recording repository. Mutations: no periodic save / no restored order → their tests fail. Manual check: owner decision 2026-12-01, listed for WI-026 in BACKLOG "Open device checks" (WI-026 opens the database and reads `playbackSessionProvider` at start-up) |
| AC3 — history rule (30 s / 50 %) tested at the boundaries | **Met** | `play_count_rule_test.dart` (8): 60 s, 3:42 and 2 h → 30 s (not at 30 s − 1 µs, yes at 30 s); 40 s → 20 s; 59.998 s → 29.999 s; 1 s → 0.5 s; unknown or zero length → 30 s. `play_history_recorder_test.dart` (14): 3-minute track not at 29 s, recorded at 30 s once; 40 s track not at 19 s, at 20 s; pauses, buffering and seeks forward do not count; repeat one and previous restart start new plays; heard time written at the end. Mutation: `>` instead of `≥` fails 17 tests |
| AC4 — accent palette provider updates on track change, cached per album | **Met** | `accent_providers_test.dart` (7): album A → B → A: the second A track neither reads nor computes, B computes, coming back to A is served from the cache (2 reads, 2 computations for 4 tracks); kept across queues; previous palette kept while loading; no artwork / empty queue → Brass; unreadable artwork → Brass, not cached. Mutation: without the cache shortcut the per-album test fails |

**Verification (final, 2026-12-01, emulator closed):** `dart format --set-exit-if-changed .` → 304 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 1205 passed (1059 at the start of WI-025; session 1: 1113, session 2: 1177). Device harness (API 37 emulator, release): 8/9 PASS, the 9th ("check 1000 content URIs") needs `CHECK_URIS`, as in WI-024 and BUG-002. iOS: N/A (ADR-009).

**Left for later (recorded):** AC2's manual check → WI-026; the "One fixed colour" setting applied where the theme is built (WI-039); "Liked songs" looks tracks up one by one (to measure with WI-052's large library); a rescan that replaces an album's artwork keeps its cached palette until restart (ARCHITECTURE §6).
