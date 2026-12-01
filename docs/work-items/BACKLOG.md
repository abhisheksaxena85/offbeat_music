# Backlog — single source of truth

> Only **one** WI may be `In Progress` at a time.
> Statuses: Proposed · Ready · In Progress · Done · Blocked · Paused · Cancelled

## Currently in progress

None. Last closed: WI-026 — First run: Launch, Welcome, Choose your mode, Music access, Done 2026-12-01. Next `Ready`: WI-027 — Mode-aware router and mode switching.

## Waiting for the owner

- ~~WI-024: phone checks for AC2 / AC3 (procedure in the WI's §8, about 20 minutes), or a decision to close WI-024 on the emulator evidence and move the phone checks elsewhere (e.g. WI-051's device pass).~~ **Answered 2026-12-01 (owner): run them on the emulator** (done in session 5; what an emulator cannot do is logged `Proposed` below).
- ~~WI-024 (session 2): a missing file **after the first item** of a queue makes just_audio 0.10.6 stay in `loading` with no error (checked on the API 30 emulator with raw just_audio), so the handler cannot skip it. Options: (A, recommended) check the files natively before handing the queue to just_audio and leave unplayable ones out (needs a small Kotlin method outside WI-024's file list); (B) rely on rescans only; (C) a short playlist window (still needs A's check). Details: WI-024 execution log.~~ **Answered 2026-12-01 (owner): option A**; built in WI-024 (Kotlin `SourceCheckPlugin`, channel `offbeat/player_sources`; 1000 tracks checked in 172–394 ms on the API 30 emulator).
- FEAT-002 Q1: music source (assumed: files on the phone). Q3: app identifier (needed in WI-053).
- ~~WI-021: `B-S61-Appearance` draws four swatches (`#F2C14E`, `#AEB8FF`, `#FF9F85`, `#A8DDB5`) beside "One fixed colour"; WI-021's scope says "fixed brass". Is the fixed colour a choice of four (needs a fixed-colour setting) or Brass only? Needed by WI-039 at the latest; WI-021 stores `AccentSource.fixed` = Brass for now.~~ **Answered 2026-11-30 (owner): a choice of the four swatches, default Brass**; stored as `FixedAccent` in WI-021 session 2 (light accents at HCT tone 40, §9 contrast tested). Picker: WI-039.
- ~~WI-021: confirm Brass's light accent in the fixed-colour choice stays the existing Brass deep `#7A5A00` (the fallback's; tone 40.3) rather than the derived `#785A00`, so the app has one Brass (WI-021 execution log).~~ **Answered 2026-11-30 (owner): approved, keep `#7A5A00`** (one Brass in the app; already what `FixedAccent.brass` uses). The two extra playback settings stored in WI-021 ("Resume after a call", "Pause when headphones disconnect") are approved too. Recorded in WI-022's execution log.
- ~~WI-020: approve the drift builder option `sqlite_modules: [fts5]` in `build.yaml` (needed for the FTS5 search table, AC4; see WI-020 execution log).~~ **Answered 2026-11-30 (owner): approved**; added to `build.yaml` in session 3, used for the FTS5 table in session 4.

## Next IDs

| Type | Next free ID |
|---|---|
| FEAT | FEAT-004 |
| WI | WI-054 |
| BUG | BUG-004 |
| ADR | ADR-010 |
| ARCH snapshot | ARCH-020 |

## Open device checks (by work item)

### WI-026 — First run: Launch, Welcome, Choose your mode, Music access (Done; one check left for WI-036)

Owner decision 2026-12-01 (WI-025 session 2): WI-025 builds and tests the session restore (`playbackSessionProvider`, automated kill-and-relaunch test on a database file) and the play recorder (`playHistoryRecordingProvider`); WI-026 reads both at start-up once `main.dart` opens the database, so AC2's manual check is made there.

- [ ] **Kill and relaunch** (WI-025 AC2, manual part): play a queue from the library, turn shuffle on and repeat all, skip, seek to about 1:20, pause; swipe the app away from recent apps (or `adb shell am force-stop`) and start it again → the same track at the same position, paused, the same Up Next order, shuffle and repeat as they were. Once more while playing (killed without pausing) → back to within 10 s of where it was.
  - WI-026 session 1 (2026-12-01, API 37 emulator, no screens yet: session row and settings written into a debug build's data, three fictional 3-minute tones, `am force-stop`, media-button commands): restored paused at 1:20 on the right track ✔; killed while playing → back 5.1 s (19.96 s against ~25.0 s) ✔; killed while paused → the same 27.009 s, paused ✔; repeat all wraps ✔; **shuffle order: the stored `[1,0,2]` came back as `[1,2,0]` in 3 of 6 launches ✘ → BUG-003**. After BUG-003 (2026-12-01): 15 of 15 launches kept the stored order (3 and 8 tracks) ✔. Left open only for doing the same through the screens once Now Playing exists (WI-036): no screen can start a queue, shuffle or seek yet.

### WI-052 — Large-library performance, error states and integration tests

Owner decision 2026-12-01 (BUG-002 session): the two phone-only checks left from WI-024 go to WI-052, not WI-051. Both need a real Android phone; run with `flutter run --release -d <phone> -t test/features/player/device/service_harness.dart --dart-define=TONE_AMPLITUDE=0.3`.

- [ ] **Headphones unplugged** (WI-024 AC2): while playing, unplug wired headphones (or switch the Bluetooth headset off), once with "Pause when headphones disconnect" **on** → pauses and stays paused; once with it **off** → keeps playing. (The emulator has no headset to disconnect and refuses the shell's `AUDIO_BECOMING_NOISY` broadcast; unit-tested only.)
- [ ] **Click at the join** (WI-024 AC3): listen on headphones at 0:30 (A → B join) and 1:00 (the wrap with repeat all) → no click, gap or thump. (On the emulator: 0 underruns and one AudioTrack over 21 joins.)

## Features

| ID | Name | Status | Folder | Created | Closed |
|---|---|---|---|---|---|
| FEAT-001 | Music player UI/UX design (research → direction → all screens → two variants) | Done | `docs/features/FEAT-001-music-player-ui-design/` | 2026-11-30 | 2026-11-30 |
| FEAT-002 | Build the Offbeat app in Flutter: both modes, every designed feature (41 WIs, WI-013 to WI-053). Planned 2026-11-30; earlier description: "Implement the player in Flutter with both modes, Simple and Studio, and the mode question" | In Progress | `docs/features/FEAT-002-flutter-app/` | 2026-11-30 | — |
| FEAT-003 | Two modes in one app: the "Simple or Studio" question (changes FEAT-001 designs; follows the decision in WI-007) | Done | `docs/features/FEAT-003-mode-question/` | 2026-11-30 | 2026-11-30 |

## Work items (execution order)

| ID | Feature | Title | Depends on | Status | Started | Closed |
|---|---|---|---|---|---|---|
| WI-001 | FEAT-001 | Research the music-player design landscape and user needs | — | Done | 2026-11-30 | 2026-11-30 |
| WI-002 | FEAT-001 | Define the design direction (colour, type, shape, motion, UX principles) | WI-001 | Done | 2026-11-30 | 2026-11-30 |
| WI-003 | FEAT-001 | Screen inventory and navigation map | WI-001, WI-002 | Done | 2026-11-30 | 2026-11-30 |
| WI-004 | FEAT-001 | Build the design canvas foundation (tokens, frame, components) | WI-002, WI-003 | Done | 2026-11-30 | 2026-11-30 |
| WI-008 | FEAT-001 | Reconcile the icon family in design-direction.md | WI-004 | Done | 2026-11-30 | 2026-11-30 |
| WI-005 | FEAT-001 | Design Variant A "Acoustic" — all screens + prototype | WI-004, WI-008 | Done | 2026-11-30 | 2026-11-30 |
| WI-006 | FEAT-001 | Design Variant B "Studio" — all screens + prototype | WI-005 | Done | 2026-11-30 | 2026-11-30 |
| WI-007 | FEAT-001 | Comparison and variant decision | WI-005, WI-006 | Done | 2026-11-30 | 2026-11-30 |
| WI-009 | FEAT-001 | Reconcile documents with Variant B details: 7-band equalizer in `screen-inventory.md`, chart "data tone" rule in `design-direction.md` | WI-007 | Done | 2026-11-30 | 2026-11-30 |
| WI-010 | FEAT-003 | Design the mode question (S-06) and wire it into first run | — (FEAT-001 closed) | Done | 2026-11-30 | 2026-11-30 |
| WI-011 | FEAT-003 | Add the mode switch to Settings in both modes | WI-010 | Done | 2026-11-30 | 2026-11-30 |
| WI-012 | FEAT-003 | Use the owner's names for the two modes on the canvas and in the documents | WI-010, WI-011 | Done | 2026-11-30 | 2026-11-30 |
| WI-013 | FEAT-002 | Initialise git and record the baseline | — | Done | 2026-11-30 | 2026-11-30 |
| WI-014 | FEAT-002 | Project skeleton, dependencies and architecture v1 | WI-013; ADR-001, ADR-002, ADR-003, ADR-004 accepted | Done | 2026-11-30 | 2026-11-30 |
| WI-015 | FEAT-002 | Design tokens, typography and themes | WI-014; ADR-007 accepted | Done | 2026-11-30 | 2026-11-30 |
| WI-016 | FEAT-002 | Accent engine: colour from artwork, brass fallback, data tone | WI-015 | Done | 2026-11-30 | 2026-11-30 |
| WI-017 | FEAT-002 | Component kit 1: controls (buttons, chips, rows, switches, fields) | WI-015 | Done | 2026-11-30 | 2026-11-30 |
| WI-018 | FEAT-002 | Component kit 2: music components and component gallery | WI-016, WI-017 | Done | 2026-11-30 | 2026-11-30 |
| WI-019 | FEAT-002 | Spike: reading the music library on Android and iOS | WI-014; ADR-005 accepted | Done (Android only, ADR-009; iOS criteria N/A) | 2026-11-30 | 2026-11-30 |
| WI-020 | FEAT-002 | Domain models and local database | WI-014; ADR-004 accepted | Done | 2026-11-30 | 2026-11-30 |
| WI-021 | FEAT-002 | Settings store | WI-020 | Done | 2026-11-30 | 2026-11-30 |
| WI-022 | FEAT-002 | Library scanner (platform channels, permission, artwork) | WI-019 (Done, ADR-005 confirmed), WI-020 | Done | 2026-11-30 | 2026-11-30 |
| WI-023 | FEAT-002 | Library queries and search | WI-022 | Done | 2026-11-30 | 2026-11-30 |
| WI-024 | FEAT-002 | Audio engine: background playback, media controls, lock screen | WI-022; ADR-006 accepted | Done (Android only, ADR-009; device checks on the API 37 emulator, owner decision) | 2026-11-30 | 2026-12-01 |
| WI-025 | FEAT-002 | Playback state, queue, history and likes | WI-024 | Done (Android only, ADR-009; AC2 manual check moved to WI-026, owner decision) | 2026-12-01 | 2026-12-01 |
| WI-026 | FEAT-002 | First run: Launch, Welcome, Choose your mode, Music access | WI-018, WI-021, WI-022 | Done (Android only, ADR-009; iOS criteria N/A) | 2026-12-01 | 2026-12-01 |
| WI-027 | FEAT-002 | Mode-aware router and mode switching | WI-026 | Ready | — | — |
| WI-028 | FEAT-002 | Simple mode shell: three tabs and the fused dock | WI-027, WI-025 | Ready | — | — |
| WI-029 | FEAT-002 | Studio mode shell: five tabs and the mini-player | WI-028 | Ready | — | — |
| WI-030 | FEAT-002 | Home: Simple and the shared parts | WI-028, WI-023 | Ready | — | — |
| WI-031 | FEAT-002 | Home: Studio, with locally generated mixes | WI-029, WI-030 | Ready | — | — |
| WI-032 | FEAT-002 | Search, results and no results | WI-030 | Ready | — | — |
| WI-033 | FEAT-002 | Library and empty library | WI-030 | Ready | — | — |
| WI-034 | FEAT-002 | Album and artist | WI-033 | Ready | — | — |
| WI-035 | FEAT-002 | Playlists: playlist, new/edit, add to playlist | WI-034 | Ready | — | — |
| WI-036 | FEAT-002 | Now Playing (both modes) | WI-035 | Ready | — | — |
| WI-037 | FEAT-002 | Up Next and lyrics | WI-036 | Ready | — | — |
| WI-038 | FEAT-002 | Track options and sleep timer | WI-037 | Ready | — | — |
| WI-039 | FEAT-002 | Settings (with the Mode switch) and appearance | WI-038 | Ready | — | — |
| WI-040 | FEAT-002 | Studio tab and You tab | WI-039 | Ready | — | — |
| WI-041 | FEAT-002 | Equalizer | WI-040 | Ready | — | — |
| WI-042 | FEAT-002 | Playback settings: gapless, speed, normalise volume | WI-041 | Ready | — | — |
| WI-043 | FEAT-002 | Crossfade | WI-042 | Ready | — | — |
| WI-044 | FEAT-002 | Output device and car mode | WI-043 | Ready | — | — |
| WI-045 | FEAT-002 | Folders, genre and history | WI-044 | Ready | — | — |
| WI-046 | FEAT-002 | Track info, tag editor and select mode | WI-045 | Ready | — | — |
| WI-047 | FEAT-002 | Smart playlists | WI-046 | Ready | — | — |
| WI-048 | FEAT-002 | Listening stats | WI-047 | Ready | — | — |
| WI-049 | FEAT-002 | Lyric share card | WI-048 | Ready | — | — |
| WI-050 | FEAT-002 | Home-screen widgets | WI-049 | Ready | — | — |
| WI-051 | FEAT-002 | Light theme and accessibility pass | WI-050 | Ready | — | — |
| WI-052 | FEAT-002 | Large-library performance, error states and integration tests | WI-051 | Ready | — | — |
| WI-053 | FEAT-002 | Release readiness: identity, icon, splash, store builds | WI-052 | Ready | — | — |
| BUG-002 | FEAT-002 | Playback stalls when a queued file is deleted after the queue was set (WI-024 AC1; stall watchdog in `OffbeatAudioHandler`). File: `docs/features/FEAT-002-flutter-app/work-items/BUG-002-deleted-file-stall.md` | WI-024 | Done | 2026-12-01 | 2026-12-01 |
| BUG-003 | FEAT-002 | A restored or rebuilt shuffle order is replaced by a random one: just_audio 0.10.6 reshuffles every playlist it loads, discarding the given order (restored session, BUG-002 stall rebuild); `StartFirstShuffleOrder` now keeps it through that reshuffle. Found in WI-026 session 1. File: `docs/features/FEAT-002-flutter-app/work-items/BUG-003-restored-shuffle-order.md` | WI-025 | Done | 2026-12-01 | 2026-12-01 |
| BUG-001 | FEAT-001 | Playlist title "Rain on the window" is cut to "Rain on the windo…" by half a pixel on three Studio artboards (`B-S10-Home`, `B-S23-Genre`, `B-S76a-LightHome`), and so in the Studio preview on S-06; the automated truncation check misses overflow under one pixel. Found during WI-010 | — | Proposed | — | — |

## Proposed / parked requests

| Date | Request | Logged by | Notes |
|---|---|---|---|
| 2026-11-30 | Amend CLAUDE.md §3.4 so work items that touch no Dart code (research, design, docs) use their own verification steps instead of `dart format` / `flutter analyze` / `flutter test` | Claude (found while planning FEAT-001) | Needs the user's approval before CLAUDE.md is edited. Until then the exception is recorded in each affected WI (CLAUDE.md §6). |
| 2026-11-30 | Streaming, accounts and sync: S-04 Pick your taste, S-05 Sign in, S-25 Downloads, S-74 Offline, sign-in link and Account row | Claude (FEAT-002 planning, ADR-008) | Reopen if FEAT-002 Q1 is answered "streaming" or "both" |
| 2026-11-30 | Visualizer (S-39), Bass boost, Wider stereo, mono | Claude (FEAT-002 planning, ADR-006/ADR-008) | Needs native audio effects or audio analysis; plan as a feature with its own ADR |
| 2026-11-30 | Lyric translation, artist "About", voice search, collaborative playlists, cast targets | Claude (FEAT-002 planning, ADR-008) | No local data source or service in v1 |
| 2026-11-30 | Web, macOS, Windows and Linux builds | Claude (FEAT-002 planning, ADR-001) | Folders kept in the repo, untouched |
| 2026-11-30 | Decide what to do with the desktop plugin registrants (`linux/flutter/generated_plugins.cmake`, `windows/flutter/generated_plugins.cmake`, `macos/Flutter/GeneratedPluginRegistrant.swift`) that `flutter pub get` rewrites whenever plugins change. Options: commit the regenerated files once, or untrack them and add them to `.gitignore` | Claude (WI-014) | **Decided 2026-11-30 (owner): commit them.** Committed once as `6167f7f` "Chore: commit regenerated desktop plugin registrants". From now on, whenever `pub get` changes them, commit them with the WI that ran it (recorded in ARCHITECTURE.md §5, v1.2). Earlier note: until decided, every WI that runs `pub get` leaves them modified and must restore them before committing; ADR-001 keeps those folders out of v1 |
| 2026-11-30 | Upgrade `cupertino_icons` 1.0.9 → 2.0.0 (major) | Claude (WI-014) | Template dependency; check whether the app uses Cupertino icons at all before upgrading or removing it |
| 2026-11-30 | Reconcile the dock translucency: `design-direction.md` §4 says `surface-2` at 78 %, the design generator's `kit.js` uses 80 % (dark) and 82 % (light). `OffbeatElevation.floatingSurfaceOpacity` follows the document (0.78) | Claude (WI-015) | **Decided 2026-11-30 (owner): resolved, keep 78 %** as in `design-direction.md` §4; the generator (`kit.js`) is not changed. `OffbeatElevation.floatingSurfaceOpacity` stays 0.78; WI-018 and WI-028 use it. Earlier note: decide before the dock is built (WI-018 / WI-028); fix whichever source is wrong |
| 2026-11-30 | Light theme primary fill: the §2.1 table gives `accent-fill` `#F2C14E` for "filled chips and buttons", but the note under it and `kit.js` use an Ink fill with a Bone label | Claude (WI-015) | **Decided 2026-11-30 (owner): Ink fill with Bone label** (`text1` fill, `bg` label), as the `design-direction.md` §2.1 note, the artboards and the §9 contrast row "bg label on ink button" agree. WI-017 (scope and AC5) uses this; `accentFill` stays for selected chips only. Earlier note: both values are tokens (`accentFill`, `text1`/`bg`). WI-017 must follow one; the artboards use Ink |
| 2026-11-30 | Script fallback: ADR-007 names Noto Sans for scripts Bricolage Grotesque lacks (e.g. Devanagari, Tamil titles). WI-015 bundles nothing and relies on the platform fallback (Noto on Android, system fonts on iOS) | Claude (WI-015) | **Decided 2026-11-30 (owner): keep the platform fallback for now.** WI-051 checks a Devanagari and a Tamil track title on Android and iOS (added to its scope and AC4); a failure there is logged as a `Proposed` BUG. Earlier note: check with such titles on both platforms (WI-051 accessibility pass is a natural place); bundle Noto subsets only if the platform fallback fails |
| 2026-11-30 | Register the Lucide icon licence: call `registerIconLicences()` (`lib/design/icons/icon_licences.dart`) next to `registerFontLicences()` in `OffbeatApp`, so the ISC text shows on the licence page. One line in `lib/app/app.dart` plus a test | Claude (WI-017) | **Decided 2026-11-30 (owner): register it in WI-018** (`lib/app/app.dart` added to its files). Earlier note: outside WI-017's files. Must be done before release (WI-053 at the latest); WI-039 ("Open-source licences" row) is a natural place |
| 2026-11-30 | Touch target size: `design-direction.md` §4 says "at least 48 × 48" and `OffbeatSpacing.minTouchTarget` is 48, but the artboards (`kit.js`) and WI-017 AC2 use 44 × 44 targets; the controls follow the artboards (`OffbeatPressable.minTarget` = 44) | Claude (WI-017) | **Decided 2026-11-30 (owner): at least 48 × 48**, as `design-direction.md` §4 and `OffbeatSpacing.minTouchTarget` say. Visual sizes stay as drawn on the artboards; only the hit area grows. WI-018 raises the WI-017 controls from 44 to 48 and updates their tests; later prompts that say "44 × 44" mean 48 × 48. Earlier note: owner to decide: keep 44 (and correct §4 and the token) or raise the controls to 48 (changes layouts measured from the artboards, e.g. 36 px chips in 44 px targets) |
| 2026-11-30 | Accent outside the §2.2 list: the Foundations artboard draws the Like button in the accent, and `kit.js` gives a focused text field an accent outline (artboard A-S63), but `design-direction.md` §2.2 lists where the accent may appear and neither "liked" nor inputs are in it. WI-017 follows the artboards: `OffbeatIconButton` takes the liked colour from the caller; `OffbeatTextField` outlines in the accent while focused | Claude (WI-017) | **Decided 2026-11-30 (owner): both may use the accent**, as the artboards show. WI-018 adds the liked heart and the focused text-field outline to the §2.2 list in `design-direction.md`, with a revision row. Earlier note: decide before WI-018 builds the like button (track rows, Now Playing): add both to §2.2, or use `text-1` |
| 2026-11-30 | Bring two folder READMEs up to date with WI-020: `lib/core/README.md` says "Nothing here yet" (it now holds `database/`), and `lib/features/README.md` says "No features yet" and lists `data/` as holding database tables (they live in `lib/core/database/tables/`, WI-020 session 2 decision; `data/` holds the repositories) | Claude (WI-020) | **Decided 2026-11-30 (owner): approved, done by WI-021** (session 1): both READMEs now describe what is in those folders, including the new `settings` feature. Standing rule from now on: the `README.md` of any folder a WI adds code to counts as an allowed file. Earlier note: Both files are outside WI-020's file list, so they were left unchanged. Docs-only; owner to decide whether to fix them in WI-021 or as a chore |
| 2026-11-30 | Read the platform's "Reduce transparency" setting: Flutter 3.47 does not pass it to apps (`MediaQueryData` has `highContrast`, `disableAnimations`, `boldText`, … but no transparency flag), so `OffbeatFrostedSurface` (sheet headers now, the docks in WI-028 / WI-029) turns solid on `MediaQuery.highContrast` instead (iOS "Increase contrast", Android "High-contrast text"). A native reading of `UIAccessibility.isReduceTransparencyEnabled` on iOS would need a small platform channel in `core/`; Android has no such setting | Claude (WI-018) | **Cancelled 2026-11-30 (owner): not applicable under ADR-009, Android only.** Earlier note: Owner to decide: keep the high-contrast stand-in, or add the iOS channel (e.g. with the accessibility pass, WI-051). `design-direction.md` §4 asks for solid surfaces "with reduce transparency on" |
| 2026-11-30 | Use the persisted theme: `OffbeatApp` still reads the in-memory `themeModeControllerProvider` (`lib/design/theme/theme_mode.dart`, default dark); WI-021 added the persisted `themeModeSettingProvider` (`lib/features/settings/data/settings_providers.dart`). Point the app at the stored theme and retire the in-memory controller, once `main.dart` loads the settings store before the first frame (WI-026) | Claude (WI-021) | **Done by WI-026 (session 1, 2026-12-01; owner approval for `lib/app/app.dart` and `lib/design/theme/theme_mode.dart`):** `OffbeatApp` shows `themeModeSettingProvider` once start-up has loaded the store (dark before, as S-01), `themeModeControllerProvider` and its file are removed, `test/design/theme_test.dart` switches the stored setting. Checked on the API 37 emulator (stored light → light app). Earlier note: Both files are outside WI-021's file list. Natural place: WI-026 (loads the store) or WI-039 (Appearance changes it) |
| 2026-11-30 | Library folders and genres on more devices: (1) folders are keyed by the path relative to their storage volume, so the same relative path on the phone and on a memory card shows as one folder (key by volume + path, or show the volume as a top-level folder; needs a `folders` / `Folder` change); (2) on API 24–29 MediaStore has no `GENRE` column, so tracks there have no genre (read `MediaStore.Audio.Genres` members instead) | Claude (WI-022) | Found in WI-022 session 2; outside WI-022's file list (domain model, schema) and not needed for the Android 11+ emulators tested. Natural place: WI-045 (folder browsing) or a small WI before it. Owner to decide. **Decided 2026-11-30 (owner): both are fixed inside WI-022.** (2) Genres on API 24–29: **taken into WI-022**, done in session 3 (`MediaMetadataRetriever` genre in the per-file pass when MediaStore gives none; checked on the API 30 emulator reading as API 29 and with a fake). (1) Folders by volume: WI-022 session 4 (owner, 2026-11-30: the volume becomes the top folder, no schema change) |
| 2026-11-30 | Year of FLAC and OGG tracks: MediaStore leaves `YEAR` empty for the Vorbis `DATE` comment (API 30 and 37), so these tracks have no year (album year, sorting, S-54). Read it in the per-file pass (`METADATA_KEY_YEAR` / `METADATA_KEY_DATE`) when MediaStore gives none; costs one file open per such track on a first scan | Claude (WI-022) | Found in WI-022 session 3 (1000-track scan). **Decided 2026-11-30 (owner): taken into WI-022** (session 4) |
| 2026-11-30 | WAV tags: Android reads no RIFF `LIST INFO` tags (title, artist, album, genre, track, year); a tagged WAV shows its file name as title, a blank artist and its folder name as album. Option: read the `INFO` chunk in the plugin for `audio/x-wav` | Claude (WI-022) | Found in WI-022 session 3. Owner to decide; tagged WAV is rare in music libraries. 2026-11-30 (owner): not in WI-022, stays `Proposed` |
| 2026-11-30 | Speed of the per-file pass: one `MediaMetadataRetriever` open costs 17–54 ms on the emulators, and a first scan of 1000 tracks opens about 280 files (about 5–6 s of a 6.2 s scan on an idle API 37 emulator; more when the device is busy). An album without any picture costs one open per track. Options: open files on 2–4 threads; stop looking for an album's picture after a few files without one | Claude (WI-022) | Found in WI-022 session 3. The scan already shows progress and stores tracks batch by batch, so the library fills while it runs. Owner to decide; measure on a phone first (WI-051). 2026-11-30 (owner): not in WI-022, stays `Proposed`. Update after session 4: reading the year when MediaStore has none (FLAC, OGG, untagged files) raised the files opened on a first scan of the test library from about 280 to about 670 (API 30 full scan 6.2 s → 10.0–10.4 s) |
| 2026-12-01 | Playback stall when a queued file is deleted after the queue was set: just_audio 0.10.6 stays `buffering` once it prepares the deleted item (no error event; checked on the API 30 emulator, WI-024 harness). Option: a stall watchdog in `OffbeatAudioHandler` (buffering or loading for more than a few seconds while playing → re-run the `SourceAvailability` check, rebuild the engine playlist without the gone items at the same item and position, report them) | Claude (WI-024) | **Taken into BUG-002 (owner, 2026-12-01)**, fixed before WI-025 (part of WI-024's AC1). Earlier note: Rare (a file deleted while queued); queues set later are checked. Owner to decide: a WI after WI-024, or with WI-052 (error states) |
| 2026-12-01 | Phone checks left from WI-024 (an emulator cannot do them): unplug the headphones (or switch Bluetooth off) while playing → pauses and stays paused; listen at the join (0:30) and the wrap (1:00) on headphones → no click, gap or thump. How: `flutter run --release -d <phone> -t test/features/player/device/service_harness.dart --dart-define=TONE_AMPLITUDE=0.3`. On the emulator the join measured 0 underruns over 21 joins, and the unplug path is unit-tested | Claude (WI-024) | **Decided 2026-12-01 (owner): WI-052, not WI-051**; listed under "Open device checks" above (with both values of "Pause when headphones disconnect"). Earlier note: Natural place: WI-051's device pass (owner to decide) |
| 2026-12-01 | A seek that runs into a stall on a deleted file never completes: just_audio 0.10.6 keeps its answer until the seek finishes, and the stall watchdog (BUG-002) releases the stuck player, so the `seek` future of the handler stays pending (seen in `playback_harness.dart`, "seek did not complete in 5 s"; it hung before BUG-002 too). Playback itself goes on. Option: in `JustAudioEngine.seek`, complete when the engine moves on (a new playlist or another index) instead of waiting for just_audio | Claude (BUG-002) | **Decided 2026-12-01 (owner): fixed in WI-025, first. Done by WI-025 (session 1, 2026-12-01):** every seek, skip and jump of `OffbeatAudioHandler` completes when the engine has moved or when the handler replaces or releases the playlist it was made in (new queue, stall rebuild, stop, dispose), with no error; the state (and `playbackPositionProvider`) then shows where playback really is. Tested with the fake engine (a seek into a stalled item never answers, as just_audio): 8 handler tests + 1 provider test; without the fix 7 of them fail. Earlier note: Harmless while nothing awaits a seek; matters if a screen waits for one (WI-036 seek bar). Owner to decide: a small fix with WI-025 / WI-036, or leave |
| 2026-12-01 | Native splash hand-over: on Android 12+ the system splash (dark, the S-01 mark centred) fades out to the plain window before Flutter's first frame, so the mark disappears for a moment and S-01 then shows it 36 dp higher with the name (screen recording, API 37 emulator). Option: keep the system splash until Flutter has drawn its first frame (`MainActivity`: the splash-screen API's keep-on-screen condition until the first frame is shown) | Claude (WI-026) | `MainActivity.kt` is outside WI-026's files. Owner to decide: WI-026 (with approval), or WI-053 (identity, icon, splash) |
| 2026-12-01 | Status bar icons per theme: screens without their own `AnnotatedRegion` keep light status-bar icons, so the light theme's placeholders show white icons on Bone (seen on `/s/home`, API 37 emulator). S-01 and S-02 set theirs | Claude (WI-026) | For the shells (WI-028 / WI-029), checked in WI-051's light-theme pass |
