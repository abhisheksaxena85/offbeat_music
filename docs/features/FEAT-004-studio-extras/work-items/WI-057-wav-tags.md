# WI-057 — WAV tags: read RIFF INFO and ID3 chunks

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Done |
| Depends on | WI-056 |
| Prompt | `../prompts/WI-057.prompt.md` |
| Related ADR | ADR-005, ADR-015 |
| Created | 2026-12-03 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

Tagged WAV files show their real title, artist, album, genre, year, track number and artwork instead of the file name and folder.

## 2. Scope

**In scope**
- In the scanner's Kotlin tag reader (WI-022 / WI-042): read the RIFF `LIST`/`INFO` chunk (`INAM` title, `IART` artist, `IPRD` album, `IGNR` genre, `ICRD` year, `ITRK` or `IPRT` track) and an embedded `id3 ` / `ID3 ` chunk (ID3v2: the same frames the MP3 path reads, plus `APIC` artwork and ReplayGain `TXXX`).
- Precedence: ID3 chunk over INFO over Android's `MediaMetadataRetriever` values; text encodings: INFO is usually Latin-1 or UTF-8, decide by validity, never show mojibake for plain ASCII.
- Existing libraries: unchanged WAV files are skipped by change detection, so the first scan after this update re-reads every WAV once (a stored reader version, like WI-042's gain re-read).
- Close the BACKLOG "WAV tags" row.

**Out of scope**
- Writing tags to files (ADR-005: edits stay in the app).
- AIFF, BWF `bext` and other chunks (log as Proposed if found useful).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| android/app/src/main/kotlin/com/invospec/offbeatmusic/** (tag reader, scanner plugin) | Modify |
| lib/features/library/data/** (scanner, re-read marker) | Modify |
| lib/core/database/** (only if a column is needed; then schema + migration test) | Modify |
| test/features/library/**, test/core/database/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-057/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — Unit tests with generated WAV files: INFO only; ID3 only; both (ID3 wins); Latin-1 and UTF-8 INFO text; artwork from APIC; no tags (falls back as today). **Evidence:** `WavTagsTest` (19) and `ReplayGainTagsTest` (5), Gradle 24/24; the end-to-end fall-back in `media_store_music_source_test.dart` ("WAV tags (WI-057)" group: no tags → the track as before).
- [x] AC2 — On the emulator: a tagged WAV shows its title, artist and album in Library and Now Playing after the update's one-time re-read (screenshot). **Evidence:** `../screenshots/WI-057/before-album-file-names.png` → `after-album.png`, `after-now-playing.png` (debug build installed over the earlier one; device DB `user_version` 7).
- [x] AC3 — A full rescan of WI-052's 10 000-track library is not slower than before by more than 5 % (recorded). **Evidence:** measured by parts (owner decision 2026-12-03, emulator times too noisy): ≈ 7 µs and no extra file reads per WAV, regrouping ≤ 83 ms; under 1 % of a 38 s full scan (execution log). Real-phone run in BACKLOG "Open device checks".

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic
- [x] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [x] BACKLOG status = Done

---

## 6. Before (filled when starting)

Recorded 2026-12-03 at the start of session 1. Preconditions: no other WI `In Progress`; WI-056 `Done` (2026-12-03); ADR-005 `Accepted` (2026-11-30).

- **Tag reading today** (`android/app/src/main/kotlin/com/invospec/offbeatmusic/library/MediaStoreReader.kt`, 917 lines): title, artist, album, album artist, track, year, disc and genre come from MediaStore columns (`readItems`); the per-file pass `readFiles` opens a file with `MediaMetadataRetriever` only for a missing genre / year or an album's first picture, and with `ReplayGainTags` (WI-042: ID3v2 `TXXX` in front of MP3 / FLAC, FLAC and Ogg Vorbis / Opus comments, MP4 freeform atoms) for ReplayGain. A RIFF WAVE file matches none of `ReplayGainTags`' formats, and Android's WAV extractor reads no `LIST`/`INFO` or `id3 ` chunk, so a tagged WAV shows its file name as title, a blank artist, its folder name as album and no artwork (BACKLOG Proposed row of 2026-11-30, found in WI-022).
- **Dart side** (`lib/features/library/data/source/media_store_music_source.dart`, 523 lines): `_FileAnswer` reads `{id, genre?, year?, gain?, artwork?}`; nothing WAV-specific. No stored tag-reader version exists for WAV (WI-042's one-time gain re-read is the pattern to follow).
- **Tests:** no Kotlin unit tests exist (`android/app/src/test/` absent; no `testImplementation` in `android/app/build.gradle.kts`); WI-042's reader was checked with a scratch compile only. Last full Dart run (WI-056 close, 2026-12-03, emulator closed): `dart format` 0 changed, `flutter analyze` No issues found, `flutter test` All tests passed (+3079); only docs changed since (commit `65d680b`).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (2 sessions). |
| 2026-12-03 | Session 1 start: no other WI `In Progress`; WI-056 `Done`; ADR-005 `Accepted`. WI-057 set `In Progress`; "Before" filled. |
| 2026-12-03 | Owner instruction (2026-12-02, "always go with the recommended one"): recommended option taken. The session asks for Kotlin tests with the generator in the test, and the repo had no Kotlin test setup, so two paths outside §3 were needed: `android/app/build.gradle.kts` (one `testImplementation("junit:junit:4.13.2")` line in a new `dependencies` block) and `android/app/src/test/kotlin/com/invospec/offbeatmusic/library/**` (new). Options: (A) JVM unit tests run by Gradle, repeatable (taken); (B) a scratch compile as WI-042 did (not kept, not repeatable); (C) move the reader to Dart (against ADR-005 and this WI's scope). JUnit 4.13.2 is from 2021-02 (over 18 months): it is the final JUnit 4 release and the runner Android's local unit tests use by default, with no extra Gradle setup, and it was already in the Gradle cache; JUnit 5 would need platform-launcher setup for no gain here. |
| 2026-12-03 | Chunk reader (Kotlin, `android/app/src/main/kotlin/com/invospec/offbeatmusic/library/`): new `WavTags.kt` walks a RIFF / RF64 / BW64 `WAVE` file to its end (not only the RIFF size, since some writers add `LIST` after the audio without updating it; odd chunks padded, or not when the pad byte is missing; RF64 `ds64` audio size; at most 1024 chunks) and reads `LIST`/`INFO` (`INAM`, `IART`, `IPRD`, `IGNR`, `ICRD`, `ITRK` else `IPRT`) and the first `id3 ` / `ID3 ` chunk (ID3v2.2–2.4: title, artist, album, album artist, genre, year `TYER`/`TDRC`, track, disc, `APIC`/`PIC` (front cover, else the first; not read unless asked), ReplayGain `TXXX`). Precedence: ID3 over INFO, field by field; the answer goes over MediaStore's values in session 2. Encodings: INFO is UTF-8 when the bytes are valid UTF-8 (so plain ASCII is never changed), else Windows-1252 (Latin-1 plus the printable 0x80–0x9F characters, e.g. curly quotes); a UTF-8 or UTF-16 byte order mark is followed. ID3 text: the first non-empty value of a multi-value v2.4 frame; ID3v1 genre numbers 0–79 (`17`, `(17)`, `(RX)`, `(CR)`) become names. Raw texts (`3/9`, `2019-04-02`) are kept for Dart to read, as WI-042's gain does. To avoid a second ID3 parser, WI-042's ID3v2 walker moved from `ReplayGainTags` into new `Id3v2.kt` (open to any frame; adds `text`, `picture`, `genre` decoders) and its byte helpers into new `TagBytes.kt`; `ReplayGainTags` (in `MediaStoreReader.kt`) uses them, behaviour unchanged (regression tests below). Nothing calls `WavTags` yet (session 2). |
| 2026-12-03 | Tests (`android/app/src/test/kotlin/com/invospec/offbeatmusic/library/`): `TagTestFiles.kt` builds the files byte by byte (fmt, a 440 Hz sine, `LIST`/`INFO`, `id3 `, ID3v2.2–2.4 frames incl. unsynchronisation, MP3 frame headers, FLAC with a Vorbis comment block; fictional tags only); `WavTagsTest` (18): INFO only, ID3 only (v2.3 / v2.4), both (ID3 wins field by field, either chunk order), Latin-1 / Windows-1252, UTF-8 (with and without BOM), plain ASCII unchanged, UTF-16 INFO, APIC front cover / first picture / not asked, no tags (empty answer), not a WAV, ReplayGain from the id3 chunk, UTF-16 / UTF-16BE / v2.2 / unsynchronised ID3, genre texts, `ITRK` over `IPRT`, INFO after the RIFF size, odd chunks with and without pad byte, RF64, malformed files; `ReplayGainTagsTest` (5): MP3 ID3v2.3 behind a 20 KB picture, v2.4 data length indicator, v2.2 `TXX`, unsynchronised UTF-16, ID3 before FLAC, WAV and untagged MP3 give nothing. Run: `cd android && ./gradlew :app:testDebugUnitTest --offline` → BUILD SUCCESSFUL, 23 tests, 0 failures (`build/app/test-results/testDebugUnitTest/`). Mutation check: with INFO put over ID3, `WavTagsTest` failed; restored, green again. |
| 2026-12-03 | Session 1 checks (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` 0 changed (724 files); `flutter analyze` No issues found; `flutter test` All tests passed (+3079, as before: no Dart change this session). The Kotlin tests are not part of `flutter test`; they run with Gradle (above). Unfinished by design (session 2): call `WavTags` from `readFiles` for WAV files and feed title, artist, album, album artist, genre, year, track, disc, artwork and gain through the scan over MediaStore's values (and regroup albums / artists if needed); the one-time re-read of WAV files for existing libraries (stored reader version); emulator check with screenshot (AC2); 10 000-track timing (AC3); ARCHITECTURE.md (snapshot first: new Kotlin files and the Kotlin test setup), CHANGELOG, close and commit. AC1 is met for the reader; its "falls back as today" end-to-end part is checked once wired. |
| 2026-12-03 | Session 1/2 done: Kotlin chunk reader `WavTags` (RIFF/RF64 walk, `LIST`/`INFO` and `id3 ` chunks, ID3 over INFO, UTF-8 / Windows-1252 by validity, APIC, ReplayGain) on a shared `Id3v2` walker moved out of WI-042's `ReplayGainTags`, with 23 JVM tests on generated files (Gradle, JUnit 4); next: session 2 — Scan wiring, re-read, close |
| 2026-12-03 | Session 2 start: WI-057 still the only WI `In Progress`; the emulator (Pixel_8 API 37) had no Offbeat app installed and the Music folders OffbeatScan, OffbeatSpike, OffbeatWI026 (142 MediaStore audio rows). |
| 2026-12-03 | Grouping question (owner decision, AskUserQuestion): MediaStore gives every WAV one "unknown artist" id (seen on the emulator: all 2 010 WAV rows of `Offbeat10k` shared artist id 4057462020091213480), so names alone would put every tagged WAV of every artist in one artist entry. Options: (A) artists by name, albums stay MediaStore's per folder; (B) artists and albums by name; (C) names only. **Owner chose "Artists by name (Recommended)"** → ADR-015 (Accepted), which also approves the files it needs outside §3: `lib/features/library/domain/media_id.dart` (`MediaSource.wav`, test in `test/features/library/domain/`) and `docs/decisions/**` (ADR-015, README row, ADR-005 amendment note). |
| 2026-12-03 | Scan wiring: `MediaStoreMusicSource.readFiles` sends the WAV ids (`isWavFile`: WAV MIME types or `.wav` name) in a `wav` list; `MediaStoreReader.readFile` reads `WavTags` first, answers its texts under `wav`, its ReplayGain in place of `ReplayGainTags`' and its APIC picture as the album's artwork, and asks `MediaMetadataRetriever` only for what the tags lacked. Dart's `applyWavTags` puts title, artist, album, album artist (dropped when equal to the artist), genre, year (leading 4 digits), track and disc (leading number) over MediaStore's values; a changed artist gets the provisional `wav:<own id>`; `groupWavArtists` (new `wav_artists.dart`) regroups after each scan that wrote tracks, and an unchanged re-read keeps its stored artist id. No tags → the track as before (test). |
| 2026-12-03 | One-time re-read: schema v7 (no table change) whose migration sets `replay_gain_read = 0` on WAV rows, so the next scan re-reads them through WI-042's `ScanBaseline.gainUnread` path (a stored flag already meaning "this file's tags still need the per-file read"); schema files `drift_schema_v7.json` / `schema_v7.dart` generated, migration test from v6 added, version pins 6 → 7 in `app_database_test.dart` and `migration_test.dart`. |
| 2026-12-03 | AC3, first try: a before (`65d680b`) and after profile build alternated on the emulator with `Offbeat10k` (10 000 tracks, 2 010 tagged WAVs), app data cleared before each full scan: 36 runs, fastest 36.1 s before / 36.0 s after, medians 38.6 s / 47.6 s, runs spread 36–84 s in two bands on both builds → too noisy to show a 5 % difference. **Owner decision (AskUserQuestion): "Measure the parts (Recommended)"** (other options: more emulator runs; a phone run). |
| 2026-12-03 | AC3 by parts. A JVM benchmark over the 2 000 generated WAVs showed the first `WavTags` made 47 540 small reads (about 24 per file, each a storage round trip on Android) against `ReplayGainTags`' one 12-byte read per file; added `blockSource` (`TagBytes.kt`: an 8 KiB read-ahead buffer, test `blockSourceGivesTheSameBytesWithFewerReads`) → 1 read per file. Then, 5 rounds: `ReplayGainTags` 51.8–64.1 ms, `WavTags` 65.8–71.7 ms per 2 000 files (≈ 7 µs more per file); file reads 2 000 in both. The `MediaMetadataRetriever` open happens in both builds for these files (artwork / year), and is skipped for the year when the tags give it. Dart `groupWavArtists` on 10 000 tracks / 2 000 WAVs: 55–83 ms when moving, 0 ms when nothing moves. Total added work well under 1 % of a 38 s full scan, so AC3 is met on the parts; a real-phone run is listed in BACKLOG "Open device checks" (WI-057) for the owner. |
| 2026-12-03 | AC2 on the emulator (debug builds): two WAVs with ID3 + INFO tags (fictional "Marrow & Pine", album "Harbour Takes", 2021, APIC cover; one INFO title in Latin-1, "Café Lanterns"; one with ID3 title "Low Tide Signal" over a different INFO title) pushed to `Music/OffbeatWI057`. Before build: file names `take_01` / `take_02`, no artist, no cover (`before-album-file-names.png`). After build installed over it (v7 migration, one-time re-read): album "Harbour Takes" by "Marrow & Pine", 2021, both titles right, the cover, Now Playing right (`after-album.png`, `after-now-playing.png`). Device database: `user_version` 7; both tracks `artist_id wav:24275`, artists row `wav:24275 \| Marrow & Pine \| 2`, `replay_gain_read` 1; the other WAVs (OffbeatScan) joined their MP3s' MediaStore artist ids. |
| 2026-12-03 | Bug found: Home's album tile kept the placeholder after the re-read stored the cover (names updated; `after-home-right-after-reread.png`); after an app restart the cover showed everywhere. Does not block AC2 (title, artist, album) → **BUG-017** logged `Deferred` (owner rule 2026-12-01). |
| 2026-12-03 | Emulator restored: app uninstalled (it was not installed at the start), `Music/OffbeatWI057` files and their MediaStore rows deleted (142 rows, as found), emulator shut down; the `before-tree` worktree removed. `Offbeat10k` had already been removed after the timing runs. |

## 8. After (filled when closing)

Closed 2026-12-03 (session 2).

- Files created:
  - Kotlin: `android/app/src/main/kotlin/com/invospec/offbeatmusic/library/WavTags.kt`, `Id3v2.kt`, `TagBytes.kt`; tests `android/app/src/test/kotlin/com/invospec/offbeatmusic/library/TagTestFiles.kt`, `WavTagsTest.kt`, `ReplayGainTagsTest.kt`.
  - Dart: `lib/features/library/data/source/wav_artists.dart`; `test/features/library/data/source/wav_artists_test.dart`; `test/core/database/schemas/drift_schema_v7.json`, `test/core/database/generated/schema_v7.dart`.
  - Docs: `docs/decisions/ADR-015-wav-tags-group-artists-by-name.md`, `docs/architecture/history/ARCH-061-2026-12-03.md`, `docs/features/FEAT-004-studio-extras/work-items/BUG-017-artwork-not-shown-until-restart.md`, `docs/features/FEAT-004-studio-extras/screenshots/WI-057/` (4 PNGs).
- Files modified:
  - Kotlin: `MediaStoreReader.kt` (WAV read in `readFile`; `ReplayGainTags` on `Id3v2`), `MusicLibraryPlugin.kt` (`wav` argument), `android/app/build.gradle.kts` (JUnit 4.13.2, test only).
  - Dart: `lib/features/library/data/source/media_store_music_source.dart`, `library_scanner.dart`, `lib/features/library/domain/media_id.dart`, `lib/core/database/app_database.dart` (+ `.g.dart`, doc only), `tables/library_tables.dart` (doc), `lib/features/library/README.md`.
  - Tests: `media_store_music_source_test.dart`, `media_id_test.dart`, `app_database_test.dart`, `migration_test.dart`, `generated/schema.dart`.
  - Docs: `ARCHITECTURE.md` (v1.59), `docs/decisions/README.md`, `ADR-005` (amendment note), BACKLOG, CHANGELOG, this file.
- Outside §3, with approval: `media_id.dart` + its test and `docs/decisions/**` (ADR-015, owner 2026-12-03); `build.gradle.kts` and `android/app/src/test/**` (owner instruction: recommended option taken, session 1).
- Files deleted: none (the temporary benchmark test was removed before closing).
- Summary of change: the scan reads tagged WAV files' RIFF `INFO` and `id3 ` chunks in Kotlin (ID3 over INFO, over MediaStore), with artwork and ReplayGain; WAV songs join artists by name (ADR-015); schema v7 makes existing libraries re-read their WAVs once.
- Verification (2026-12-03, emulator closed): `dart format --set-exit-if-changed .` 0 changed (727 files); `flutter analyze` No issues found; `flutter test` All tests passed (+3091, was +3079); `cd android && ./gradlew :app:testDebugUnitTest --offline` 24 tests, 0 failures.
- Follow-up WIs created: BUG-017 (Deferred); BACKLOG "Open device checks" → WI-057 phone scan timing.
