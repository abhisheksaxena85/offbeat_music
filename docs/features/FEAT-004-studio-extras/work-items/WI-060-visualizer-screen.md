# WI-060 — Visualizer screen (S-39)

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Done |
| Depends on | WI-059 |
| Prompt | `../prompts/WI-060.prompt.md` |
| Related ADR | ADR-011, ADR-008 |
| Created | 2026-12-03 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

Studio's full-screen Visualizer shows animated bars in the artwork's colours, in time with the music, with minimal controls, reached from the Studio tab and Now Playing's tools.

## 2. Scope

**In scope**
- `B-S39-Visualizer`: bars from WI-059's frames sampled at the screen's frame rate and eased; colours from the playing track's accent and glow (WI-016); minimal controls as drawn (play/pause, close, track line).
- Entry points that ADR-008 hid: the Studio tab's Visualizer tile (WI-040) and Now Playing's tools row (WI-036, if the artboard places it there).
- While frames are not ready: bars follow the waveform envelope (WI-036) at low height, then cross-fade to the spectrum.
- Keep the screen on while open (like Car mode, WI-044); reduce motion: bars update at most 4 times per second with fades; paused: bars settle to a low resting line.
- Battery: stop sampling when the screen is not visible.

**Out of scope**
- Other visual styles (one style, as drawn).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/player/presentation/** (or a new `visualizer/` folder)  | New / Modify |
| lib/app/routes/** (route for S-39) | Modify |
| lib/features/**/presentation/** (Studio tab tile, Now Playing tools) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| docs/features/FEAT-004-studio-extras/screenshots/WI-060/ | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-060/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — Screen matches `B-S39-Visualizer` (render with fixed frames).
- [x] AC2 — Widget tests: bars follow a fake frame stream; reduce motion path; paused state; fallback to the waveform before frames are ready.
- [x] AC3 — Emulator: opens from the Studio tab and Now Playing, stays in sync over a 3-minute track (screen recording), screen stays on, frame build times recorded.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic
- [x] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [x] BACKLOG status = Done

---

## 6. Before (filled when starting)

Recorded 2026-12-03 at commit `6229a95` (WI-059), working tree clean. Preconditions: no other WI In Progress; WI-059 Done; ADR-011 and ADR-008 Accepted.

**Files that will change and their current state**
- `lib/features/player/presentation/**`: no visualizer. `studio/studio_hub_view.dart` hides the artboard's Visualizer tile and `studio/studio_now_playing_view.dart` hides the Visualizer tool (ADR-008, comments at their headers). New files will be added for the bars, their sampling and the screen.
- `lib/features/player/data/spectrum_providers.dart` (WI-059, read only here): `spectrumSchedulingProvider` makes spectra for the playing song, then the next, only while watched; `trackSpectrumProvider(id)` answers a cached or newly made `Spectrum`. `domain/spectrum.dart`'s `Spectrum.sample` interpolates the 20 frames/s to any position. Nothing watches them yet, so no spectrum is ever made.
- `lib/features/player/data/waveform_providers.dart` / `now_playing_controller.dart`: `nowPlayingWaveformProvider` gives the playing track's 280 levels (0–1) for Studio's waveform seek (WI-036).
- `lib/app/routes/**`: no S-39 route.
- `lib/l10n/app_en.arb`: no visualizer strings.
- Design: `B-S39-Visualizer` (`gen/s_studio.js` `visualizer()`): close button top right, 24 bars 8 px wide, 6 px apart, radius 4, centred vertically, in the accent with opacity 0.45–1, over the glow; track title and artist at the bottom left, a 60 px filled play/pause at the right. The Studio tab's tile "Visualizer · Full-screen ambience" and Now Playing's tools row (fifth tool, `audio-lines`) lead to it.

**Test status at start:** WI-059's close (same commit): `dart format` clean, `flutter analyze` no issues, `flutter test` 3151 passed, 1 failed (only the known load-sensitive search benchmark, BUG-007, passes alone).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (2 sessions). |
| 2026-12-03 | Session 1/2 done: bars and sync. New `presentation/shared/visualizer_motion.dart` (pure Dart `VisualizerMotion`: WI-059's `Spectrum.sample` read at the playback position each screen frame, no second reader; levels raised to the power 1.5 for contrast; eased per bar, 40 ms rise / 140 ms fall, 260 ms settle when paused, then exactly on the resting line and `settled`; before the spectrum is ready the waveform envelope (WI-036's 280 levels, interpolated at the position) as a low arch ≤ 0.32 of the height with a slow ripple, then a 600 ms cross-fade to the spectrum, and back to the waveform when a new track has none yet; reduce motion: at most one change per 250 ms, each faded in over 200 ms), `visualizer_controller.dart` (`VisualizerFeed` with the player's last position event and `positionAt(now)`, so bars move at the screen's rate rather than the seek bar's 5 ticks a second; `visualizerSpectrumProvider` watches `spectrumSchedulingProvider`, so the scheduler starts when the visualizer opens, keeps making the next song's spectrum while it stays open and stops when it closes), `visualizer_bars.dart` (`VisualizerBars`: 24 bars 8 px, gap 6, radius 4, centred, up to 300 px, accent at 45–100 % opacity by level, an 8 px dot at rest; `Ticker` stops once paused bars settle and is muted by Flutter while hidden: battery). Decisions (recommended options taken, owner rule): the artboard's per-bar random opacity (0.45–1) is mapped to each bar's level; easing times and the 1.5 contrast are first values, to be tuned against the emulator recording in session 2. Tests: `test/features/player/presentation/shared/visualizer_test.dart`, 21 (motion follows the spectrum in time, beat peak within 2 frames, contrast, waveform fallback low and following loudness, cross-fade, back to waveform, paused settle, reduce motion ≥ 250 ms between changes with fades, paused under reduce motion; widget: bars follow a fake frame stream incl. a seek, fallback then cross-fade, paused resting line painted and sampling stopped, reduce motion, hidden = no sampling, excluded from semantics; feed: nothing made until watched, playing song then next made while watched with the waveform meanwhile, closing cancels, `positionAt`); 3 passes in a row. `dart format` 751 files 0 changed, `flutter analyze` no issues, `flutter test` 3171 passed + 2 failed = only the known load-sensitive BUG-006 (accent engine "UI isolate stays free") and BUG-007 (search benchmark), each passing alone. A running emulator was closed before the run (`adb emu kill`). `lib/features/player/README.md` updated. Unfinished by design: the S-39 screen layout and controls (close, track line, play/pause), its route, the Studio tab tile and Now Playing tool entries, keep-awake, strings, AC1 render/screenshots, AC3 emulator recording and frame times, CHANGELOG/After/close; next: session 2 — Screen, entries, close. |
| 2026-12-03 | Session 2/2 done: the S-39 screen (`visualizer_page.dart`, `studio/studio_visualizer_view.dart`); route `ShellScreens.visualizer` below each Studio tab and below Now Playing; the Studio tab's sixth tile and Now Playing's fifth tool; keep-awake; four strings. AC1: render with the artboard's own bar heights (to 1 px), dark and light. AC2: screen tests. AC3 on the emulator: both entries, a 3-minute sync recording, `KEEP_SCREEN_ON`, frame times. Closed. Decisions (recommended options taken, owner rule): (1) The bars are in the accent, as WI-060's scope ("colours from the playing track's accent and glow") and `B-S39` say, although `design-direction.md` §2.2 does not list them. The scope is the more specific instruction (CLAUDE.md §6), so this is recorded here as an exception. (2) When paused, the play button squares to 19 px corners, as Now Playing's does; the artboard shows only the playing state. (3) The bars narrow together on screens below 370 px wide, keeping 20 px margins. Hidden entries made real, tests updated: `test/app/routes/route_table_test.dart` (S-39 has a route now, is Studio-only, 37 per Studio tab), `redirects_test.dart` (51 + 185 and 185), `studio_hub_test.dart` (six tiles), `studio_now_playing_test.dart` (five tools) and `studio_hub_screenshots_test.dart` (Visualizer tile shown). `now_playing_support.dart` and `now_playing_app.dart` gain `FakeSpectra`: the accessibility sweep now visits the Visualizer, and without a fake the real `path_provider` cache failed and left a Riverpod retry timer. BUG-018 logged (Deferred): between player events, the shared position estimate (WI-025) runs ahead of a slow audio clock, up to 0.75 s on the emulator, with no cumulative drift. Not treated as blocking AC3: the bars follow the player's position, and the cause is outside this WI's files. A phone check is listed. Device: the emulator did not show the waveform stand-in. The sweep's spectrum was made while paused before the recording, and Scan Song 0010's within a second. The widget tests cover it. The emulator's app data was backed up first and restored: database and prefs md5 equal, no extra files, Simple mode as found. The test track was removed, the debug app reinstalled and the emulator closed. |
| 2026-12-04 | Note added after closing (CLAUDE.md §4: corrections are added, not rewritten). Owner decision 2026-12-03: decision (1) of session 2, the bars in the song's accent, is accepted. `design-direction.md` §2.2 now lists "the visualizer bars (S-39)" among the places the accent may appear, with a revision row. Done in WI-062 session 1, so the bars are no longer an exception. |

## 8. After (filled when closing)

**Files created**
- `lib/features/player/presentation/shared/visualizer_motion.dart`: `VisualizerInput` and `VisualizerMotion` (sampling, easing, waveform stand-in, cross-fade, resting line, reduce motion).
- `lib/features/player/presentation/shared/visualizer_controller.dart` (+ `.g.dart`): `VisualizerFeed`, `visualizerSpectrumProvider`, `visualizerFeedProvider`.
- `lib/features/player/presentation/shared/visualizer_bars.dart`: `VisualizerBars` (ticker, painter).
- `lib/features/player/presentation/shared/visualizer_page.dart`: `VisualizerPage` (keep-awake, close, wiring).
- `lib/features/player/presentation/studio/studio_visualizer_view.dart`: `StudioVisualizerView` (`B-S39`).
- `test/features/player/presentation/shared/visualizer_test.dart` (21 tests), `test/features/player/presentation/studio/studio_visualizer_test.dart` (8), `test/features/player/presentation/visualizer_screenshots_test.dart` (2).
- `test/features/player/device/push_visualizer_audio.py` and `test/features/player/device/visualizer_harness.dart`: the AC3 device check.
- `docs/features/FEAT-004-studio-extras/screenshots/WI-060/`: renders, emulator screenshots, the recording and `sync-analysis.txt`.
- `docs/features/FEAT-004-studio-extras/work-items/BUG-018-position-estimate-drifts-from-audio-clock.md`; `docs/architecture/history/ARCH-064-2026-12-03.md` (v1.61).

**Files modified**
- `lib/app/routes/route_table.dart` (`ShellScreens.visualizer`, in `all` and in Now Playing's children), `lib/app/routes/shell_routes.dart` (`VisualizerPage`), `lib/app/routes/README.md`.
- `lib/features/player/presentation/studio/studio_hub_view.dart` and `shared/studio_hub_page.dart` (Visualizer tile, `onVisualizer`); `shared/now_playing_page.dart` (`openVisualizer`) and `studio/studio_now_playing_view.dart` (fifth tool).
- `lib/l10n/app_en.arb` (+ the generated `app_localizations*.dart`): `nowPlayingToolVisualizer`, `studioHubVisualizer`, `studioHubVisualizerBody`, `visualizerClose`.
- Tests: `test/app/routes/route_table_test.dart`, `redirects_test.dart`, `test/features/player/presentation/now_playing_support.dart`, `now_playing_app.dart`, `studio/studio_hub_test.dart`, `studio/studio_now_playing_test.dart`, `studio_hub_screenshots_test.dart`.
- `lib/features/player/README.md`, `docs/architecture/ARCHITECTURE.md` (v1.62), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md`, this file.

**Files deleted:** none.

**Evidence per criterion**
- AC1 ✔. `visualizer_screenshots_test.dart` renders the real `VisualizerPage` on the 390 × 844 artboard phone (54 px status bar, 34 px home indicator): "Salt in the Wiring" by Mira Solanke playing, the Low Tide accent and glow, and fixed frames that give the artboard's own bar heights (its seeded generator, replicated). Every bar is within 1 px of the artboard's height. The renders are `screenshots/WI-060/B-S39-Visualizer.png` and `B-S39-Visualizer-light.png` (Ink button, Bone glyph). The layout checks are in `studio_visualizer_test.dart`: close is 44 px, 8 px from the right edge; play / pause is 60 px, 20 px from the right; the title is display-m (26 px), 20 px from the left; the bars fill the space between. One difference from the artboard is by design: each bar's opacity follows its level, where the artboard draws a random 0.45–1 per bar.
- AC2 ✔. In `visualizer_test.dart` (session 1):
  - the bars follow a fake frame stream, including a seek;
  - reduce motion leaves at least 250 ms between changes, with fades;
  - paused, the resting line is painted and sampling stops;
  - before frames are ready, the bars follow the waveform, then cross-fade to the spectrum;
  - hidden, nothing is sampled;
  - the feed makes spectra only while watched, the playing song then the next, and cancels on close.

  In `studio_visualizer_test.dart` (session 2, the app on fakes):
  - it opens from the Studio tab (`/x/studio/visualizer`, above the shell) and from Now Playing's tool (`/x/home/now-playing/visualizer`), and Close goes back to each;
  - the screen is kept on while open and released on close;
  - the playing song's spectrum is made, then the next one's, and the next is cancelled on close;
  - play / pause works;
  - the waveform shows at low height, then the spectrum cross-fades in (levels = (200/255)^1.5);
  - paused, the bars settle and sampling stops;
  - 360 × 640 at text scale 2.0 and 320 × 568 have no overflow, and targets are at least 48;
  - the light theme has an Ink button;
  - Simple has no entry, and `/x/…/visualizer` lands in Simple.
- AC3 ✔. Pixel_8 API 37 emulator, profile build (`visualizer_harness.dart`, the real app):
  - **Entries.** It opened from the Studio tab (`B-S14-Studio-visualizer-tile-emulator.png`) and from Now Playing's tools (`B-S30-NowPlaying-visualizer-tool-emulator.png`); Close returned to Now Playing.
  - **Screen stays on.** `dumpsys window` shows `fl=KEEP_SCREEN_ON` on the app's window while open and none after Close. The emulator's screen timeout is "never", so the flag is the evidence, as in WI-044.
  - **Sync.** The track is a generated 3-minute tone that steps up one band every 2 s (`push_visualizer_audio.py`), recorded with a 180 s `screenrecord` (`visualizer-sync-3min-emulator.mp4`); the tallest bar was found in each frame at 20 fps (`sync-analysis.txt`). 88 of 89 band switches land on the expected band. The media session shows the emulator's audio clock is about 0.84 % slow (159.01 s of position in 160.37 s of uptime). Against the player's own clock, the offsets are −0.02 s at the start and −0.05 to −0.13 s at the end, so there is no cumulative drift. Between player events the bars run ahead by up to 0.75 s and snap back at each event; this comes from the shared position estimate (BUG-018).
  - **Frame times.** While playing, logged every 10 s at about 56 fps: build average 0.7–2.1 ms, p90 ≤ 4.1 ms, 0–2 builds over 16.7 ms per 10 s, plus two isolated spikes of 204 and 305 ms. Raster average 9–17 ms and p90 18–24 ms, as in the idle baseline (16.4 / 18.3 ms; this is the emulator's GPU, and WI-059 saw the same).
  - Real-phone checks are in BACKLOG "Open device checks".

**Verification**
- `dart format --set-exit-if-changed .`: 0 changed.
- `flutter analyze`: No issues found.
- `flutter test` (emulator closed): 3181 passed, 2 failed. The two failures are the known load-sensitive tests BUG-006 (accent engine "UI isolate stays free") and BUG-007 (search benchmark); each passes when run alone. The visualizer files (29 tests) passed 2 more times in a row.
