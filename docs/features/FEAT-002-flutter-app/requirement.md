# FEAT-002 — Build the Offbeat app in Flutter: both modes, every designed feature

**Status:** In Progress since 2026-11-30 (WI-013 done; ADR-001 to ADR-008 accepted) · **Created:** 2026-11-30 (logged as `Proposed` on 2026-11-30 during WI-007; planned on 2026-11-30)

Implements the designs of FEAT-001 (all screens of Variant A and Variant B) and FEAT-003 (the mode question and the Mode switch). Design sources are listed in §10.

## 1. Original request (verbatim)

> Now prepare the work-items for claude-code so that all of these features can be implemented.

## 2. Interpretation

- "All of these features" = every screen and behaviour on the design canvas: the shared first run with the mode question, **Simple mode** (Variant A, 28 inventory entries) and **Studio mode** (Variant B, 46 entries), and the Mode switch.
- "For claude-code" = each work item has a self-contained prompt that Claude Code can execute in this repository, one at a time, under `CLAUDE.md`. Nothing is implemented in this planning step.
- Where a designed feature cannot be built without a decision that is still open (Q1) or without capabilities the platforms do not offer, it is either built in a reduced form or deferred. Every such case is listed in ADR-008 for the owner to approve, so no design element disappears silently.

## 3. Goals

- G1 — A Flutter app for Android that plays the music stored on the phone. (Amended 2026-11-30 by ADR-009; was "for Android and iOS".)
- G2 — First run asks "Simple or Studio?" and builds the chosen app shell; Settings switches mode at any time without stopping playback.
- G3 — Every in-scope screen matches its artboard: layout, copy, tokens, type, accent behaviour, motion, states.
- G4 — Playback is reliable: background play, lock screen and notification controls, headset buttons, interruptions, gapless queue, last session restored.
- G5 — Quality floor: 44 × 44 px touch targets, WCAG contrast as computed in `design-direction.md` §9, screen-reader labels, text scaling to 200%, reduce-motion support, smooth scrolling with a 10 000-track library.
- G6 — Every work item leaves `dart format`, `flutter analyze` and `flutter test` clean, with tests for new logic.

## 4. Out of scope for this feature (deferred, see ADR-008)

- Streaming, accounts, sync: S-04 Pick your taste, S-05 Sign in, S-25 Downloads, S-74 Offline, "I already have an account" on Welcome, the Account row in Studio Settings.
- Features with no local data source: lyric translation, artist "About", voice search, collaborative playlists, cast targets.
- Effects the audio engine does not offer: Bass boost, Wider stereo, mono, the audio-reactive Visualizer (S-39).
- Web, macOS, Windows, Linux builds (the folders stay in the repo untouched; ADR-001).

Each deferred item is logged in `docs/work-items/BACKLOG.md` under "Proposed / parked" so it can be planned later.

## 5. Assumptions

- A1 — **Music source: files on the phone only** (open question Q1 from FEAT-001; answered by the owner 2026-12-03: files on the phone only, see §6). All code reads music through a `MusicSource` interface so a streaming source can be added later without touching the screens (ADR-005).
- A2 — Platforms: Android only (ADR-009, owner decision 2026-11-30; was "Android and iOS"). Phone portrait first; tablets get the phone layout centred.
- A3 — Design pixels map 1:1 to Flutter logical pixels (artboards are 390 × 844, an iPhone-sized logical screen).
- A4 — The app ships in English only. Strings go through Flutter's localisation files from the start so translation is possible later.
- A5 — Tag edits (S-53) are stored by the app and override the file's tags inside Offbeat; the audio files are not rewritten (ADR-005).
- A6 — Studio's "daily mixes", "new releases" and mood chips are generated from the local library (by genre, play counts and date added), since there is no catalogue.
- A7 — The app identifier `com.example.offbeat_music` is replaced in WI-053 with one the owner chooses.

## 6. Open questions

| # | Question | Assumed default | Blocks | Answer | Date |
|---|---|---|---|---|---|
| Q1 | Where does the music come from: files on the phone, a streaming service, or both? | Files on the phone (A1) | Nothing now; a streaming answer adds a new feature later | Files on the phone only, as built (ADR-008 hides streaming, accounts and downloads); answered by the owner, recorded in WI-051 session 1 | 2026-12-03 |
| Q2 | Approve ADR-001 to ADR-008? | — | **WI-014 onwards** (CLAUDE.md §2.3) | Accepted, all eight, as written | 2026-11-30 |
| Q3 | Final app name and identifier (for example `com.yourname.offbeat`)? | Offbeat, identifier chosen in WI-053 | WI-053 only | Name **Offbeat**, identifier **`com.invospec.offbeatmusic`** (answered by the owner; applied on Android in WI-053 session 1; the Dart package stays `offbeat_music`) | 2026-12-03 |

## 7. Impact analysis (vs. ARCHITECTURE.md v0)

| Area | Change | New / Modified / Removed |
|---|---|---|
| `lib/main.dart`, `test/widget_test.dart` | Counter demo replaced by the app entry point and real tests (WI-014) | Modified / Removed |
| `lib/**` | The whole app: structure per ADR-001 | New |
| `pubspec.yaml` | Dependencies per ADR-002 to ADR-007; fonts and assets | Modified |
| `android/`, `ios/` | Permissions, background audio, media session, platform channels for the library (ADR-005), widgets (WI-050), app id, icon, splash | Modified |
| `web/`, `macos/`, `windows/`, `linux/` | None | — |
| `docs/architecture/ARCHITECTURE.md` | v0 → v1 in WI-014 (snapshot ARCH-001 first), then a revision row for every WI that changes structure | Modified |
| `docs/decisions/` | ADR-001 to ADR-008 | New |
| `.gitignore` | Ignore the design generator's `node_modules/` and built `project/` folder (WI-013) | Modified |

**Existing behaviour that changes:** the counter demo is removed. There are no users yet.

**Architecture change needed?** Yes, every foundational choice is new → ADR-001 to ADR-008, status `Proposed`. Per CLAUDE.md §2.3 **no code work item after WI-013 may start until the owner approves them.**

## 8. Work item breakdown

| Phase | WI | Title | Depends on |
|---|---|---|---|
| A. Foundation | WI-013 | Initialise git and record the baseline | — |
| | WI-014 | Project skeleton, dependencies and architecture v1 | WI-013, ADR-001…004 |
| | WI-015 | Design tokens, typography and themes | WI-014, ADR-007 |
| | WI-016 | Accent engine: colour from artwork, brass fallback, data tone | WI-015 |
| | WI-017 | Component kit 1: controls (buttons, chips, rows, switches, fields) | WI-015 |
| | WI-018 | Component kit 2: music components and component gallery | WI-016, WI-017 |
| B. Library | WI-019 | Spike: reading the music library on Android and iOS | WI-014, ADR-005 |
| | WI-020 | Domain models and local database | WI-014, ADR-004 |
| | WI-021 | Settings store | WI-020 |
| | WI-022 | Library scanner (platform channels, permission, artwork) | WI-019, WI-020 |
| | WI-023 | Library queries and search | WI-022 |
| C. Playback | WI-024 | Audio engine: background playback, media controls, lock screen | WI-022, ADR-006 |
| | WI-025 | Playback state, queue, history and likes | WI-024 |
| D. Shell and mode | WI-026 | First run: Launch, Welcome, Choose your mode, Music access | WI-018, WI-021, WI-022 |
| | WI-027 | Mode-aware router and mode switching | WI-026 |
| | WI-028 | Simple mode shell: three tabs and the fused dock | WI-027, WI-025 |
| | WI-029 | Studio mode shell: five tabs and the mini-player | WI-028 |
| E. Shared screens | WI-030 | Home: Simple and the shared parts | WI-028, WI-023 |
| | WI-031 | Home: Studio, with locally generated mixes | WI-029, WI-030 |
| | WI-032 | Search, results and no results | WI-030 |
| | WI-033 | Library and empty library | WI-030 |
| | WI-034 | Album and artist | WI-033 |
| | WI-035 | Playlists: playlist, new/edit, add to playlist | WI-034 |
| | WI-036 | Now Playing (both modes) | WI-035 |
| | WI-037 | Up Next and lyrics | WI-036 |
| | WI-038 | Track options and sleep timer | WI-037 |
| | WI-039 | Settings (with the Mode switch) and appearance | WI-038 |
| F. Studio tools | WI-040 | Studio tab and You tab | WI-039 |
| | WI-041 | Equalizer | WI-040 |
| | WI-042 | Playback settings: gapless, speed, normalise volume | WI-041 |
| | WI-043 | Crossfade | WI-042 |
| | WI-044 | Output device and car mode | WI-043 |
| | WI-045 | Folders, genre and history | WI-044 |
| | WI-046 | Track info, tag editor and select mode | WI-045 |
| | WI-047 | Smart playlists | WI-046 |
| | WI-048 | Listening stats | WI-047 |
| | WI-049 | Lyric share card | WI-048 |
| G. System and quality | WI-050 | Home-screen widgets | WI-049 |
| | WI-051 | Light theme and accessibility pass | WI-050 |
| | WI-052 | Large-library performance, error states and integration tests | WI-051 |
| | WI-053 | Release readiness: identity, icon, splash, store builds | WI-052 |

Every WI has a file in `work-items/` and a prompt in `prompts/`. Live status: `docs/work-items/BACKLOG.md`. How to run them with Claude Code: `RUNBOOK.md` in this folder.

## 9. Feature-level definition of done

- [x] ADR-001 to ADR-008 approved by the owner (2026-11-30)
- [ ] All WIs Done
- [ ] Every in-scope artboard has an implemented screen and a stored screenshot compared with it (`screenshots/`)
- [ ] Integration tests for first run, mode switch and playback pass on an Android emulator and an iOS simulator
- [ ] ARCHITECTURE.md describes the shipped structure; CHANGELOG has an entry for every WI

## 10. Design sources (read these, do not guess)

| Source | What it gives |
|---|---|
| `docs/features/FEAT-001-music-player-ui-design/design-direction.md` | Tokens, type scale, shape, motion, UX principles, voice, contrast table, data tone |
| `docs/features/FEAT-001-music-player-ui-design/screen-inventory.md` | Every screen, its purpose, key elements, which mode has it, navigation maps, feature matrix |
| `docs/features/FEAT-001-music-player-ui-design/variant-a-acoustic.md`, `variant-b-studio.md` | Per-mode notes and deviations |
| `docs/features/FEAT-003-mode-question/mode-question.md` | The mode question, the Mode switch, rules for the build |
| `docs/features/FEAT-001-music-player-ui-design/design/previews/*.png` | Contact sheets of every artboard (visual reference) |
| `docs/features/FEAT-001-music-player-ui-design/design/gen/*.js` | The generator that produced the canvas: exact sizes, spacing, colours and copy of every screen |
| Built artboards (`node gen/build.js all` → `design/project/*.dc.html`) | One HTML file per artboard with literal inline styles; the exact spec for a screen |
| The canvas: <https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC> | Clickable prototype of both modes |

## 12. Change log of this requirement

| Date | Change | Reason |
|---|---|---|
| 2026-11-30 | Android only: G1 and A2 amended; every open work item carries an ADR-009 amendment line | Owner: "this app is only for android, you can skip whole ios implemetation at all." (ADR-009) |
