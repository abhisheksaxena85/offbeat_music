# Changelog

Newest first. Every entry references the WI/BUG that produced it. Entries are never edited after the WI closes — add a new entry to correct one.

## Unreleased

### 2026-12-01 — WI-024: Audio engine: background playback, media controls, lock screen
- Background audio (`lib/features/player/`, ADR-006): `OffbeatAudioHandler` (audio_service) is the only code that drives the player, one just_audio `AudioPlayer` behind `PlaybackEngine` (tests use a fake). Set queue (start item and position), play, pause, seek, stop, skip next / previous in play order (previous restarts the track after 3 s), skip to a queue item, play from an index; shuffle starts at the chosen track (`StartFirstShuffleOrder`); repeat off / all / one (repeat one loops on its own, skips move on); after the end of the queue, play starts it again.
- Gapless: the queue is one just_audio playlist; the handler sends nothing when one track runs into the next. Checked with a generated sine wave cut in two at a peak: one AudioTrack and 0 underruns over 21 joins on the API 37 emulator.
- Missing files (owner decision, option A): every file is checked before the queue reaches just_audio (Kotlin `SourceCheckPlugin`, channel `offbeat/player_sources`: one MediaStore query per volume plus a file check, 1000 tracks in 172–394 ms on the API 30 emulator), because just_audio 0.10.6 never finishes loading a playlist with a missing file after the first one and reports nothing; files that cannot be opened are left out and reported on `failures`; a track that fails while playing is skipped. Known limit (`Proposed`): a file deleted after its queue was set still stalls just_audio.
- Interruptions (audio_session, set up for music): a call pauses and, with "Resume after a call" on, playback resumes after it; another music app pauses it for good; ducking on Android 7 and older (newer Android ducks itself); unplugged headphones pause with "Pause when headphones disconnect" on. just_audio's own handling is off so the S-51 settings apply.
- Android: `MainActivity` now extends `AudioServiceActivity` (owner decision; a plain activity made audio_service run `main()` a second time); foreground service of type `mediaPlayback`, media-button receiver, wake-lock and foreground-service permissions; notification icon from the S-01 mark (placeholder until WI-053); `res/raw/keep.xml` (owner decision) so release builds keep the notification icons; the service stays in the foreground while paused (Android 12+ refuses to bring it back from the background after a call). Notification channel "Playback" with its description in `app_en.arb` (owner decision). `main.dart` loads the settings store, starts audio and overrides `audioHandlerProvider`. Queue items come from library tracks (`OffbeatMediaItems.fromTrack`: title, artist, album, length, local artwork file).
- Checked on the Pixel 8 emulator (API 37): notification and lock-screen controls, media and headset keys, 10 minutes with the screen off, ringing and answered calls with the screen locked, swiping the app away while playing / paused, a release build. iOS N/A (ADR-009). Left for a phone (`Proposed`): unplugging headphones, listening at the join.
- Packages: `just_audio` 0.10.6, `audio_service` 0.18.19, `audio_session` 0.2.4. Device harnesses in `test/features/player/device/`. 112 new tests (1034 in total). ARCHITECTURE.md v1.11 (snapshot `ARCH-013`).

### 2026-11-30 — WI-023: Library queries and search
- Library lists for the screens (`lib/features/library/`): playlists, albums, artists and songs in the orders the Library offers (recent = last played, then newest added; A–Z; artist; date added; the artist order for songs and albums only), genres, recently added; album tracks, an artist's albums, popular tracks by play count and all tracks; a genre's tracks, popular tracks, new albums and artists. A–Z folds case and Latin accents ("Élan" sorts with E, not after Z). Every list is a stream that refreshes when the library, plays, likes, playlists or tag edits change, with a Riverpod provider each.
- Folder tree: one root per storage volume, named by kind (internal storage or removable, numbered when there are several) and never by the raw volume id; the same relative folder on the phone and on a card stays two folders. Each folder lists its subfolders (songs below, subfolders, the artist when all songs share one) and its own tracks.
- Pins (owner decision 2026-11-30): new table `pins` (drift schema v3, migration tested) for Liked songs, albums, artists and playlists, oldest first; a pin whose album or playlist is gone stays stored but is not shown. `appDatabaseProvider` in `lib/core/database/` (owner decision), overridden with the opened database.
- Search (`lib/features/search/`, new): every word matches the start of a word, case and accents ignored, on FTS5 prefixes; results ranked exact > prefix > contains > all words > found by artist or album; a top result (best match; artist, album, playlist, song on a tie; none for a lyrics-only search) and groups for songs, albums, artists, playlists and lyrics; a lyric match returns its line with the matched words to highlight (LRC tags removed; the words must be on one line). Recent searches: newest first, one per query ignoring case, accents and punctuation, at most 10, remove one or clear all.
- Benchmark (AC3): search over 10 000 tracks with 2 000 lyrics, median of 7 per query on a desktop test run: 3.7–31.9 ms ("s", the broadest, 31.9 ms; budget 50 ms). Got there by reading songs found only by artist or album only when title matches leave room, folding ASCII text without per-character work and a hand-written word scanner.
- 150 new tests (922 in total), on a seeded library of 240 fictional tracks. ARCHITECTURE.md v1.10 (snapshot `ARCH-012`). No package added. iOS N/A (ADR-009).

### 2026-11-30 — WI-022: Library scanner (platform channels, permission, artwork)
- `lib/features/library/data/source/`: `MusicSource` interface (check / request access without and with the system dialog, scan as a stream of batches ending in the list of every item present, artwork and lyrics on demand) and `MusicAccess` granted / limited / denied / revoked (denied becomes revoked when the library already holds tracks; a scan without access touches nothing).
- Android plugin inside the app (`android/.../library/`, channel `offbeat/music_library`, added in `MainActivity` with the owner's OK): permission request (`READ_MEDIA_AUDIO` on API 33+, `READ_EXTERNAL_STORAGE` up to 32), a cheap listing of every music item, full rows read by id in pages, and a per-file pass with `MediaMetadataRetriever` for new or changed files: genre on API 24–29 (no `GENRE` column there), year when MediaStore has none (FLAC and OGG `DATE`), one embedded picture per album scaled to 256 and 1024 px. Read only; no audio file is ever written.
- `LibraryScanner`: progress events, writes only tracks that differ (250 per transaction; a rescan with no changes writes nothing), removes tracks that are gone, derives albums, artists, genres and folders, and rescans incrementally by `DATE_MODIFIED` plus MediaStore generations with volume marks kept in a new table (drift schema v2, `library_scan_marks`, migration tested; owner review). A scan stopped part-way loses nothing.
- Album artwork thumbnails in `<app support>/artwork` (`ArtworkCache`), stored before their tracks, removed with their album or, after a full scan, when no file has a picture any more. Lyrics: the sidecar `.lrc` next to the file (Android exposes no embedded lyrics; `requestLegacyExternalStorage` for Android 10). Folders start with their storage volume, so the same folder on the phone and on a memory card stays two folders (owner decision).
- Checked on API 30 and API 37 emulators with a generated 1000-track library in MP3, FLAC, M4A, OGG and WAV (plus 50 tracks on an emulated memory card, and the API 24–29 / 28 column paths emulated): every track stored with its tags and every album with a picture gets thumbnails; full scan 10.0–10.4 s on API 30, rescan about 0.03 s. WAV tags do not come through (Android reads none); logged `Proposed` with a faster per-file pass. Real-phone checks are left to WI-051. iOS parts N/A (ADR-009).
- Device harness `test/features/library/data/source/device/` (scan harness and test-library generator). 105 new tests (772 in total). ARCHITECTURE.md v1.9 (snapshot `ARCH-011`). No package added.

### 2026-11-30 — WI-021: Settings store
- `lib/features/settings/`: every setting drawn on the Settings, Appearance, Playback, Equalizer and Sleep timer artboards has a typed getter and setter on `SettingsRepository` (on `shared_preferences`, ADR-004) and a keep-alive Riverpod provider: mode (unanswered until "Simple or Studio?"), first run, theme, accent source, fixed colour, true black, reduce motion, sleeve corners, crossfade on/off and length, gapless, normalise volume, speed, resume after a call, pause when headphones disconnect, equalizer per output route (`eqSettingProvider(routeId)`), sleep-timer custom length and fade-out, included and excluded music folders.
- Defaults as drawn (dark theme, crossfade on at 6 s, gapless on, speed Normal, sleeve corners Soft, sleep timer 25 min with fade-out) and, where the artboards disagree or show sample data, as the owner decided on 2026-11-30: normalise volume off; the equalizer off on Flat for every route.
- Owner decision 2026-11-30: "One fixed colour" is a choice of the four `B-S61` swatches (`FixedAccent`, default Brass); light-theme accents at HCT tone 40 (periwinkle `#505A9A`, coral `#944934`, mint `#386848`; Brass keeps `#7A5A00`), all passing the §9 contrast rules.
- Settings are read synchronously from a store loaded once before the first frame; a change is stored before listeners hear it, and they hear it once; unreadable or out-of-range stored values read as the default; a refused write throws `SettingsWriteException` and leaves the old value. Not stored (deferred, ADR-008): mono, bass boost, wider stereo, streaming and download quality.
- `lib/core/README.md` and `lib/features/README.md` brought up to date (owner decision). 71 new tests (667 in total). ARCHITECTURE.md v1.8 (snapshot `ARCH-010`). No package added.

### 2026-11-30 — WI-020: Domain models and local database
- Domain models (pure Dart, value equality) in `lib/features/{library,playlists,history,player}/domain/`: `MediaId` (`ms:<MediaStore id>`, stable across rescans), Track, Album, Artist, Genre, Folder, TagOverride, LyricsCacheEntry, RecentSearch, Playlist, PlaylistEntry, SmartPlaylistRule (sealed conditions), Like, PlayEvent, EqPreset (7 bands ±12 dB, five built-ins). `EqPreset` lives in `features/player/` (owner exception to the file list).
- drift schema v1 in `lib/core/database/`: 14 tables, 12 indices, foreign keys on (cascade only for playlist entries and rules; no foreign key from user data to `tracks`, so a rescan never drops likes, history or edits), dates as ISO-8601 text written in UTC with whole milliseconds. `build.yaml` (owner approvals): `store_date_time_values_as_text`, `sqlite_modules: [fts5]`.
- FTS5 search table over title, artist, album (tag overrides applied) and cached lyrics, case- and accent-insensitive, kept in sync by triggers on tracks, overrides and lyrics; user input is quoted word by word, so search syntax cannot be injected. Checked on the Android emulator: the bundled SQLite 3.53.4 has FTS5 and every search check passed.
- Repository interfaces in `domain/`, drift implementations in `data/` returning domain models only: tracks with tag overrides applied on read, albums, artists, genres, folders, lyrics cache, recent searches, search, playlists with ordered entries (insert / move / remove keep positions 0…n-1), smart rules, likes, play history, EQ presets.
- Migration harness on drift's schema tools (`test/core/database/migration_test.dart`, exported schema v1). Found and fixed on the way: drift's schema validation skips anything named `<fts table>_…`, so the search view and triggers are named `search_source` / `search_sync_*` and a test proves validation catches a missing one.
- 146 new tests (596 in total). ARCHITECTURE.md v1.7 (snapshot `ARCH-009`). No package added.

### 2026-11-30 — WI-019: Spike: reading the music library on Android and iOS
- Throwaway spike app `spikes/library_access/` (own pubspec; the main app does not import it): a Kotlin method channel asks for `READ_MEDIA_AUDIO` (`READ_EXTERNAL_STORAGE` up to API 32), lists the first 50 tracks from `MediaStore.Audio` and reads one embedded cover with `MediaMetadataRetriever`; tapping a row plays its `content://` URI through just_audio 0.10.6 (spike only). `tool/make_test_audio.sh` makes 60 fictional sine-wave MP3s for the emulator. 16 tests with fakes.
- Result on an Android 17 (API 37) emulator: 50 of 60 tracks listed with title, artist, album and duration (query 68–143 ms cold, 3–9 ms warm), artwork 40–51 ms cold, playback load 804 ms cold / 117–150 ms warm, whole files played. **ADR-005 holds on Android**; a "Spike result" section was added to ADR-005. Report: `docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md`.
- iOS: the WI was `Blocked` for lack of an iPhone, then resumed after the owner decided Android only (ADR-009). The Swift channel written in session 2 was never run against a library and is not pursued; the iOS criterion is N/A (ADR-009).
- ARCHITECTURE.md v1.6 (snapshot `ARCH-008`): platforms Android only, `spikes/` recorded. No app code or app package changed.

### 2026-11-30 — WI-018: Component kit 2: music components and component gallery
- `lib/design/components/music/`: artwork (sleeve corners by size, artist circle, placeholder, thumbnails decoded at display size and shared through the image cache), list row and track row (60 / 52 px by mode, current track in the accent, numbers that turn into animated equalizer bars, more / duration / drag trailing), equalizer bars, tile, card, shelf, seek bar (start / change / end callbacks, thickens under the finger, time above the thumb while dragging, slider semantics, arrow keys), frosted surface, sheet scaffold (28 px corners, handle, pinned frosted header), empty / error block (S-72), the dock disc (conic progress ring; turns every 9 s while playing, stops when paused, never with reduce motion), glow (radial wash, at most 60 %) and fade. Ported from `kit.js`; strings in `app_en.arb` (twelve new).
- Debug-only component gallery at `/debug/gallery` (`?section=…&theme=…`): every WI-017 control and every music component, dark and light, with the Low Tide sample accent and the design's sample sleeves painted in code. Checked on the iOS simulator and the Android emulator; screenshots in `screenshots/WI-018/`.
- Owner decisions 2026-11-30: every hit area is at least 48 × 48. The WI-017 controls keep their drawn sizes and grow only their targets; the top bar, segmented control, mode switch and search field shrink their padding so drawn positions stay as on the artboards. The liked heart and the focused text-field outline join the accent list in `design-direction.md` §2.2. `OffbeatApp` registers the Lucide licence.
- "Reduce transparency" is not exposed by Flutter 3.47; frosted surfaces turn solid on `MediaQuery.highContrast` instead (logged as Proposed). 148 new tests (450 in total). ARCHITECTURE.md v1.5 (snapshot `ARCH-007`). No package added.

### 2026-11-30 — WI-017: Component kit 1: controls (buttons, chips, rows, switches, fields)
- `lib/design/icons/`: Lucide icons through `flutter_lucide` 1.84.0 (the Lucide release the artboards use; all 63 design icons present), `OffbeatIcons` names them, `OffbeatIcon` draws them; the five shapes §5 shows filled (heart, play, pause, skip back, skip forward) are painted from the Lucide path data (owner decision 2026-11-30) and checked pixel by pixel against the font glyph. The ISC licence text is ready to register (`registerIconLicences()`, wiring logged as Proposed).
- `lib/design/components/controls/`: pill button (primary = the accent on dark, Ink with a Bone label on light), icon button, text link, chip and chip row (selected = accent fill, both themes), section header, caption, group, segmented control, the compact mode switch, switch, switch row, navigation row, search field and top bar, ported from `kit.js` at its sizes. All share `OffbeatPressable`: ≥ 44 × 44 targets, tap and Enter/Space, semantics, and visible pressed / focused / disabled / selected states. Five default strings in `app_en.arb`. Lays out without overflow at 360 × 640 and 430 × 932, text scale 1 and 2, in both themes. 92 new tests; comparison screenshots in `screenshots/WI-017/`. ARCHITECTURE.md v1.4 (snapshot `ARCH-006`); ADR-007 gained a note under Consequences.

### 2026-11-30 — WI-016: Accent engine: colour from artwork, brass fallback, data tone
- `lib/design/accent/`: `AccentEngine` turns artwork bytes into an `AccentPalette` (accent dark at HCT tone 80, accent light at 40, glow at 14, data tone, on-accent ink) with `material_color_utilities` (quantise → score → seed → HCT tones). Artwork is decoded scaled to ≤ 112 px on the engine's threads, the extraction runs in a background isolate, and results are cached per album. Grey, missing or broken artwork gives Brass (`#F2C14E` / `#7A5A00`). The data tone is a port of `design/gen/datatone.js` and matches all twelve §2.5 values exactly. `AnimatedAccent` cross-fades a theme to a new palette in 600 ms (120 ms with reduce motion); not wired into the app yet (WI-025, WI-036). A 3000 × 3000 artwork is processed in about 75 ms with the UI isolate never blocked for more than 5 ms. Added `material_color_utilities` 0.13.0 (the SDK's pin). 81 new tests. ARCHITECTURE.md v1.3 (snapshot `ARCH-005`).

### 2026-11-30 — Decisions: four open items from WI-014 / WI-015 (no WI)
- Desktop plugin registrants: committed once (`6167f7f`, "Chore: commit regenerated desktop plugin registrants"); from now on they are committed whenever `pub get` changes them. ARCHITECTURE.md v1.2 (snapshot `ARCH-004`).
- Dock translucency stays 78 % as in `design-direction.md`; the design generator is not changed.
- Light theme primary button: Ink fill with a Bone label; `accentFill` only for selected chips. WI-017 gains AC5.
- Script fallback: the platform fallback stays; WI-051 gains a Devanagari and Tamil title check on both platforms (AC4).

### 2026-11-30 — WI-015: Design tokens, typography and themes
- `lib/design/` holds the Lamplight tokens: `OffbeatColors` (`ThemeExtension`, dark and light, every §2.1 value), the eight type styles of §3 in Bricolage Grotesque with the width axis, spacing, radius, elevation and motion. `OffbeatTheme.dark` / `.light` build `ThemeData` with a matching `ColorScheme`. `themeModeControllerProvider` (system / dark / light, default dark) drives `OffbeatApp`. The variable font and its OFL licence are bundled from the official Google Fonts repository and the licence is registered with `LicenseRegistry`. 125 new tests, including all 14 colour rows of §2.1 and all 73 contrast pairs of §9. ARCHITECTURE.md v1.1 (snapshot `ARCH-003`). No package added.

### 2026-11-30 — WI-014: Project skeleton, dependencies and architecture v1
- The counter demo is gone. `main.dart` starts a Riverpod `ProviderScope` and `OffbeatApp` (`MaterialApp.router`) with a generated `routerProvider`: placeholder routes `/start`, `/s/home`, `/x/home` and a localised error page. Feature-first folders from ADR-001 with README placeholders; localisation through `l10n.yaml` and `lib/l10n/app_en.arb`; seven stricter lint rules. Pinned flutter_riverpod 3.5.0, riverpod_annotation 4.0.8, riverpod_generator 4.0.10, go_router 18.1.4, drift 2.35.4, drift_dev 2.35.3, build_runner 2.17.1, shared_preferences 2.5.6, path_provider 2.1.6, intl 0.20.3. Counter test replaced by a 4-test router smoke test. ARCHITECTURE.md v1 (snapshot `ARCH-002`). Android and iOS settings unchanged; they already meet ADR-001.

### 2026-11-30 — Decisions: ADR-001 to ADR-008 accepted (no WI)
- The owner accepted all eight FEAT-002 decisions as written. WI-014 can start.

### 2026-11-30 — WI-013: Initialise git and record the baseline
- The project is under git (branch `main`; baseline commit `3c45d1a` "Project Setup", made by the owner). `.gitignore` now ignores the design generator's `node_modules/` and `project/` output. ARCHITECTURE.md v0.1 records the toolchain (Flutter 3.47.2, Dart 3.13.2) and the baseline check results: format clean, analyze no issues, 1 test passed. Snapshot `ARCH-001`. No app code changed.

### 2026-11-30 — Planning: FEAT-002 (no WI)
- Planned the Flutter build of both modes: `requirement.md`, 41 work items with prompts (WI-013 to WI-053), `RUNBOOK.md`, and ADR-001 to ADR-008 (status `Proposed`, waiting for the owner). No code changed.

### 2026-11-30 — WI-012: Use the owner's names for the two modes on the canvas and in the documents
- The canvas row titles now read "Simple mode: …" and "Studio mode: …" (canvas version `1795989725-9250`; only the text of thirteen notes changed). `design-artifact.md`, the inventory legend and `mode-question.md` state how the modes map to Variant A and B. No app code changed.

### 2026-11-30 — WI-011: Add the mode switch to Settings in both modes
- Settings in both modes has a Mode switch (Simple | Studio) in the top bar; choosing the other mode opens Settings in that mode. No existing Settings row changed. Canvas version `1795984016-d989`. Inventory and `mode-question.md` updated. No app code changed.

### 2026-11-30 — WI-010: Design the mode question (S-06) and wire it into first run
- New screen S-06 "Choose your mode" on the canvas (version `1795983566-ed19`, 74 artboards): asks "Simple or Studio?" once after Welcome and continues in the chosen mode. Welcome and Music access link to it in both blocks. Added `mode-question.md`; updated the screen inventory and the canvas description. BUG-001 logged as Proposed. No app code changed.

### 2026-11-30 — WI-009: Reconcile documents with Variant B details
- `screen-inventory.md` now describes the 7-band equalizer as built; `design-direction.md` gains §2.5, the data-tone rule for chart colours. Earlier wording kept in each document's revision table. No app code changed.

### 2026-11-30 — WI-007: Comparison and variant decision
- Owner's decision recorded in `decision.md` §6: both designs ship as two modes of one app (Simple = Variant A, Studio = Variant B) and the app asks which one the person wants. FEAT-002's description updated to cover both modes. No app code changed.

### 2026-11-30 — WI-006: Design Variant B "Studio" — all screens + prototype
- Designed Variant B "Studio": 46 artboards on the canvas (five tabs, full mini-player, Now Playing with tools, equalizer, stats, folders, tags, downloads and more), linked as a clickable prototype; added `variant-b-studio.md` and previews. No code changed.

### 2026-11-30 — WI-005: Design Variant A "Acoustic" — all screens + prototype
- Designed Variant A "Acoustic": 26 artboards on the canvas (three-tab dock fused with the player, calm Now Playing, queue and lyrics sheet), linked as a clickable prototype; added `variant-a-acoustic.md` and previews. No code changed.

### 2026-11-30 — WI-008: Reconcile the icon family in design-direction.md
- Updated `design-direction.md`: icon family is now Lucide (was Material Symbols Rounded) to match the canvas; change recorded in the document's new revision history. No code changed.

### 2026-11-30 — WI-004: Build the design canvas foundation (tokens, frame, components)
- Created the Design canvas with the Foundations board, the shared Lamplight kit and 24 generated sleeve images; added `design-artifact.md` and the `design/` sources. No code changed.

### 2026-11-30 — WI-003: Screen inventory and navigation map
- Added `screen-inventory.md`: 45 screens, sheets and states with variant scope (A covers 27, B covers 45), navigation maps, feature matrix and a trace to the research implications. No code changed.

### 2026-11-30 — WI-002: Define the design direction (colour, type, shape, motion, UX principles)
- Added `design-direction.md`: the "Lamplight" design language (colour from the music with brass fallback, dark and light tokens, type scale, shape, motion, 13 UX principles); 73 of 73 contrast pairs pass WCAG AA. No code changed.

### 2026-11-30 — WI-001: Research the music-player design landscape and user needs
- Added `research.md`: 2025–26 music-player design landscape, listener needs, patterns, pitfalls, colour evidence and 17 implications, from 39 linked sources. No code changed.

### 2026-11-29 — Project setup (no WI)
- Added `CLAUDE.md`, `.claude/settings.json` (per-message rules hook) and the `docs/` process scaffold.
- Recorded baseline architecture `ARCH-000`.
