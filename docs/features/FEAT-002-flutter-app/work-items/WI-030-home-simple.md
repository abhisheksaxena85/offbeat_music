# WI-030 — Home: Simple and the shared parts

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-028, WI-023 |
| Prompt | `../prompts/WI-030.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Simple Home shows the greeting, "Jump back in" tiles, one shelf and the recent list from real data, in dark and light.

## 2. Scope

**In scope**
- Greeting by time of day
- "Jump back in" (recently played albums/playlists)
- One shelf (recently added)
- Recent tracks list
- Shared Home controller used by Studio later

**Out of scope**
- Studio Home additions (WI-031)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-030/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests with a seeded library: all sections render; tapping a tile opens the album/playlist route; tapping a track plays it.
- [x] AC2 — Empty library shows the empty state instead (link to WI-033's component if it exists, else a minimal version replaced there).
- [x] AC3 — Screenshots compared with `A-S10-Home` and `A-S76a-LightHome`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-030: Home: Simple and the shared parts`

---

## 6. Before (filled when starting)

Started 2026-12-01. No other WI In Progress; WI-028 and WI-023 (dependencies) Done; ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 Accepted. Android only (ADR-009): iOS criteria and steps N/A.

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/features/library/domain/library_listings.dart` | `LibraryListings`: songs, albums, artists, playlists (by `LibrarySort`), genres, `recentlyAdded` tracks; nothing for "recently played" tracks or albums, recently added albums with a limit, or when a liked song was last played |
| `lib/features/library/data/drift_library_listings.dart` | `DriftLibraryListings`, the drift implementation of the above |
| `lib/features/library/data/library_providers.dart` (+ `.g.dart`) | Service and list providers (WI-023); `recentlyAddedProvider` (tracks) is the only Home one |
| `lib/app/routes/**` | Route table and shell routes (WI-027); the Home tab of both shells shows `modeHome(mode)`, a `RoutePlaceholderPage` defined in `lib/app/router.dart` |
| `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`) | No Home strings |
| `lib/features/README.md` | Lists the features (`domain/` and `data/` only, no `presentation/` yet) |
| `test/features/library/data/drift_library_listings_test.dart` | WI-023's listing tests on the seeded library |
| New: `lib/features/home/**` (controller in `presentation/shared/`, layout in `presentation/simple/`, `README.md`), `test/features/home/**`, `docs/features/FEAT-002-flutter-app/screenshots/WI-030/*.png` | — |

Owner decisions at the start (2026-12-01, session 1): **"Jump back in"** is derived from play history, no schema change: each recent play counts toward its track's album, and toward "Liked songs" when the track is liked; app playlists are left out until each play records where it was started from (logged `Proposed`). **Shelf and list:** the one shelf is "Recently added" albums (in place of the artboard's "Made for you": mixes are Studio, WI-031); the list is "Recently played" tracks (heading as on `B-S10-Home`), so "Recently added" is not shown twice.

**Current results**

- `flutter analyze`: No issues found.
- `flutter test`: 1474 tests, all passed.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/3 done: shared Home controller. **Owner decisions** (start of session): "Jump back in" from play history (albums by their last play, plus "Liked songs" when a liked track was played; app playlists wait for plays to record their source, logged `Proposed` in BACKLOG); the one shelf is "Recently added" albums (in place of the artboard's "Made for you") and the list is "Recently played" tracks (heading as `B-S10-Home`). **Library queries** (`LibraryListings` / `DriftLibraryListings`, providers in `library_providers.dart`): `recentlyAddedAlbums` (newest track first, then title A–Z, then id, all ordered in Dart so a tie at the limit is broken by title), `recentlyPlayed` (tracks by last play, each once, gone tracks left out), `recentlyPlayedAlbums` (`PlayedAlbum`: album + last play), `likedSongsLastPlayed`; all watched streams. **New `lib/features/home/`** (README; `lib/features/README.md` row added): `presentation/shared/home_content.dart` (`HomeGreeting`: morning 05:00, afternoon 12:00, evening 17:00–05:00, local time, `nextChangeAfter`; `HomeTile` = `HomeAlbumTile` / `HomeLikedSongsTile`; `jumpBackInTiles`: album first on a tie; `HomeLimits` 6 / 10 / 5; `HomeContent.libraryIsEmpty` = no albums), `home_controller.dart` (`HomeClock` + `homeClockProvider`; `homeGreetingProvider` re-evaluates itself at the next boundary, timer cancelled on dispose; `HomeController.build` watches the four lists, then rebuilds on a scan, a counted play or a like; a failing list fails Home with its own error; `playRecentlyPlayed(track)`: the list as shown becomes the queue from that track, or the track alone when it has left the list). **Tests:** 17 listing tests on the seeded library (`drift_library_listings_test.dart`), 11 pure tests (`home_content_test.dart`), 15 controller tests on the seeded library with the handler on the fake engine (`home_controller_test.dart`: content, refresh after a play / a liked play / likes removed, empty library and a scan filling it, failing list, playing a row, greeting changes and timer cleanup). Mutation checks: liked-first on a tie fails 2 tests; no timer cancel fails 1; ignoring the tapped index fails 1. `dart format` 0 changed; `flutter analyze` no issues; `flutter test` 1517 passed (emulator closed). **For session 2:** the Home tab's page is `modeHome` in `lib/app/router.dart`, outside this WI's file list → ask before pointing it at the Simple layout; "Liked songs" has no playlist id for `ShellScreens.playlist` (`playlist/:playlistId`) → pick a reserved id with the owner or open the placeholder another way; the greeting and section headings go into `app_en.arb`; `HomeLimits.recentlyPlayed` (5) is a choice, the artboard shows 3 rows above the dock. Not done by design: layout, strings, screenshots, ARCHITECTURE.md and CHANGELOG (close-out, session 3). Next: session 2 — Simple Home layout |
| 2026-12-01 | Session 2/3 done: Simple Home layout. **Owner decisions** (2026-12-01): `lib/app/router.dart` may change (`modeHome`); "Liked songs" opens `playlist/liked` (`ShellScreens.likedSongsId`); from here on the recommended answer is taken for each open question, with no wait for the owner (recorded below as "recommended, taken"). **Built:** `lib/features/home/presentation/simple/simple_home_page.dart` (`SimpleHomePage` connects the greeting, the controller, the artwork files, the playing track and the routes; `SimpleHomeView` is the layout from `A-S10-Home`: display-l greeting with the Settings icon button (header padding 20 / 6 / 10 / 18 so the 44 px circle sits where the artboard draws it inside its 48 px target), 2-column `OffbeatTile` grid 8 apart, `OffbeatShelf` "Recently added" of 148 px `OffbeatCard`s (album, artist), `OffbeatSectionHeader` "Recently played" + `OffbeatTrackRow`s (artist, "more"; the playing track's row in the accent, allowed by `design-direction.md` §2.2), bottom padding = dock bottom + 64 + 34 (the artboard's 120 px), empty library = S-72 block under the greeting ("Find something to play" → Search tab, "Scan this phone" → Music access, as `s_shared.js` links them), error = `OffbeatEmptyState.error` with "Try again"); `modeHome(AppMode.simple)` → `SimpleHomePage` (Studio stays a placeholder until WI-031); `albumArtworkFilesProvider` (library providers: the small / large thumbnail file per album for `FileImage`; `OffbeatArtwork` draws the placeholder when a file is missing); `ShellScreens.likedSongsId`; 7 strings in `app_en.arb` (`homeGreeting…` ×3, `homeSettings`, `homeRecentlyAdded`, `homeRecentlyPlayed`, `likedSongs`). **Recommended, taken:** (1) the "Liked songs" tile uses the design's `liked` sleeve (`SampleSleeve('liked')`, imported from `lib/app/first_run/`); (2) a track row plays and stays on Home (the dock shows it), Now Playing is one tap on the dock; (3) S-06's preview renders the real Home as `mode-question.md` §6.5 says, so on first run it shows the empty Home: logged `Proposed` (sample content for the preview, and moving the sample sleeves to `lib/design/`); (4) **exception to the file list**, needed by the approved `router.dart` change: `test/app/startup/fake_startup.dart` (its in-memory database closes drift streams synchronously, drift's advice for widget tests, since Home now watches the library and a test that ends on a screen change otherwise leaves drift's zero-length close timer pending; Home's clock override with a fake timer, so the greeting's timer never outlives a test, and `homeStart` to pin the time), `test/app/router_smoke_test.dart`, `test/app/routes/route_table_test.dart`, `test/app/first_run/first_run_flow_test.dart` (each asserted the Home placeholder at `/s/home`; now Simple Home, the flow test also sees the scanned albums under "Recently added"); also `openSeededLibrary(closeStreamsSynchronously:)` in `test/features/library/data/seeded_library.dart`. **Tests:** `test/features/home/presentation/simple/simple_home_page_test.dart`, 22 tests: sections and copy, six tiles in order, tile → album, "Liked songs" → `/s/home/playlist/liked`, card → album, row → queue of the five from the tapped one, playing, row marked then unmarked on pause; "more" → Track options; Settings; greeting changes at 12:00; light theme background; empty library copy and both actions; 2 sizes × 2 text scales for the filled and the empty Home (no overflow, last row clear of the dock); the view alone loading and failed. `dart format` 0 changed; `flutter analyze` no issues; `flutter test` 1539 passed (emulator closed). Next: session 3 — screenshots, comparison with the artboards, close-out |
| 2026-12-01 | Session 3/3 done: screenshots, comparison, close-out. Comparison renders (`screenshots_test.dart`, the real `SimpleHomeView` on the artboard's 390 × 844 phone under the fade and the dock, sample sleeves, Low Tide accent, shadows with blur) and emulator shots (Pixel_8, API 37, debug build: 80 fictional tracks from `make_scan_audio.py --count 80 --push`, plays and one like written into the emulator's database copy since no screen can start an album yet; dark, light, a row tapped and playing); emulator settings put back (Studio, no stored theme), emulator closed before `flutter test`. ARCHITECTURE.md v1.24 (snapshot `ARCH-026`), CHANGELOG, BACKLOG Done. `dart format` 0 changed; `flutter analyze` no issues; `flutter test` 1541 passed. |

## 8. After (filled when closing)

Closed 2026-12-01 (three sessions, see §7).

**Files created**
- `lib/features/home/README.md`; `lib/features/home/presentation/shared/home_content.dart`, `home_controller.dart` (+ `.g.dart`); `lib/features/home/presentation/simple/simple_home_page.dart`
- `test/features/home/presentation/shared/home_content_test.dart` (11), `home_controller_test.dart` (15); `test/features/home/presentation/simple/simple_home_page_test.dart` (22), `screenshots_test.dart` (2)
- `docs/features/FEAT-002-flutter-app/screenshots/WI-030/`: `A-S10-Home.png`, `A-S76a-LightHome.png` (renders), `device-android-home-dark.png`, `device-android-home-light.png`, `device-android-home-playing-light.png`
- `docs/architecture/history/ARCH-026-2026-12-01.md`

**Files modified**
- `lib/features/library/domain/library_listings.dart` (+ `PlayedAlbum`, four queries), `lib/features/library/data/drift_library_listings.dart`, `lib/features/library/data/library_providers.dart` (+ `.g.dart`: four list providers, `albumArtworkFilesProvider`)
- `lib/app/router.dart` (`modeHome(simple)` → `SimpleHomePage`; owner approval), `lib/app/routes/route_table.dart` (`ShellScreens.likedSongsId`), `lib/app/routes/README.md`, `lib/features/README.md`
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): 7 strings
- `test/features/library/data/drift_library_listings_test.dart` (+17), `test/features/library/data/seeded_library.dart` (`closeStreamsSynchronously`)
- Exceptions to the file list, taken under the owner's go-ahead (recommended answers): `test/app/startup/fake_startup.dart` (drift streams close synchronously; Home's clock with fake timers and `homeStart`), `test/app/router_smoke_test.dart`, `test/app/routes/route_table_test.dart`, `test/app/first_run/first_run_flow_test.dart` (expected the Home placeholder)
- `docs/architecture/ARCHITECTURE.md` (v1.24), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md` (two `Proposed` items; Done), this file

**Files deleted:** none.

**Summary.** A shared Home controller (`homeControllerProvider`: "Jump back in" from play history with "Liked songs", "Recently added" albums, "Recently played" tracks, playing a row; `homeGreetingProvider` by time of day) and Simple's Home layout (`SimpleHomePage` / `SimpleHomeView`, from `A-S10-Home`) in both themes, with the S-72 block for an empty library and an error block. Studio's Home (WI-031) reuses the controller.

**Verification**
- `dart format --set-exit-if-changed .`: 0 changed. `flutter analyze`: No issues found. `flutter test`: 1541 passed (1474 before; +67), emulator closed.
- Mutation checks (session 1): liked-first on a tie → 2 tests fail; no greeting timer cancel → 1; ignoring the tapped index → 1.
- Emulator (Pixel_8, API 37): Simple Home with the scanned library in dark and light, status-bar icons per theme, six tiles ordered by last play with "Liked songs" after the album of the liked track played at the same time; a tapped row played its list (media session PLAYING), the row turned the accent and the dock took the cover's colour; no Flutter exception in logcat.

**Acceptance criteria**
- AC1 ✔ — `simple_home_page_test.dart` on the seeded library (240 tracks): greeting, Settings, six tiles in order (`Night Bus to Nowhere`, `Écume`, `Second Summer`, `Low Tide Radio`, `Liked songs`, `Tin Roof Rain`), "Recently added" shelf, "Recently played" rows; tile → `/s/home/album/ms:104`, "Liked songs" → `/s/home/playlist/liked`, card → album, row → queue of the five shown from the tapped one, playing, row marked; "more" → Track options, Settings → Settings. Controller: `home_controller_test.dart` (15) on the same seed.
- AC2 ✔ — WI-033 has no component yet, so Home uses the design kit's S-72 block (`OffbeatEmptyState`, WI-018) with S-72's copy and actions under the greeting; WI-033 builds the Library's. Tests: copy, no tiles or shelf, "Find something to play" → `/s/search`, "Scan this phone" → `/start/access`, layout at 2 sizes × 2 text scales; controller: empty, then filled by a scan.
- AC3 ✔ — `A-S10-Home.png` / `A-S76a-LightHome.png` against `previews/acoustic-2-main.png` and `acoustic-7-states.png` (and `A-S10-Home.dc.html`): positions agree within 1 px at 1× (greeting 84, first tile row 153, shelf heading 350, list heading 607, first row 652), same sizes, radii, type, surfaces, light shadow on the dock. Differences: (1) "Made for you" mixes → "Recently added" albums with the artist under each card: intentional (owner decision; mixes are Studio, WI-031); (2) the list heading "Recently added" → "Recently played": intentional (owner decision, heading as `B-S10-Home`); (3) the playlist tiles "Monday, gently" and "Long drive" are albums in the render: intentional (plays record no playlist, owner decision); (4) Settings icon button: 48 px target around the 44 px circle, header padding shrunk by 2 px so the circle sits where drawn: intentional (touch targets ≥ 48); (5) on the emulator, albums without a cover show the kit's placeholder and the WAV album has no tags (Android reads no RIFF INFO, logged `Proposed` in WI-022): intentional (data, not layout). iOS screenshots: N/A (ADR-009).

**Residual risks / follow-up (BACKLOG `Proposed`)**
- Record where each play was started from, so app playlists join "Jump back in".
- S-06's Simple preview shows the empty Home on first run; option to give the preview sample content and move the sample sleeves to `lib/design/`.
