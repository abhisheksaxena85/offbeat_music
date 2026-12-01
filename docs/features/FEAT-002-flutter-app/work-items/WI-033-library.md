# WI-033 — Library and empty library

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-030 |
| Prompt | `../prompts/WI-033.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Library lists everything the person has, with pins and type chips; Studio adds Folders, sort and the grid toggle; a new or empty library guides the person to add music.

## 2. Scope

**In scope**
- Pins (pin/unpin from long-press)
- Type chips: Playlists, Albums, Artists (+ Folders in Studio)
- Sort sheet and grid/list toggle (Studio)
- Empty library: explanation per platform (Android: allow access / rescan; iOS: sync music or import via Files) and one action
- Hidden per ADR-008: Downloads chip and entry (Studio)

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-033/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for chips, sort, grid toggle, pins, and empty states per platform.
- [x] AC2 — Screenshots of the four artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-033: Library and empty library`

---

## 6. Before (filled when starting)

Started 2026-12-01. No other WI In Progress; dependency WI-030 Done; ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 Accepted (ADR-009: Android only). The owner's bug rule (CLAUDE.md §1, BUG-007 to BUG-009 `Deferred`) was already committed before this WI started (`465997f`, "Process: bugs are fixed after WI-053; BUG-006 to BUG-009 deferred"), so session 1 found nothing left to do for it.

Files that will change and what they do now:

| File | Now |
|---|---|
| `lib/features/library/` | `domain/` and `data/` only (WI-020, WI-022, WI-023): `LibrarySort` / `LibraryList` (orders per list, default `recent`), watched lists `libraryPlaylists` / `libraryAlbums` / `libraryArtists` / `librarySongs(sort)`, `pinnedItemsProvider`, `isPinnedProvider`, `PinRepository` (pin, unpin; oldest first). No `presentation/`, no README |
| `lib/app/routes/**` | The Library tab (`/s/library`, `/x/library`) and S-24 Folders show placeholder pages |
| `lib/l10n/app_en.arb` | The S-72 copy exists (`emptyLibraryTitle`, `emptyLibraryBody`, `emptyLibraryFind`, `emptyLibraryScan`, WI-018); no Library strings |
| `test/features/library/` | Repository, listing and provider tests; no presentation tests |

Checks at the start (emulator closed, `adb devices` empty): `flutter analyze` → "No issues found!". `flutter test` → `+1743 -1`: the only failure was the search benchmark (`test/features/search/search_benchmark_test.dart`, BUG-007, known load-sensitive); run on its own it passed (`+1`, medians 3.8–31.5 ms).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/3 done: the shared Library controller in `lib/features/library/presentation/shared/library_controller.dart` (+ `.g.dart`), one for both modes (ADR-001): type chips per mode (`LibraryChip`: Playlists, Albums, Artists, Songs; Studio adds Folders, which opens S-24; the artboards' Downloads / Downloaded chips left out, ADR-008); the sort sheet's logic (`sortBy`: the shown list only, each list keeps its own order, an order the list does not offer throws and changes nothing; options are `LibraryList.sorts`); grid / list toggle (`setLayout`, `toggleLayout`); Simple always shows the default order as a list (no sort or grid control there, S-13); pin / unpin (`pin`, `unpin`, `togglePin` for the long-press, reading the stored pins so two quick long-presses pin and unpin; pinned at `libraryNowProvider`); `libraryContentProvider(mode)` → `LibraryContent` (order, layout, Pinned row oldest first, the shown list, `isPinned`, `libraryIsEmpty` = no songs and no playlists, for S-72), all watched. Choices are keep-alive (they stay while the app runs and across a mode switch) and not stored across launches (no setting exists; ask if they should be). Decision taken, owner may override: "Liked songs" leads the Playlists list only while it is not pinned, so it can always be reached from the Library (the artboard pins it and lists only app playlists, so the drawn screen is unchanged). New `lib/features/library/README.md`; ARCHITECTURE v1.30 (snapshot ARCH-032). 23 controller tests (seeded library, in-memory database). Note: `dart run build_runner build` also rewrote `lib/features/search/presentation/shared/search_screen_controller.g.dart` (doc comments only: WI-032 committed it before its last doc-comment change); outside this WI's files, left as generated for the owner to decide. Unfinished by design: layouts, sort sheet and long-press UI, routes, strings (session 2); empty library per platform, screenshots and close-out (session 3). Verification (emulator closed): `dart format --set-exit-if-changed .` 391 files, 0 changed; `flutter analyze` no issues; `flutter test` +1767, all passed; next: session 2 — Simple and Studio layouts |
| 2026-12-01 | Owner answers after session 1 (2026-12-01): keep "Liked songs" leading Playlists while unpinned; restore `search_screen_controller.g.dart` (done: `git restore`; every `build_runner` run rewrites it, so it is restored after each). The Library's choices staying unstored was not decided: logged `Proposed` in BACKLOG (settings for list, order, layout). Owner approval in session 2 (2026-12-01): `test/app/routes/route_table_test.dart` (outside the file list) gains the Library case (the Library tab is `LibraryPage`), as WI-032 did for Search. |
| 2026-12-01 | Session 2/3 done: Simple's and Studio's Library. Wiring once for both modes in `presentation/shared/library_page.dart` (`LibraryPage`, `libraryLocation`); shared parts in `library_parts.dart`; layouts `simple/simple_library_view.dart` (`A-S13-Library`) and `studio/studio_library_view.dart` (`B-S13-Library`); the Library tab of both shells builds `LibraryPage` (`lib/app/routes/shell_routes.dart`). Controller gained `playSongs`. 25 strings in `app_en.arb`. Decisions taken (no artboard exists for them; owner may override): (1) long-press pins / unpins at once with the platform's long-press feedback and a screen-reader read-out ("Pinned Long drive"); screen readers get "Pin" / "Unpin" as an action (the design has no long-press visuals or toast, and `lib/design/` is outside this WI, so the gesture wraps the rows in feature code); (2) a row's "More options" on a playlist, album or artist opens an options sheet with the item, Close and Pin / Unpin (the drawn button; a keyboard and screen-reader way to pin; no playlist or album options sheet exists yet); a song's opens Track options (S-34); (3) the sort sheet: "Sort by" (title type) and the list's orders as 52 px items ("Recent", "A to Z", "Artist", "Date added"), the current one with a check in `text-1` (the accent is not allowed there, §2.2); picking one closes it; (4) Studio's grid: the Pinned row's tiles, three a row with a sub-line; "Show as grid" is an on / off button (`surface-3` circle when on; the icon set has no list icon, so one button toggles); (5) the artboard's Select button (S-75) is left out until WI-046; the Downloaded mark on Studio's rows and both Downloads chips are left out (ADR-008); (6) sheets open above the shell on the theme's scrim (`showModalBottomSheet` + `OffbeatSheet`); with reduce motion they appear without sliding. Rows, tiles and songs are built lazily (10 000 songs stay cheap). 28 new tests (12 Simple in the app, 11 Studio in the app, 5 view-level: loading, error and retry per mode, the sort check in text-1) plus the controller's 23. README for `features/library` updated; ARCHITECTURE v1.31 (snapshot ARCH-033). Unfinished by design: empty library per platform (S-72), screenshots and close-out (session 3). Verification (emulator closed): `dart format --set-exit-if-changed .` 399 files, 0 changed; `flutter analyze` no issues; `flutter test` +1795, all passed; next: session 3 — empty library, screenshots, close-out |
| 2026-12-01 | Session 3/3 done: the empty Library (S-72) on Android, screenshots, device check, close-out. `presentation/shared/library_access_controller.dart` (`LibraryAccessController`: access checked on build and when the app resumes; Allow access → Android's question → scan, or after a refusal "No access to your music" with Open settings; back from the settings with access → scan; with access "Scan this phone" runs a full rescan); `LibraryEmptyBlock` under the heading and chips, one action per state (WI scope: "one action"; the artboards' "Find something to play" is left out, since Search finds nothing in an empty library). 2 strings (`libraryEmptyNoAccessBody`, `libraryScanning`); S-03's and S-72's existing strings reused. Four renders (`test/features/library/presentation/screenshots_test.dart`) compared with the contact sheets. Device check on the Pixel_8 emulator (API 37, debug build, the dev library of 80 fictional tracks; app data backed up first and restored afterwards, settings back to Studio, light): Simple and Studio Library, Albums, long-press pin (kept across a restart and a mode switch), sort sheet, A to Z, grid; then with the app's data cleared, S-72 without access → Android's dialog → Don't allow → "No access to your music" → Open settings → access granted there → back: scanned, the Library filled. No Flutter exception in logcat. Six device screenshots. Found and logged (owner rule 2026-12-01, not fixed): **BUG-010** — an album without an artist tag reads "Album by" with nothing after it (Library and Search). 30 new tests this session (8 view-level empty states, 6 access controller, 12 in the app, 4 screenshots). ARCHITECTURE v1.32 (snapshot ARCH-034). Emulator closed before the final run. Verification: `dart format --set-exit-if-changed .` 404 files, 0 changed; `flutter analyze` no issues; `flutter test` +1825, all passed. Close-out: "After", CHANGELOG, BACKLOG Done; commit `WI-033: Library and empty library` |

## 8. After (filled when closing)

Closed 2026-12-01.

**Summary.** The Library in both modes (`A-S13-Library`, `B-S13-Library`) from one controller (`libraryControllerProvider`, `libraryContentProvider(mode)`) and two layouts: type chips (Playlists, Albums, Artists, Songs; Studio adds Folders, which opens S-24; Downloads / Downloaded left out, ADR-008), the Pinned row (oldest first, three a row), pin / unpin by long-press (with the platform's feedback, a screen-reader action and a read-out) or from a row's options sheet, Studio's sort sheet (each list keeps its own order) and grid toggle; Simple shows each list in its default order as a list. "Liked songs" leads Playlists while it is not pinned (owner: keep). Songs play from the tapped song. The empty Library (S-72, Android) offers one action per access state: Allow access, Open settings, Scan this phone. Rows, tiles and songs are built lazily.

**Files created**
- `lib/features/library/README.md`
- `lib/features/library/presentation/shared/library_controller.dart` (+ `.g.dart`), `library_access_controller.dart` (+ `.g.dart`), `library_page.dart`, `library_parts.dart`
- `lib/features/library/presentation/simple/simple_library_view.dart`, `lib/features/library/presentation/studio/studio_library_view.dart`
- `test/features/library/presentation/library_app.dart`, `screenshots_test.dart`; `shared/library_controller_test.dart`, `library_access_controller_test.dart`, `library_views_test.dart`, `empty_library_test.dart`; `simple/simple_library_test.dart`; `studio/studio_library_test.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-033/`: `A-S13-Library.png`, `B-S13-Library.png`, `A-S72-EmptyLibrary.png`, `B-S72-EmptyLibrary.png` (renders); `device-android-library-simple.png`, `device-android-sort-studio.png`, `device-android-grid-studio.png`, `device-android-empty-no-access-simple.png`, `device-android-empty-refused-simple.png`, `device-android-after-scan-simple.png`
- `docs/architecture/history/ARCH-032-2026-12-01.md`, `ARCH-033-2026-12-01.md`, `ARCH-034-2026-12-01.md`
- `docs/features/FEAT-002-flutter-app/work-items/BUG-010-album-by-blank-artist.md`

**Files modified**
- `lib/app/routes/shell_routes.dart` (the Library tab of both shells builds `LibraryPage`)
- `lib/l10n/app_en.arb` (27 strings) and the generated `lib/l10n/app_localizations*.dart`
- `test/app/routes/route_table_test.dart` (the Library case; owner approval 2026-12-01)
- `docs/architecture/ARCHITECTURE.md` (v1.30 → v1.32), `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, this file

**Files deleted:** none. `lib/features/search/presentation/shared/search_screen_controller.g.dart`, which `build_runner` rewrites (doc comments only), was restored each time (owner, 2026-12-01).

**Acceptance criteria**
- AC1 ✔ — Widget tests: chips per mode, no Downloads / Downloaded, Folders opens S-24 (`simple_library_test.dart`, `studio_library_test.dart`, `library_controller_test.dart` "type chips"); sort: the sheet's orders per list, the current one checked, picking reorders, each list keeps its own, Artists has no Artist order, Simple keeps the default (`studio_library_test.dart` "sort sheet", controller "sort (Studio)"); grid toggle: tiles three a row and back, songs as tiles play, pins in the grid (`studio_library_test.dart` "grid toggle", controller); pins: long-press pins / unpins, the options sheet, the screen reader's action, order oldest first, Liked songs leads Playlists only while unpinned (`simple_library_test.dart` "pins", controller "pins"); empty states per platform: Android — no access, refused, ready, scanning, checking (`library_views_test.dart`), in the app with Android's answers and the app resuming from the settings (`empty_library_test.dart`), the controller (`library_access_controller_test.dart`); iOS N/A (ADR-009). Layout without overflow at 360 × 640 and 430 × 932, text × 1 and × 2, for every list, as list and grid, the sort sheet and S-72 in both modes.
- AC2 ✔ — The four artboards rendered from the real layouts (`screenshots/WI-033/`, `--dart-define=WRITE_SCREENSHOTS=true`) and compared with `previews/acoustic-2-main.png`, `studio-2-main.png`, `acoustic-7-states.png`, `studio-7-states.png`. Visible differences, all intentional:
  - `A-S13-Library`: playlist sleeves are the placeholder (playlists made in the app have no cover yet; the artboard draws sample sleeves); no Downloaded chip (ADR-008); chips and buttons keep 48 px targets around the drawn 36 / 44 px shapes.
  - `B-S13-Library`: no Select button (S-75 comes with WI-046); no Downloaded check marks on rows and no Downloads chip (ADR-008); playlist sleeves as above.
  - `A-S72-EmptyLibrary`, `B-S72-EmptyLibrary`: one action, "Scan this phone", as the primary pill, instead of "Find something to play" (primary) and "Scan this phone" (secondary): the WI asks for one action, and Search finds nothing in an empty library. Without access the copy and action change (Allow access / Open settings), which no artboard draws.
  - Fixed: none needed.
- iOS criteria and steps (simulator, iPhone, "sync music or import via Files"): N/A (ADR-009).

**Verification** (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` → 404 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → +1825, all passed (1744 at the start: +81 = 23 controller, 28 session 2, 30 session 3). Device check on the API 37 emulator: see the session 3 log line.

**Left for later**
- BUG-010 (`Deferred`): "Album by" with a blank artist.
- `Proposed`: keep the Library's choices across launches (BACKLOG).
- Playlist covers, Select mode (S-75, WI-046), the playlist / album / artist screens the rows open (S-20 to S-22, S-24, S-63: still placeholders).
