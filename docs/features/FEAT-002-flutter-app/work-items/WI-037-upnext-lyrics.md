# WI-037 — Up Next and lyrics

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-036 |
| Prompt | `../prompts/WI-037.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

The queue sheet shows and edits what plays next, and the lyrics sheet follows the words in sync when timed lyrics exist.

## 2. Scope

**In scope**
- Up Next: now-playing row, reorderable queue with haptic tick, remove by swipe, shuffle, repeat; Studio: saved queues, clear
- Lyrics: synced LRC (current line highlighted in accent, slides to a fixed reading position, tap a line to seek), unsynced text as a plain scroll, "No lyrics for this song" state; Studio: share button → WI-049 placeholder
- Hidden per ADR-008: lyric translation (Studio)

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-037/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for reorder, remove, clear, saved queue restore; LRC parser unit tests (multiple timestamps per line, offsets, malformed lines).
- [x] AC2 — Screenshots of the four artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-037: Up Next and lyrics`

---

## 6. Before (filled when starting)

Started 2026-12-02 (session 1 of 4). No other WI In Progress; WI-036 (dependency) Done 2026-12-02; ADR-001/002/003/007/008 Accepted. Android only (ADR-009): iOS steps N/A.

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/app/routes/shell_routes.dart` | `now-playing/up-next` (S-32) and `now-playing/lyrics` (S-33) build `RoutePlaceholderPage` |
| `lib/features/player/presentation/shared/now_playing_page.dart`, `now_playing_parts.dart`, `simple/…`, `studio/…_now_playing_view.dart` | "Playing from" always names the track's album and links to it (`openAlbum`) |
| `lib/features/player/data/playback_providers.dart` | No provider for `OffbeatAudioHandler.queueSource` (WI-055) |
| `lib/features/player/presentation/shared/now_playing_controller.dart` | No source naming |
| `lib/features/player/presentation/**` (new files) | No Up Next / Lyrics screens; queue edits exist in the data layer only (`QueueControls`, WI-025) |
| `lib/l10n/app_en.arb` | No Up Next strings |
| `android/app/src/main/kotlin/com/example/offbeat_music/MainActivity.kt` (owner approval carried from WI-036) | A tap on the media notification (audio_service's `NOTIFICATION_CLICK` intent, no data) opens the app where it was / the Home, not Now Playing; BUG-004's deep-link handling and Recents guard, WI-036's `WaveformPlugin` registration |
| `lib/features/player/README.md` | Describes S-30 only |

**Verification at start:** `flutter analyze` → No issues found. `flutter test` (emulator closed) → All tests passed (2137).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Session 1/4 done: notification tap → Now Playing (`MainActivity.kt`: `NOTIFICATION_CLICK` read as `offbeat://now-playing` in `getInitialRoute`, BUG-004's attach push and a new `onNewIntent`; Recents guard kept; the action is a string constant because `AudioService`'s supertype is not on the app module's classpath), checked on the API 37 emulator in both modes from the background, after Back while playing and cold (Studio and Simple ✔; Recents relaunch opens Home ✔); "Playing from" names the queue's source (`queueSourceProvider`, `nowPlayingSourceProvider`: playlist, daily mix, Liked songs, artist, else / when gone the album; links there), closing the BACKLOG row; `A-S32` / `B-S32` built as one sheet over Now Playing (`UpNextSheet`, routes `up-next` and `lyrics` on either tab): tabs with a selection tick, shuffle, repeat, sleep timer, now-playing row, "Next up" rows (tap plays, grip or long-press drag with a tick when picked up, at each row passed and when dropped, swipe to remove, screen-reader Move up / Move down / Remove), Studio Save queue (name sheet), Clear, and the saved queues (not drawn: listed under the buttons, tap plays, bin with Undo). Screenshots `A-S32-UpNext.png`, `B-S32-UpNext.png` (widget renders on the artboard's sample queue) and `B-S32-UpNext-emulator.png`; compared with `previews/*-4-playback.png`: same layout and copy; differences, all intentional: shuffle / repeat "on" as the selected toggle, not the accent (§2.2, as WI-036); 48 px targets around the 44 px pills and circles. Owner instruction 2026-12-02 (recommended option taken): `test/app/routes/route_table_test.dart` (outside the file list) now expects `UpNextSheet` for `…/up-next` and `…/lyrics` instead of placeholders. Unfinished by design: the Lyrics tab's content is empty until session 3. Verification: `dart format` 0 changed; `flutter analyze` no issues; `flutter test` 2179 passed, 1 failed = the known search benchmark (BUG-007), which passed on its own. Note: `build_runner` also regenerated `lib/features/player/data/waveform_providers.g.dart` (only a doc comment WI-036 had changed in its source without regenerating); left as regenerated, owner to confirm it may go into WI-037's commit. Next: session 2 — LRC parser |
| 2026-12-02 | Session 2/4 done: LRC parser (`domain/lyric_lines.dart`, from WI-036) hardened for malformed input: a line whose leading tags include a broken time (seconds ≥ 60, letters, no closing bracket) is dropped, enhanced-LRC word timings (`<mm:ss.xx>`) are taken out, BOM and `\r\n` ignored, a non-integer or overflowing offset ignored, a file with no timed line read as plain lyrics. Tests (AC1): multiple timestamps per line (three forms, out of order), offsets (anywhere, last wins, bad ones ignored), malformed lines, enhanced LRC, the plain fallback; `lyric_lines_test.dart` 13 tests green. Owner instruction 2026-12-02: recommended options taken without asking; `waveform_providers.g.dart` (regenerated comment) goes into WI-037's commit. Next: session 3 — Lyrics tab |
| 2026-12-02 | Session 3/4 done: Lyrics tab (`shared/lyrics_controller.dart`: `lyricsLinesProvider`, `lyricsCurrentLineProvider` (changes only with the line), `LyricsActions.seekTo`; `shared/lyrics_parts.dart`: `LyricsView`) in both layouts and on the `lyrics` route: synced lines in display-m, current in the accent, sung in text-3, coming in text-2 (300 ms colour change, 120 ms with reduce motion), the current line slid to 30 % of the visible height over motion-standard (jump with reduce motion; room under the last lines so they reach it too; following pauses 4 s after the person scrolls), tap a line to seek; plain lyrics in text-1 as a plain scroll; "No lyrics for this song"; Studio "Share lines" → S-38 placeholder (WI-049); Translate hidden (ADR-008). Recommended options taken (owner instruction 2026-12-02): reading position 30 %; "Share lines" on `surface-3` (the sheet's secondary pill) instead of the artboard's `surface-1` (no such pill variant; adding one would change `lib/design`); a break line (time tag, no words) shows as a 16 px gap with no target. Tests: `lyrics_test.dart` 19 (colours, seek, reading position, plain, none, share, layout 2 sizes × 2 text scales). Next: session 4 — screenshots, close |
| 2026-12-02 | Session 4/4 done: comparison renders `A-S33-Lyrics.png`, `B-S33-Lyrics.png` (the prototype's ten lines at 1:24) and `B-S33-Lyrics-emulator.png`; ARCHITECTURE.md v1.42 (snapshot `ARCH-044`), CHANGELOG, After; closed. |

## 8. After (filled when closing)

Closed 2026-12-02 (4 sessions, one run; owner instruction 2026-12-02: recommended options taken without asking, each logged in §7).

**Files created**
- `lib/features/player/presentation/shared/up_next_controller.dart` (+ `.g.dart`), `up_next_parts.dart`, `up_next_page.dart`, `lyrics_controller.dart` (+ `.g.dart`), `lyrics_parts.dart`
- `lib/features/player/presentation/simple/simple_up_next_view.dart`, `studio/studio_up_next_view.dart`
- `test/features/player/presentation/up_next_test.dart`, `lyrics_test.dart`, `up_next_screenshots_test.dart`, `shared/up_next_controller_test.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-037/`: `A-S32-UpNext.png`, `B-S32-UpNext.png`, `A-S33-Lyrics.png`, `B-S33-Lyrics.png`, `B-S32-UpNext-emulator.png`, `B-S33-Lyrics-emulator.png`
- `docs/architecture/history/ARCH-044-2026-12-02.md`

**Files modified**
- `android/app/src/main/kotlin/com/example/offbeat_music/MainActivity.kt` (owner approval: notification tap → Now Playing)
- `lib/app/routes/shell_routes.dart` (S-32 / S-33 → the sheet; share link)
- `lib/features/player/data/playback_providers.dart` (+ `.g.dart`): `queueSourceProvider`
- `lib/features/player/domain/lyric_lines.dart`: malformed input
- `lib/features/player/presentation/shared/now_playing_controller.dart` (+ `.g.dart`), `now_playing_page.dart`, `now_playing_parts.dart`, `simple/simple_now_playing_view.dart`, `studio/studio_now_playing_view.dart`: "Playing from" source, shared toggles
- `lib/features/player/data/waveform_providers.g.dart` (regenerated doc comment only, owner instruction: recommended option)
- `lib/l10n/app_en.arb` (+23 strings) and generated `app_localizations*.dart`; `lib/features/player/README.md`
- Tests: `test/app/routes/route_table_test.dart` (recommended option, logged), `test/features/player/domain/lyric_lines_test.dart`, `presentation/now_playing_screenshots_test.dart`, `shared/now_playing_parts_test.dart`, `simple/simple_now_playing_test.dart`
- Docs: this file, BACKLOG, CHANGELOG, ARCHITECTURE.md (v1.42)

**Deleted:** none.

**Verification (final, emulator closed):** `dart format --set-exit-if-changed .` → 0 changed (505 files); `flutter analyze` → No issues found; `flutter test` → All tests passed (2206; 2137 at start, 69 new).

**Acceptance criteria**
- AC1 ✔ Widget tests for reorder (grip drag with ticks; screen-reader Move down), remove (swipe), clear, saved queue restore (`up_next_test.dart`), commands and saved queue restore at controller level (`up_next_controller_test.dart`); LRC parser unit tests: multiple timestamps per line, offsets, malformed lines (`lyric_lines_test.dart`).
- AC2 ✔ Screenshots of the four artboards compared (widget renders on the artboards' sample content; emulator captures of B-S32 / B-S33). Differences: shuffle / repeat "on" as the selected toggle, not the accent — intentional (§2.2, as WI-036); 48 px targets around 44 px pills and circles — intentional (owner rule); synced lyric lines 48 px apart instead of 44 — intentional (each line is a 48 px target); "Share lines" on `surface-3` instead of `surface-1` — intentional (no `surface-1` pill on a sheet; would change `lib/design`); Studio's saved queues listed under the buttons — intentional (not drawn; needed to restore them); no Translate — intentional (ADR-008). No difference left to fix.
- Prompt verification: every screen tested at 360 × 640 and 430 × 932 at text scale 1.0 and 2.0 without overflow; key copy present; primary taps act. iOS simulator run and iOS criteria: N/A (ADR-009).
- Carried in: notification tap → Now Playing checked on the API 37 emulator, both modes, background / after Back / cold (Recents relaunch → Home); "Playing from" names the queue's source (BACKLOG row closed).
