# WI-040 — Studio tab and You tab

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-039 |
| Prompt | `../prompts/WI-040.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

The two Studio-only tabs work: the Studio hub with live previews of the sound tools, and You with the week summary, top artists and links.

## 2. Scope

**In scope**
- Studio: equalizer preview (or the iPhone unavailable state), crossfade, sleep timer, output, speed, car mode tiles, each opening its screen (placeholders until their WIs)
- You: week summary (minutes, tracks), top artists, links to Listening stats, Appearance, Settings
- Hidden per ADR-008: visualizer tile, account link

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-040/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for each tile and link; the iOS variant hides the EQ preview (platform override in test). (iOS variant: N/A, ADR-009)
- [x] AC2 — Screenshots of both artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-040: Studio tab and You tab`

---

## 6. Before (filled when starting)

Started 2026-12-02 (session 1 of 2). No other WI In Progress; WI-039 Done (2026-12-02, `53b01b4`); ADR-001, 002, 003, 006, 007, 008 Accepted (ADR-009: Android only).

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/app/routes/shell_routes.dart` | The Studio tab (`/x/studio`) and the You tab (`/x/you`) show `RoutePlaceholderPage` ("S-14 Studio", "S-15 You") |
| `lib/features/library/presentation/shared/library_controller.dart` (+ `.g.dart`), `library_page.dart`; `lib/features/library/domain/library_sort.dart` | Carried over from WI-039 (BACKLOG row of 2026-12-01, WI-033): `LibraryController` keeps one `LibraryChoices` (list, order per list, layout) for both modes while the app runs (keep-alive); not stored, so a relaunch opens on Playlists, most recent first, as a list. `LibraryLayout` lives in the controller file |
| `lib/features/settings/domain/settings_repository.dart`, `data/shared_preferences_settings_repository.dart` | The settings store (WI-021) has no Library keys |
| `lib/features/player/presentation/**` | No Studio tab code |
| `lib/l10n/app_en.arb` | No Studio tab strings |
| You tab files | Session 2 |

**Checks before the change** (HEAD `53b01b4`, a clean worktree so the edits of this session could not mix in): `flutter analyze` — No issues found. `flutter test` — 2357 passed, 1 failed: only the known load-sensitive search benchmark (BUG-007, "AC3: search over 10 000 tracks returns in under 50 ms", 120 ms for "s"; another test run was going at the same time).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Session 1: Library choices kept across restarts (carried over from WI-039, owner decision 2026-12-01; approval covers `lib/features/library/**`, `lib/features/settings/**` and their tests). "Per mode" read as: each mode keeps its own list, order per list and layout (Simple still shows the default order as a list, as drawn). Store: `libraryListIn` / `librarySortsIn` / `libraryLayoutIn(mode)` and setters, keys `settings.libraryList.<mode>`, `settings.librarySorts.<mode>` (JSON `{"albums":"artist"}`), `settings.libraryLayout.<mode>`; an unreadable value or an order the list does not offer reads as the default. `LibraryLayout` moved to `library/domain/library_sort.dart` (re-exported by the controller). `LibraryController` state is per mode (`choicesIn(mode)`); `showList`, `sortBy`, `setLayout`, `toggleLayout` take the mode, show the change at once and store it in the background (a refused write is logged; the choice holds while the app runs). Behaviour change: the chosen list is no longer shared by both modes (the owner's "per mode"). Tests: `test/features/settings/data/library_choices_test.dart` (8), restart and refused-write tests in `library_controller_test.dart`. Emulator (API 37): Studio Library → Albums, A to Z, grid; force-stop and relaunch → opened on Albums, A to Z, grid (`screenshots/WI-040/B-S13-Library-restart-emulator.png`); the dev emulator's library keys removed afterwards. |
| 2026-12-02 | Session 1: `B-S14-Studio` built: `StudioHubPage` (`features/player/presentation/shared/studio_hub_page.dart`) and `StudioHubView` (`presentation/studio/studio_hub_view.dart`: `StudioHubEqCard`, `StudioHubEqBands`, `StudioHubTile`); Equalizer → S-50, Crossfade and Speed → S-51, Sleep timer → S-36 sheet, Output → S-37, Car mode → S-40 (placeholders except S-36); Visualizer hidden (ADR-008). Live values: crossfade ("6 seconds" / Off), sleep timer (Off / time left / Track end), speed (Normal / "1.25×"), output (Now Playing's chip words, `currentAudioOutputProvider`). Equalizer: no route's EQ can be changed before WI-041 and which route applies is WI-041's, so the card shows `EqSettings.initial` (Off, flat); logged `Proposed` for WI-041. EQ bands drawn in `text-2`, not the accent (§2.2). `B-S14-Studio.png` rendered and compared with the contact sheet; the emulator shows the same (`B-S14-Studio-emulator.png`). |
| 2026-12-02 | Owner instruction (2026-12-02): recommended option taken — `test/app/routes/route_table_test.dart` (outside the file list) now expects `StudioHubPage` at `/x/studio` (as WI-033 / WI-039 did for their screens). Options: (A, taken) update the test; (B) stop and ask. Also `test/features/library/presentation/screenshot_support.dart`: `ArtboardPhone` / `captureArtboard` take an optional dock `tab` (inside `test/features/**`). |
| 2026-12-02 | Session 1 checks (emulator closed): `dart format --set-exit-if-changed .` exit 0 (546 files, 0 changed); `flutter analyze` No issues found; `flutter test` 2385 passed, 3 failed — only the known load-sensitive ones: WI-016's "UI isolate stays free (AC4)" ×2 (`test/design/accent/accent_engine_test.dart`) and the search benchmark (BUG-007). Alone: the search benchmark passed (1/1); `accent_engine_test.dart` failed 1 of 16 on its first run alone, with macOS's `ANECompilerService` at ~100 % CPU, and passed 16/16 on the next run. Nothing in this session touches either. New: `studio_hub_test.dart` 19 tests, `studio_hub_screenshots_test.dart` 1, `library_choices_test.dart` 8, two new controller tests. |
| 2026-12-02 | Session 1/2 done: Library choices (list, order per list, grid / list) stored per mode in the settings store and restored after a restart (fake-store tests + emulator check; BACKLOG row closed); `B-S14-Studio` Studio tab built (equalizer preview, Crossfade, Sleep timer, Output, Speed, Car mode → their screens; Visualizer hidden), tested and compared (`screenshots/WI-040/B-S14-Studio.png`, `-emulator.png`); unfinished by design: the equalizer card shows Off / flat until WI-041 (logged), CHANGELOG / ARCHITECTURE / After at close; next: session 2 — You tab and close |
| 2026-12-02 | Session 2: `B-S15-You` built in `lib/features/history/presentation/` (new; README added): `YouPage`, `YouView` (`YouWeekCard`, `YouDayBars`), `youWeekProvider` (`YouWeek`). Data: `LibraryListings.listeningPerDay(from, days:)` + `listeningPerDayProvider` (time listened per local calendar day; 5 tests). Bars in the accent palette's data tone (§2.5), as drawn. Links: week card and Listening stats → S-62, History → S-26, Appearance → S-61 (value: the theme), Settings → S-60. Sign in hidden (ADR-008). `route_table_test.dart` also expects `YouPage` at `/x/you` (same recommended option as session 1). |
| 2026-12-02 | Owner instruction (2026-12-02): recommended option taken — the WI scope lists "week summary (minutes, tracks), top artists", but `B-S15-You` (the exact spec) draws only the week's time and day bars. Options: (A, taken) follow the artboard; top artists and track counts belong to Listening stats (S-62, WI-048), one tap away; (B) add a "Top artists" section and a track count that no artboard draws. |
| 2026-12-02 | Session 2 checks (emulator closed): `dart format --set-exit-if-changed .` exit 0 (552 files); `flutter analyze` No issues found; `flutter test` 2409 passed, 2 failed — only the known load-sensitive ones (WI-016 "UI isolate stays free": quantising, and the search benchmark, BUG-007); alone: `accent_engine_test.dart` 16/16, `search_benchmark_test.dart` 1/1. Emulator (API 37): You tab with this week's real plays in the data tone of the fixed Coral accent (`B-S15-You-emulator.png`); taps on History and the week card raised no exception. |

## 8. After (filled when closing)

Closed 2026-12-02 (two sessions). Android only (ADR-009): every iOS step N/A.

**Files created**
- `lib/features/player/presentation/shared/studio_hub_page.dart`, `lib/features/player/presentation/studio/studio_hub_view.dart`
- `lib/features/history/presentation/shared/you_controller.dart` (+ `.g.dart`), `you_page.dart`, `lib/features/history/presentation/studio/you_view.dart`, `lib/features/history/README.md`
- Tests: `test/features/player/presentation/studio/studio_hub_test.dart` (19), `test/features/player/presentation/studio_hub_screenshots_test.dart` (1), `test/features/history/presentation/you_test.dart` (17), `test/features/history/presentation/you_screenshots_test.dart` (1), `test/features/settings/data/library_choices_test.dart` (8)
- Screenshots: `docs/features/FEAT-002-flutter-app/screenshots/WI-040/B-S14-Studio.png`, `B-S15-You.png`, `B-S14-Studio-emulator.png`, `B-S15-You-emulator.png`, `B-S13-Library-restart-emulator.png`
- `docs/architecture/history/ARCH-047-2026-12-02.md`

**Files modified**
- `lib/app/routes/shell_routes.dart` (Studio → `StudioHubPage`, You → `YouPage`)
- `lib/features/library/domain/library_listings.dart`, `data/drift_library_listings.dart`, `data/library_providers.dart` (+ `.g.dart`): `listeningPerDay`
- `lib/features/library/domain/library_sort.dart` (`LibraryLayout`), `presentation/shared/library_controller.dart` (+ `.g.dart`), `library_page.dart`: choices per mode, stored
- `lib/features/settings/domain/settings_repository.dart`, `data/shared_preferences_settings_repository.dart`: Library keys
- `lib/l10n/app_en.arb` (+ generated): 23 strings
- READMEs: `lib/features/README.md`, `library/README.md`, `settings/README.md`, `player/README.md`
- Tests: `library_controller_test.dart`, `library_app.dart`, `screenshot_support.dart` (dock `tab`), `studio_library_test.dart` (unused import), `drift_library_listings_test.dart` (+5); outside the list by owner instruction (recommended option): `test/app/routes/route_table_test.dart`
- Docs: this file, BACKLOG, CHANGELOG, ARCHITECTURE.md v1.45

**Files deleted:** none.

**Summary:** the Studio tab (equalizer preview and five tool tiles with live values, each opening its screen) and the You tab (this week's time and day bars, four links) replace their placeholders; the Library keeps each mode's list, orders and layout across restarts.

**Verification:** `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2409 passed, 2 failed only in the known load-sensitive tests, both green alone (session 2 checks above). 53 new tests.

**Acceptance criteria evidence**
- AC1: `studio_hub_test.dart` — the card and each tile open their screen (Equalizer, Crossfade, Sleep timer, Output, Speed, Car mode), live values, one link per card with its value read out, layouts at 360 × 640 / 430 × 932 × text 1.0 / 2.0; `you_test.dart` — week card and every row open their screen, the theme value, live plays, layouts. The iOS variant (EQ preview hidden): N/A (ADR-009).
- AC2: `B-S14-Studio.png` and `B-S15-You.png` rendered (artboard sample values) and compared with `previews/studio-2-main.png` and the `.dc.html` values; device screenshots on the API 37 emulator. Differences:
  - B-S14: Visualizer tile hidden — intentional (ADR-008); equalizer bands in `text-2`, not the accent — intentional (§2.2 does not list them); in the app the card reads "Off" with a flat curve — intentional (no route's EQ can be set before WI-041; logged); Car mode's body wraps to two lines as on the artboard.
  - B-S15: "Sign in" hidden — intentional (ADR-008); no top artists or track count — intentional (owner instruction, recommended option: as drawn); bars in the playing music's data tone (Low Tide `#C98D4B` in the render, as drawn).
