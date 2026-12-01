# WI-031 — Home: Studio, with locally generated mixes

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-029, WI-030 |
| Prompt | `../prompts/WI-031.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Studio Home adds mood chips, daily mixes, new releases and the stats teaser, all generated from the local library (FEAT-002 A6).

## 2. Scope

**In scope**
- Mix generator: up to 6 mixes from genres and play counts, 25 tracks each, stable for a day
- Mood chips mapped to genre groups (the mapping table is written in the WI)
- "New releases" = recently added albums
- Stats teaser from history (minutes this week)

**Out of scope**
- Listening stats screen (WI-048)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-031/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Mix generator unit tests: deterministic for a given day and library, no duplicates, respects minimum library size (fewer than 30 tracks → mixes section hidden).
- [x] AC2 — Widget tests for each section; screenshots compared with `B-S10-Home` and `B-S76a-LightHome`.
- [x] AC3 — Long playlist titles are never cut by less than a character: text either fits or ellipsises at a word boundary-safe width (regression for BUG-001 found on the canvas).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-031: Home: Studio, with locally generated mixes`

---

## 6. Before (filled when starting)

Started 2026-12-01. No other WI In Progress; WI-029 and WI-030 (dependencies) Done; ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 Accepted. Android only (ADR-009): iOS criteria and steps N/A (ADR-009). Owner instruction for this WI (2026-12-01): run sessions 1–3 back to back and take the recommended option wherever the owner's input would be needed (recorded below as "recommended, taken").

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/features/library/domain/library_listings.dart` | `LibraryListings` (WI-023, WI-030): Library and Home lists; nothing lists every track with its play count up to a given time |
| `lib/features/library/data/drift_library_listings.dart` | `DriftLibraryListings`, the drift implementation of the above |
| `lib/features/library/data/library_providers.dart` (+ `.g.dart`) | Service and list providers; Home's four lists (WI-030) |
| `lib/features/home/presentation/shared/**` | Shared Home controller (WI-030): greeting, "Jump back in", "Recently added" albums, "Recently played" tracks; no mixes, moods, new releases or stats |
| `lib/features/home/README.md` | Describes the shared controller and Simple's layout; Studio's "comes with WI-031" |
| `lib/app/router.dart` (`modeHome`) | Studio's Home tab is a `RoutePlaceholderPage` until WI-031 (outside the file list: session 2) |
| `lib/l10n/app_en.arb` (+ generated) | Simple Home's 7 strings (WI-030); none for Studio Home |
| `test/features/library/data/drift_library_listings_test.dart` | Listing tests on the seeded library (WI-023, WI-030) |
| New: `lib/features/home/presentation/shared/daily_mixes.dart`, `home_moods.dart`, `lib/features/home/presentation/studio/**`, `test/features/home/**`, `docs/features/FEAT-002-flutter-app/screenshots/WI-031/*.png` | — |

**Current results**

- `flutter analyze`: No issues found (11.2 s).
- `flutter test`: 1541 tests, all passed (emulator closed).

## 7. Execution log

### Mood chips → genre groups (S-10, `B-S10-Home`)

"For you" is Home itself (selected). Each mood opens S-23 Genre and mood (`genre/:genre`) with the library's genres that fit it. A genre fits a mood when one of the mood's words appears in its tag as whole words, after folding case and Latin accents, reading "&" as "and" and every other mark as a word break ("Hip-Hop" → "hip hop", "R&B" → "r and b"). A genre may fit several moods ("Indie Rock": Energy and Commute) or none ("Polka"). Code: `HomeMood.genreWords` in `lib/features/home/presentation/shared/home_moods.dart`; tests: `test/features/home/presentation/shared/home_moods_test.dart`.

| Chip | Genre words |
|---|---|
| Focus | ambient, classical, modern classical, instrumental, piano, lo fi, lofi, post rock, soundtrack, score, minimal, new age, chillhop |
| Energy | rock, metal, punk, hardcore, electronic, electronica, edm, dance, house, techno, trance, drum and bass, dnb, dubstep, hip hop, hiphop, rap, trap, grime, funk, disco, workout |
| Unwind | acoustic, folk, singer songwriter, chill, chillout, downtempo, soul, r and b, rnb, blues, jazz, bossa nova, reggae, lounge, easy listening |
| Commute | indie, alternative, pop, synthpop, britpop, kpop, k pop, j pop, new wave, hip hop, hiphop, r and b, rnb, latin, reggaeton, afrobeat, afrobeats, world, country |

### Daily mixes (rules, `daily_mixes.dart`)

Fewer than 30 tracks → no mixes, the section is hidden. Genre mixes first: a genre (case and accents folded, named as most of its tracks spell it) with at least 10 tracks can have a mix; most played genres first, then larger, then A to Z; up to 6. Then "Daily mix n" from the tracks in no mix yet, while there are at least 25 of them and fewer than 6 mixes (an untagged library still gets mixes; 30 tracks always give at least one). Every mix has exactly 25 different tracks; a genre under 25 tracks is topped up, first from tracks outside every genre mix and not used yet. Tracks are drawn by weighted random sampling (weight 1 + √plays) with tracks in no earlier mix preferred, then put in a drawn order; the "random" numbers are a hash (FNV-1a + MurmurHash3 finaliser, 32-bit, exact on every platform) of the date, the mix id and the track id, so the same day and library always give the same mixes in any input order. Plays count only up to the start of the day (`LibraryListings.trackPlays(before:)`), so listening during the day does not change them.

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/3 done: mix generator and mood chips. **Library query** (`LibraryListings` / `DriftLibraryListings`, provider in `library_providers.dart`): `trackPlays(before:)` → `TrackPlays` (every track with its tag override and its plays before the cutoff, by id; watched). **New** `lib/features/home/presentation/shared/daily_mixes.dart` (`MixRules` 6 / 25 / 30 / 10 / 3, `DailyMix` (id `genre:<folded>` or `library:<n>`, `GenreMixKind` / `LibraryMixKind`, 25 tracks in play order, lead artists, duration), `dailyMixes(library, day)`; rules above) and `home_moods.dart` (`HomeMood` focus / energy / unwind / commute with the table above, `moodWordsOf`, `genreFitsMood`, `moodsOfGenre`, `genresForMood`). Placed in `presentation/shared/` beside WI-030's `home_content.dart` (pure Dart; Home has no `domain/`, and the file list allows only changes there). **Tests:** `daily_mixes_test.dart` 23 (AC1: none under 30 tracks and at least one from 30, a repeated track counted once; every mix 25 different known tracks across 10 sizes × 5 library shapes; mixes disjoint when the library has room; same mixes for the same day at any time and in any input order, different the next day; values pinned and checked against a separate Python version of the hash; genre grouping, naming, ranking, cap, top-up order; genre mixes before library mixes; favourites drawn on most days, unplayed tracks still drawn; lead artists; duration), `home_moods_test.dart` 7, 4 listing tests (`drift_library_listings_test.dart`: counts, cutoff, override, watched). Mutation checks: top-up without excluding picked tracks fails 1 test (duplicates); a 25-track floor in place of 30 fails 1. `dart format` 0 changed; `flutter analyze` no issues; `flutter test` 1575 passed (+34; emulator closed). Not done by design: the Studio layout, its strings and the controller wiring (session 2); screenshots, ARCHITECTURE.md, CHANGELOG (session 3). Next: session 2 — Studio Home layout |
| 2026-12-01 | Session 2/3 done: Studio Home layout. **Built:** `lib/features/home/presentation/studio/studio_home_page.dart` (`StudioHomePage` connects the greeting, the Home controller, the Studio sections, the artwork files, the playing track and the routes; `StudioHomeView` is the `B-S10-Home` layout: display-m greeting with History and Settings icon buttons (header padding 20 / 2 / 10 / 0 so the 44 px circles and the chips' 36 px pills sit where the artboard draws them inside their 48 px targets), chip row "For you" (selected) + the moods the library's genres fit, four `HomeTileGrid` tiles, "Daily mixes" shelf of 132 px cards ("Jazz mix" / "Daily mix 1", lead artists "A, B and more", covers = the design's generated mix sleeves by shelf position), "New for you" shelf (recently added albums with artist, "See all" → Library tab), stats teaser ("6 hr 12 min this week", "Mostly … See your listening stats" / "See your listening stats"; whole card one link to S-62), "Recently played" (Studio rows, length + more, "History" link), bottom padding as the artboard's 172 px; S-72 block for an empty library; error block). `presentation/shared/home_sections_controller.dart`: `homeDayProvider` (re-evaluates at midnight), `homeDailyMixesProvider`, `homeMoodsProvider`, `homeWeekListeningProvider`, `startOfDay` / `startOfWeek` (Monday). `presentation/shared/home_tiles.dart`: `HomeTileGrid` + `HomeArtworkOf` moved out of Simple's page (Simple now uses it; no behaviour change). Library: `LibraryListings.listeningSince(since)` → `ListeningSummary` (listened time of every counted play since; top artist by listened time among tracks still in the library, tag override applied) + provider. Routes: `ShellScreens.dailyMixPlaylistId` (`mix:<id>`), `ShellScreens.moodGenreId` (`mood:<mood>`). 24 strings in `app_en.arb`. **AC3 (BUG-001):** measured with the bundled font, "Rain on the window" is 132.50 px in card type, so Flutter cut it on a 132 px card as the canvas did; new `lib/design/components/controls/fit_text.dart` (`OffbeatFitText`: one line that narrows along the font's `wdth` axis by at most 3 %, the widest width that fits, before it ellipsises; a style without `wdth` is never narrowed), used by `OffbeatCard` for one-line titles. **Recommended, taken** (owner instruction: take the recommended option): (1) `lib/app/router.dart` `modeHome(studio)` → `StudioHomePage`, outside the file list, as WI-030 did for Simple; (2) **exceptions to the file list** that follow from it: `test/app/router_smoke_test.dart`, `test/app/routes/route_table_test.dart`, `test/app/first_run/first_run_flow_test.dart` (each asserted the Studio Home placeholder); (3) `lib/design/components/music/card.dart` uses the new component (the prompt allows adding a component with its test; changing the card is the fix's only sensible place, since BUG-001 is about cards) + `controls.dart` export + `test/design/components/controls/fit_text_test.dart`; (4) mood chips show only moods that fit at least one genre, and the chip row is left out when none does (a lone "For you" chip does nothing); (5) "Daily mixes" has no "See all" (the shelf holds every mix; the artboard links it to the Library, where mixes are not); "See all" next to "New for you" goes to the Library tab (the artboard's link is the genre screen, which lists one genre); (6) a mix card opens S-21 as `playlist/mix:<id>` and a mood S-23 as `genre/mood:<mood>` (both placeholders; logged `Proposed` for the WIs that build them); (7) the stats teaser is shown whenever the library has music, with "0 min this week" and "See your listening stats" in a week with no plays (no new copy beyond the artboard's parts); its chart icon is `text-2`, not the accent (`design-direction.md` §2.2 does not list it); (8) mixes on large libraries: about 25 ms for 10,000 tracks on the Mac, recomputed on every `trackPlays` emission: logged `Proposed`. **Tests:** `test/features/home/presentation/studio/studio_home_page_test.dart` 30 (sections and copy, chips and their state, four tiles, mix order and titles, New for you, stats teaser before and after plays this week, Recently played rows; History, Settings, mood, "For you", tile, mix, album, See all, stats, History link, row plays, more; under 30 tracks no mixes; no genres no chips; empty library; 2 sizes × 2 text scales for the filled and empty Home with the last row 172 px above the bottom; the view alone loading / failed; listening-time text), `home_sections_controller_test.dart` 12 (day and week starts, midnight change and timer cleanup, mixes equal to the generator's with plays before today and unchanged by plays today, new after midnight, none under 30 tracks, moods follow genres, this week and its Monday reset), `fit_text_test.dart` 7 (AC3), 5 listing tests (`listening since`). `dart format` clean; `flutter analyze` no issues; `flutter test` 1629 passed before the two analyzer fixes in tests, `test/features/home` 122 passed after (full run: see session 3). Next: session 3 — screenshots, comparison, close-out |
| 2026-12-01 | Session 3/3 done: screenshots, comparison, close-out. Comparison renders (`test/features/home/presentation/studio/screenshots_test.dart`: the real `StudioHomeView` on the artboard's 390 × 844 phone under the 210 px fade and the Studio dock, bundled fonts, sample sleeves, Low Tide accent, shadows with blur): `B-S10-Home.png`, `B-S76a-LightHome.png`, `B-S10-Home-scrolled.png` (the lower half: stats teaser, Recently played). Emulator (Pixel_8, API 37, debug build, the 80 fictional tracks from WI-030 still on it, 8 genres of 10 tracks): Studio Home dark (top and lower half) and light; six generated mixes, chips For you / Focus / Unwind, "11 min this week" from WI-030's plays, the paused track's row in the accent; Focus → `/x/home/genre/mood:focus` (S-23 placeholder); no Flutter exception in logcat. One capture right after a relaunch showed the Settings placeholder before any tap; not reproduced in four later launches (each opened Home). The emulator's stored settings were put back as found (Simple, light; they were not Studio as WI-030's log says) and the emulator closed before `flutter test`. ARCHITECTURE.md v1.25 (snapshot `ARCH-027`), CHANGELOG, BACKLOG Done. `dart format --set-exit-if-changed .` 0 changed; `flutter analyze` no issues; `flutter test` 1632 passed. |

## 8. After (filled when closing)

Closed 2026-12-01 (three sessions, see §7).

**Files created**
- `lib/features/home/presentation/shared/daily_mixes.dart`, `home_moods.dart`, `home_sections_controller.dart` (+ `.g.dart`), `home_tiles.dart`; `lib/features/home/presentation/studio/studio_home_page.dart`
- `lib/design/components/controls/fit_text.dart`
- `test/features/home/presentation/shared/daily_mixes_test.dart` (23), `home_moods_test.dart` (7), `home_sections_controller_test.dart` (12); `test/features/home/presentation/studio/studio_home_page_test.dart` (30), `screenshots_test.dart` (3); `test/design/components/controls/fit_text_test.dart` (7)
- `docs/features/FEAT-002-flutter-app/screenshots/WI-031/`: `B-S10-Home.png`, `B-S76a-LightHome.png`, `B-S10-Home-scrolled.png` (renders), `device-android-home-studio-dark.png`, `device-android-home-studio-dark-lower.png`, `device-android-home-studio-light.png`
- `docs/architecture/history/ARCH-027-2026-12-01.md`

**Files modified**
- `lib/features/library/domain/library_listings.dart` (`trackPlays`, `TrackPlays`, `listeningSince`, `ListeningSummary`), `lib/features/library/data/drift_library_listings.dart`, `lib/features/library/data/library_providers.dart` (+ `.g.dart`)
- `lib/features/home/presentation/simple/simple_home_page.dart` (uses the shared `HomeTileGrid`; no behaviour change), `lib/features/home/README.md`
- `lib/app/routes/route_table.dart` (`dailyMixPlaylistId`, `moodGenreId`)
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): 24 strings
- `test/features/library/data/drift_library_listings_test.dart` (+9: track plays, listening since)
- Exceptions to the file list, recommended options taken under the owner's instruction: `lib/app/router.dart` (`modeHome(studio)` → `StudioHomePage`), `lib/design/components/music/card.dart` (one-line titles use `OffbeatFitText`), `lib/design/components/controls/controls.dart` (export), `test/app/router_smoke_test.dart`, `test/app/routes/route_table_test.dart`, `test/app/first_run/first_run_flow_test.dart` (each expected the Studio Home placeholder)
- `docs/architecture/ARCHITECTURE.md` (v1.25), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md` (two `Proposed` items, a note on BUG-001, Done), this file

**Files deleted:** none.

**Summary.** Studio's Home (`StudioHomePage` / `StudioHomeView`, from `B-S10-Home`) on the shared Home controller, plus Studio's sections: daily mixes generated on the phone (`dailyMixes`: up to 6 × 25 tracks, by genre and plays, stable for the day, hidden under 30 tracks), mood chips mapped to genre groups (table in §7), "New for you" = recently added albums, and a stats teaser from this week's history. One-line card titles no longer lose a sliver (`OffbeatFitText`).

**Verification**
- `dart format --set-exit-if-changed .`: 0 changed. `flutter analyze`: No issues found. `flutter test`: 1632 passed (1541 before; +91), emulator closed.
- Emulator (Pixel_8, API 37): see §7 session 3.
- iOS simulator run and screenshots: N/A (ADR-009).

**Acceptance criteria**
- AC1 ✔ — `daily_mixes_test.dart`: deterministic (same mixes for the same day at any time and in any input order; different the next day; values pinned and matched by a separate Python version of the hash), no duplicates (every mix 25 different tracks across 10 sizes × 5 library shapes; mixes disjoint when the library has room), minimum size (none for 0–29 tracks, at least one from 30; a repeated track counted once). In the app: `studio_home_page_test.dart` "under 30 tracks: no Daily mixes"; `home_sections_controller_test.dart`: plays today leave the day's mixes unchanged. Mutation checks: duplicates in the top-up and a 25-track floor each fail a test.
- AC2 ✔ — widget tests for every section and its taps (`studio_home_page_test.dart`, 30; 2 sizes × 2 text scales, filled and empty). Renders vs `previews/studio-2-main.png` (B-S10-Home) and the light artboard: same structure, positions, sizes, type, radii, surfaces, dock and fade. Differences: (1) mix cards show generated mixes ("Indie mix", lead artists) for the artboard's sample playlists ("Monday, gently", "Soft, slow starts") — intentional (real data in the same layout); (2) the third tile is an album, not the playlist "Monday, gently" — intentional (WI-030 owner decision); (3) no "See all" next to "Daily mixes" — intentional (the shelf holds every mix; the artboard's target, the Library, has no mixes); (4) "See all" next to "New for you" goes to the Library tab, not the genre screen — intentional (it lists all albums, newest first being the Library's date-added order); (5) the stats teaser's chart icon is `text-2`, not the accent — intentional (`design-direction.md` §2.2); (6) mood chips are only the moods the library has, so the row can be shorter than the artboard's five — intentional; (7) the teaser's sub-line wraps to two lines at 390 px — intentional (wraps, never cut); (8) mix covers come from the design's generated sleeves by shelf position — intentional (`design-direction.md` §1 element 5). iOS: N/A (ADR-009).
- AC3 ✔ — `fit_text_test.dart`: "Rain on the window" is 132.5 px in card type; on a 132 px card it now shows in full (narrowed < 3 % on `wdth`), while "Night Bus to Nowhere" still ellipsises at full width; also at text scale 1.1.
