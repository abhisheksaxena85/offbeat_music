# WI-032 — Search, results and no results

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-030 |
| Prompt | `../prompts/WI-032.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Search works in both modes: browse state with recent searches and browse tiles, live results with top result and groups (Studio adds filter chips), lyric matches, and the no-results state with suggestions.

## 2. Scope

**In scope**
- Debounced live search (150 ms)
- Browse tiles = genres in the library
- Studio filter chips (All, Songs, Albums, Artists, Playlists, Lyrics)
- No results: what was searched + suggestions (spelling-tolerant alternatives from FTS prefix matches)
- Hidden per ADR-008: voice button (S-11 Studio)

**Out of scope**
- Voice search

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-032/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests: typing shows results, top result rule, chips filter, lyric match shows the line, clear and recent searches.
- [x] AC2 — Screenshots of all six artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-032: Search, results and no results`

---

## 6. Before (filled when starting)

Started 2026-12-01. No other WI In Progress; dependency WI-030 Done; ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 Accepted (ADR-009: Android only).

**Owner decision at the start (2026-12-01):** the BACKLOG `Proposed` row from WI-054 (`lib/features/home` imports `lib/app/`) is settled before Search adds more such imports. Rule: a feature may import the app's navigation API, `lib/app/routes/**` (`AppRoutes`, `ShellScreens`, `ShellTab`), and nothing else from `lib/app/`. The dock geometry the Home views read moves to `lib/design/components/music/` and the shells read it from there; the rule goes into ARCHITECTURE.md §5 (snapshot first). No ADR (the module list does not change). Approval adds `lib/app/shells/**`, `lib/features/home/**`, `lib/design/components/music/**` and their tests to this WI's files, for this move only; WI-030 / WI-031 screenshots must re-render unchanged.

Files that will change and what they do now:

| File | Now |
|---|---|
| `lib/app/shells/simple/simple_dock.dart`, `lib/app/shells/studio/studio_dock.dart` | Own their geometry constants, incl. `bottomMargin` (22) and Simple's `barHeight` (64), which the Home views read |
| `lib/features/home/presentation/simple/simple_home_page.dart`, `.../studio/studio_home_page.dart` | Import `app/routes/` (navigation) and `app/shells/*/…_dock.dart` (bottom padding from the dock geometry) |
| `lib/design/components/music/dock_parts.dart` | `OffbeatDockMotion`, `OffbeatDockSurface`, `OffbeatPlayPauseButton`; no geometry |
| `lib/features/search/` | `domain/` (WI-023: `LibrarySearch` ranking and top result, `RecentSearches`, search text and lyric lines) and `data/search_providers.dart` (`searchResultsProvider`, `recentSearchesProvider`, `recentSearchListProvider`); no `presentation/`, no README |
| `lib/app/routes/**` | Search tab (`/s/search`, `/x/search`) shows a placeholder page |
| `lib/l10n/app_en.arb` | No Search strings |

Checks at the start (emulator closed, `adb devices` empty): `flutter analyze` → "No issues found!". `flutter test` → first full run: one failure, WI-016's timing test (`accent_engine_test.dart`, "UI isolate stays free (AC4) quantising runs in a background isolate"); per the standing rule logged as `Proposed` in BACKLOG, not retried to pass. A second full run (for the count): `+1638: All tests passed!`.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/4 done: owner decision applied first (feature → `lib/app/routes/**` imports only, ARCHITECTURE §5 v1.27 with snapshot ARCH-029; `OffbeatDockGeometry` in `lib/design/components/music/dock_parts.dart`, read by `SimpleDock` / `StudioDock` and both Home views; WI-028–031 / WI-054 screenshots re-rendered byte-identical; BACKLOG row closed); Search controller in `lib/features/search/presentation/shared/` (`SearchScreenController`: 150 ms debounce, late results dropped, last results kept while the next search waits; recent searches recorded on submit / opened result / tapped recent, remove, clear; `searchBrowseTilesProvider`: the 6 genres with most tracks, each with its newest album; `SearchSuggester`: "Did you mean" from names found by each word's first letter through the FTS index, edit distance with swaps); `lib/features/search/README.md` new. 38 new tests (22 controller, 13 suggestions, 3 dock geometry). Unfinished by design: no screens, routes or strings yet (sessions 2–4); Studio's filter chips not in the controller yet (with Studio's layout). Verification (emulator closed): `dart format --set-exit-if-changed .` 375 files, 0 changed; `flutter analyze` no issues; `flutter test` +1676, all passed (WI-016's timing test failed once in the baseline run, logged `Proposed` in BACKLOG; passed in the two later runs); next: session 2 — Simple layouts |
| 2026-12-01 | **Owner decisions (session 2, recommended options taken):** (1) S-11's field is a button that opens Results (S-12) with the field focused; Results with no words shows the recent searches; No results (S-73) is a state of Results; recent searches open `results?q=` (WI-027's route). (2) In Simple a browse tile opens Results with its genre's songs (most played first), albums (newest first) and artists (`results?genre=`), the genre's name in the field and no top result, since Genre (S-23) is Studio-only and a text search for the name does not find tracks tagged with it; Studio's tiles open S-23 as drawn. (3) `OffbeatListRow` gains `subtitleHighlights` (outside the file list; approved) for the lyric line: text-1 at 600, not the artboard's accent (§2.2 does not allow it there). (4) `test/app/routes/route_table_test.dart` (outside the list; approved) expects Simple's Search pages instead of placeholders. (5) New components in `lib/design/components/music/`: `browse_tile.dart`, `top_result_card.dart` (+ `music.dart` exports), as the prompt asks for missing components |
| 2026-12-01 | Session 2/4 done: Simple's S-11, S-12 and S-73. Wiring once for both modes in `presentation/shared/search_page.dart` (`SearchPage`, `SearchResultsPage`; Results is registered below every tab, so what it opens goes below the tab it is in), shared parts in `search_parts.dart`, layouts in `presentation/simple/`; controller gained `browseGenre`, `show`, `retry`, `playSongs`, `playTop` (song, album, artist; a playlist's card only opens it, since no playlist-tracks query exists before S-21), and opening or playing a result records the search (a browsed genre is not recorded). Routes: `ShellScreens.searchResultsUnder` (`?q=`, `?genre=`), `shell_routes.dart` builds the Search pages in Simple; Studio stays a placeholder until session 3. 27 strings in `app_en.arb`. Result groups in the artboard's order, then the ones it leaves out: Top result, Songs, In the lyrics, Artists, Albums, Playlists. Screenshots `A-S11-Search`, `A-S12-Results`, `A-S73-NoResults` in `screenshots/WI-032/` compared with the contact sheets; differences, all intentional: lyric highlight in text-1 weight 600, not the accent (§2.2); artist rows and cards show the person placeholder (no artist photos in the library); the `Jazz` tile's `halfblue` sample sleeve is not among the app's sample sleeves (plain square, sample data only); chips and buttons keep 48 px targets around the drawn 36 / 44 px shapes. Found and fixed: at text × 2 a "Did you mean" chip wider than the screen overflowed (`OffbeatChip` keeps its label on one line); it now scrolls sideways. 48 new tests (19 Simple screens in the app, 8 controller, 15 components, 3 row highlights, 3 screenshots); existing WI-030/031/054 and component screenshots re-rendered byte-identical. ARCHITECTURE v1.28 (snapshot ARCH-030). Unfinished by design: Studio layouts, filter chips and the Studio routes (session 3); device screenshots and close-out (session 4). Verification (emulator closed): `dart format --set-exit-if-changed .` 384 files, 0 changed; `flutter analyze` no issues; `flutter test` +1724, all passed; next: session 3 — Studio layouts |
| 2026-12-01 | Session 3/4 done: Studio's S-11, S-12 and S-73 (`presentation/studio/`; the shared pages pick the layout by mode; the routes build Search in both modes). B-S11: display-m heading, the voice button left out (ADR-008), tiles open Genre (`genre/<name>`, S-23 placeholder until WI-045). B-S12: filter chips All, Songs, Albums, Artists, Playlists, Lyrics in the shared controller (`SearchFilter`, `setFilter`, `filterResults`: one group, the top result put back at the head of its group; the chip stays while typing and resets on clear or a newly opened search; chips only with results); Studio rows (52 / 40), songs with their length (song rows are now `OffbeatTrackRow`s in both modes). Tests: the Search harness moved to `test/features/search/presentation/search_app.dart` (Simple's test now uses it, same 19 cases); `studio/studio_search_test.dart` (14: AC1 for Studio incl. chips, tile → S-23, song lengths and density, layout at 2 sizes × 2 text scales), 3 controller tests for the filter; `screenshots_test.dart` moved up to `presentation/` and renders all six artboards. Screenshots `B-S11-Search`, `B-S12-Results`, `B-S73-NoResults` compared with `studio-2-main.png` / `studio-7-states.png`: as Simple's differences (lyric highlight in text-1 600, artist placeholder, `halfblue` sleeve, 48 px targets), plus the left-out voice button (intentional, ADR-008); no other visible difference. ARCHITECTURE v1.29 (snapshot ARCH-031). Unfinished by design: device screenshots on the emulator, "After", CHANGELOG, Done and the commit (session 4). Verification (emulator closed): `dart format --set-exit-if-changed .` 388 files, 0 changed; `flutter analyze` no issues; `flutter test` +1744, all passed; next: session 4 — device check and close-out |
| 2026-12-01 | Session 4/4 done: device check on the Pixel_8 emulator (API 37, debug build, the 80 fictional tracks from WI-030, settings set to each mode in the dark theme and put back afterwards: Studio, light). Both modes: S-11 with the library's genres as tiles; the field opens Results focused; "scan album 00" → top result "Scan Album 001", songs (Studio with lengths and the chips; Albums chip → the albums with the top result first); "scna albm" → No results with "Did you mean · scan album", which shows its results; submitting records "scan album" in Recent (kept across the mode switch); a Simple tile (Folk) shows the genre's songs and artists, a row plays (marked in the accent, dock "Now playing"); a Studio tile opens `/x/search/genre/Drone` (S-23 placeholder). Checked and not a bug: tapping "Scan Song 0003" seemed to play 0004, but 0003 lasts 2 s and had ended before the check (0.5 s after the tap it is 0003). No Flutter exception in logcat. Eight device screenshots saved. Emulator closed before the final test run. Close-out: "After", CHANGELOG, BACKLOG Done; commit `WI-032: Search, results and no results` |

## 8. After (filled when closing)

Closed 2026-12-01 (four sessions, see §7).

**Files created**
- `lib/features/search/presentation/shared/search_screen_controller.dart` (+ `.g.dart`), `search_suggestions.dart`, `search_page.dart`, `search_parts.dart`; `lib/features/search/presentation/simple/simple_search_view.dart`, `simple_search_results_view.dart`; `lib/features/search/presentation/studio/studio_search_view.dart`, `studio_search_results_view.dart`; `lib/features/search/README.md`
- `lib/design/components/music/browse_tile.dart`, `top_result_card.dart` (owner approval, session 2)
- `test/features/search/presentation/shared/search_screen_controller_test.dart` (33), `search_suggestions_test.dart` (13); `test/features/search/presentation/search_app.dart` (harness), `simple/simple_search_test.dart` (19), `studio/studio_search_test.dart` (14), `screenshots_test.dart` (6); `test/design/components/music/search_components_test.dart` (15), `dock_geometry_test.dart` (3)
- `docs/features/FEAT-002-flutter-app/screenshots/WI-032/`: `A-S11-Search.png`, `A-S12-Results.png`, `A-S73-NoResults.png`, `B-S11-Search.png`, `B-S12-Results.png`, `B-S73-NoResults.png` (renders); `device-android-search-simple.png`, `device-android-results-simple.png`, `device-android-noresults-simple.png`, `device-android-genre-results-simple.png`, `device-android-search-studio.png`, `device-android-results-studio.png`, `device-android-results-studio-albums.png`, `device-android-noresults-studio.png`
- `docs/architecture/history/ARCH-029-2026-12-01.md`, `ARCH-030-2026-12-01.md`, `ARCH-031-2026-12-01.md`

**Files modified**
- `lib/app/routes/route_table.dart` (`searchResultsUnder`, `?q=` / `?genre=`), `lib/app/routes/shell_routes.dart` (Search tab and Results build Search's pages), `lib/app/routes/README.md`
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): 29 strings
- Owner decision at the start (feature → app imports): `lib/design/components/music/dock_parts.dart` (`OffbeatDockGeometry`), `lib/app/shells/simple/simple_dock.dart`, `lib/app/shells/studio/studio_dock.dart`, their READMEs, `lib/features/home/presentation/simple/simple_home_page.dart`, `lib/features/home/presentation/studio/studio_home_page.dart`, `lib/features/home/README.md`
- Owner approvals in session 2: `lib/design/components/music/list_row.dart` (`OffbeatListRow.subtitleHighlights`), `lib/design/components/music/music.dart` (exports), `test/design/components/music/list_row_test.dart` (+3), `test/app/routes/route_table_test.dart` (Search pages instead of placeholders)
- `lib/features/README.md`; `docs/architecture/ARCHITECTURE.md` (v1.27 → v1.29), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md` (the WI-054 import row closed, a `Proposed` row for WI-016's timing test, Done), this file

**Files deleted:** none.

**Summary.** Search in both modes on one controller and one route set, with two layouts (ADR-001). S-11: heading, the field (a button that opens Results ready to type), "Recent" with Clear and ×, browse tiles = the six genres with most tracks, each with its newest album's sleeve. S-12 at `results` below any tab (`?q=`, `?genre=`): typing searches 150 ms after the last change (late results dropped, the last results kept while the next search waits, unchanged words not searched again); WI-023's ranking and top result; groups Top result, Songs, In the lyrics (the matched words highlighted), Artists, Albums, Playlists; Studio adds the filter chips (one group, the top result back at its head) and song lengths. S-73 is a state of Results: what was searched, "Did you mean" suggestions (names found through the FTS index by each word's first letter, within 1–2 edits incl. swapped letters), and the three tips. A search is recorded when submitted, when a result is opened or played, or when a recent search is tapped. Simple's tiles show the genre's music in Results; Studio's open S-23. Features import nothing from `lib/app/` but its routes (ARCHITECTURE §5).

**Verification**
- `dart format --set-exit-if-changed .`: 388 files, 0 changed. `flutter analyze`: No issues found. `flutter test`: 1744 passed (1638 before; +106), emulator closed.
- Emulator (Pixel_8, API 37): see §7 session 4. No Flutter exception in logcat.
- iOS simulator run and screenshots: N/A (ADR-009).

**Acceptance criteria**
- AC1 ✔ — Simple (`simple_search_test.dart`) and Studio (`studio_search_test.dart`) in the app on fakes with WI-023's seeded library: typing shows results only after the 150 ms debounce; top result rule (an exact song "Glass" beats the album "Glass Elevator"; an artist wins on "mira solanke"); chips filter (Albums with the top album first, Lyrics only lyric matches, All again; the chip kept while typing, reset on clear); the lyric line "Low tide radio, play it slow" with "Low tide" highlighted; clear (empty field, focus kept, recent searches shown); recent searches (newest first, × and Clear, tapping one shows its results and moves it to the top, submit records, typing alone does not). Controller unit tests (debounce on fake timers, late results, genre browse, suggestions) and layout at 360 × 640 and 430 × 932, text × 1 and × 2, in both modes.
- AC2 ✔ — Renders of all six artboards (`screenshots_test.dart`, real layouts on the 390 × 844 phone, dark, sample sleeves, Low Tide accent) compared with `previews/acoustic-2-main.png`, `acoustic-7-states.png`, `studio-2-main.png`, `studio-7-states.png` and the built `.dc.html` values: same structure, copy, sizes, type, radii, surfaces, dock and fade. Differences, all intentional: (1) the lyric highlight is text-1 at weight 600, not the accent (`design-direction.md` §2.2); (2) artist rows and the artist top result show the person placeholder (no artist photos in the library); (3) the sample `halfblue` sleeve on the Jazz tile is not among the app's sample sleeves (plain square; sample data only); (4) chips and buttons keep 48 px targets around the drawn 36 / 44 px shapes (owner rule); (5) B-S11's voice button is left out (ADR-008). Device screenshots of both modes on the emulator with real library data.
- iOS criteria and steps: N/A (ADR-009).

**Left for later (in BACKLOG):** WI-016's timing test robustness (`Proposed`). Search results do not refresh while a scan changes the library (search again); a playlist top result has no play button until S-21 can read a playlist's tracks; a "Did you mean" chip wider than the screen scrolls because `OffbeatChip` never wraps its label.
