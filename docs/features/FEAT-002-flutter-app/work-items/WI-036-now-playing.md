# WI-036 — Now Playing (both modes)

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-035 |
| Prompt | `../prompts/WI-036.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

Now Playing controls the current track in both modes, with the accent and glow following the artwork, the play/pause morph, like, shuffle, repeat and seek; Studio adds the waveform seek, quality and output chips, tools row and lyric preview.

## 2. Scope

**In scope**
- Sleeve (Hero from the dock), title, artist, like, seek, transport at the same y in both modes (y = 600 on 844)
- Accent and glow cross-fade 600 ms on track change
- Play ↔ pause shape morph (circle ↔ rounded square); none with reduce motion
- Simple: one "Up next" line
- Studio: waveform seek (computed in the background per track and cached; plain seek bar until ready), quality chip, output chip (opens WI-044 placeholder), tools row (sleep timer, EQ, speed, lyrics), lyric preview line
- Swipe down to close
- Hidden per ADR-008: visualizer entry in the Studio tools row

**Out of scope**
- Up Next and Lyrics sheets (WI-037)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| pubspec.yaml | Modify (a maintained waveform-extraction package; if none fits, record the options in the WI log and ask the owner before adding anything) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-036/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for all controls and both layouts; accent updates on track change (fake palette).
- [x] AC2 — Waveform: computed off the UI thread for a 5-minute file in under 2 s on an emulator (number in "After"); fallback shown before.
- [x] AC3 — Screenshots of the four artboards compared, including light.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-036: Now Playing (both modes)`

---

## 6. Before (filled when starting)

Started 2026-12-02 (session 1 of 5). No other WI In Progress; WI-035 Done (2026-12-02); ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 (and ADR-009) Accepted.

Planned sessions (owner's plan, 2026-12-02): 1 controller and shared parts; 2 Simple layout; 3 Studio layout; 4 the waveform (extraction off the UI thread, cache, AC2 timing on the emulator); 5 screenshots and comparison (AC3), device checks, close-out and the one commit.

Files that will change and what they do now:

| File | Now |
|---|---|
| `lib/app/routes/shell_routes.dart` | `now-playing` below every tab builds `nowPlayingPage(…, NowPlayingPlaceholderPage(…))` (WI-028): the 360 ms fade page with the placeholder |
| `lib/app/routes/README.md` | Says Now Playing's page is `NowPlayingPlaceholderPage` until WI-036 |
| `lib/app/placeholder_pages.dart` (outside the file list, see log) | `RoutePlaceholderPage`, `RouteErrorPage`, and Now Playing's stand-in: `nowPlayingSleeveTag`, `NowPlayingPlaceholderPage` (the current track's 310 px sleeve as the Hero target), `_SleeveInFlight` (the flight shuttle) |
| `lib/app/shells/simple/simple_shell.dart`, `lib/app/shells/studio/studio_shell.dart` (outside the file list, see log) | Import `nowPlayingSleeveTag` from `placeholder_pages.dart` for the docks' sleeve Hero |
| `lib/design/components/music/dock_parts.dart`, `music.dart` (design kit; the prompt allows adding missing components) | `OffbeatPlayPauseButton` is fixed at the docks' 44 px / 20 px glyph / 14 px corners |
| `lib/features/player/` | `domain/` and `data/` only (engine, handler, playback providers, accent provider); no `presentation/` |
| `lib/l10n/app_en.arb` | Has `controlPlay`, `controlPause`, `controlPreviousTrack`, `controlNextTrack`, `seekLabel`, `seekValue`; no Now Playing strings |
| `test/features/player/` | Domain and data tests, device harnesses; no presentation tests |
| `test/app/shell/{simple,studio}/*_shell_test.dart`, `test/app/routes/*_test.dart` (outside the file list, see log) | Find Now Playing as `NowPlayingPlaceholderPage` |
| `pubspec.yaml` (session 4) | No waveform package |

Checks at the start (2026-12-02, before any change): `flutter analyze` → No issues found (11.3 s); `flutter test` → All tests passed (+2037).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Started. Owner decisions recorded on WI-035's BACKLOG rows (docs only): S-21 "Add songs" → "Decided, WI-046" (Library's Songs in select mode with one action, "Add to <playlist>"; in Simple select mode is reached only this way; left out of S-21 until then); daily mixes stay out of "Jump back in" (closed). BACKLOG "Next IDs" said ARCH-036 while ARCH-038 was the last snapshot; corrected to ARCH-040 after this session's ARCH-039. |
| 2026-12-02 | Files outside §3, taken under the owner's standing instruction of 2026-12-02 ("go with the recommended option" for easy questions): `lib/app/placeholder_pages.dart` (Now Playing's stand-in removed; its Hero tag and flight moved to `lib/design/components/music/sleeve_hero.dart` as `OffbeatSleeveHero`, so `features/player` lands the dock's sleeve without importing `lib/app/`), `lib/app/shells/{simple,studio}/*_shell.dart` (one import line each: the tag's new home), `test/app/shell/{simple,studio}/*_shell_test.dart`, `test/app/routes/route_table_test.dart`, `test/app/routes/deep_link_test.dart` (find `NowPlayingPage` instead of the placeholder). Design kit (the prompt allows adding missing components): `sleeve_hero.dart`, `OffbeatPlayPauseButton` gets `diameter` / `glyphSize` / `squaredRadius` (docks unchanged), `music.dart` export, test `test/design/components/music/now_playing_components_test.dart`. READMEs: `lib/features/player/README.md` (new), `lib/features/README.md`, `lib/design/README.md`, `lib/app/routes/README.md`. |
| 2026-12-02 | Design decisions (session 1): shuffle and repeat "on" are drawn as the kit's selected toggle (surface-3 circle, `text-1` icon), not in the accent as the artboards' prototype does, since §2.2 does not list them; repeat one (the player has off / all / one, the artboard on / off) adds a small "1" over the repeat icon (Lucide's `repeat-1` is not in the design's 63-icon set); the artist link's 48 px target reaches up over the title's lower part so the title block keeps its 62 px (Flutter takes no taps outside a widget's box); "Playing from" shows the track's album as drawn (the queue's source is logged `Proposed`); album and artist links open below the tab with `go` (the player closes), More options pushes `…/now-playing/track/:trackId` (S-34, placeholder until WI-038); the next track's sleeve peeking beside the sleeve plays it when tapped (the artboard's button "Next track"). |
| 2026-12-02 | `dart run build_runner build` also refreshed the stale hash in `lib/features/library/presentation/shared/playlist_controller.g.dart` (WI-035's committed file was one source edit behind; only the hash line differs). Kept: it is generated, and putting the stale one back would leave it wrong. |
| 2026-12-02 | Test harness: the handler must be made in the widget test's own zone (made inside `tester.runAsync` its `setQueue` never completes in the fake-async zone); `NowPlayingFakes.on(db)` does that, the database is opened in `runAsync`. |
| 2026-12-02 | Session 1/5 done: shared controller (`now_playing_controller.dart`: track, next, library track, liked, playing, modes, progress, accent; actions) and parts (`now_playing_parts.dart`: frame with accent / glow cross-fade via WI-016's `AnimatedAccent`, top row, sleeve Hero from the docks + next-sleeve peek, title / artist / like, seek, transport with the 76 px play / pause morph), `NowPlayingPage` on the route, both modes' skeletons with the transport at y = 600 of 844 (tested); 45 new tests on the fake handler (controller 10, parts 31, design kit 4). Unfinished by design: Simple's "Up next" line and swipe down to close (session 2), Studio's chips, waveform, lyric line and tools row (sessions 3–4; Studio shows the plain seek bar and reserves their room). Checks: `dart format --set-exit-if-changed .` 0; `flutter analyze` No issues; `flutter test` All tests passed (+2082). Next: session 2 — Simple layout. |
| 2026-12-02 | Session 2 decisions: the "Up next" line is hidden when nothing plays next (the last song, repeat off; the artboard always has one); its 20 px corners are not a §4 radius, so `OffbeatRadii.panel` (20) is added to the design tokens (file in the design kit, as the prompt allows); swipe down to close is in the shared skeleton (both modes): a pull from the top of the scroll view (always scrollable, clamping) past 96 px, or a fling over 700 px/s, closes; Now Playing opened with nothing queued shows "Nothing playing" with its body copy (two new strings, not on an artboard) instead of an empty page. New test harness `test/features/player/presentation/now_playing_app.dart` (the app on `FakeStartup` with the seeded library and a queue). |
| 2026-12-02 | Session 2/5 done: Simple layout (`SimpleUpNextLine` under the transport, opening `…/now-playing/up-next`), swipe down to close and "Nothing playing" (shared), 12 new tests (Simple screen in the app: line geometry and copy, Up Next route, last track, close, swipe / short pull / fling, album / artist / More options links, nothing queued, 2 sizes × 2 text scales). Checks: format 0; analyze No issues; `flutter test` All tests passed (+2094). Next: session 3 — Studio layout. |
| 2026-12-02 | Session 3 decisions (owner instruction 2026-12-02: recommended options taken): (1) the tools row follows `B-S30` (Up next, Output, Timer, Equalizer; Visualizer hidden, ADR-008) and not the WI's scope words "sleep timer, EQ, speed, lyrics": lyrics already have the lyric line, speed has no screen before WI-042, and the prompt says build from the artboards; (2) the lyric line's microphone is `text-2`, not the accent the prototype gives it (§2.2: the accent marks the current lyric line in the Lyrics sheet, not an icon); "No lyrics for this song" when there are none (the line stays, so the tools do not move); (3) the output chip reads the phone's outputs through audio_session's device API (already a dependency, ADR-006; marked experimental, allowed in that one file) and names the route as Android picks it (Bluetooth > USB > wired > other > speaker); WI-044 can reuse it; (4) the chips' 48 px targets do not fit the drawn 32 px row, so the block is 2 + 48 and the seek band starts 6 below it (10 + 32 + 14 = 2 + 48 + 6): chips and seek stay where drawn; (5) the waveform seek is `OffbeatSeekBar.waveform` (same control, gestures and semantics), so its fallback is the plain bar in the same 44 px band and nothing moves when the waveform arrives; (6) lyrics are read through a new `TrackLyricsReader` in `features/library/data` (cache while the file is unchanged, else the source, then cached) instead of a player-only reader, so the Lyrics sheet (WI-037) and lyric search share them; (7) Equalizer is below the tab (S-50), so it opens with `go` (the player closes). |
| 2026-12-02 | Session 3/5 done: Studio layout (`StudioNowPlayingChips`, waveform seek with plain-bar fallback, `StudioLyricLine`, `StudioTool` ×4), `OffbeatSeekBar.waveform`, `LyricLines`, `AudioOutput` + audio_session output reader, `TrackLyricsReader`; 28 new tests (Studio screen in the app: geometry, output chip following the phone, synced lyric line, no lyrics, every link, chip words, 2 sizes × 2 text scales; LRC parsing; output mapping and choice; lyrics cache; waveform seek layout, bars, taps, semantics). Waveform levels are not computed yet by design (`nowPlayingWaveform` is null: the plain bar shows). Checks: format 0; analyze No issues; `flutter test` All tests passed (+2122). Next: session 4 — the waveform. |
| 2026-12-02 | Session 4 — waveform package options (pub.dev, 2026-12-02; project rule: latest release within 18 months): (A) `just_waveform` 0.0.7 (2025-03-30) — older than 18 months, out; (B) `audio_waveforms` 2.0.2 (2026-01-09) — extracts with MediaExtractor + MediaCodec (reads `content://` URIs) off the UI thread, but brings its own recorder and player and ExoPlayer 2.17.1 (the old `com.google.android.exoplayer2`, beside just_audio's media3) and multidex, for one method; (C) `waveform_extractor` 1.2.8 (2026-02-21) — Amplituda from JitPack (an extra Gradle repository) with FFmpeg native libraries; (D, recommended) the app's own Kotlin decoder on MediaExtractor + MediaCodec in the pattern of `SourceCheckPlugin` (no package, no second player, no native FFmpeg). Owner instruction 2026-12-02 ("go with the recommended one"): **D taken**. Outside §3: `android/app/src/main/kotlin/com/example/offbeat_music/player/WaveformPlugin.kt` (new) and `MainActivity.kt` (one line registering it); `pubspec.yaml` not changed. |
| 2026-12-02 | Session 4 — AC2 measurements (`test/features/player/device/waveform_harness.dart`, profile build, Pixel_8 API 37 emulator, fictional 5-minute tracks from `push_waveform_audio.py`, 280 levels, 3 runs each). First design (decode the whole file, 10 ms dequeue waits): MP3 132–178 s ✘. Windows (280 × 150 ms through MediaCodec): MP3 6.9–7.6 s, FLAC 10.7–11.2 s ✘ (instrumented: FLAC comes out of the extractor as `audio/raw`, and every buffer through MediaCodec is a round trip to the codec process, ~1.4 ms; MP3 seeks 2 s). The first runs were on an emulator stuck at 780 % host CPU (idle frames 3 fps); it was restarted with `-gpu host` and settled before the numbers above and below. **Final** (raw PCM read from the extractor without a codec, 280 × 150 ms; compressed audio 70 × 100 ms through MediaCodec, one per bar): MP3 320 kbps **1549 / 1693 / 1737 ms**, FLAC 16-bit 44.1 kHz **432 / 445 / 449 ms**, FLAC 24-bit 96 kHz **473 / 508 / 532 ms** (all < 2 s ✔). UI thread meanwhile: slowest build 1.0–2.7 ms, no build or raster over 16.7 ms (idle baseline: build 2.2 ms, raster 5.3 ms) ✔. Shapes agree between the three files (MP3 at 70-bar resolution). |
| 2026-12-02 | Session 4 decisions: the waveform is shown as soon as it is made and written to the cache in the background (waiting for the write delayed it and needed extra file-system round trips); the cache key is the track id plus its file's modified time, so a changed file makes a new waveform and the old file is removed; a track that cannot be decoded keeps the plain bar (no error shown). Not done (logged here only): cancelling a waveform already queued on the worker when the person skips on quickly (each takes ≤ 1.7 s on the emulator). |
| 2026-12-02 | Session 4/5 done: Kotlin `WaveformPlugin` (channel `offbeat/waveform`), `ChannelWaveformSource`, `WaveformCache`, `trackWaveformProvider` → `nowPlayingWaveform`; device harness + test-audio script; AC2 met (above). 10 new tests (normalise, channel protocol against a fake plugin, cache round trip and versions, provider: cache hit, changed file, unknown track, decode failure; Studio: plain bar until the waveform, no layout shift, failure keeps the plain bar). Checks (emulator closed): format 0; analyze No issues; `flutter test` All tests passed (+2132). Next: session 5 — screenshots and comparison (AC3), device checks, close-out and the commit. |
| 2026-12-02 | Session 5: renders of the four artboards (`now_playing_screenshots_test.dart`; `NowPlayingTrack.sleeve` added so renders draw the design's sample sleeves, as S-06's previews do). A first render drew the album link, artist link, "Up next" line and lyric line in the kit's disabled look because the test gave no callbacks for them; the render now gives every link (the app always does). Emulator (API 37, profile): Studio light with the 5-minute test FLAC (real waveform, "FLAC 16-bit / 44.1 kHz", "Phone speaker", "No lyrics for this song"), Simple dark and Studio dark on a scan album with artwork (accent and glow from the artwork, real waveform), swipe down closed the player, no exceptions in the log; WI-026's kill-and-relaunch check through the screens (BACKLOG). The emulator's app data was backed up before and restored after (Studio + light); the three fictional 5-minute files stay in `/sdcard/Music/OffbeatWaveform/` for the harness. |
| 2026-12-02 | Session 5/5 done: AC3 renders and device screenshots, WI-026's device check, close-out. Checks (emulator closed): format 0; analyze No issues; `flutter test` All tests passed (+2137). Committed as `WI-036: Now Playing (both modes)`. |

## 8. After (filled when closing)

Closed 2026-12-02 after five sessions (log above).

**Created**
- `lib/features/player/presentation/`: `shared/now_playing_controller.dart` (+ `.g.dart`), `shared/now_playing_parts.dart`, `shared/now_playing_page.dart`, `simple/simple_now_playing_view.dart`, `studio/studio_now_playing_view.dart`; `lib/features/player/README.md`
- `lib/features/player/domain/`: `lyric_lines.dart`, `audio_output.dart`, `waveform.dart`; `lib/features/player/data/`: `audio_output_providers.dart` (+ `.g.dart`), `channel_waveform_source.dart`, `waveform_cache.dart`, `waveform_providers.dart` (+ `.g.dart`)
- `lib/features/library/data/track_lyrics.dart` (+ `.g.dart`)
- `lib/design/components/music/sleeve_hero.dart` (moved from `lib/app/placeholder_pages.dart`)
- `android/app/src/main/kotlin/com/example/offbeat_music/player/WaveformPlugin.kt` (owner instruction 2026-12-02, see log)
- Tests: `test/features/player/presentation/` (`now_playing_support.dart`, `now_playing_app.dart`, `shared/now_playing_controller_test.dart`, `shared/now_playing_parts_test.dart`, `simple/simple_now_playing_test.dart`, `studio/studio_now_playing_test.dart`, `now_playing_screenshots_test.dart`), `test/features/player/data/{audio_output,waveform}_test.dart`, `test/features/player/domain/lyric_lines_test.dart`, `test/features/library/data/track_lyrics_test.dart`, `test/design/components/music/now_playing_components_test.dart`; device: `test/features/player/device/waveform_harness.dart`, `push_waveform_audio.py`
- `docs/architecture/history/ARCH-039` … `ARCH-043-2026-12-02.md`; `docs/features/FEAT-002-flutter-app/screenshots/WI-036/` (4 artboard renders, 3 emulator screenshots)

**Modified**
- `lib/app/routes/shell_routes.dart` (`now-playing` → `NowPlayingPage`), `lib/app/routes/README.md`
- Outside §3 (owner instruction 2026-12-02, see log): `lib/app/placeholder_pages.dart` (stand-in removed), `lib/app/shells/{simple,studio}/*_shell.dart` (one import each), `android/.../MainActivity.kt` (registers `WaveformPlugin`), `test/app/shell/{simple,studio}/*_shell_test.dart`, `test/app/routes/{route_table,deep_link}_test.dart`
- Design kit: `dock_parts.dart` (`OffbeatPlayPauseButton` sizes), `seek_bar.dart` (`OffbeatSeekBar.waveform`), `music.dart`, `lib/design/tokens/radii.dart` (`panel`); READMEs: `lib/design/README.md`, `lib/features/README.md`, `lib/features/library/README.md`
- `lib/l10n/app_en.arb` (+28 strings) and the generated `app_localizations*.dart`; `lib/features/library/presentation/shared/playlist_controller.g.dart` (stale hash refreshed by build_runner)
- Docs: this file, BACKLOG, CHANGELOG, ARCHITECTURE.md (v1.37 → v1.41)

**Deleted:** `NowPlayingPlaceholderPage` and `_SleeveInFlight` from `lib/app/placeholder_pages.dart` (the flight lives on in `OffbeatSleeveHero`). `pubspec.yaml` unchanged (no package added).

**Summary.** S-30 Now Playing in both modes on one route, one controller set and two layouts: the dock's sleeve grows into the large sleeve (Hero, with the next sleeve peeking; tap = next), "Playing from" album link, title, artist link, like (accent heart, light tap), seek, shuffle / previous / play-pause (76 px, circle ↔ rounded square, none with reduce motion) / next / repeat off-all-one, transport at y = 600 of 844 in both modes, accent and glow cross-fading over 600 ms on a track change (120 ms with reduce motion), swipe down to close, "Nothing playing". Simple: the "Up next" line. Studio: quality and output chips, the waveform seek (computed in the background by the app's Kotlin decoder, cached on the phone; the plain bar until ready), the lyric line, the tools row (Up next, Output, Timer, Equalizer; Visualizer hidden, ADR-008).

**Verification (2026-12-02, emulator closed):** `dart format --set-exit-if-changed .` → exit 0; `flutter analyze` → No issues found; `flutter test` → All tests passed (+2137; 2037 before, 100 new). iOS steps (simulator run, VoiceOver): N/A (ADR-009).

**Acceptance criteria**
- AC1 ✔ — Widget tests for every control in both layouts (`now_playing_parts_test.dart`: play / pause morph, previous, next, peek, shuffle, repeat off → all → one with its "1", like stored, seek, links; Simple and Studio screen tests in the app: Up next line, chips, lyric line, tools, swipe / short pull / fling, nothing playing, 2 sizes × 2 text scales without overflow); accent on a track change with a fake palette per album: mid-way at 300 ms, the new accent and glow at 620 ms, 120 ms with reduce motion; light theme Ink play button.
- AC2 ✔ — Off the UI thread (Kotlin worker; UI build ≤ 2.7 ms, no late frames during extraction); 5-minute files on the API 37 emulator: MP3 320 kbps 1549–1737 ms, FLAC 16/44.1 432–449 ms, FLAC 24/96 473–532 ms (3 runs each, log); fallback (plain bar in the same band) tested until the waveform arrives, and kept when decoding fails.
- AC3 ✔ — `screenshots/WI-036/A-S30-NowPlaying.png`, `B-S30-NowPlaying.png`, `A-S76b-LightNowPlaying.png`, `B-S76b-LightNowPlaying.png` (renders with the artboards' content) compared with `acoustic-4-playback.png`, `studio-4-playback.png`, `acoustic-7-states.png` and the `.dc.html` values; `device-android-*.png` from the emulator. Differences:
  - Shuffle and repeat "on" are a selected toggle (surface-3 circle, text-1), not the accent the prototype uses — intentional (§2.2 does not list them).
  - Repeat has three states (off / all / one; one shows a small "1"), the artboard two — intentional (the player's repeat one).
  - Studio's tools row has four tools, no Visualizer — intentional (ADR-008).
  - Studio's lyric microphone is text-2, not the accent — intentional (§2.2).
  - Studio's chips and Simple's artist link keep 48 px targets inside the drawn geometry (chips block 2 + 48, seek band 6 below it) — intentional (owner rule: 48 × 48); drawn positions unchanged.
  - The waveform's bars are the generator's own heights in the render; on the phone they come from the file (RMS per share, scaled so the loudest is full height) — intentional.
  - Device screenshots show library tracks (test albums without the design's sleeves; one album without artwork shows the placeholder and Brass) — intentional (real data in the same layout).
  - Fixed during comparison: the render's links drew disabled (test callbacks missing).

**Residual / follow-up:** "Playing from" the queue's source (BACKLOG `Proposed`); cancelling a queued waveform on fast skips (noted in §6 of ARCHITECTURE.md); the links open placeholders until WI-037, WI-038, WI-041, WI-044, WI-046.
