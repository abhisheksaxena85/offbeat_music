# WI-038 — Track options and sleep timer

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-037 |
| Prompt | `../prompts/WI-038.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

Every track has its options sheet, and the sleep timer stops music after a preset, at the end of the track, or (Studio) after a custom time with fade-out.

## 2. Scope

**In scope**
- Track options: like, add to playlist, play next, add to queue, go to album, go to artist, sleep timer, share (system share of "Title — Artist" text); Studio: track info, edit tags (placeholders until WI-046)
- Sleep timer: presets, end of track, cancel, remaining time shown in Now Playing; Studio: custom time and fade-out (volume ramp over the last 30 s)
- Hidden per ADR-008: download (Track options Studio)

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
| pubspec.yaml | Modify (share_plus) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-038/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Unit tests for the timer (presets, end of track, fade ramp, cancel, survives app backgrounding via the handler).
- [x] AC2 — Widget tests for every option; screenshots of the four artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-038: Track options and sleep timer`

---

## 6. Before (filled when starting)

Started 2026-12-02. No other WI In Progress; WI-037 Done (2026-12-02). Android only (ADR-009): every iOS step is N/A.

Files that will change and what they do now:

| File | Now |
|---|---|
| `lib/app/routes/shell_routes.dart` | S-34 Track options (`…/track/:trackId`) and S-36 Sleep timer (`…/sleep-timer`, below each tab and below Now Playing) are `RoutePlaceholderPage`s; S-35 Add to playlist (child of S-34) is WI-035's sheet, reachable only by a typed location |
| `lib/features/library/presentation/shared/` | No Track options sheet. Rows' "More options" (Home, Library, Album, Artist, Playlist, Search, Now Playing) already push the S-34 location |
| `lib/features/player/presentation/**` | Now Playing: swipe down to close (`NowPlayingSwipeToClose`); no swipe up. Up Next \| Lyrics opens from Simple's "Up next" line (hidden when nothing plays next), the lyric line and Studio's tools. Studio's Timer tool and Up Next's moon push the S-36 placeholder |
| `lib/features/player/data/offbeat_audio_handler.dart` (session 2) | No sleep timer; `JustAudioEngine` has no volume control through the handler |
| `lib/features/settings/**` | Stores `sleepTimerCustomMinutes` (25) and `sleepTimerFadeOut` (on) since WI-021; nothing reads them yet |
| `lib/l10n/app_en.arb`, `pubspec.yaml` | No Track options / Sleep timer copy; no share_plus |

Before results: `flutter analyze` → "No issues found! (ran in 11.7s)"; `flutter test` → "+2206: All tests passed!" (02:24).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Session 1/3 done: Track options (S-34) built as one sheet for both modes (`library/presentation/shared/track_options.dart`, like the WI-035 sheet: `A-S34` and `B-S34` draw the same sheet, Studio adds items) and wired at `…/track/:trackId` (`shell_routes.dart`): like (Like → "Liked", heart filled in the accent), Add to playlist (pushes `ShellScreens.addToPlaylist.locationUnder(<options location>)`), Share (share_plus 13.3.1, "Title — Artist"), Play next, Add to queue (close the sheet, read out), Go to album / Go to artist (below the tab in place of the sheet; from Now Playing they close the player, as its own links do), Sleep timer (takes the sheet's place; still the placeholder until session 2), Studio Track info / Edit tags (S-54 / S-53 placeholders, WI-046), Download hidden (ADR-008). Swipe up on Now Playing opens Up Next \| Lyrics in both modes (`NowPlayingSwipeToClose.onSwipeUp`). Tests: `track_options_test.dart` (19: every option, both modes, from a tab and from Now Playing, gone song, 360×640 / 430×932 × text 1.0 / 2.0), `now_playing_swipe_up_test.dart` (10: swipe up / short push / fling in both modes, swipe down still closes, seek drag seeks and opens nothing, Simple with nothing next, short phone scrolls first). Emulator (API 37, profile build), both modes: Track options from Now Playing (Studio) and from a Home row (Simple) match the artboards (tiles 76 px, items 52 px); Add to playlist opens over it ✔; Like / Liked ✔; Share opens Android's chooser with "Scan Song 0009 — Scan Artist 01" ✔; swipe up opens Up Next, Lyrics tab reachable ✔; seek drag opens nothing ✔; swipe down closes ✔. One run right after boot ended on Home after Close + swipe up; not reproduced in 4 further runs of the same sequence (the emulator is 3–5× slow after boot), so no BUG item. Owner instruction 2026-12-02 (take the recommended option), recorded: `test/app/routes/route_table_test.dart` expects `TrackOptionsSheet` at `/track/7` (outside the file list, as in WI-035 / WI-037); adding share_plus regenerated the Linux / macOS / Windows plugin registrants (`linux/flutter/generated_plugin*`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin*`), kept as tool output of the approved package; `add_to_playlist_test.dart` finds its title inside the sheet (Track options under it has a tile of that name). `dart format` 0 changed, `flutter analyze` no issues, `flutter test` +2235 all passed. Screenshots: `screenshots/WI-038/A-S34-TrackOptions.png`, `B-S34-TrackOptions.png` (+ `*-AddToPlaylist-emulator`, `*-S30-SwipeUp-emulator`). Next: session 2 — Sleep timer |
| 2026-12-02 | Session 2/3 done: Sleep timer. `SleepTimer` (`player/data/sleep_timer.dart`) is owned by `OffbeatAudioHandler.sleepTimer` (the handler's timer factory and a new optional `now` clock), so it runs with the app in the background: countdown; Studio fade-out over the last 30 s in 0.5 s steps (the handler now plays at fade level × ducked level, so ducking during a fade still works), full volume again after the pause; end of track by the remaining time (re-timed on every playback state: seeks, pauses, repeat one) and at the latest on the move to the next track (paused there, back at its start) or the queue's end; cancel; `setFadeOut`. `SleepTimerState` (domain), providers (`sleep_timer_providers.dart`), S-36 sheet (`sleep_timer_sheet.dart`, one sheet, Studio adds Custom ±5 min (stored, starts) and Fade out (stored, applied to the running countdown)), route `…/sleep-timer`. Time left on Now Playing: Simple's `SleepTimerNote` under the "Up next" line (only while a timer runs; layout unchanged otherwise), Studio's Timer tool label ("24 min" / "Track end"). Decisions taken (owner instruction: recommended option): the sheet stays open after a choice so the summary confirms it; Simple's countdowns never fade (fade-out is drawn only in B-S36); a Custom step starts that length at once; picking a choice replaces any timer. Tests: `sleep_timer_test.dart` (24, AC1), `sleep_timer_sheet_test.dart` (14). Emulator (Studio): `B-S36` matches; 30 min → Timer tool "30 min" ✔; "When this track ends" on a playing 3 s track paused at 2.991 s, same item ✔; Custom 5 min with fade-out, repeat all, app sent Home: paused at 05:12:29, about 5 min after the start, with the launcher in front ✔ (the fade itself is checked by the unit tests: the emulator runs with `-no-audio`). Simple: Track options → Sleep timer → 15 min → note "Music stops in 15 min" ✔. `route_table_test.dart` also expects `SleepTimerSheet` at `/sleep-timer` (owner instruction, as session 1). +2273 tests passed. Next: session 3 — screenshots, close |
| 2026-12-02 | Session 3/3 done: `sleep_timer_screenshots_test.dart` renders `A-/B-S34-TrackOptions` and `A-/B-S36-SleepTimer` (`WRITE_SCREENSHOTS=true`, shadows on); emulator shots kept as `*-emulator.png`. Track options now reads its actions only when an option is tapped (it reaches the database and the player), not to draw. ARCHITECTURE.md v1.43 (snapshot `ARCH-045`), CHANGELOG, READMEs (`features/library`, `features/player`). `dart format` 0 changed, `flutter analyze` no issues, `flutter test` +2277 all passed |

## 8. After (filled when closing)

Closed 2026-12-02. Android only (ADR-009): every iOS step (iOS simulator run and screenshots) is N/A (ADR-009).

**Files created:** `lib/features/library/presentation/shared/track_options.dart` (+ `.g.dart`); `lib/features/player/domain/sleep_timer_state.dart`; `lib/features/player/data/sleep_timer.dart`, `sleep_timer_providers.dart` (+ `.g.dart`); `lib/features/player/presentation/shared/sleep_timer_controller.dart` (+ `.g.dart`), `sleep_timer_sheet.dart`; tests `test/features/library/presentation/shared/track_options_test.dart`, `test/features/player/data/sleep_timer_test.dart`, `test/features/player/presentation/shared/now_playing_swipe_up_test.dart`, `sleep_timer_sheet_test.dart`, `test/features/player/presentation/sleep_timer_screenshots_test.dart`; `docs/features/FEAT-002-flutter-app/screenshots/WI-038/*.png`; `docs/architecture/history/ARCH-045-2026-12-02.md`.

**Files modified:** `lib/app/routes/shell_routes.dart` (S-34 and S-36 sheets, Track options navigation); `lib/features/player/data/offbeat_audio_handler.dart` (owns `sleepTimer`; optional `now`; fade × duck volume); `lib/features/player/presentation/shared/now_playing_parts.dart` (swipe up), `simple/simple_now_playing_view.dart` (swipe up, sleep note), `studio/studio_now_playing_view.dart` (swipe up, Timer tool label, `StudioTool.semanticLabel`); `lib/l10n/app_en.arb` (29 strings) + generated `app_localizations*.dart`; `pubspec.yaml` / `pubspec.lock` (share_plus 13.3.1); generated plugin registrants (`linux/flutter/generated_plugin*`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin*`; owner instruction, see log); `lib/features/library/README.md`, `lib/features/player/README.md`; tests `test/app/routes/route_table_test.dart` (owner instruction, see log), `test/features/library/presentation/shared/add_to_playlist_test.dart`; docs (this file, BACKLOG, CHANGELOG, ARCHITECTURE.md v1.43). **Deleted:** none.

**Summary:** S-34 Track options (both modes, every option; Studio's Track info / Edit tags open the WI-046 placeholders; Download hidden, ADR-008) and S-36 Sleep timer (presets, end of track, cancel, time left on Now Playing; Studio: custom length and 30 s fade-out), the timer owned by the audio handler; swipe up on Now Playing opens Up Next | Lyrics in both modes (owner decision 2026-12-02); Track options' Add to playlist opens WI-035's sheet.

**Verification:** `dart format --set-exit-if-changed .` → "Formatted 519 files (0 changed)"; `flutter analyze` → "No issues found!"; `flutter test` (emulator closed) → "+2277: All tests passed!" (2206 before; +71).

**Evidence per criterion:**
- AC1 — `test/features/player/data/sleep_timer_test.dart` (24 tests, through `OffbeatAudioHandler` on the fake engine and `FakeTimers`): each preset (15, 30, 45, 60, 90, 120 min) pauses on time and turns off; state stream; replacing; zero refused; fade ramp (full until 30 s left, 0.5 at 15 s, 0.1 at 3 s, ≥ 50 steps, full again after the pause), short fade, ducking during the fade, fade turned off; cancel (plays on; volume restored; end of track cancelled); end of track (by time, after a seek, paused meanwhile, moved to the next track → paused at its start, queue completed, repeat one, replacing); running on through `inactive → hidden → paused` lifecycle states (the timer belongs to the handler, not a screen). Device: a 5 min countdown paused with the launcher in front; end of track paused at 2.991 s of 3 s.
- AC2 — Widget tests: `track_options_test.dart` (19: every option in both modes, from a tab and from Now Playing, gone song, 2 sizes × 2 text scales), `sleep_timer_sheet_test.dart` (14: every control in both modes, time left on Now Playing, 2 × 2 layouts), `now_playing_swipe_up_test.dart` (10). Screenshots `A-S34-TrackOptions.png`, `B-S34-TrackOptions.png`, `A-S36-SleepTimer.png`, `B-S36-SleepTimer.png` (+ emulator shots) compared with the contact sheets and `.dc.html`:
  - Same in all four: sheet radius 28, handle 36 × 4, header paddings, title type, Close 20 px icon in `text-2`; S-34 tiles 76 px (r 14, `surface-3`, 22 px icons, label type), items 52 px (22 px icons in `text-2`, 16 gap, body-l); S-36 choices 56 px (r 14), three a row with 8 gaps, "When this track ends" full width, summary body in `text-2`, "Turn timer off" label type in `text-1`, 48 tall; B-S36 Custom pill and Fade out row as drawn.
  - Backdrop: Now Playing under the scrim, where `*-S34` draws the Album page and `*-S36` a lone sleeve — intentional (the sheets open over whatever screen is below; the test reuses WI-036's Now Playing).
  - Running choice filled in the app's primary fill (Brass in the dark theme) where the artboard uses the Low Tide accent — intentional (the sheet sits on the root navigator, outside Now Playing's per-track accent theme; same as WI-037's sheets).
  - Track options' sleeve: placeholder in the test render (no artwork file in a test), real artwork on the emulator — intentional.
  - Like: "Liked" with the heart filled in the accent once liked — intentional (the artboard draws only the unliked state; §2.2 allows the liked heart).
  - Touch targets 48 (not 44) — intentional (owner rule).
  - iOS screenshots: N/A (ADR-009).

