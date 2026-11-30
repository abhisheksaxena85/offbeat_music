# BUG-003 — A restored or rebuilt shuffle order is replaced by a random one

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done |
| Depends on | WI-025 (Done) |
| Related | WI-026 session 1 (found on the API 37 emulator), WI-025 AC2 (session restore), BUG-002 (stall rebuild keeps the shuffle order), ADR-006 |
| Prompt | The owner's instruction of 2026-12-01: "Fix BUG-003 now, then continue with session 2" (summarised in §2–§4) |
| Related ADR | ADR-006 |
| Created | 2026-12-01 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

**Owner decision (2026-12-01):** fix BUG-003 now; WI-026 is `Paused` after its session 1 and resumes with session 2 when this is `Done` (CLAUDE.md §1.5 exception, recorded in both files).

## 1. Objective

When the engine is given a play order with a new queue (`PlaybackEngine.setSources(playOrder:)`: the restored last session, WI-025; the stall rebuild, BUG-002), that is the order playback follows, every time, on the real player.

## 2. Scope

**In scope**
- Find why a session saved with play order `[1,0,2]` comes back as `[1,2,0]` in 3 of 6 launches on the API 37 emulator, and fix it in the player feature.
- Tests that fail without the fix.
- Device check on the emulator: the WI-026 session-1 repro, repeated, plus a longer queue.

**Out of scope**
- Anything outside `lib/features/player/` and its tests; the shuffle behaviour of "turn shuffle on" (a fresh order, start item first) and of queue edits (WI-025), which must stay as they are.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| `lib/features/player/**` | New / Modify |
| `test/features/player/**` | New / Modify |
| This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | New / Modify |
| `docs/architecture/ARCHITECTURE.md` (+ history snapshot first) | Modify, only if the structure changes |
| Generated from an allowed change; the `README.md` of a folder code is added to | Modify (standing rule) |

Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — The cause is found and recorded with evidence.
- [x] AC2 — A unit test reproduces the cause and passes with the fix; the existing shuffle-order, engine, handler, session and queue tests pass unchanged.
- [x] AC3 — On the emulator, a session with a stored shuffle order comes back in that order on every launch (at least 10 launches, including a queue long enough that a random match is practically impossible).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added for the new logic
- [x] ARCHITECTURE.md updated (snapshot first) only if the structure changed (it did not: no snapshot)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `BUG-003: A restored or rebuilt shuffle order is replaced by a random one`

---

## 6. Before (filled when starting)

Started 2026-12-01, with WI-026 `Paused` (owner decision above). The working tree holds WI-026 session 1's uncommitted changes (none in `lib/features/player/`); BUG-003's commit takes only its own changes.

| File | Now |
|---|---|
| `lib/features/player/data/start_first_shuffle_order.dart` | `StartFirstShuffleOrder(start, order:)`: on the first insert of a new playlist it loads `order` as given (or a fresh start-first shuffle); `shuffle()` takes `next` when set, else just_audio's reshuffle |
| `lib/features/player/data/just_audio_engine.dart` | `setSources` builds a `StartFirstShuffleOrder(index, order: playOrder)` and calls `AudioPlayer.setAudioSources(shuffleOrder:)` |

Checks at start (end of WI-026 session 1, no code changed since): `flutter analyze` no issues; `flutter test` 1240 passed.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | **Cause (AC1).** Not the order of `setShuffleMode` and `setQueue` in the restorer (the guess logged in WI-026 session 1). just_audio 0.10.6's `AudioPlayer._load` (`just_audio.dart` line 1009) calls `source._shuffle(initialIndex: initialSeekValues?.index ?? 0)` on **every** playlist it loads, whatever the shuffle mode, after `setAudioSources` has filled the order through `ConcatenatingAudioSource._init` (`clear`, `insert(0, n)`). So the order `StartFirstShuffleOrder(order:)` loaded with was replaced by a random one with the start item first, and that is what went to ExoPlayer. With 3 tracks that matches the stored order half the time (3 of 6 seen); with n tracks 1 in (n − 1)!. The same path is used by BUG-002's stall rebuild, which therefore also lost the shuffle order on the device (its tests run on the fake engine, which never reshuffles). A new shuffled queue was reshuffled too, harmlessly (start item first either way). |
| 2026-12-01 | **Fix.** `StartFirstShuffleOrder` keeps the order it was loaded with through the first reshuffle after the load (just_audio's), unless an insert, removal, `clear` or `loaded()` comes first; an order set in `next` (WI-025 edits) still wins. `JustAudioEngine.setSources` calls `loaded()` on its own order when `setAudioSources` has finished (in `finally`, on that order only, so an overlapping later `setSources` keeps its own), so turning shuffle on later is always a fresh order. 6 new tests in `start_first_shuffle_order_test.dart` replay just_audio's load sequence; the two that check a kept order failed before the fix (`+11 -2`, a stub `loaded()` in place) and pass with it; the 12 existing tests and all 279 player tests pass unchanged (AC2). |
| 2026-12-01 | **Device (AC3)**, Pixel 8 emulator API 37, debug build, emulator warmed up first: session rows written with `run-as` as in WI-026 session 1, app launched, one `cmd media_session dispatch next`, then the order the session keeper wrote read back. 3 tracks, stored `[1,0,2]`, current 1: 5 of 5 launches kept `[1,0,2]` and the skip went to item 0. 8 tracks (the three 3-minute tones and five spike songs), stored `[6,4,0,7,2,5,1,3]`, current 4: 10 of 10 kept it and the skip went to item 0 (a random match would be 1 in 5040). `playback_harness.dart`: 8/9 PASS: gapless, missing in the middle / at the start / only missing, deleted after the queue was set (BUG-002 rebuild, stuck 3.66 s then the next item), shuffle starts at the start item (and "shuffle turned on at 2" → `[2, 5, 3, 1, 0, 4]`, fresh), repeat one, queue edits (153–167 ms each, still playing); the ninth, "check 1000 content URIs", is skipped without `--dart-define=CHECK_URIS` and reported as FAIL by the runner, as in WI-024's runs; it does not touch the shuffle order. |
| 2026-12-01 | **Checks** (emulator closed): `dart format --set-exit-if-changed .` exit 0 (0 changed); `flutter analyze` no issues; `flutter test` 1246 passed (1240 before, +6). |

## 8. After (filled when closing)

**Files modified:** `lib/features/player/data/start_first_shuffle_order.dart` (keeps the loaded order through just_audio's load reshuffle; `loaded()`; `clear` override), `lib/features/player/data/just_audio_engine.dart` (`setSources` calls `loaded()` on its order when the load has finished), `test/features/player/data/start_first_shuffle_order_test.dart` (6 tests), this file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`. Nothing created or deleted in `lib/`; no structure change, so no ARCHITECTURE snapshot (the WI-026 working copy of ARCHITECTURE.md mentions the fix where it listed BUG-003, committed with WI-026).

**Summary:** a play order given with a new queue (restored session, stall rebuild) is what ExoPlayer plays, every time; new shuffled queues, turning shuffle on and queue edits behave as before.

**Evidence per AC:** AC1 — cause in the execution log (just_audio 0.10.6 `_load` reshuffles every loaded playlist). AC2 — 6 new tests, 2 failing before the fix; all existing tests unchanged and green. AC3 — 15 of 15 launches restored the stored order (5 × 3 tracks, 10 × 8 tracks); harness 8/9 with the ninth skipped for want of input.

**Commit:** BUG-003's own files only; WI-026 session 1's uncommitted changes stay in the working tree for WI-026's commit (BACKLOG and CHANGELOG were committed as HEAD plus BUG-003's rows only).
