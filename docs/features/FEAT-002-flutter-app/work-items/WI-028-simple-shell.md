# WI-028 — Simple mode shell: three tabs and the fused dock

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | D |
| Status | Done |
| Depends on | WI-027, WI-025 |
| Prompt | `../prompts/WI-028.prompt.md` |
| Related ADR | ADR-003 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Simple mode has its dock: three tabs fused with the spinning sleeve, progress ring and play/pause in one translucent bar, in every state drawn on the Dock artboard, and tapping the sleeve opens Now Playing with the shared-element transition.

## 2. Scope

**In scope**
- Dock states: playing, paused, nothing playing, track changing (S-31 A)
- Tabs: Home, Search, Library with haptic selection tick
- Sleeve tap → Now Playing route (placeholder until WI-036) with Hero transition (360 ms)
- Translucent bar with blur; solid with reduce transparency

**Out of scope**
- Now Playing content

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/app/shells/simple/** | New / Modify (path corrected 2026-12-01, owner decision in WI-027: the folder exists since WI-013) |
| test/app/shell/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-028/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for each dock state and tab switching (each tab keeps its stack).
- [x] AC2 — The play/pause control is ≥ 44 × 44 and labelled "Play" / "Pause".
- [x] AC3 — Screenshots of the dock states compared with `A-S31-Dock`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-028: Simple mode shell: three tabs and the fused dock`

---

## 6. Before (filled when starting)

Started 2026-12-01. Dependencies WI-027 and WI-025 are `Done`; ADR-003 is `Accepted`; no other WI was `In Progress` (last closed: BUG-004). Android only (ADR-009): every iOS step is N/A.

| File | Current behaviour / structure |
|---|---|
| `lib/app/shells/simple/simple_shell.dart` | `SimpleShell` (WI-027): a placeholder `StatelessWidget` that returns the `StatefulNavigationShell` only: no dock, no tab bar, no status-bar style of its own (screens without their own `AnnotatedRegion` keep light status-bar icons, so the light theme shows white icons on Bone; BACKLOG `Proposed` item of 2026-12-01 from WI-026) |
| `lib/app/shells/simple/README.md` | Lists `simple_shell.dart` as the WI-027 placeholder |
| `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`) | No dock strings (tab labels, Play / Pause, the dock's nav label). Owner exception 2026-12-01, see the log |
| `test/app/shell/**` | Does not exist. Shell routing is covered by `test/app/routes/` (WI-027) and `test/app/router_smoke_test.dart` |
| New in this WI | The dock and its parts in `lib/app/shells/simple/` |
| Docs | This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ snapshot), screenshots in `docs/features/FEAT-002-flutter-app/screenshots/WI-028/` |

Components reused from `lib/design/` (not changed): `OffbeatDisc` (WI-018: sleeve, conic ring, 9 s turn, still with reduce motion), `OffbeatFrostedSurface` (`surface-2` at 78 % over a 24 px blur; solid on `MediaQuery.highContrast`, the reduce-transparency stand-in), `OffbeatFade` (150 px), `OffbeatPressable` (≥ 48 × 48 hit area), `AnimatedAccent`, `ControlColors`, tokens.

Test status at start (2026-12-01, `main` at `97804c1`): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` "No issues found!"; `flutter test` 1326 passed, 0 failed.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Started (session 1 of 3: dock layout). **Owner decisions:** (1) exception to §3's file list (CLAUDE.md §6): `lib/l10n/app_en.arb` (Modify, + generated `app_localizations*.dart`) for the dock's strings; (2) the Simple shell sets the status-bar icons per theme (`AnnotatedRegion<SystemUiOverlayStyle>`: dark icons on Bone, light on Ink), the BACKLOG item of 2026-12-01 from WI-026; (3) standing: Android only (ADR-009), touch targets ≥ 48 × 48 (AC2's 44 read as 48), light primary button = Ink fill with Bone label, accent only where `design-direction.md` §2.2 allows. Path note: the prompt says `lib/app/shell/simple/**`; the WI's corrected path `lib/app/shells/simple/**` is used |
| 2026-12-01 | **Owner decision (session 1):** exception to §3's file list: `test/app/routes/mode_switch_test.dart` (Modify). Its two "switching … while playing" tests (WI-027) timed out in `pumpAndSettle()` because the dock's sleeve now turns for as long as music plays (§6 move 1); they now run with the platform's reduce-motion flag, so the sleeve stands still. What they check is unchanged. **Design choices:** (1) the shell carries the playing track's accent (`AnimatedAccent` on `accentPaletteProvider`, Brass when nothing plays), as every artboard shows the song's colour; Now Playing (root navigator) is outside it (WI-036); (2) dock bottom = max(22 px, the system's bottom inset), the fade grows by the same amount; (3) the open tab drops its label (icon-only pill on the soft accent, the dock's compact tab look, still read by name) when the label does not fit: 360 px wide at text ×2.0 for "Library"; never cut; (4) the play button's 48 px target overhangs its 44 px circle by 2 px into the gap and the end padding, so the circle sits where the artboard draws it; (5) the light-theme shadow is painted outside the bar only (CSS `box-shadow`), not under the 78 % surface. **Comparison (A-S31-Dock, playing):** `screenshots/WI-028/A-S31-Dock-playing-{dark,light}.png` (widget-test render, bundled fonts, sample sleeve `lowtide`, Low Tide accent) against `previews/acoustic-4-playback.png` and `A-S31-Dock.dc.html`: same layout, sizes (358 × 66 dock, 48 pill and tabs, 48 disc, 44 button; positions asserted in `simple_dock_test.dart`), copy and colours. Differences, both intentional: the preview caught the sleeve mid-turn (CSS spin running; ours at rest); the board draws the dock solid `surface-2`, the app 78 % over the blur (owner decision 2026-11-30). No emulator screenshot yet (moved to session 3 with the other states). Session 1/3 done: dock layout (`simple_dock.dart`: tabs, sleeve disc with ring, play / pause, translucent bar solid with reduce transparency, 1 px edge, light shadow) wired into `SimpleShell` (playback providers, `goBranch`, play / pause; sleeve tap pushes `<tab>/now-playing`, provisional until session 3's Hero), status-bar icons per theme (BACKLOG item done for Simple), `app_en.arb` +6 strings; 31 new tests (`test/app/shell/simple/`); `dart format` exit 0, `flutter analyze` no issues, `flutter test` 1357 passed (emulator closed). Unfinished by design: paused / nothing-queued / track-changed states and their morph, haptic tick, tab-stack tests (session 2); Hero 360 ms, emulator screenshots, ARCHITECTURE.md (+ snapshot), CHANGELOG, After (session 3); next: session 2 — Dock states and tabs |
| 2026-12-01 | **Session 2 (dock states and tabs).** `SimpleDock`: paused (the button morphs circle → 14 px rounded square over `motion-standard`, the generator's `border-radius .22s`; glyph cross-fades 120 ms), track changed (`showTrackTitle`: the open tab as a 48 px circle, "Now playing" (`dockNowPlaying`, new string) over the title cut with an ellipsis, a live region; tabs ↔ title cross-fade 220 ms), nothing queued (tabs only, centred, as wide as the tabs need with the longest label open: about 226 px at 390 px as drawn, and the same width whichever tab is open); the open tab's pill grows over 220 ms; haptics: selection tick on a tab change (not on the open tab), light tap on play / pause (§6). Reduce motion: nothing grows or morphs, 120 ms fades. `SimpleShell`: a new track (not a queue starting from nothing) shows its title for 3 s (`trackTitleDuration`: the design says "for a moment" with no duration; my choice). **Fixed while testing:** a zero-length `AnimatedSize` (reduce motion) finished inside its own layout and asserted; with reduce motion the pill now skips `AnimatedSize`. **Tests:** states, morph (mid-way radius at 110 ms; none with reduce motion), title fade, nothing-queued centring and width, pill growth, haptics, every state × 360 × 640 / 430 × 932 × text 1.0 / 2.0 × each open tab with no overflow; shell: the title for 3 s after a real skip, each tab keeps its stack (`/s/search/album/7` survives Library and Home), the open tab → its root, 4 ticks for 4 changes. **Comparison (A-S31-Dock, all four states):** `screenshots/WI-028/A-S31-Dock-{dark,light}.png` replace session 1's playing-only renders (same board, copy and sample data: `lowtide` 38 %, `nightbus` 2 %). Same as the artboard except, all intentional: the sleeves at rest (the preview caught the CSS spin); the dock 78 % over the blur, not solid; the nothing-queued bar centred in its row (the app centres it on screen; the board left-aligns its 226 px box); the board is 524 px high, not 520 (its four rows overflow the artboard by 4 px, which CSS does not show). The screenshot test now renders shadows with their blur (`debugDisableShadows = false`; flutter_test draws them unblurred by default), see BACKLOG `Proposed`. `dart format` exit 0, `flutter analyze` no issues, `flutter test` 1406 passed (emulator closed). Session 2/3 done: dock states, morph, track-changed title, nothing-queued width, tab haptics and per-tab stacks; next: session 3 — sleeve → Now Playing (Hero, 360 ms), emulator screenshots, close-out |
| 2026-12-01 | **Owner decision (session 3):** exception to §3's file list for the Hero: `lib/design/components/music/disc.dart` (+ `test/design/components/music/disc_and_bars_test.dart`): optional `heroTag` on the turning sleeve; `lib/app/routes/shell_routes.dart` (+ `lib/app/routes/README.md`): Now Playing's page gets the 360 ms transition (120 ms fade with reduce motion); `lib/app/placeholder_pages.dart`: a Now Playing placeholder with the large sleeve as the Hero target, around the existing placeholder (WI-036 replaces it) |
| 2026-12-01 | **Session 3 (sleeve → Now Playing, close-out).** `OffbeatDisc.heroTag` (the turning sleeve is the Hero; ring, hole and pressed look stay); `SimpleDock.sleeveHeroTag`, set by the shell to `nowPlayingSleeveTag`; Now Playing's page (`nowPlayingPage`): fades in over 360 ms with the design's curve, 120 ms with reduce motion; `NowPlayingPlaceholderPage`: the current track's 310 px sleeve 20 px from the left under the 44 px top row (S-30), over the existing placeholder (`RoutePlaceholderPage` gained an optional `header`), Hero off with reduce motion; the flight shuttle squares the round sleeve off to 10 px corners as it grows and shows the destination's thumbnail (no decode per frame). Only Now Playing got a `pageBuilder`: the other placeholders keep `builder`. Studio's Now Playing also gets the 360 ms fade (no sleeve flies until WI-029). **Emulator (Pixel 8, API 37):** the stored mode was Studio; set to Simple in the app's preferences for the run (and a light theme for the light shots), then put back as found. A restored session (fictional "Restore Check" test files, no artwork, so Brass and the placeholder disc) gave paused, playing (play tapped in the dock), track changed (media key Next: title shown, tabs back after 3 s) and Now Playing (sleeve tapped: large sleeve at x 20; Back returns). Light theme: dark status-bar icons on Bone, Ink play button with Bone glyph, soft shadow. No Flutter exceptions in logcat. Nothing queued could not be reached on the device (no screen clears the queue yet): covered by the widget tests and the board render. `dart format` exit 0, `flutter analyze` no issues, `flutter test` 1410 passed (emulator closed). Closed |

## 8. After (filled when closing)

Closed 2026-12-01, three sessions. Android only (ADR-009).

**Files created**
- `lib/app/shells/simple/simple_dock.dart` — `SimpleDock` (draws the dock in its four states) and `DockTrack`.
- `test/app/shell/simple/simple_dock_test.dart` (70 tests), `simple_shell_test.dart` (10), `screenshots_test.dart` (2).
- `docs/features/FEAT-002-flutter-app/screenshots/WI-028/`: `A-S31-Dock-{dark,light}.png` (board render), `device-android-dock-{playing,paused}-{dark,light}.png`, `device-android-dock-track-changed-dark.png`, `device-android-now-playing-placeholder-dark.png`.
- `docs/architecture/history/ARCH-024-2026-12-01.md` (v1.21 snapshot).

**Files modified**
- `lib/app/shells/simple/simple_shell.dart` — the placeholder became the shell: accent, status-bar style, fade, dock on the playback providers, track-changed title, tabs (`goBranch`), sleeve → Now Playing. `lib/app/shells/simple/README.md`.
- Owner exceptions (execution log): `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): `dockLabel`, `dockNowPlaying`, `tabHome`, `tabSearch`, `tabLibrary`, `controlPlay`, `controlPause`; `test/app/routes/mode_switch_test.dart` (two tests with reduce motion); `lib/design/components/music/disc.dart` (`heroTag`) + `test/design/components/music/disc_and_bars_test.dart` (2 tests); `lib/app/routes/shell_routes.dart` (`nowPlayingPage`) + `lib/app/routes/README.md`; `lib/app/placeholder_pages.dart` (`header`, `nowPlayingSleeveTag`, `NowPlayingPlaceholderPage`).
- Docs: this file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.22).

**Files deleted:** none.

**Summary.** Simple mode's fused dock: the three tabs, the turning sleeve in its progress ring and play / pause in one translucent bar (solid with reduce transparency), in every state on the Dock artboard (playing, paused with the shape morph, track changed, nothing queued), with the selection tick on tab changes and the light tap on play / pause; each tab keeps its own stack; tapping the sleeve opens Now Playing (a placeholder until WI-036) while the sleeve grows into its large sleeve over 360 ms. The shell carries the song's accent and sets the status-bar icons per theme (owner decision; BACKLOG item done for Simple). Design choices are in the log (sessions 1–3): accent on the shell, dock bottom above taller system bars, label dropped when it does not fit, 3 s for the title, centred nothing-queued width.

**Verification (final run, 2026-12-01, emulator closed)**
- `dart format --set-exit-if-changed .` — exit 0 (337 files, 0 changed).
- `flutter analyze` — "No issues found!"
- `flutter test` — 1410 passed, 0 failed (1326 before; 84 new). WI-016's timing test passed in all runs.

**Acceptance criteria**
- AC1 ✔ — Dock states: `simple_dock_test.dart` "SimpleDock, states" (paused, playing, morph at 110 ms and none with reduce motion, track changed incl. a long title, title → tabs fade, nothing queued centred with one width, pill growth), "playing" geometry per theme, "haptics"; every state × 360 × 640 / 430 × 932 × text 1.0 / 2.0 × each open tab without overflow. Through the app on fakes (`simple_shell_test.dart`): nothing queued, the dock following a real queue (play / pause), the title for 3 s after a skip, **tab switching: `/s/search/album/7` survives Library and Home; the open tab again → `/s/search`; 4 ticks for 4 changes**, the sleeve flight (mid-size at 180 ms, lands 310 px at x 20, flies back on Back; no flight with reduce motion).
- AC2 ✔ — The button's target is 48 × 48 (owner rule: 48, not 44) with the 44 px drawn circle; read "Pause" while playing and "Play" when paused (`play / pause is 48 × 48 and labelled`, the shell test toggling it, device screenshots).
- AC3 ✔ — `A-S31-Dock-{dark,light}.png` (the artboard's board, copy and sample data, bundled fonts, shadows with their blur) and the device screenshots compared with `A-S31-Dock.dc.html` and `previews/acoustic-4-playback.png`. Sizes and positions match (358 × 66 bar, 48 px pill / tabs / disc, 44 px button 8 px inside the end, disc 4 px before it; ~226 px nothing-queued bar). Differences, all intentional: (1) the preview caught the sleeve mid-turn (CSS spin), ours at rest; (2) the board draws the bar solid `surface-2`, the app 78 % over the blur (owner decision 2026-11-30); (3) the nothing-queued bar is centred in its row (centred on screen in the app), the board left-aligns it; (4) the board is 524 px high: its four rows overflow the 520 px artboard by 4 px, which CSS does not show; (5) on the device: fictional test files without artwork, so the placeholder disc and Brass instead of a sleeve and its accent. Not fixed: none.
- iOS steps (simulator run, VoiceOver) — N/A (ADR-009).

**Residual items.** BACKLOG `Proposed`: WI-018's light screenshots may show unblurred shadows (`debugDisableShadows`). The Studio shell sets its status-bar icons in WI-029; its mini-player sleeve can reuse `nowPlayingSleeveTag`. Now Playing (WI-036) replaces `NowPlayingPlaceholderPage` and should keep the sleeve's tag, size and place, and apply the accent itself (root navigator).
