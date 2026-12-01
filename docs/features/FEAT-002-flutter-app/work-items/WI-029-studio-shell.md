# WI-029 — Studio mode shell: five tabs and the mini-player

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | D |
| Status | Done |
| Depends on | WI-028 |
| Prompt | `../prompts/WI-029.prompt.md` |
| Related ADR | ADR-003 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Studio mode has its mini-player row above a five-tab bar in every state drawn on the Dock artboard, with swipe and tap behaviour, opening Now Playing.

## 2. Scope

**In scope**
- Mini-player: artwork, title, artist, progress line, play/pause, next; states playing, paused, empty, track change (S-31 B)
- Tabs: Home, Search, Library, Studio, You
- Tap → Now Playing (Hero); swipe left/right on the mini-player → next/previous

**Out of scope**
- Studio and You tab content (WI-040)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/app/shells/studio/** | New / Modify (path corrected 2026-12-01, owner decision in WI-027: the folder exists since WI-013) |
| test/app/shell/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-029/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for each state, tab switching and swipe gestures.
- [x] AC2 — Screenshots compared with `B-S31-Dock`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-029: Studio mode shell: five tabs and the mini-player`

---

## 6. Before (filled when starting)

Started 2026-12-01. No other WI In Progress; WI-028 (dependency) Done; ADR-003 Accepted.

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/app/shells/studio/studio_shell.dart` | `StudioShell` placeholder (WI-027): shows only the current tab's navigator; no tab bar, no mini-player, no status-bar style |
| `lib/app/shells/studio/README.md` | Describes the placeholder |
| `lib/app/shells/simple/simple_dock.dart` | `SimpleDock` with private play / pause button, shadow and edge painters, motion helpers; `DockTrack` |
| `lib/app/shells/simple/simple_shell.dart` | `SimpleShell` (accent, status bar, fade, dock) and `_ConnectedDock` (playback providers, `trackTitleDuration` = 3 s) |
| `lib/design/components/music/music.dart` | Barrel of the music components |
| `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`) | Tab names Home / Search / Library, Play / Pause, "Now playing", "Main"; no Studio / You / Previous / Next strings |
| `test/app/shell/simple/*` | WI-028's dock, shell and screenshot tests |
| New: `lib/app/shells/shared/**`, `lib/design/components/music/dock_parts.dart`, `lib/app/shells/studio/studio_dock.dart`, `test/app/shell/studio/**`, `test/app/shell/shared/**`, `docs/features/FEAT-002-flutter-app/screenshots/WI-029/*.png` | — |

Owner decisions for session 1 (2026-12-01): `lib/app/shells/simple/**` and `lib/design/components/**` may change to share WI-028's parts; `lib/l10n/app_en.arb` (four strings) and a new `lib/app/shells/shared/` folder approved; the mini-player has Previous, Play / Pause and Next as the artboard draws; Studio's track change: the row cross-fades to the new track and the line under the title reads "Now playing" for `trackTitleDuration` (3 s), then the artist.

**Current results**

- `flutter analyze`: No issues found.
- `flutter test`: 1410 tests, all passed.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/2 done: Studio dock (`studio_dock.dart`, `kit.js` `K.dockB`): mini-player (40 px sleeve, title, artist as one link; previous, play / pause, next with 48 px targets, circles where the artboard draws them; 2 px progress line in the accent) above the five-tab bar, states playing, paused, track changed ("Now playing" in place of the artist for `trackTitleDuration`, owner decision), nothing queued; `StudioShell` wired to the playback providers (tabs, transport, tap → Now Playing without Hero yet); status-bar icons per theme in both themes (BACKLOG item from WI-026 closed). Shared with WI-028 (owner approval): moved out of `simple_dock.dart` into `lib/design/components/music/dock_parts.dart` (`OffbeatDockSurface` with the outside-only shadow and edge, `OffbeatPlayPauseButton` with its light tap, `OffbeatDockMotion`, soft accent); moved out of `simple_shell.dart` into the new `lib/app/shells/shared/` (`DockedShellFrame`: accent, status bar, fade, placement; `DockPlaybackBuilder`, `DockTrack`, the one `trackTitleDuration` = 3 s; `ShellTabLook` names and icons); four strings added to `app_en.arb`. WI-028's `A-S31-Dock` renders are byte-identical after the move. Tests: `studio_dock_test.dart` (38), `studio_shell_test.dart` (11), `screenshots_test.dart` (4: `B-S31-Dock-{dark,light}`, `B-S31-Dock-track-changed-{dark,light}`); compared with the artboard (contact sheet): layout, sizes, copy and colours match; the board's docks are translucent `surface-2` (78 %) over `bg`, a shade darker than the artboard's solid `surface-2` (intentional, the real dock is frosted). `dart format` clean, `flutter analyze` no issues, `flutter test` 1463 passed. Unfinished by design: swipe left / right for next / previous, the sleeve's Hero into Now Playing, ARCHITECTURE.md (snapshot first), CHANGELOG and "After" (session 2); next: session 2 — Gestures and close |
| 2026-12-01 | **Session 2 (gestures and close-out).** **Owner decision:** exception to the file list: `lib/app/placeholder_pages.dart` (Modify). The shared flight shuttle always started round (Simple's disc) and Flutter uses the destination's shuttle on push, so Studio's square sleeve would have turned into a circle on the first frame; the shuttle now starts from the dock sleeve's own corners, read from the dock-side Hero's child (`OffbeatArtwork` sleeve → `OffbeatRadii.sleeveFor`, 6 px at 40 px; anything else → round), Simple unchanged (its test now also checks the round start). `StudioDock`: `sleeveHeroTag` makes the 40 px sleeve the Hero (only the incoming track's sleeve while tracks cross-fade: the outgoing one sits under `HeroMode(enabled: false)`); swipes on the whole mini-player row: toward the start → next, toward the end → previous (mirrored right to left), at 48 px or a 700 px/s fling; the track follows the finger, clipped to the link, and eases back over 220 ms; buttons stay; a swipe that starts on a button does not press it; reduce motion: no movement, the swipe still counts. `StudioShell` passes `nowPlayingSleeveTag`. **Tests:** dock: swipes (both directions, follow and ease back, fling, from a button, vertical drag ignored and tap still opens, reduce motion, RTL), Hero tag and one Hero per tag mid-cross-fade; shell: flight starts at 40 px with 6 px corners and squares off to 10, lands above the open tab, flies back on Back; reduce motion: no flight; swipes change the real queue. **Emulator (Pixel 8, API 37, debug build):** stored mode Studio, theme unset (dark); a restored session of the fictional "Restore Check" test tones (no artwork: Brass, placeholder sleeve). Paused, playing (play tapped), track changed (Next tapped: "Now playing", the artist back after 3 s), swipes (right twice quickly: 3 → 2 → 1 by the 3 s rule; left: 2 → 3; a slow 40 px drag: nothing), track tapped → Now Playing (`/x/home/now-playing`, large sleeve at x 20), Back returns. Light theme set in the app's preferences for the run and the file put back byte-identical: dark status-bar icons on Bone, Ink play button with a Bone glyph, soft shadow. No Flutter exceptions in logcat. The run moved the stored session to track 1 (app data, as any use would). `dart format` exit 0, `flutter analyze` no issues, `flutter test` 1474 passed (emulator closed). Closed |

## 8. After (filled when closing)

**Files created**
- `lib/app/shells/studio/studio_dock.dart`; `lib/app/shells/shared/` (`docked_shell_frame.dart`, `dock_playback.dart`, `shell_tabs.dart`, `README.md`); `lib/design/components/music/dock_parts.dart`
- `test/app/shell/studio/` (`studio_dock_test.dart`, `studio_shell_test.dart`, `screenshots_test.dart`)
- `docs/features/FEAT-002-flutter-app/screenshots/WI-029/`: `B-S31-Dock-{dark,light}.png`, `B-S31-Dock-track-changed-{dark,light}.png` (board renders), `device-android-dock-{paused,playing}-{dark,light}.png`, `device-android-dock-track-changed-dark.png`, `device-android-now-playing-placeholder-dark.png`
- `docs/architecture/history/ARCH-025-2026-12-01.md`

**Files modified**
- `lib/app/shells/studio/studio_shell.dart`, `lib/app/shells/studio/README.md`
- `lib/app/shells/simple/simple_dock.dart`, `simple_shell.dart`, `README.md` (shared parts moved out; owner approval)
- `lib/design/components/music/music.dart` (exports `dock_parts.dart`)
- `lib/app/placeholder_pages.dart` (flight starts from the dock sleeve's corners; owner approval, session 2)
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): `tabStudio`, `tabYou`, `controlPreviousTrack`, `controlNextTrack` (owner approval)
- `test/app/shell/simple/` (imports of the moved `DockTrack` / `trackTitleDuration`; round-start check of Simple's flight)
- This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.23)

**Files deleted:** none.

**Summary:** Studio mode has its dock: the mini-player (sleeve, title, artist, previous, play / pause, next, progress line) above the five-tab bar, in the states playing, paused, track changed and nothing queued, on the playback providers; tabs keep their stacks; swipes for next / previous; the track opens Now Playing with the sleeve's Hero flight. The shells share their frame, playback reading and the dock's surface and play / pause button.

**Acceptance criteria**
- AC1 ✔ — `studio_dock_test.dart` (47): geometry against B-S31-Dock at 390 px (366 × 126 panel; sleeve, circles, line and tabs at the artboard's positions), accent only on the open tab, the button and the line, 48 px targets and labels, each state (playing, paused, morph 220 ms and none with reduce motion, progress, track changed with live region, cross-fade, "Now playing" → artist, nothing queued), tab actions and selected state, swipes (7 cases), Hero, haptics, surface (blur, solid with reduce transparency, 28 px corners), 2 sizes × 2 text scales × 4 states without overflow; `studio_shell_test.dart` (13): status bar per theme, placement (and above a taller navigation bar), nothing queued, queue with play / pause / previous / next, progress, track change for 3 s, five tabs with their stacks and ticks, the flight, reduce motion, swipes on the real queue.
- AC2 ✔ — `B-S31-Dock-{dark,light}.png` against `previews/studio-4-playback.png` (cropped) and `B-S31-Dock.dc.html`: same layout, sizes, copy and colours. Differences, all intentional: the docks are `surface-2` at 78 % over the blur, a shade darker on `bg` than the board's solid `surface-2` (owner decision 2026-11-30); 48 px targets around the 44 px circles (circles where drawn); the board renders 522 px high, not 500 (its three rows overflow the artboard by 22 px, which CSS does not show); the extra track-changed board shows a state the artboard does not draw (owner decision). Device screenshots on the API 37 emulator in both themes.
- iOS criteria and steps (iOS simulator run and screenshots): N/A (ADR-009).

**Verification (final run, 2026-12-01, emulator closed)**
- `dart format --set-exit-if-changed .` → exit 0 (345 files, 0 changed)
- `flutter analyze` → No issues found
- `flutter test` → 1474 passed (1410 before WI-029)
