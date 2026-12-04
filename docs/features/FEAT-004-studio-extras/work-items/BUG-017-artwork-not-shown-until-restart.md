# BUG-017 — An album's cover found by a later scan does not show until the app restarts

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 (found there; the code is FEAT-002's) |
| Status | Done (bug-fix phase 5/18; was Deferred: owner rule 2026-12-01) |
| Depends on | WI-068 (bug-fix phase starts after it) |
| Related | WI-022 (artwork cache), WI-033 / WI-031 (screens showing covers), WI-057 (found there) |
| Prompt | The owner's bug-fix phase session prompt 5/18 (2026-12-04) |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

## 1. Objective

When a scan stores artwork for an album the app has already shown without a cover, every screen showing that album draws the new cover without an app restart.

## 2. Steps to reproduce

1. Pixel_8 API 37 emulator, debug build. A folder of WAV files with an `id3 ` chunk holding an APIC picture, indexed by MediaStore, opened in a build **before** WI-057 (no cover: Android reads no WAV tags) → the album shows the placeholder on Home and in Library.
2. Install the WI-057 build over it (schema v7 marks the WAV rows for a re-read) and open the app: the scan reads the tags and writes `files/artwork/{small,large}/ms_<album id>`.
3. Home's album tile keeps the placeholder (title, artist and album names do update).
4. Force-stop and start the app → the cover shows on Home, in the album and in Now Playing.

Expected: the cover appears once the scan has stored it, as the names do.

## 3. Evidence (WI-057 session 2, 2026-12-03)

- `docs/features/FEAT-004-studio-extras/screenshots/WI-057/after-home-right-after-reread.png` (names updated, no cover) vs `after-album.png` / `after-now-playing.png` (after a restart, cover shown).
- The thumbnails were on disk at 15:46, before the screenshot without the cover: `files/artwork/small/ms_1311016596440869745` and `files/artwork/large/ms_1311016596440869745`.
- Seen once; the same path runs whenever a rescan first finds a cover for an existing album (e.g. art added to a file, or the WI-057 re-read), not only for WAV.

## 4. Suspected cause and options

- Suspect (not investigated, outside WI-057's files): screens get a `FileImage` for a fixed path (`albumArtworkFilesProvider` → `ArtworkCache.fileFor`, `lib/features/library/data/library_providers.dart`), drawn by `OffbeatArtwork`. The first load failed (no file yet) and Flutter's `imageCache` keeps that result under the same key (path + scale), so the widget never loads again when the file appears. A restart empties the cache.
- Options: (A) after a scan pass that wrote artwork, evict the changed albums' `FileImage`s from `PaintingBinding.instance.imageCache` (the scanner knows which albums it wrote); (B) give the provider a key that changes with the file (e.g. include its modified time or a per-album artwork version from the database); (C) evict the whole image cache after a scan that wrote artwork. Recommended: A (or B if eviction alone does not rebuild the widgets).

## 5. Acceptance criteria (confirmed 2026-12-04, owner's session prompt)

- [x] AC1 — Test: an album shown with the placeholder gets its cover after a fake scan writes it, without a restart. **Evidence:** `test/features/library/data/album_artwork_refresh_test.dart` "a cover stored by a later scan replaces the placeholder without a restart": the real `LibraryScanner` (fake music source, in-memory database, temp artwork cache) through the app's providers, drawn by `OffbeatArtwork`; after the second scan stores the cover, the same widget tree shows it (`AlbumArtworkImage(file, version: 1)`, no placeholder), while a plain `FileImage` beside it keeps the placeholder (the cause). With the version pinned to 0 the test fails (placeholder found). A second test checks that only a scan that changes an album's artwork raises its version and that it drops the cached accent.
- [x] AC2 — On the emulator: WI-057's re-read case (a WAV with a cover) shows the cover on Home and Library right after the scan (screenshot). **Evidence:** Pixel_8 API 37, debug build of this fix, Studio + light: a WAV with an `id3 ` chunk (names, no picture) in `Music/bug017/` → "Late Cover / Bug Seventeen" on Home's "New for you" and Library → Albums with the placeholder (`docs/features/FEAT-004-studio-extras/screenshots/BUG-017/before-scan-*.png`); the same file replaced by one whose `id3 ` chunk holds an APIC picture, then Settings → "Scan for new music" (same process, pid 4247 throughout, no restart): the scan wrote `files/artwork/{small,large}/ms_19685593622862447` and Home and Library show the cover (`after-scan-home-cover.png`, `after-scan-library-cover.png`); no Flutter errors in logcat. The schema-upgrade re-read itself (pre-WI-057 build → WI-057 build) was not replayed: it ends in the same scanner path (`ArtworkCache.put` for an album already shown without a cover), which this run exercises with the app running.

Also asked: if the same refresh can drop the album's cached accent palette (WI-025, cached per album until restart), do it; if that needs more than a few lines, log a new Deferred BUG instead.

## 6. Before (filled when starting)

- Files and their current behaviour:
  - `lib/features/library/data/library_providers.dart`: `albumArtworkFilesProvider` gives each screen `ArtworkCache.fileFor(album, size)`, a fixed path per album and size; 16 screens (Home both modes, Library, album, artist, genre, playlist, smart playlist, playlist editor, select mode, Track options, Track info, tag editor, Search, History, Listening stats) wrap it in `FileImage(...)` and draw it with `OffbeatArtwork`.
  - `lib/design/components/music/artwork.dart`: `OffbeatArtwork` decodes the image at display size through `ResizeImage` (image-cache key `ResizeImageKey(FileImage(path), width)`), and draws the placeholder while loading and on error.
  - `lib/features/library/data/source/library_scanner.dart` / `scan_providers.dart`: the scanner stores artwork with `ArtworkCache.put` (`.part` + rename over the same path) and reports only counts (`ScanResult.artwork`); nothing tells the screens.
  - `lib/features/player/data/accent_providers.dart`: the accent engine keeps palettes per album key (album id) until restart; a cover that could not be read is not cached (fallback), so only a *changed* cover keeps an old accent.
- Cause, confirmed in Flutter 3.47.2's source (`painting/image_cache.dart` `putIfAbsent`): the listener that moves a pending load into the cache has no error callback, so a load that failed (file missing) stays in `_pendingImages` under its key for the app run; `FileImage._loadAsync` evicts itself only for a zero-length file, and with the plain `FileImage` key, not the `ResizeImageKey` `OffbeatArtwork` uses. And an `Image` already on screen resolves again only when its provider changes (`didUpdateWidget`: `widget.image != oldWidget.image`); `FileImage` == compares path and scale, which never change. So option A alone cannot work: the key to evict is a `ResizeImageKey` (private constructor, so the scanner cannot build it), and even after an eviction the widget on screen would not load again. → **option B** (a per-album artwork version in the key), recorded in §7.
- Reproduced by the new widget test before the fix (provider version pinned to 0): `Expected: no matching candidates / Actual: Found 1 widget with icon disc3` — the placeholder stays after the scan stores the cover.
- Current test status (HEAD `cd8b3e3`, run in a clean worktree of HEAD because the first run overlapped this session's edits): `flutter analyze` — No issues found; `flutter test` — 06:19 +3317: All tests passed!

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Logged in WI-057 session 2 (Deferred, owner rule 2026-12-01). Does not block WI-057: AC2 needs the title, artist and album, which update without a restart. |
| 2026-12-04 | Started (bug-fix phase 5/18). Cause confirmed in Flutter's `ImageCache` (§6). **Option A rejected, option B taken** (as the prompt allows when eviction alone does not refresh a widget on screen): the key `OffbeatArtwork` caches is `ResizeImageKey(FileImage, width)`, whose constructor is private, so the scanner cannot evict it; and an `Image` on screen with an equal provider never resolves again. Option C (clear the whole image cache) has the second problem too. B: `albumArtworkImagesProvider` gives `AlbumArtworkImage` (a `FileImage` with the album's artwork version in ==/hashCode); `AlbumArtworkVersions` (keep-alive) holds the versions; the scan's `onFinished` raises them from `ScanResult.artworkChanged` (albums stored, plus albums whose thumbnails a full scan or a gone album removed: `ArtworkCache.remove` now returns them). The failed pending entries of the old keys stay in Flutter's pending map (one small entry per failed load, already the case before). |
| 2026-12-04 | **Owner instruction (2026-12-04, standing: take the recommended option): recommended option taken** for files outside the prompt's list: `lib/features/search/presentation/shared/search_page.dart`, `lib/features/history/presentation/shared/history_page.dart` and `listening_stats_page.dart` load album covers through the same provider, which was renamed with its new type; options were (1) change their 3 call sites the same mechanical way (taken: otherwise they would not compile, or would keep the bug if the old provider stayed), (2) keep a second, file-returning provider for them. `lib/design/components/music/**` was not changed (`OffbeatArtwork` needed nothing). |
| 2026-12-04 | Accent: the engine keys palettes by album id until restart; a cover that could not be read was never cached (fallback), so a *first* cover already got its accent; a *changed* cover kept the old one. Done in the same refresh in two lines (`scan_providers.dart`: `accentEngineProvider.clear()` when any album's artwork changed; the engine has no per-album removal and `lib/design/accent/` is outside the list, so the whole cache is emptied — palettes are computed again on demand). No new BUG for it. |
| 2026-12-04 | New bug found from the code, logged, not fixed: **BUG-024** (Deferred) — a queued song's item (dock, Now Playing, notification, accent) is built once and only a tag edit refreshes it, so a cover a scan stores for a queued song does not reach the player. Not needed by AC1/AC2 (Home and Library). |
| 2026-12-04 | Emulator: app data backed up before (run-as tar), test music removed afterwards (`content delete` + `rm -rf`), data restored (`pm clear`, `pm grant READ_MEDIA_AUDIO`, tar), `adb shell sync`; every restored file's name and size equal the backup's, `offbeat.sqlite` and `FlutterSharedPreferences.xml` md5 equal; then shut down. The fix's debug build stays installed. |

## 8. After (filled when closing)

- Files created: `lib/features/library/data/album_artwork_image.dart`; `test/features/library/data/album_artwork_refresh_test.dart`; `docs/features/FEAT-004-studio-extras/screenshots/BUG-017/` (4 PNGs); `docs/features/FEAT-002-flutter-app/work-items/BUG-024-queued-song-artwork-not-refreshed-by-scan.md`; `docs/architecture/history/ARCH-067-2026-12-04.md`.
- Files modified: `lib/features/library/data/library_providers.dart` (+ `.g.dart`: `AlbumArtworkImages`, `albumArtworkImagesProvider`, `AlbumArtworkVersions`); `lib/features/library/data/source/library_scanner.dart` (`ScanResult.artworkChanged`), `artwork_cache.dart` (`remove` returns the albums that had thumbnails), `scan_providers.dart` (raise versions, clear the accent cache); the 16 screens' call sites (`FileImage(files(id))` → `covers(id)`): `lib/features/home/presentation/{simple,studio}/*_home_page.dart`, `lib/features/library/presentation/shared/{album,artist,genre,library,playlist,playlist_editor,select_mode,smart_playlist,tag_editor,track_info}_page.dart`, `track_options.dart`, `lib/features/search/presentation/shared/search_page.dart`, `lib/features/history/presentation/shared/{history,listening_stats}_page.dart`; tests overriding the provider (`studio_playlist_editor_test.dart`, `studio_tag_editor_test.dart`, `sleep_timer_screenshots_test.dart`) and `library_scanner_test.dart` (`artworkChanged` checks); `lib/features/home/README.md`, `lib/features/library/README.md`; regenerated `lib/features/player/data/{cast,queue}_providers.g.dart` (build_runner, kept); `docs/architecture/ARCHITECTURE.md` (v1.65); BACKLOG; CHANGELOG.
- Files deleted: none.
- Summary of change: album covers on every screen now carry the album's artwork version in their image key, raised when a scan stores or removes the album's artwork, so a cover found by a later scan shows at once, without a restart; the same scan empties the accent engine's palette cache.
- Verification: `dart format --set-exit-if-changed .` — Formatted 787 files (0 changed); `flutter analyze` — No issues found; `flutter test` (emulator closed) — 05:13 +3319: All tests passed! (3317 before + 2 new); the new widget test fails with the version pinned to 0. Emulator check: AC2.
- Follow-up WIs created: BUG-024 (Deferred).
