# BUG-002 device evidence (Pixel_8 emulator, API 37, release builds)

Logs from `test/features/player/device/stall_harness.dart` and
`playback_harness.dart` (`adb logcat -s flutter | grep HARNESS`). Numbers at
the start of a line are the device clock in ms since the epoch; deletions
were made with `adb shell 'date +%s%3N; rm <file>'` on the same clock.
Test tracks: `push_stall_audio.py` (fictional tones, no real music).

| File | What | Deleted t1 / t2 (device ms) | Result |
|---|---|---|---|
| `measure-idle-limit4000.txt` | 10 files, 5 formats, 3 and 10 min: load, 4 seeks, join; idle | — | 54 stretches, max 547 ms, p95 56 ms; no watchdog check |
| `measure-busy-limit4000.txt` | same, 8 CPU spinners + 200 MB write/read loop on the device | — | 54 stretches, max 1897 ms, p95 224 ms; no watchdog check |
| `measure-idle-final.txt` | same, idle, final code (limit 3.5 s, stop before rebuild) | — | max 717 ms; 9 checks, all from `setQueue` |
| `delete-d3.txt` | `content://`, 90 s tracks, delete t1 (playing) and t2, no seek | …0993665 / …0996727 | t1 plays to its end (open file); at the join just_audio reports t2, skip to t3 in 35 ms; no stall |
| `delete-d4.txt` | same with `file:` paths | …1184744 / …1187816 | same as d3 |
| `delete-d5.txt` | `file:`, delete t1 and t2, seek to 1.5 s before t1's end at 10 s; first watchdog version | …1515569 / …1518635 | **stuck 6.2 s** (two 3 s engine errors, each restarting the watch): led to timing the stall from when playback stopped |
| `delete-d6.txt` | `content://`, same as d5, watch fixed | …1753619 / …1756691 | check at +3.506 s, but the rebuild waited 2.58 s for the old player: **stuck 6.1 s**: led to stopping the engine before the rebuild |
| `delete-d7.txt` | `content://`, same as d5, final code | …1973247 / …1976333 | **stuck 3.54 s**; t1 reported by the error skip, t2 by the watchdog, once each |
| `delete-d8.txt` | `file:`, same as d5, final code | …2061388 / …2064453 | **stuck 3.55 s**; once each |
| `playback-harness-deleted-limit4000.txt` | WI-024 harness "deleted after the queue was set" (4 s limit, before the fixes) | in-app delete | stuck 4.12 s (over a 4 s bound: led to the 3.5 s check limit) |
| `playback-harness-final.txt` | WI-024 harness, final code | in-app delete | 7/8 (the 8th needs `CHECK_URIS`, as in WI-024); gapless PASS; deleted-later PASS, stuck 3.57 s |

Run d2 (20 s tracks, `content://`; deletions at …0857158 / …0860216): both
files had already been read in full, so they played to their ends; no stall,
nothing to report. Its log was not kept.
