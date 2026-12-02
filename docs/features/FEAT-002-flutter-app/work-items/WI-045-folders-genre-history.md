# WI-045 — Folders, genre and history

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-044 |
| Prompt | `../prompts/WI-045.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

Studio can browse by folder, by genre from local tags, and see listening history by day.

## 2. Scope

**In scope**
- Folders: breadcrumb path, subfolders, files, play folder, include/exclude folder
- Genre: header with genre colour, albums, top tracks in the genre
- History: tracks grouped by day, clear history with confirmation
- Hidden per ADR-008: editorial playlists on Genre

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-045/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for navigation, play folder, exclude folder (triggers library update), clear history.
- [x] AC2 — Screenshots of the three artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-045: Folders, genre and history`

---

## 6. Before (filled when starting)

Started 2026-12-02 (session 1 of 3: Folders). No other WI In Progress; dependency WI-044 Done (2026-12-02). Android only (ADR-009): iOS criteria are N/A (ADR-009).

Files that will change and what they do now:
- `lib/app/routes/shell_routes.dart`: `folders` (S-24), `genre/:genre` (S-23) and `history` (S-26) build `RoutePlaceholderPage` (Studio only).
- `lib/features/library/domain/folder_tree.dart`, `data/drift_folder_tree.dart`: `FolderTree` with `roots()` and `contents(path)` (WI-023); no "every track below a folder" query.
- `lib/features/library/data/source/library_scanner.dart`, `scan_providers.dart`: the scanner stores every music item the source lists; the stored `includedFolders` / `excludedFolders` settings (WI-021) are read by nothing but Settings' "Music folders" value.
- `lib/features/settings/presentation/**`: Simple's "Music folders" row is information only (no chevron); Studio's opens the S-24 placeholder; the value counts included folders only.
- Genre (S-23) and History (S-26) files: sessions 2 and 3.
- `lib/l10n/app_en.arb`, `test/features/**`, `test/app/routes/route_table_test.dart` (standing approval: placeholder → real page).

Baseline (2026-12-02, emulator closed): `flutter analyze` → No issues found; `flutter test` → 2648 passed, 0 failed (03:03).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Started (session 1/3). Before recorded (analyze clean, 2648 tests passed). |
| 2026-12-02 | Decision (recommended option taken, owner rule "take the recommended option"): include / exclude applies at **scan time**. `FolderRules` (`library/domain`) is read by `LibraryScanner` at the start of each scan (from the stored `includedFolders` / `excludedFolders`): tracks in an excluded folder are not stored and stored ones are removed; a change (`FolderChoices.setIncluded`) stores the rules, then runs one library scan (waits while another scan runs). Excluded folders stay listed (from the rules) so they can be taken back. Rejected: filtering every query (touches every list, search, history). |
| 2026-12-02 | Decision (recommended option taken): `B-S24-Folders` draws no include / exclude control, so an "Include in library" switch row (kit `OffbeatSwitchRow`) sits under the header; crumbs are plain text as drawn (making them 48 px targets would move the layout), Back / system Back goes up one folder; the screen starts at the volumes ("Folders") when the phone has a card, else inside "Phone"; "Scan this folder again" runs an incremental library scan (MediaStore cannot scan one folder). |
| 2026-12-02 | Found: MediaStore's cheap listing carries no folder, so items in an excluded folder look new to every incremental scan and would be read again (per-file pass) each time. Done inside this WI (scanner, allowed files): the scanner remembers left-out items' dates for the app run, so they are read once per launch. Persisting that across launches logged `Proposed` in BACKLOG (needs a store or a Kotlin listing change). |
| 2026-12-02 | Owner decision 2026-12-02 (option A, BACKLOG row from WI-039) done: Simple's "Music folders" row has a chevron and opens `MusicFoldersSheet` (each storage's top folders + every folder left out, a switch each, same rules and library update as S-24); its value also says "N left out". Row closed. `test/app/routes/route_table_test.dart` updated for S-24 becoming a real page (standing approval). `build_runner` also regenerated an out-of-scope stale doc comment in `lib/features/player/data/playback_settings_providers.g.dart` (WI-043's wording); restored to HEAD, not changed. |
| 2026-12-02 | Verification: `dart format .` clean; `flutter analyze` → No issues found; `flutter test` → 2687 passed, 0 failed (emulator closed). New tests: `folder_rules_test`, `library_scanner_folder_rules_test`, `folder_choices_test`, `drift_folder_tree_tracks_below_test`, `folders_parts_test`, `studio_folders_test` (navigation, Back, play folder, file play / options, exclude → rescan → include, 360 × 640 / 430 × 932 at text × 1 and × 2), `simple_settings_test` (sheet, exclude / include with a rescan). Screenshot `screenshots/WI-045/B-S24-Folders.png` compared with the contact sheet: matches; differences: the "Include in library" row (intentional, above), the toggle's 48 px row. Device run on the emulator and ARCHITECTURE / CHANGELOG are left for the WI's close (session 3). |
| 2026-12-02 | Session 1/3 done: Folders (S-24) built — volumes, crumbs, subfolders, files, Play folder, include / exclude with a library rescan (scanner follows the folder rules), Simple's Music folders sheet (owner option A); next: session 2 — Genre |
| 2026-12-02 | Session 2 (Genre, S-23) started. Decisions (recommended options taken, owner rule "take the recommended option"): (1) a mood (`genre/mood:<mood>`, WI-031) is the library's genres that fit it (`genreFitsMood`, imported from `features/home`, not moved), shown **together** through new `GenreGroup` queries in `CollectionQueries` / `DriftCollectionQueries` (`t.genre IN (…)`; the single-genre queries now call them with one genre, their tests unchanged and green); a mood none fit shows an empty block, an unknown mood or a genre with no songs reads as gone. (2) The editorial "Playlists" chip and shelf are hidden (ADR-008); the chips New / Popular / Artists are filters: none on = the page as drawn (New albums, 5 popular songs), one on = that list alone (albums; 20 popular songs; the artists as round cards, not drawn on the artboard), again = all. (3) "Genre colour" = the glow from the genre's newest album's artwork (accent engine, same per-album key as queue items), cross-fading in `motion-colour` (120 ms with reduce motion); the accent stays the playing track's; with "One fixed colour" (S-61) the page keeps the app's glow. (4) The header line: a mood's sentence (Unwind's from the artboard, the other three written in the same voice) or "N artists, N songs in your library". (5) A popular song plays the 20 popular songs from it, source other. |
| 2026-12-02 | `test/app/routes/route_table_test.dart` updated for S-23 becoming a real page (`GenrePage`; standing approval 2026-12-02). `build_runner` again regenerated the out-of-scope `lib/features/player/data/playback_settings_providers.g.dart`; restored to HEAD, not changed. `app_en.arb` re-serialised once by a script by mistake (whole-file reformat); rebuilt from HEAD's text so the diff is insertions only. |
| 2026-12-02 | Verification (session 2): `dart format --set-exit-if-changed .` → 0 changed; `flutter analyze` → No issues found; `flutter test` → 2708 passed, 0 failed (emulator closed). New tests: `drift_collection_queries_test` (genre group: equality, popular, new albums, artists, empty group), `studio_genre_test` (15: browse tile → genre, Home's Unwind chip → `mood:unwind` with Folk + Jazz, chips, popular song plays, album / artist cards open below the tab, gone genre, empty mood, unknown mood, route parsing, glow theme dark / light, "Rain on the window" kept whole on a 132 px card (BUG-001; `OffbeatFitText`), 360 × 640 / 430 × 932 at text × 1 and × 2), `genre_screenshots_test`. Screenshot `screenshots/WI-045/B-S23-Genre.png` compared with the contact sheet (`studio-3-collections.png`): matches; differences: no "Playlists" chip or shelf (intentional, ADR-008), no chip on by default (intentional: the drawn "Playlists" chip is gone), chips' 48 px targets (owner rule), "Borrowed Sunlight" shows the placeholder sleeve (intentional: the app's sample sleeves have no `sunlight`; test data only). |
| 2026-12-02 | Session 2/3 done: Genre (S-23) built — genre and mood (`mood:<mood>`, WI-031's table, genres together; BACKLOG row of 2026-12-01 closed), header with the genre's colour (glow), New albums, Popular songs, Artists chip, editorial playlists hidden (ADR-008), opened from Studio Search's tiles and Home's moods; next: session 3 — History and close |
| 2026-12-02 | Session 3 (History, S-26, and close) started; owner instruction 2026-12-02: run session 3 straight after session 2 without asking, taking the recommended option at each decision. |
| 2026-12-02 | Decisions (recommended options taken): History lists the newest **500** plays (`historyLimit`), one row per play (a song played twice is listed twice), from a new library listing `playHistory` (plays of songs gone from the library are left out); day headings Today / Yesterday / the weekday within the week / the date; times "9:42 pm" as Settings' last scan; a row plays History from that play (source other); only the playing song's newest play is in the accent. "Clear" asks on a sheet ("Clear history?", what it removes, "Clear history" primary, "Cancel"), then `PlayEventRepository.clear()` removes every play (counts, Recently played, mixes and stats start again) and reads "History cleared" out; Clear is off with nothing to clear. No glow (the artboard has none). |
| 2026-12-02 | `test/app/routes/route_table_test.dart` updated for S-26 becoming a real page (`HistoryPage`; standing approval). `test/features/player/data/play_history_recorder_test.dart`'s fake repository gained `clear()` (interface change). `build_runner` regenerated the out-of-scope `playback_settings_providers.g.dart` once more; restored to HEAD. |
| 2026-12-02 | Device run, Android emulator (Pixel_8, API 37; the dev emulator's stored state: Studio, light theme; its play data kept: Clear was opened and cancelled): History (`screenshots/WI-045/device-S26-History.png`, its Clear sheet `device-S26-History-clear.png`), Genre from Search's Bossa tile and its Artists chip (`device-S23-Genre.png`, `device-S23-Genre-artists.png`), the Unwind mood from Home (`device-S23-Mood.png`): all as designed, the glow tinted by each genre's album; `logcat -s flutter` showed no exception or overflow. Emulator closed before `flutter test`. |
| 2026-12-02 | Session 3/3 done: History (S-26) built and WI-045 closed (verification and After below). |

## 8. After (filled when closing)

Closed 2026-12-02 (three sessions, one commit).

**Files created**
- `lib/features/library/domain/folder_rules.dart`; `lib/features/library/data/source/folder_choices.dart` (+ `.g.dart`)
- `lib/features/library/presentation/shared/folders_page.dart`, `folders_parts.dart`, `genre_controller.dart` (+ `.g.dart`), `genre_page.dart`; `lib/features/library/presentation/studio/studio_folders_view.dart`, `studio_genre_view.dart`
- `lib/features/history/presentation/shared/history_controller.dart` (+ `.g.dart`), `history_page.dart`; `lib/features/history/presentation/studio/history_view.dart`
- `lib/features/settings/presentation/shared/music_folders_sheet.dart`
- Tests: `test/features/library/domain/folder_rules_test.dart`, `data/source/folder_choices_test.dart`, `data/source/library_scanner_folder_rules_test.dart`, `data/drift_folder_tree_tracks_below_test.dart`, `presentation/shared/folders_parts_test.dart`, `presentation/studio/studio_folders_test.dart`, `presentation/studio/studio_genre_test.dart`, `presentation/folders_screenshots_test.dart`, `presentation/genre_screenshots_test.dart`; `test/features/history/presentation/history_test.dart`, `history_screenshots_test.dart`
- Screenshots: `docs/features/FEAT-002-flutter-app/screenshots/WI-045/B-S23-Genre.png`, `B-S24-Folders.png`, `B-S26-History.png`, `device-S23-Genre.png`, `device-S23-Genre-artists.png`, `device-S23-Mood.png`, `device-S26-History.png`, `device-S26-History-clear.png`
- `docs/architecture/history/ARCH-052-2026-12-02.md`

**Files modified**
- Library: `domain/folder_tree.dart` (`tracksBelow`), `domain/genre.dart` (`GenreGroup`), `domain/collection_queries.dart` (genre-group queries), `domain/library_listings.dart` (`playHistory`, `PlayedTrack`); `data/drift_folder_tree.dart`, `data/drift_collection_queries.dart`, `data/drift_library_listings.dart`, `data/library_providers.dart` (+ `.g.dart`); `data/source/library_scanner.dart`, `data/source/scan_providers.dart` (+ `.g.dart`); `README.md`
- History: `domain/play_event_repository.dart` (`clear`), `data/drift_play_event_repository.dart`; `README.md`
- Settings: `presentation/shared/settings_controller.dart`, `settings_page.dart`, `settings_parts.dart`, `presentation/simple/simple_settings_view.dart`; `README.md`
- `lib/app/routes/shell_routes.dart` (folders, genre/:genre, history → real pages)
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): 50 strings
- Tests: `test/app/routes/route_table_test.dart`, `test/features/library/data/drift_collection_queries_test.dart`, `drift_library_listings_test.dart`, `test/features/history/data/drift_play_event_repository_test.dart`, `test/features/player/data/play_history_recorder_test.dart`, `test/features/library/presentation/library_app.dart`, `test/features/settings/presentation/settings_app.dart`, `settings_controller_test.dart`, `simple_settings_test.dart`
- Docs: this file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.50)

**Files deleted:** none.

**Summary:** Studio browses by folder (S-24, with include / exclude applied by the scanner and Simple's Music folders sheet), by genre and mood from local tags (S-23; moods = the genres that fit them; editorial playlists hidden, ADR-008) and sees its listening history by day with a confirmed Clear (S-26). No package added.

**Verification (2026-12-02, emulator closed for tests)**
- `dart format --set-exit-if-changed .` → 637 files, 0 changed
- `flutter analyze` → No issues found
- `flutter test` → 2726 passed, 0 failed (03:12); baseline 2648, 78 new
- Android emulator run: see the execution log (session 3 device run); iOS: N/A (ADR-009)

**Acceptance criteria**
- AC1 ✔ — navigation: `studio_folders_test` (down, crumbs, Back up a folder), `studio_genre_test` (Search tile → genre, Home mood → `mood:unwind`, cards → Album / Artist), `history_test` (Home and You → History); play folder: `studio_folders_test`; exclude folder triggers a library update: `studio_folders_test` (exclude → rescan → tracks gone → include), `folder_choices_test`, `library_scanner_folder_rules_test`, `simple_settings_test`; clear history: `history_test` (Cancel keeps 19 plays; "Clear history" leaves 0 and the empty block), `drift_play_event_repository_test`.
- AC2 ✔ — `B-S24-Folders.png`, `B-S23-Genre.png`, `B-S26-History.png` compared with `previews/studio-3-collections.png`. Differences: S-24: the "Include in library" row (intentional: the artboard draws no include / exclude control), 48 px targets (owner rule). S-23: no "Playlists" chip or shelf (intentional, ADR-008), no chip on by default (intentional: the drawn selected chip was Playlists), 48 px chip targets (owner rule), Borrowed Sunlight's placeholder sleeve (intentional: test sample set). S-26: Half Past Blue and Loose Change show the placeholder sleeve (intentional: test sample set). Otherwise matching.
- iOS criteria and steps: N/A (ADR-009).
