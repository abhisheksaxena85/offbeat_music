# BUG-017 — An album's cover found by a later scan does not show until the app restarts

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 (found there; the code is FEAT-002's) |
| Status | Deferred (owner rule 2026-12-01, moved 2026-12-03: fixed in the bug-fix phase after FEAT-004 and FEAT-005, i.e. after WI-068) |
| Depends on | WI-068 (bug-fix phase starts after it) |
| Related | WI-022 (artwork cache), WI-033 / WI-031 (screens showing covers), WI-057 (found there) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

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

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — A widget test: an album shown with no artwork file, then the file written and the scan's notification sent → the cover is drawn without rebuilding the app.
- [ ] AC2 — On the emulator, the steps in §2 show the cover on Home without a restart (screenshot).

## 6. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Logged in WI-057 session 2 (Deferred, owner rule 2026-12-01). Does not block WI-057: AC2 needs the title, artist and album, which update without a restart. |

## 8. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
