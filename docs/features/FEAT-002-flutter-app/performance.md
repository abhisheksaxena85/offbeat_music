# Performance — large library (WI-052)

Numbers for a library of **10 000 tracks** (fictional, generated). Android only (ADR-009). §2 is the baseline measured before any WI-052 change (session 1, 2026-12-03); later sessions add their results beside it (§5).

## 1. How it is measured

| What | Tool | Library |
|---|---|---|
| Scan, Dart side (desktop) | `test/features/library/data/source/synthetic_library_test.dart` (`flutter test`, prints `PERF` lines) | `SyntheticMusicSource` (`integration_test/support/synthetic_library.dart`): 10 000 tracks, 1 000 albums, 200 artists, 12 genres, compilations, accented and non-Latin words; no files, no artwork |
| Scan, whole (device) | the app (profile build), start-up's rescan: `Offbeat start-up: rescan <ms>` minus `ready <ms>` in `adb logcat -s flutter` | 10 000 real tagged files from `test/features/library/data/source/device/make_scan_audio.py --count 10000` (2 000 each of MP3, FLAC, M4A, OGG, WAV; covers on 95 % of albums; 1 000 sidecar `.lrc`; 465 MB) pushed to `/sdcard/Music/Offbeat10k`, plus the emulator's own 142 test files |
| Cold start | the app (profile build), `am force-stop` + `am start -W` (TotalTime: process start to the first frame on screen) and the app's own marks from `main()` (`first frame`, `ready`); warm-up launches first, then 8 measured | as above, and an empty library as control |
| Library scroll | `integration_test/large_library_perf_test.dart` with `flutter drive --profile` (driver `test_driver/perf_driver.dart`): the Library's Songs and Albums lists in each mode, steady scrolls at about 4 000 px/s (+16 000, −8 000, +12 000 px) then two flings; `watchPerformance` (the engine's `FrameTiming` for every frame) and a timeline (`build/library_scroll_*.timeline_summary.json`). From session 2: semantics off (as on a phone without a screen reader) and a control list (§5.2) | `SyntheticMusicSource` scanned into a database file on a background isolate (as the app's), fake playback engine |
| Search | same integration test (on the device) and the desktop test: `LibrarySearch.search`, median of 5 after a warm-up | as above |
| Memory | `adb shell dumpsys meminfo com.example.offbeat_music` on the app (profile build) | the 10 000 real files |

**Device:** Pixel_8 AVD, API 37, 4 GB RAM, `-gpu host` (Impeller on OpenGLES), on an Apple-silicon Mac; restarted, 50 s idle and 15 warm-up launches before the cold-start series. No Android phone was connected on 2026-12-03, so no phone numbers (WI-052 §9 item 1).

**Desktop:** the development Mac, `flutter test` (JIT), in-memory database.

## 2. Baseline (session 1, 2026-12-03, before any change)

### 2.1 Scan

| Case | Desktop (Dart side) | Device: integration test (Dart side, synthetic) | Device: the app (real files) |
|---|---|---|---|
| First scan, 10 000 tracks | 1.68–1.72 s | 8.9–9.5 s (Simple), 15.7–18.2 s (Studio, Home's work runs alongside) | **≈ 192 s** (rescan mark 193.4 s − ready 1.5 s; first launch after the push) |
| Rescan, nothing changed | 0.32–0.38 s | **4.3–5.5 s** | **6.0–7.2 s** (8 launches: rescan marks 7.75–9.09 s, ready 1.60–1.88 s) |
| Relaunch right after the first scan | — | — | 74.4 s: every file read again (suspected: MediaStore was still updating the 10 000 new rows after the push, so their generations moved past the stored mark) |
| Relaunch after an emulator restart | — | — | **≈ 290 s**: every file read again. MediaStore's volume **version** changed across the restart (`42256258642f774f` → `eebbc3200cf06e64`) and `ScanBaseline.needsRead` reads every item when the version changes |

The device first scan is dominated by the native per-file pass (one `MediaMetadataRetriever` open per delivered file for ReplayGain, WI-042; plus year, genre and artwork): about 19 ms per file over 10 000 files. See BACKLOG "Speed of the per-file pass" (taken over by WI-052).

### 2.2 Cold start (profile build)

| Library | `am start -W` TotalTime | `first frame` (from `main()`) | `ready` |
|---|---|---|---|
| 10 000 tracks (8 runs) | 3.77–3.92 s | 1.40–1.65 s | 1.60–1.88 s |
| Empty (8 runs, control) | 3.65–3.98 s | 1.43–1.58 s | 1.63–1.76 s |

The library size does not change the start (S-01 draws before the database opens). Both are well above WI-026's settled numbers on the same AVD (TotalTime "Displayed" 1.40–1.52 s, first frame 0.52–0.58 s, 2026-12-01). In logcat about 2.3 s pass between the process start and `main()` (0.87 s before the app's class loader is configured, 0.5 s more before `libflutter.so` loads). To investigate in session 2 (an older build on today's emulator tells the app from the emulator).

**AC2 (< 2 s to first frame):** met by the app's own mark (first frame 1.40–1.65 s after `main()`); not met by `am start` TotalTime (3.8 s). Session 2 decides which measure the WI keeps and records why.

### 2.3 Library scroll (FrameTiming, every frame)

| Mode · list | Frames | Build avg / p90 / p99 / worst (ms) | Raster avg / p90 / p99 / worst (ms) | Missed build / raster budget |
|---|---|---|---|---|
| Simple · Songs | 231 | 6.5 / **13.8** / 31.6 / 38.1 | 18.7 / **21.7** / 197.9 / 215.9 | 17 / 66 |
| Simple · Albums | 275 | 5.5 / **14.7** / 30.2 / 32.6 | 16.8 / **20.9** / 85.3 / 157.4 | 25 / 98 |
| Studio · Songs | 194 | 8.9 / **22.1** / 41.1 / 44.8 | 15.7 / **20.9** / 68.8 / 158.7 | 29 / 58 |
| Studio · Albums | 214 | 8.5 / **20.9** / 40.2 / 44.4 | 17.7 / **21.5** / 174.0 / 210.1 | 34 / 65 |

**AC1 (build and raster p90 < 16 ms): not met.** Build p90 passes in Simple and fails in Studio; raster p90 fails everywhere (raster averages 16–19 ms, so most frames take two vsyncs: about 25 fps over the run). Whether the emulator's raster floor is below 16 ms at all is checked in session 2 against a trivial scrolling screen. The timeline summaries (`build/library_scroll_*.timeline_summary.json`) counted only 38–50 frames per run (the timeline buffer drops frame events with this much activity), so `FrameTiming` is the number used.

### 2.4 Library lists and search (time to first result)

| Query | Desktop | Device (median of 5 per run; range over the 14 runs of session 1's four `flutter drive` passes) |
|---|---|---|
| Songs list, recent / A–Z | 160–191 / 184–224 ms | — |
| **Albums list, recent / A–Z** | **1 242–1 378 ms** | — |
| Artists list, recent / A–Z | 122 / 133 ms | — |
| Genres list | 3 ms | — |
| Search "s" | 22–23 ms | 69–128 ms |
| Search "tide" | 6–7 ms | 22–47 ms |
| Search "salt harbour" | 5–6 ms | 12–54 ms |
| Search "cafe" | 6–7 ms | 16–50 ms |

The Albums list is slow: for each album two correlated sub-queries (newest track added, last play) use the tag-edit-aware condition `inAlbumSql` (`(o.album IS NULL AND t.album_id = a.id) OR (…)`), which SQLite cannot answer from the `tracks_album_id` index, so each album scans all 10 000 tracks (1 000 × 10 000 × 2 row checks).

### 2.5 Memory (the app, 10 000 real files)

| State | Total PSS | Total RSS | Native heap | Dalvik heap |
|---|---|---|---|---|
| Home, after launch | 197 MB | 334 MB | 34 MB | 3.8 MB |
| Library → Songs, after 8 swipes | 220 MB | 357 MB | 38 MB | 5.5 MB |

## 3. Phone numbers

None yet (no phone connected; WI-052 §9 item 1, owner to run before release).

## 4. Findings for session 2 (performance fixes)

1. Albums list: one grouped pass for "newest added" and "last played" per effective album instead of two correlated sub-queries per album (§2.4).
2. Rescan with nothing changed: 4–7 s of work on the device on every launch (§2.1); find where (listing, baseline, collections sync, search index) and cut it.
3. MediaStore version change: every file read again (≈ 290 s) after the volume's version changes (§2.1). Option: when only the version changed, fall back to comparing dates (as on Android 10), instead of reading everything.
4. Per-file pass: ≈ 19 ms per file on the emulator (§2.1); options in BACKLOG (files on 2–4 threads; stop looking for an album's picture after a few files without one).
5. Scroll frame times (§2.3), Studio build p90 especially; raster p90 against the emulator's floor.
6. Cold start: pre-`main()` and `main()` → first frame both slower than WI-026 measured (§2.2).

## 5. After the fixes

### 5.1 Session 2 (2026-12-03): what changed

| # | Finding (§4) | Change | Where |
|---|---|---|---|
| 1 | Albums list 1.3 s | "Newest added" and "last played" per effective album / artist come from one grouped pass (`perAlbumSql` / `perArtistSql`, `LEFT JOIN`ed), not a sub-query per row; same values (tested against the old sub-queries with tag edits and plays). Also Home's "Recently added" albums and the Artists list | `lib/features/library/data/library_query_support.dart`, `drift_library_listings.dart` |
| 2 | Unchanged rescan 4–7 s | The scan reads only ids, dates, folders and the ReplayGain flag up front, full rows per delivered batch; a scan that writes or removes no track skips rebuilding albums, artists, genres and folders (a `#collections-pending` row in `library_scan_marks`, written with each track write or removal and removed by the rebuild, makes the next scan repair them after a stopped scan) | `lib/features/library/data/source/library_scanner.dart` |
| 3 | Version change: every file read again | When a volume's MediaStore version changed, the date alone decides (as on Android 10) instead of reading every file | `ScanBaseline.needsRead`, `music_source.dart` |
| 4 | Per-file pass ≈ 19 ms per file | Files read on four threads; an artwork group's files stay together in order on one thread, so each album still gets at most one picture (the first of its files with one) | `android/app/src/main/kotlin/com/example/offbeat_music/library/MediaStoreReader.kt` |
| 5 | Scroll build p90 | No app change: the baseline ran with the semantics tree on (`testWidgets` turns it on by default), which a phone without a screen reader never builds; the perf test now runs with `semanticsEnabled: false`. A control (a plain `ListView` of `ListTile`s) shows the emulator's own floor | `integration_test/large_library_perf_test.dart` |
| 6 | Cold start | No app change (see 5.3) | — |

### 5.2 Session 2: numbers (same emulator, profile builds)

| Measure | Baseline (§2) | After session 2 |
|---|---|---|
| Albums list, desktop (recent / A–Z) | 1 242–1 378 ms | 56–60 ms |
| Artists list, desktop | 122–133 ms | 8–10 ms |
| Rescan, nothing changed, desktop (Dart side) | 0.32–0.38 s | 0.17 s |
| Rescan, nothing changed, device integration test (Dart side) | 4.3–5.5 s | 0.17–0.26 s |
| **Rescan, nothing changed, the app on 10 000 real files** | 6.0–7.2 s | **1.6–1.8 s** (5 launches) |
| **Relaunch after MediaStore's version changed** (stored version set back to the pre-restart one) | ≈ 290 s | **1.6 s** (2 launches; the new version is stored) |
| **First scan, 10 000 real files** | ≈ 192 s | **≈ 110 s** (same result: 10 142 tracks, 1 014 albums, 806 album thumbnails, the same missing years and genres) |
| Search on the device ("s" / others) | 69–128 / 12–54 ms | 62–70 / 11–25 ms (no change made; run-to-run spread) |

**Scroll (FrameTiming, every frame; semantics off as on a phone without a screen reader):**

| Mode · list | Frames | Build avg / p90 / p99 (ms) | Raster avg / p90 / p99 (ms) |
|---|---|---|---|
| Control: plain `ListView` | 262 | 3.4 / **6.9** / 14.3 | 27.7 / **78.7** / 167.1 |
| Simple · Songs | 362 | 4.3 / **8.5** / 19.1 | 25.4 / 65.4 / 143.2 |
| Simple · Albums | 380 | 4.5 / **8.6** / 19.1 | 24.0 / 57.4 / 143.1 |
| Studio · Songs | 496 | 4.7 / **8.9** / 16.3 | 21.3 / 22.8 / 174.7 |
| Studio · Albums | 406 | 4.7 / **9.1** / 19.2 | 22.7 / 31.9 / 165.9 |

With semantics on (the same code, the run before): control build p90 8.2 ms, the app 12.1–20.5 ms; the per-widget timeline of Studio · Songs showed the semantics update as the largest Dart cost (122 ms over 35 frames) and about 1.9 ms per newly built row.

**AC1:** build p90 < 16 ms: **met** in every list (8.5–9.1 ms). Raster p90 < 16 ms: **not met, and not reachable on this emulator**: the plain-list control (no app code) has raster p90 26.1 ms in one run and 78.7 ms in the next; the emulator draws through Impeller on OpenGLES translated to the host GPU, and its raster time is the emulator's, not the app's. The app's raster is within the control's range. A phone check is added to WI-052 §9 (item 13).

### 5.3 Cold start: the app or the emulator? (session 2)

The WI-026 build (`a2f4f4b`, built in a temporary worktree) and today's build, empty app state, alternating, 2 warm-ups + 4 measured each round, two rounds:

| Build | TotalTime | first frame (from `main()`) |
|---|---|---|
| WI-026 (`a2f4f4b`, APK 84 MB) | 2.90–3.21 s | 1.38–1.53 s |
| Today (APK 124 MB) | 3.46–3.74 s | 1.27–1.45 s |

On today's emulator the WI-026 build itself takes 2.9–3.2 s, against the 1.40–1.52 s WI-026 recorded on 2026-12-01: the emulator (host load, image) is about 2× slower than then. Against it, today's app spends the same or less from `main()` to the first frame and about 0.4 s more before `main()` (more plugins registered at start: home_widget, the equalizer, output and screen plugins, WI-041–WI-050; a larger APK). The library size does not change the start (§2.2).

**AC2 (< 2 s to first frame), measured as WI-026 did (the app's `first frame` mark from `main()`): met, 1.27–1.65 s with 10 000 tracks and empty.** `am start` TotalTime (3.4–3.9 s) is over 2 s on this emulator for every build, the WI-026 one included; a phone measure is in §9 (item 1 records the start too).

### 5.4 Still open after session 2

- First scan of 10 000 files still ≈ 110 s on the emulator (it shows progress and the library fills batch by batch). Further options: skip the ReplayGain open for formats without such tags; read the picture only from the first few files of an album.
- Studio's first scan in the integration test takes longer than Simple's (14–18 s against 8–9 s, Dart side): Studio Home recomputes its daily mixes on each library write during the scan (BACKLOG "Daily mixes on large libraries", owner to decide; not changed here).
