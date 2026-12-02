# WI-042 — Playback settings: gapless, speed, normalise volume

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-041 |
| Prompt | `../prompts/WI-042.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

Playback settings work in both modes: gapless, speed and normalise volume (ReplayGain tags, plus Android loudness enhancer), with Simple's three switches and Studio's full screen.

## 2. Scope

**In scope**
- ReplayGain read during scan (track gain, album gain); applied as player volume
- Speed 0.5–2.0 with the steps drawn
- Gapless on/off
- Simple Settings switches wired (crossfade switch wired in WI-043)
- Hidden per ADR-008: mono

**Out of scope**
- Anything not listed above

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-042/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Unit tests for gain → volume conversion with clipping protection.
- [x] AC2 — Widget tests; screenshot compared with `B-S51-PlaybackSettings`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-042: Playback settings: gapless, speed, normalise volume`

---

## 6. Before (filled when starting)

Started 2026-12-02. No other WI In Progress; WI-041 (dependency) Done 2026-12-02; ADR-001/002/003/006/007/008 Accepted. Android only (ADR-009).

Owner approvals for files outside §3 (2026-12-02): the Kotlin plugin of WI-019 / WI-022 (`android/app/src/main/kotlin/com/example/offbeat_music/library/MediaStoreReader.kt`, `MusicLibraryPlugin.kt`) and `lib/core/database/**` with their tests (`test/core/database/**`, incl. the v6 schema dump and generated helpers) — schema v6 for the ReplayGain values, as WI-055 did; `lib/app/startup/app_startup.dart` + `lib/app/startup/README.md`, one `ref.watch(playbackSettingsSyncProvider)` in `appReady` beside the equalizer's (asked in session 1, "Add line to app_startup").

Files that will change and what they do now:
- `MediaStoreReader.kt` / `MusicLibraryPlugin.kt`: `readFiles` opens a file with `MediaMetadataRetriever` for genre, year and the embedded picture only; ReplayGain is not read (the retriever does not expose it).
- `lib/core/database/app_database.dart`, `tables/library_tables.dart`: schema v5; `tracks` has no gain columns.
- `lib/features/library/domain/track.dart`, `data/track_rows.dart`, `data/drift_track_repository.dart`, `data/source/{library_rows,library_scanner,music_source,media_store_music_source}.dart`: a track carries no gain; the scan reads only items whose date / generation changed (`ScanBaseline.needsRead`).
- `lib/features/player/domain/playback_engine.dart`, `data/just_audio_engine.dart`: no speed, no notice of an item ending into the next; volume only for ducking and the sleep fade.
- `lib/features/player/data/offbeat_audio_handler.dart`: volume = sleep fade × duck; `playbackState.speed` always 1; the queue always runs gapless (one just_audio playlist).
- `lib/features/player/data/audio_startup.dart`: the player's audio pipeline holds the equalizer only.
- `lib/features/player/data/media_items.dart`: queue items carry the URI and artwork id.
- Settings (WI-039): `gaplessSettingProvider`, `normaliseVolumeSettingProvider`, `playbackSpeedSettingProvider` store values; nothing plays them. Simple Settings shows the three switches; Studio Settings links to S-51 (a placeholder route); the Studio tab's Speed tile shows the stored speed.

Current results (before any change; emulator closed, `adb devices` empty):
- `flutter analyze`: No issues found.
- `flutter test`: 2463 passed, 1 failed — `test/features/settings/presentation/storage_sheet_test.dart` "Clear cache empties both caches and scans every file again" (the summary kept no message); run alone right after: 3/3 passed. Not one of the known load-sensitive tests; watched in this WI's runs (logged as a BUG if it fails again).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Owner decision (asked in session 1): `playbackSettingsSyncProvider` is started by one `ref.watch` in `lib/app/startup/app_startup.dart` `appReady`, beside the equalizer's ("Add line to app_startup"); README line added. |
| 2026-12-02 | ReplayGain read where the scan already reads the file: `MediaStoreReader.readFiles` takes `gain` ids and opens each through `openFileDescriptor` with `ReplayGainTags` (ID3v2.2–2.4 `TXXX`/`TXX` incl. unsynchronisation, UTF-16, extended header, compressed / encrypted frames skipped; FLAC Vorbis comments, also behind an ID3 tag; Ogg Vorbis and Opus comment headers across pages, other streams' pages skipped; MP4 `moov/udta/meta/ilst/----`, 64-bit atoms; big frames, pictures and audio skipped by seeking). Raw texts go to Dart, `ReplayGain.fromTags` reads the numbers (±51 dB, peak 0–10, Opus R128 Q7.8 + 5 dB). Every track the scan reads is now opened once for its tags (before: only for a missing genre / year or an album's first picture), so a scan of new files opens each file. |
| 2026-12-02 | Kotlin check without the emulator: `ReplayGainTags` copied verbatim from `MediaStoreReader.kt` into a scratch file, compiled with the Kotlin 2.2.20 compiler from the Gradle cache and run on 12 generated files (ffmpeg sine waves, fictional tags: MP3 ID3v2.3 / v2.4 with a cover, FLAC with a picture, Ogg Vorbis with a ~150 KB picture comment spanning pages, Opus R128; hand-built: unsynchronised UTF-16 v2.3 behind an `FF E0` PRIV frame, v2.2 `TXX`, ID3 before FLAC, MP4 freeform after a 64-bit `mdat`, a malformed tag, an untagged MP3): every expected value, `{}` for the last two. The MP4 is synthetic (ffmpeg cannot write `----` atoms). `./gradlew :app:compileDebugKotlin`: BUILD SUCCESSFUL. A run on the emulator (device harness) is left for session 2. |
| 2026-12-02 | Schema v6 (owner approval 2026-12-02): `tracks.replay_gain_{track_db,track_peak,album_db,album_peak}` (nullable) and `replay_gain_read` (default true; the migration sets it to 0 on the tracks stored before). `ScanBaseline.gainUnread` makes the next scan read those tracks once even when unchanged (`LibraryScanner` builds it); `trackRowFor` writes `replay_gain_read = true`, so the stored row differs and is written. Tests: migration v5 → v6 (old track: no gain, not read; a new row reads true), the scanner reads 4 unchanged tracks once after the migration, stores their gain, then the next scan reads and writes nothing; `needsRead` with and without generations. |
| 2026-12-02 | Player: `Loudness.of` (AC1): album gain while a queue started from an album plays unshuffled (`PlaySourceKind.album`, shuffle off), else track gain; the other one (with its own peak) when one is missing; clipping protection at the tag's peak; a gain above 0 dB becomes a loudness-enhancer boost (just_audio caps the volume at 1.0; ADR-006: "Android also `AndroidLoudnessEnhancer`"), capped at 12 dB (no peak to check against otherwise); volume at least 0.01. Handler volume = sleep fade × duck × gain; the gain follows the current item (applied when the item changes, so the first few ms of a new song still play at the previous gain with gapless on). `AndroidDeviceLoudness` sits after the equalizer in the audio pipeline. Speed: `setSpeed` (0.5–2.0, pitch kept) and `playbackState.speed`, so the position moves at that speed. |
| 2026-12-02 | Gapless off (decided with the recommended option, owner rule "take the recommended option"): the engine reports `autoAdvances` (just_audio's `autoAdvance` discontinuity); with gapless off the handler pauses at the start of the next item for 2 s (`songGap`, the usual pause between CD tracks), showing playing at speed 0, then plays; no pause on a skip, a jump or repeat one; play, pause, stop, a seek or skip (which plays on at once), a new queue, a call (resumes after it) or headphones going away end it. ADR-006's "gapless: one just_audio playlist" stays for gapless on. |
| 2026-12-02 | `lib/features/player/data/equalizer_providers.g.dart` was one doc comment behind its source since WI-041; `build_runner` regenerated it (generated file, no code change). |
| 2026-12-02 | Verification (session 1, emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2519 passed, 1 failed — the search benchmark (`search_benchmark_test.dart`, known load-sensitive, BUG-007), run alone right after: passed (slowest median 31.7 ms < 50 ms). The `storage_sheet_test.dart` failure seen in "Before" did not recur. New tests: `replay_gain_test.dart` (10), `loudness_test.dart` (14, AC1), `offbeat_audio_handler_playback_settings_test.dart` (19), `playback_settings_providers_test.dart` (3), plus additions to the scanner, MediaStore source, music source, media items, migration and database tests. |
| 2026-12-02 | Unfinished by design (session 2): Studio's Playback settings screen (`B-S51-PlaybackSettings`; S-51 is still a placeholder route) with speed steps, mono hidden (ADR-008), Simple's switches checked against the wiring, widget tests and screenshots (AC2); the device-harness run of the tag reader on the emulator; ARCHITECTURE.md (snapshot first: schema v6, new files), CHANGELOG, close. |
| 2026-12-02 | Session 1/2 done: ReplayGain read during scan (Kotlin tag reader for ID3 / Vorbis / FLAC / Opus / MP4, schema v6 with migration test and a one-time re-read of existing tracks), gain applied as volume with clipping protection plus the Android loudness enhancer for boosts, speed 0.5–2.0, gapless on / off (2 s pause), all wired from the stored settings at start-up; gain conversion tests pass; next: session 2 — Settings screen and close |
| 2026-12-02 | Session 2 start: WI-042 still the only WI In Progress; session 1's work uncommitted as planned. |
| 2026-12-02 | S-51 built from `B-S51-PlaybackSettings.dc.html`: `StudioPlaybackSettingsView` (settings feature, Studio only like S-61) + `PlaybackSettingsPage`, route `playback` in `shell_routes.dart` (placeholder replaced; Simple's location still goes to Settings, WI-027). Shown: "Playback", Gapless playback, Normalise volume + sub-line, Speed (0.75×, Normal, 1.25×, 1.5×: the steps drawn; a speed stored otherwise, 0.5–2.0, selects none), When something interrupts (Resume after a call, Pause when headphones disconnect; already applied by the handler since WI-024). Left out: the Crossfade slider (WI-043's scope: "Length 1–12 s (Studio slider)"), Mono audio and the Quality group (ADR-008). New strings in `app_en.arb`; speed labels reuse `studioHubSpeedText` (the Studio tab's). |
| 2026-12-02 | Owner approval (asked in session 2, "Yes, update it"): `test/app/routes/route_table_test.dart` gets the import and one `/playback` → `PlaybackSettingsPage` case, as WI-041 did for `/equalizer`. |
| 2026-12-02 | Emulator (API 37 Pixel_8, data backed up first): the installed DB was schema v4 with 142 tracks; 11 fictional tagged files pushed to `Music/OffbeatRG` (session 1's set). After launch the start-up rescan left schema v6, 153 tracks all `replay_gain_read = 1`, and the gains read from the real files: MP3 ID3 v2.3 / v2.4 and FLAC (also behind ID3) and Ogg Vorbis −6.54 / 0.988 / −7.1 / 0.999, ID3 v2.2 album +1.5, unsynchronised UTF-16 v2.3 −3.21 / 0.5, Opus track 0 / album +6 (R128 −1280 / 256), MP4 freeform −8 / 0.75 / −9; untagged and malformed: none. S-51 opened from the Studio tab's Speed tile, no exception in logcat. Normalise on + 1.25× from the screen: stored; media session `speed=1.25`; `dumpsys media.audio_flinger`: Loudness Enhancer on the player's session `Enabled y` for id3v22 (+1.5 dB), `n` for the untagged song. Gapless off, album played in order: each next song at position 0, PLAYING at speed 0.0 for about 2.2 s, then 1.25. Settings put back to defaults from the screen, test files deleted (MediaStore rows too), emulator closed. Listening checks added to BACKLOG "Open device checks". |
| 2026-12-02 | Bug found (owner rule 2026-12-01): `storage_sheet_test.dart` "Clear cache…" failed again in the full run (line 101: the artwork folder still there; its `settle` gives real file deletes ~300 ms) → BUG-012 (`Deferred`). Not caused by WI-042 (it failed in "Before") and does not affect WI-042's criteria. BACKLOG "Next IDs" also corrected (ARCH snapshot was ARCH-047; ARCH-049 is now used). |
| 2026-12-02 | Verification (session 2, emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2528 passed, 3 failed — accent "UI isolate stays free" (WI-016 / BUG-006, known), search benchmark (BUG-007, known), storage sheet (BUG-012, logged now); the three files run alone right after: 20/20 passed. |

## 8. After (filled when closing)

Closed 2026-12-02 (two sessions). Android only (ADR-009): no iOS step was run; iOS criteria and the iOS simulator run: N/A (ADR-009).

**Files created**
- `lib/features/library/domain/replay_gain.dart` — `ReplayGain` (tag values, `fromTags`, parsing, dB ↔ linear).
- `lib/features/player/domain/loudness.dart` — `NormalisedGain`, `Loudness.of`, `DeviceLoudness` port.
- `lib/features/player/data/android_device_loudness.dart` — `AndroidDeviceLoudness` (just_audio `AndroidLoudnessEnhancer`).
- `lib/features/player/data/playback_settings_providers.dart` (+ `.g.dart`) — `playbackSettingsSyncProvider`.
- `lib/features/settings/presentation/shared/playback_settings_page.dart`, `presentation/studio/studio_playback_settings_view.dart` — S-51.
- Tests: `test/features/library/domain/replay_gain_test.dart`, `test/features/player/domain/loudness_test.dart`, `test/features/player/data/offbeat_audio_handler_playback_settings_test.dart`, `test/features/player/data/playback_settings_providers_test.dart`, `test/features/settings/presentation/playback_settings_test.dart`, `test/features/settings/presentation/playback_settings_screenshots_test.dart`; `test/core/database/schemas/drift_schema_v6.json`, `test/core/database/generated/schema_v6.dart`.
- `docs/features/FEAT-002-flutter-app/screenshots/WI-042/B-S51-PlaybackSettings.png`, `B-S51-PlaybackSettings-light-emulator.png`; `docs/features/FEAT-002-flutter-app/work-items/BUG-012-storage-sheet-test-under-load.md`; `docs/architecture/history/ARCH-049-2026-12-02.md`.

**Files modified**
- Kotlin (owner approval): `MediaStoreReader.kt` (`readFiles` gain ids, `readGain`, `ReplayGainTags`), `MusicLibraryPlugin.kt` (`gain` argument).
- Database (owner approval): `app_database.dart` (v6 step), `tables/library_tables.dart` (gain columns, `replay_gain_read`), `app_database.g.dart`; tests `migration_test.dart`, `app_database_test.dart`, `generated/schema.dart`.
- Library: `domain/track.dart` (`replayGain`), `data/track_rows.dart`, `data/drift_track_repository.dart`, `data/source/{library_rows,library_scanner,music_source,media_store_music_source}.dart`.
- Player: `domain/playback_engine.dart`, `data/{just_audio_engine,offbeat_audio_handler,media_items,audio_startup}.dart`, `README.md`; `data/equalizer_providers.g.dart` regenerated (stale since WI-041, comment only).
- Start-up (owner approval): `lib/app/startup/app_startup.dart` (+ `.g.dart`), `README.md`. Routes: `lib/app/routes/shell_routes.dart`. Strings: `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`). Settings `README.md`.
- Tests: `fake_playback_engine.dart`, scanner / MediaStore source / music source / media items tests, `test/app/routes/route_table_test.dart` (owner approval).
- Docs: this file, `BACKLOG.md`, `CHANGELOG.md`, `ARCHITECTURE.md` (v1.47).

**Files deleted:** none.

**Summary:** ReplayGain is read during the scan where the file is already opened (Kotlin tag reader for ID3 / FLAC / Ogg Vorbis / Opus / MP4), stored in schema v6, and read once more for tracks stored before. With "Normalise volume" on, each song plays at its gain (album gain for an album in order), clipped at its peak, turned down by the player's volume and up by Android's loudness enhancer. Speed 0.5–2.0 (pitch kept) and gapless on / off (a 2 s pause) apply from the stored settings at start-up and on every change. Studio's S-51 screen stores them; Simple's switches on Settings drive the same settings.

**Acceptance criteria — evidence**
- AC1 — `loudness_test.dart` (14 tests): negative gain → volume, positive → boost, 0 dB unity, peak caps the boost, peak above 1 lowers the volume, peak × gain ≤ 1.0 over a grid, 12 dB cap without peak, minimum volume, track / album choice and fallback with its own peak; `replay_gain_test.dart` (10) for the tag texts; `offbeat_audio_handler_playback_settings_test.dart` (19) for volume / boost / speed / gapless in the handler. All pass.
- AC2 — `playback_settings_test.dart` (10): copy in order and defaults, no Crossfade / Mono / Quality, speed step stored and reaching the engine, unknown speed selects none, switches stored, Back, Simple's location → Simple Settings with its switches stored, layouts at 360 × 640 and 430 × 932 × text 1.0 / 2.0 with no overflow. Screenshot `B-S51-PlaybackSettings.png` (render, 390 × 844, dark, Studio tab) compared with the built `.dc.html` and `studio-5-tools.png`; emulator capture in the light theme (the emulator's stored theme). Differences:
  - Crossfade slider not shown — intentional (WI-043 builds crossfade and its length slider).
  - Mono audio switch not shown — intentional (ADR-008).
  - Quality group (Streaming, Downloads) not shown — intentional (ADR-008: no streaming in v1, no downloads from local files).
  - Normalise volume drawn on; the app's default is off — intentional (owner decision 2026-11-30, `SettingsDefaults.normaliseVolume`); the render uses the artboard's values.
  - Everything else (title, rows, sub-line, separators, the segmented speed with Normal selected, captions, interruption rows, the dock on the Studio tab) matches; "Pause when headphones disconnect" wraps to two lines on both.

**Verification**
- `dart format --set-exit-if-changed .`: exit 0. `flutter analyze`: No issues found.
- `flutter test` (emulator closed): 2528 passed, 3 failed — the known load-sensitive accent timing test (BUG-006) and search benchmark (BUG-007), and the storage sheet test (BUG-012, logged now; it failed before WI-042 too); those three files alone: 20/20 passed.
- `./gradlew :app:compileDebugKotlin`: BUILD SUCCESSFUL; `flutter build apk --debug`: built and run on the API 37 emulator (see the execution log).
- Kotlin tag reader also run off-device on 12 generated files (session 1 log).

**Residual risks / follow-up**
- Listening checks (normalise by ear, gapless by ear) are in BACKLOG "Open device checks" (WI-052's phone list).
- A full scan now opens every file once more for its tags (a first scan or a full rescan takes longer; the emulator's 153-track rescan took about 5 s after ready).
- The gain changes when the item changes, so with gapless on the first few milliseconds of a new song play at the previous song's gain.
