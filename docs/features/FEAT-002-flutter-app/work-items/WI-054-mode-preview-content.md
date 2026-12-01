# WI-054 — First-run mode previews show a filled Home

> **Android only (ADR-009).** No iOS step; `ios/` is not touched.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done |
| Depends on | WI-031 |
| Related | WI-026 (S-06), WI-030, WI-031 (the two Homes) |
| Prompt | `../prompts/WI-054.prompt.md` |
| Related ADR | ADR-001, ADR-009 |
| Created | 2026-12-01 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

On first run, S-06 Choose your mode shows each mode's Home filled with the design's sample content, as the artboard's miniatures do, instead of the empty Home of a library not scanned yet. The real Homes are unchanged, and `lib/features/home` no longer imports the sample sleeves from `lib/app/`.

## 2. Scope

**In scope**
- `ModeHomePreview` renders `SimpleHomeView` / `StudioHomeView` with fixed sample content (the design's sample sleeves and titles, `homePhone(v, DARK, {playing: 'Second Summer'})` in `design/gen/s_core.js`), the artboard's greeting ("Good evening") and each mode's dock playing Second Summer. Nothing in it reads the database, the player or the clock. Still non-interactive and out of semantics.
- Move `SampleSleeve` from `lib/app/first_run/sample_sleeves.dart` to the new folder `lib/design/components/sleeves/` and update every import (Welcome, the gallery, both Homes, tests) and the READMEs.
- Comparison renders in `screenshots/WI-054/` and one look on the emulator on a fresh first run.

**Out of scope**
- The other `lib/features` → `lib/app` imports (routes, dock geometry): owner decision at session start, logged `Proposed`.
- Any change to what the real Homes show.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| `lib/app/first_run/**` | New / Modify / Delete (`sample_sleeves.dart` moves out) |
| `lib/features/home/**` | Modify |
| `lib/design/components/sleeves/` (the new folder for the sample sleeves) | New |
| `lib/app/debug/gallery_page.dart` | Modify (import path only) |
| Their tests under `test/` | New / Modify (import paths; WI-030 / WI-031 expectations unchanged) |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-054/` | New |
| This file, its prompt, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot) | Modify |
| `README.md` of folders code is added to (standing rule) | New / Modify |

## 4. Acceptance criteria

- [x] AC1 — S-06 shows both previews filled, matching the miniatures on the S-06 artboard (comparison renders saved in `screenshots/WI-054/`, every difference listed and intentional), on a fresh install with an empty library.
- [x] AC2 — Real Homes are unchanged: WI-030's and WI-031's tests and screenshots still pass with no expectation changes.
- [x] AC3 — *(narrowed by the owner, 2026-12-01, see §7)* No file under `lib/features/` or `lib/design/` imports from `lib/app/first_run/` (`grep -rnE "^import .*(package:offbeat_music/app/first_run/|(\.\./)+app/first_run/)" lib/features lib/design` is empty). Original wording: no file under `lib/features/` imports from `lib/app/`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no new issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic
- [x] One look on the emulator at S-06 on a fresh first run, app data restored afterwards
- [x] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) since the folder structure changes
- [x] BACKLOG status = Done
- [x] Committed as `WI-054: First-run mode previews show a filled Home`

---

## 6. Before (filled when starting)

- Files and their current behaviour:
  - `lib/app/first_run/choose_mode_page.dart`: `ModeHomePreview` renders `modeHome(mode)` from `lib/app/router.dart`, i.e. the real `SimpleHomePage` / `StudioHomePage` reading the library, the player and the clock, without a dock (the page alone, not the shell). On first run the library is empty, so both previews show the greeting and the S-72 "Nothing here yet" block.
  - `lib/app/first_run/sample_sleeves.dart`: `SampleSleeve` (the design's sample sleeves painted in code). Imported by `welcome_page.dart`, `lib/app/debug/gallery_page.dart` (which re-exports it), `lib/features/home/presentation/{simple,studio}/*_home_page.dart` (the "Liked songs" cover, mix covers) and four screenshot tests.
  - `lib/features/home/presentation/{simple,studio}/*_home_page.dart`: `SimpleHomePage` / `StudioHomePage` read the providers and feed `SimpleHomeView` / `StudioHomeView`, which already take all their content from outside.
  - AC3's original grep on the current tree: 8 hits, all in the two Home pages — `app/first_run/sample_sleeves.dart` (×2), `app/routes/app_routes.dart` (×2), `app/routes/route_table.dart` (×2), `app/shells/simple/simple_dock.dart`, `app/shells/studio/studio_dock.dart`.
- Current S-06 render: `screenshots/WI-054/before-AB-S06-ChooseMode.png` (the app on fakes as on a fresh install, 390 × 844, rendered by the new `test/app/first_run/choose_mode_screenshots_test.dart` before any code change): both previews show only the greeting with Settings (and History in Studio) on an empty Home; no tiles, shelves, list or dock. In the test the Home controller has not emitted yet, so the S-72 block is missing too; on the device (WI-030) Simple's preview shows "Nothing here yet". The debug banner is visible in that render (turned off in the later renders).
- Current test status: `flutter analyze` → No issues found; `flutter test` → 1632 tests, all passed (01:38).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Started. No WI or BUG In Progress; WI-031 Done. Owner decision (prompt): the BACKLOG `Proposed` row about S-06's previews (from WI-030) becomes WI-054, built before WI-032. |
| 2026-12-01 | **Deviation, owner decision.** AC3 as written cannot be met inside the files allowed: moving the sleeves removes 2 of the 8 hits; the other 6 are the Home pages' `app/routes` imports (`AppRoutes`, `ShellScreens`, `ShellTab` to navigate) and the Home views' `SimpleDock` / `StudioDock` geometry (bottom padding), which would need `lib/app/router.dart`, `lib/app/shells/**` and `dock_parts.dart` changed (and likely an ADR). Asked the owner; answer: **narrow AC3** to the sample sleeves (no `lib/features` or `lib/design` → `lib/app/first_run` import); the rest is logged `Proposed` in the BACKLOG. |
| 2026-12-01 | BACKLOG: WI-054 row In Progress, the WI-030 `Proposed` row marked "taken into WI-054", next WI id WI-055; the "Next IDs" ARCH snapshot was stale (ARCH-024 while ARCH-027 existed), corrected to ARCH-028 and then ARCH-029 after this WI's snapshot. Before render and baseline analyze / test taken. |
| 2026-12-01 | **Sleeves moved** (`git mv`) to the new folder `lib/design/components/sleeves/sample_sleeves.dart`; imports updated in `welcome_page.dart`, `gallery_page.dart` (import and re-export path only), both Home pages, and the four screenshot tests that import it (WI-028 / WI-029 shell screenshots, WI-030 / WI-031 Home screenshots: one import line each, nothing else). |
| 2026-12-01 | **Preview content.** New `lib/app/first_run/mode_preview_samples.dart` (`ModePreviewSamples`): the content of `homePhone(v, DARK, {playing: 'Second Summer'})` (`design/gen/s_core.js`) put into the Home's own types: Simple — tiles Low Tide Radio, Liked songs, Monday gently, Night Bus to Nowhere, Kitchen Dancing, Long drive; shelf Monday gently / Rain on the window / Late shift with their sub-lines; list Marine Drive 2 a.m., Velvet Static, Tin Roof Rain. Studio — the four moods, four tiles, three mixes (covers `mix-monday`, `mix-rain`, `mix-late` by position, as WI-031's view does), New for you Velvet Static / Small Hours / Tin Roof Rain, "6 hr 12 min this week · Mostly Mira Solanke", Marine Drive and Velvet Static with lengths from `data.js`. Greeting fixed at "Good evening"; both docks play Second Summer (Brass Monsoon, `summer` sleeve) at 38 %, as `kit.js` draws. `ModeHomePreview` now builds `SimpleHomeView` / `StudioHomeView` with it, the fade (150 / 210 px) and `SimpleDock` / `StudioDock` placed as `DockedShellFrame` places them (not the frame itself: it reads the player's accent and sets the status bar); `modeHome` is no longer used here. Still `IgnorePointer`, `ExcludeFocus`, `ExcludeSemantics`, `TickerMode` off. The pages and views of WI-030 / WI-031 are unchanged except the import line. |
| 2026-12-01 | **Tests.** `choose_mode_test.dart`: the WI-026 test "previews show the real Home of each mode" (it looked for `modeHome`'s widgets) now checks, on the fake fresh install (0 tracks) at a morning hour, that each preview holds its Home layout and dock, "Good evening", the sample titles and no "Nothing here yet"; new test: both previews build in dark and light with no `ProviderScope` at all (so they read no library, player or clock provider). The Studio preview's dock has a "Studio" tab label, so `find.text('Studio')` became ambiguous in five WI-026 tests (choose mode, music access, first-run flow); new `test/app/first_run/support.dart` `answerLabel(name)` finds the label outside the previews, used in their place (finder change only; same taps, same expectations). New `choose_mode_screenshots_test.dart` (5): S-06 on a fresh install, and each preview at full size, dark and light. |
| 2026-12-01 | **Comparison** (AC1). `AB-S06-ChooseMode.png` and `AB-S06-preview-{simple,studio}[-light].png` against the miniatures in `previews/modes-1-question.png` (enlarged 3×; Playwright is not installed, so `preview/render.js` cannot render the artboard) and the generator source: greeting, icons, chips, tile order and sleeves, shelf sleeves and titles, rows, "New for you" with "See all", the docks (Simple: Home pill, Search, Library, turning sleeve in its ring, pause; Studio: Second Summer / Brass Monsoon, previous / pause / next, progress line, five tabs) and the preview frame match. Differences, each intentional: (1) Simple's shelf heading reads "Recently added" (artboard "Made for you") and its list "Recently played" (artboard "Recently added") — the real layout's headings, WI-030 owner decision; (2) Studio's mix cards read "Indie mix", "Folk mix", "Daily mix 1" with lead artists (artboard "Monday, gently" / "Soft, slow starts" …) — the real layout titles generated mixes, WI-031 AC2 difference (1); (3) no "See all" next to "Daily mixes" — WI-031 AC2 difference (3); (4) the tiles "Monday, gently" and "Long drive" and the Simple shelf cards are albums in the sample data (same picture and title as the artboard's playlists) — Home holds albums, WI-030; (5) the glow, wider phone and Android bars on the device as recorded for S-06 in WI-026. Light renders are for reference (S-06 is designed dark only, `mode-question.md` §7.4). |
| 2026-12-01 | **Verification** (emulator closed): `dart format --set-exit-if-changed .` → 0 changed (369 files); `flutter analyze` → No issues found; `flutter test` → 1638 tests, all passed (01:42; +6: 5 screenshot tests, 1 no-provider test). AC2: WI-030 / WI-031 screenshot tests re-run with `WRITE_SCREENSHOTS=true` → the four PNGs in `screenshots/WI-030/`, `WI-031/` are byte-identical (git shows no change); `simple_home_page_test.dart`, `studio_home_page_test.dart` and the shared Home tests unchanged. AC3: the narrowed grep is empty; the original grep shows the 6 logged imports (routes ×4, docks ×2). |
| 2026-12-01 | **Device** (Pixel 8 API 37 emulator, debug build). Backed up `app_flutter`, `databases`, `files`, `shared_prefs` with `adb exec-out run-as com.example.offbeat_music tar cf -` (142 tracks, 15 play events, 1 like, 1 playback session; settings: first run complete, Studio, light; `READ_MEDIA_AUDIO` granted), `pm clear`, launch → Welcome → "Get started" → S-06: both previews filled (`device-android-S06-first-run.png`), no Flutter errors in logcat; the accessibility tree (uiautomator) holds Back, the headline, the line and two answers ("Simple, Play, search …", "Studio, All of Simple …") and nothing from the previews. Restored: `pm clear`, tar pushed back through `run-as`, `pm grant … READ_MEDIA_AUDIO`; the database is byte-identical (SHA-1 `38f355e3…` before and after), same counts and settings; launch opens Studio Home (light) with the test library and the last session paused. Only difference: the permission is now granted by `pm grant`, without the `USER_SET` flag. |

## 8. After (filled when closing)

- Files created: `lib/app/first_run/mode_preview_samples.dart`; `lib/design/components/sleeves/sample_sleeves.dart` (moved, `git mv`); `test/app/first_run/choose_mode_screenshots_test.dart`, `test/app/first_run/support.dart`; `screenshots/WI-054/` (`before-AB-S06-ChooseMode.png`, `AB-S06-ChooseMode.png`, `AB-S06-preview-simple.png`, `-simple-light.png`, `-studio.png`, `-studio-light.png`, `device-android-S06-first-run.png`); `docs/architecture/history/ARCH-028-2026-12-01.md`; this WI and its prompt.
- Files modified: `lib/app/first_run/choose_mode_page.dart` (`ModeHomePreview`), `welcome_page.dart` (import), `README.md`; `lib/app/debug/gallery_page.dart` (import / export path); `lib/features/home/presentation/{simple,studio}/*_home_page.dart` (import line), `lib/features/home/README.md`; `lib/design/README.md`; tests: `choose_mode_test.dart`, `first_run_flow_test.dart`, `music_access_test.dart` (finder), four screenshot tests (import line); `BACKLOG.md`, `CHANGELOG.md`, `ARCHITECTURE.md` (v1.26).
- Files deleted: `lib/app/first_run/sample_sleeves.dart` (moved).
- Summary of change: S-06's previews show each mode's Home filled with the design's sample content and the mode's dock playing Second Summer, through the real `SimpleHomeView` / `StudioHomeView`, reading no provider; the real Homes are unchanged; `SampleSleeve` lives in `lib/design/components/sleeves/`, so nothing in `lib/features/` or `lib/design/` imports `lib/app/first_run/`.
- Verification: format 0 changed; analyze no issues; 1638 tests passed; WI-030 / WI-031 PNGs byte-identical; device check done, data restored (see log).
- Follow-up WIs created: none; one BACKLOG `Proposed` row (the remaining `features/home` → `lib/app` imports: routes and dock geometry).
- iOS: N/A (ADR-009).
