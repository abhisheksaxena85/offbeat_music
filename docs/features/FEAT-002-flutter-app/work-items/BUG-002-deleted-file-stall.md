# BUG-002 — Playback stalls when a queued file is deleted after the queue was set

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done |
| Depends on | WI-024 (Done) |
| Related | WI-024 (AC1: missing-file skip; execution log 2026-11-30 / 2026-12-01: probe, option A, the stall), ADR-006 |
| Prompt | The owner's session brief of 2026-12-01 (pasted into the session; summarised in §2–§4 below) |
| Related ADR | ADR-006 |
| Created | 2026-12-01 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

**Owner decision (2026-12-01):** the BACKLOG `Proposed` item "Playback stall when a queued file is deleted after the queue was set" becomes BUG-002 and is fixed now, before WI-025, because it belongs to WI-024's AC1 (missing-file skip) and WI-025 builds on the handler.

## 1. Objective

When a queued file is deleted after its queue was set, playback must not stall: `OffbeatAudioHandler` notices that the current or prepared item stays buffering / loading past a time limit, re-runs the availability check, rebuilds the engine playlist without the missing items at the same logical position (shuffle and repeat respected), reports the missing items once on `failures`, and plays on. A file that is merely slow is never skipped.

## 2. Scope

**In scope**
- A stall watchdog in `OffbeatAudioHandler`: buffering / loading past a limit while the current or prepared item's source is a local file → re-run `SourceAvailability` on the queue → if items are gone: rebuild the playlist without them at the same logical position (same item and position when it still exists, else the next playable item in play order; shuffle order and repeat mode kept), report each gone item once through the existing `PlaybackFailure` events, continue playing (or stop cleanly with an error state when nothing playable follows); if nothing is gone: keep waiting (never skip a present file).
- The limit, chosen from measurements of how long present local files buffer / load on the emulator.
- Unit tests on the fake engine: deleted current item, deleted next item during a gapless join, deleted item with shuffle on, every remaining item deleted, slow-but-present file.
- Device check on the emulator: a queue playing, the playing file and then the next one deleted with `adb`; times recorded.

**Out of scope**
- Queue editing, playback state providers (WI-025); UI for failures (later screens).
- Any change to the Kotlin `SourceCheckPlugin` or to just_audio.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| `lib/features/player/**` | New / Modify |
| `test/features/player/**` | New / Modify |
| This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | New / Modify |
| `docs/architecture/ARCHITECTURE.md` (+ history snapshot first) | Modify, only if the handler's structure changes |
| `screenshots/BUG-002/` | New (evidence) |
| Generated from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`); the `README.md` of a folder code is added to | Modify (standing rule) |

Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — The stall cannot happen in the five test cases (deleted current item; deleted next item during a gapless join; deleted item with shuffle on; every remaining item deleted: playback stops cleanly with one report; slow-but-present file: not skipped); each is a passing test.
- [x] AC2 — On the emulator, deleting the playing and then the next file never leaves playback stuck longer than the chosen limit (times recorded).
- [x] AC3 — Gapless joins and the WI-024 tests still pass unchanged.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added for the new logic
- [x] ARCHITECTURE.md updated (snapshot first) only if the handler's structure changed (it did: v1.12, `ARCH-014`)
- [x] CHANGELOG updated
- [x] The two phone-only checks from WI-024 added to WI-052's open device checks in BACKLOG (owner decision: WI-052, not WI-051)
- [x] BACKLOG status = Done
- [x] Committed as `BUG-002: Playback stalls when a queued file is deleted after the queue was set`

---

## 6. Before (filled when starting)

Recorded 2026-12-01 at commit `afd58fa` (WI-024), working tree clean. No WI or BUG In Progress (BACKLOG). WI-024 Done 2026-12-01; ADR-006 Accepted (Android only, ADR-009).

**Current behaviour (evidence from WI-024's execution log):**
- just_audio 0.10.6 (Media3 1.4.1) never reports a missing file that is not the first item of its playlist: in the raw probe (API 30, no Offbeat code) `[A, missing]` and `[A, missing, A]` stayed in `loading` with no error for at least 45 s (WI-024 log, 2026-11-30, "Blocked part").
- Option A (owner, 2026-12-01) fixed this for files already missing when the queue is set: `setQueue` asks `SourceAvailability` (`ChannelSourceAvailability` → Kotlin `SourceCheckPlugin`, channel `offbeat/player_sources`; 1000 tracks in 172–394 ms on the API 30 emulator) and gives the engine only the openable items.
- **The bug:** a file deleted *after* the queue was set is never checked again. In `playback_harness.dart` ("deleted after the queue was set", API 30 emulator, 2026-12-01) the queue `[A, doomed, B]` was set, `doomed` deleted, play, and a seek to 0.5 s before A's end: the current item stayed `buffering`, the seek never completed, no error event reached the handler, so `_onEngineError`'s skip never ran. The harness check reads FAIL ("a known limit", WI-024 log 2026-12-01, devices checks of option A and session 3). The suggested fix (WI-024 log and BACKLOG): a stall watchdog that re-runs the check and rebuilds the playlist.

| File | Now |
|---|---|
| `lib/features/player/data/offbeat_audio_handler.dart` | No reaction to a long `loading` / `buffering`; engine errors are the only path to skip an item (`_onEngineError` → `_skipPast`); `SourceAvailability` is only asked in `setQueue` |
| `lib/features/player/domain/playback_engine.dart` | `setSources(sources, index, position)`: with shuffle on, a fresh order starting at `index` |
| `lib/features/player/data/just_audio_engine.dart`, `start_first_shuffle_order.dart` | `setSources` loads with `StartFirstShuffleOrder(index)` (random order, start first) |
| `lib/features/player/data/playback_failure.dart` | `notOpenable` = left out when the queue was set (index in the list given); `playbackError` = the engine failed on it |
| `test/features/player/support/fake_playback_engine.dart` | States only change by command or `push`; no stall model |
| `test/features/player/device/playback_harness.dart` | "deleted after the queue was set" expected to FAIL (documented known limit) |

**Checks before any change** (emulator closed, `adb devices` empty; the owner's Pixel_8 emulator, left running from WI-024, was closed with `adb emu kill` for this, as the standing rule asks, and is restarted for the device check): `flutter analyze` — no issues (10.4 s); `flutter test` — 1034 passed, 0 failed.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Started (owner decision above). No other WI or BUG In Progress. BUG-002 registered in BACKLOG (In Progress), the `Proposed` row marked "taken into BUG-002", next BUG id → BUG-003. "Before" filled |
| 2026-12-01 | **Watchdog, first version.** `OffbeatAudioHandler(…, stallLimit, timer)`: a timer starts when the engine starts loading / buffering a queue item whose source (or the next one's) is `file:` or `content:`; at the limit the handler re-runs `SourceAvailability` on the whole queue; nothing gone → no change, look again after another limit (a present file is never skipped); items gone → rebuild with the kept items: the current item at its position when it is still there, else the next openable item in play order (wrapping only with repeat all, as the error skip does), the old play order kept with shuffle on (new optional `PlaybackEngine.setSources(playOrder:)`, `StartFirstShuffleOrder(order:)`), play again if it was playing; each gone item reported once (`PlaybackFailureCause.notOpenable`, index in the queue before the rebuild, `skipped` = playback goes on); nothing playable after the current item → stop at the start of what is left (or an empty queue) with an error state, as `_skipPast` does. A queue version counter makes a running check leave a newer queue alone. Tests use an injected fake timer (`FakeTimers`; `fake_async` is not a direct dependency and `pubspec.yaml` is outside this BUG's files). The WI-024 handler test file is left untouched; the new tests are in `offbeat_audio_handler_stall_test.dart`. Mutation check: with the watch disabled, 14 of the 19 tests then present fail (the other 5 test what it must leave alone) |
| 2026-12-01 | **Measurements for the limit** (Pixel_8 emulator, API 37, release build of the new `stall_harness.dart`, `MODE=measure`): 10 files made by `push_stall_audio.py --measure` (MP3 VBR, FLAC, M4A, OGG, WAV; 3 and 10 minutes; stereo tone over pink noise, the 10-minute WAV 106 MB), each loaded as the first of a pair, sought 4 times at random, then run into the next (gapless join); every loading / buffering stretch timed. **Idle:** 54 stretches, max 547 ms (the cold first load), p95 56 ms, median 22 ms. **Busy** (8 CPU spinners on the 4 cores + a 200 MB write/read loop on shared storage, `top` 6 % idle): 54 stretches, max 1897 ms (the cold first load), p95 224 ms, median 48 ms. The watchdog (then 4 s) never fired. The app had no `READ_MEDIA_AUDIO` grant on this emulator; granted with `pm grant` for the runs. The owner's emulator was closed for the "Before" checks and started again with its own flags (`-avd Pixel_8 -no-snapshot-load`) |
| 2026-12-01 | **Device deletion runs** (`MODE=delete`; `adb shell 'date +%s%3N; rm …'` on the playing file at about 4 s, then on the next one 3 s later; 4 tracks; logs in `screenshots/BUG-002/`). (d2, 20 s tracks) both deleted files had been read in full already: they played to their ends, nothing stalled or needed reporting. (d3 `content://`, d4 `file:`, 90 s tracks, no seek) the deleted playing file plays to its end (the player keeps it open); at the join just_audio **does** report the deleted next file (after its ~3 s of retries, during the end of the current item), and the WI-024 error skip moves on in 35 ms; no stall. The WI-024 stall needs a **seek** that makes the engine read past the deletion: WI-024's `playback_harness.dart` "deleted after the queue was set" (seek 0.5 s before the end with the next file deleted) stalled in `buffering` and the 4 s watchdog recovered it: stuck **4.12 s** (check started at 4034 ms, playing at 4143 ms, joined B at 4982 ms), reported once |
| 2026-12-01 | **Three problems found on the device, fixed.** **(1) Limit vs AC2:** 4.12 s stuck is more than a 4 s limit, because the check and reload come on top. The chosen limit is now **4 s of stuck playback**, with the check at **3.5 s** (`defaultStallLimit`), leaving 0.5 s for the check (6–14 ms for 4 items here; 172–394 ms for 1000 on API 30, WI-024) and the reload; 3.5 s is still 1.8× the worst present-file stretch under full load, and a too-short limit only costs a check. **(2) One stall across items (d5, `file:`, seek at 10 s into the deleted playing file):** just_audio reported t1 after 3.0 s, the error skip landed on the deleted t2, reported after another 3.1 s: stuck **6.2 s**, the watchdog never fired because each new item restarted it. Now the stall is timed from when playback stopped making progress: a move to another item does not restart it, and `idle` while playing (between an engine error and its skip) counts as stuck. An item the error skip already reported is not reported again by the watchdog (it is still in the queue after a skip). **(3) Rebuild waited for the old player (d6, `content://`):** the check came at +3.506 s, but `setAudioSources` took effect only 2.58 s later, when just_audio's retries on the gone file ran out: stuck **6.1 s**. The rebuild now calls `stop()` first (the port's "releases the decoder": just_audio disposes its native player), and `JustAudioEngine` ignores just_audio's aborted loads (`PlayerInterruptedException`, or code 10000000 on `errorStream`), which are not failed files; engine errors during a rebuild are ignored (they are about the playlist being replaced). Tests added for each (fake engine `stalls`, `onSetSources`); mutation check: removing each guard fails its own test |
| 2026-12-01 | **Device results, final code** (release builds, API 37): d7 `content://`: stall at …977.985 (seek), check at +3.502 s (6 ms, 2 gone), rebuild 27 ms, t3 playing at …981.521: **stuck 3.54 s**; t1 reported by the error skip (`playbackError`), t2 by the watchdog (`notOpenable`), once each. d8 `file:`: **stuck 3.55 s**, same reports. `playback_harness.dart`: 7/8 as in WI-024 (gapless PASS, `ready/true/0 → ready/true/1`; deleted-later PASS, **stuck 3.57 s**, one report; the 8th, "check 1000 content URIs", needs `CHECK_URIS` and was not given, as in WI-024). Idle measurement again on the final code: max 717 ms, the only 9 checks from `setQueue`, none from the watchdog. Seen: the seek that ran into the stall never completes (just_audio keeps its answer until the seek finishes; the watchdog releases that player); playback goes on; logged `Proposed` in BACKLOG. Test tracks removed from the emulator afterwards (`/sdcard/Music/OffbeatBug002`, rescanned; 59 tracks as before) |
| 2026-12-01 | Verification (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` 267 files, 0 changed; `flutter analyze` no issues (9.2 s); `flutter test` **1059 passed** (1034 before; 25 new: stall 22, shuffle order 2, adapter 1; the WI-016 timing test passed). ARCHITECTURE v1.12 with snapshot `ARCH-014` (the handler's structure changed: watchdog, `setSources(playOrder:)`); `lib/features/README.md` player row brought up to date (standing rule). CHANGELOG entry. BACKLOG: BUG-002 Done; WI-024's two phone-only checks listed under "Open device checks" for WI-052 (owner decision), the Proposed row marked decided; new `Proposed`: the seek that never completes. Owner's emulator started again after the tests, as it was found |

## 8. After (filled when closing)

Closed 2026-12-01. Android only (ADR-009); nothing iOS touched.

**Files created**

| File | What |
|---|---|
| `test/features/player/data/offbeat_audio_handler_stall_test.dart` | 22 tests of the watchdog on the fake engine |
| `test/features/player/support/fake_timers.dart` | Timers on a clock the test moves |
| `test/features/player/device/stall_harness.dart`, `push_stall_audio.py` | Device harness (measure, delete) and its test tracks |
| `docs/features/FEAT-002-flutter-app/work-items/BUG-002-deleted-file-stall.md` | This file |
| `docs/architecture/history/ARCH-014-2026-12-01.md` | Snapshot of ARCHITECTURE v1.11 |
| `screenshots/BUG-002/` (README + 11 logs) | Device evidence (text logs; the harness has no screen worth a picture) |

**Files modified:** `lib/features/player/data/offbeat_audio_handler.dart` (watchdog, rebuild, `_reportedByEngine`, `_rebuilding`, `stallLimit` / `timer` parameters), `lib/features/player/domain/playback_engine.dart` (`setSources(playOrder:)`), `lib/features/player/data/just_audio_engine.dart` (passes the order; ignores aborted loads: `isAbort`, `abortCode`), `start_first_shuffle_order.dart` (`order:`), `playback_failure.dart` (docs: `notOpenable` also from the watchdog; index), `test/features/player/support/fake_playback_engine.dart` (`playOrder`, `stalls`, `onSetSources`), `fake_source_availability.dart` (`hold`), `test/features/player/data/start_first_shuffle_order_test.dart` (+2), `just_audio_engine_test.dart` (+1), `test/features/player/device/playback_harness.dart` (the deletion case now expects recovery), `lib/features/README.md`, `docs/architecture/ARCHITECTURE.md` (v1.12), `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`. **Not modified:** `test/features/player/data/offbeat_audio_handler_test.dart` (the WI-024 handler tests, AC3). **Deleted:** none.

**Summary.** A file deleted after its queue was set no longer stalls playback. When playback has made no progress for 3.5 s on a local file, `OffbeatAudioHandler` checks the queue again; files that are gone are left out (engine stopped, playlist rebuilt at the same item and position or the next playable one in play order, shuffle order and repeat kept) and reported once; a file that is still there is never skipped. Device: stuck 3.54–3.57 s, then playing; present files never trigger it (max 1.9 s under full load).

**Verification:** `dart format --set-exit-if-changed .` 267 files, 0 changed; `flutter analyze` no issues; `flutter test` 1059 passed, 0 failed (emulator closed).

**Acceptance criteria**

| AC | Evidence |
|---|---|
| AC1 | `offbeat_audio_handler_stall_test.dart`, all passing: **deleted current item** ("left out; the next item plays from its start; reported once", "while paused"); **deleted next item during a gapless join** ("stuck before the join: the current item goes on from where it was, then runs into the item after the gone one" (no command at the join), "stuck on the gone item after the join", "several gone items"); **deleted item with shuffle on** ("the next item in the same shuffled order plays, and the order of the rest is kept"; also repeat all wraps, repeat one moves on); **every remaining item deleted** ("all of them: playback stops cleanly, each reported once" (no further check, report or timer), "all after the current one … error state; play starts it again"); **slow but present file** ("never skipped: checked once per limit while stuck, nothing changes", "buffering shorter than the limit is never checked", "states of the same stall do not restart the limit", "the check failing skips nothing"). Plus: one stall across several items, no double report, errors during the rebuild ignored, non-local sources and non-stall states left alone, a new queue during the check, dispose. **Met** |
| AC2 | Limit: 4 s of stuck playback (check at 3.5 s), from measurements (present files: max 547 / 717 ms idle, 1897 ms fully busy). Deleting the playing file and then the next one with `adb` on the API 37 emulator: without a seek, no stall (t1 plays out, t2 reported at the join and skipped in 35 ms; d3, d4); with a seek near the end, stuck **3.54 s** (d7, `content://`) and **3.55 s** (d8, `file:`), WI-024's harness case **3.57 s**; each deleted file reported once. Times in §7 and `screenshots/BUG-002/`. **Met** |
| AC3 | `offbeat_audio_handler_test.dart` (WI-024) unchanged and passing, with every other WI-024 test (1059 passed); the gapless unit test ("one item runs into the next without a command or a jump") passes; on the device `playback_harness.dart` gapless PASS (`ready/true/0 → ready/true/1`), 7/8 as in WI-024. **Met** |

**Follow-up (BACKLOG `Proposed`):** a seek that ran into the stall never completes (just_audio drops its answer when the stuck player is released); playback is not affected.

**Left as found:** the owner's Pixel_8 emulator is running again (closed for the test runs, per the standing rule); the app installed on it is now the `stall_harness.dart` release build (was the WI-024 service harness), and it holds a `READ_MEDIA_AUDIO` grant given with `pm grant` for these checks.
