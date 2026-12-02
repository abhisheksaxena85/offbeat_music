# WI-039 — Settings (with the Mode switch) and appearance

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-038 |
| Prompt | `../prompts/WI-039.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

Settings works in both modes with the Mode switch in the top bar, and Appearance (Studio) and the inline theme control (Simple) change the look live.

## 2. Scope

**In scope**
- Mode switch (Simple | Studio) in the top bar, same position in both; switching uses WI-027's service and keeps the person on Settings
- Simple: Theme segment, three playback switches, Music folders, Scan for new music, Version, Open-source licences
- Studio: Appearance, Playback, Equalizer, Sleep timer, Music folders, Storage (replaces "Downloads and storage", ADR-008), Scan for new music, Car mode, About Offbeat
- Appearance: theme, colour source (artwork / fixed), true black, sleeve corner style
- Open-source licences page (Flutter's `LicensePage`, styled)
- Hidden per ADR-008: Account row (Studio)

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-039/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests: every row acts; the Mode switch switches and playback continues (fake handler); theme changes apply without restart.
- [x] AC2 — Screenshots of the three artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-039: Settings (with the Mode switch) and appearance`

---

## 6. Before (filled when starting)

Started 2026-12-02. No other WI In Progress; WI-038 Done (2026-12-02). Android only (ADR-009): every iOS step is N/A. Owner session plan: 1/4 Simple Settings (+ the carried-over Album / Artist "More options", BUG-011 logged), 2/4 Studio Settings, 3/4 Appearance, 4/4 screenshots, close-out and commit.

Files that will change and what they do now:

| File | Now |
|---|---|
| `lib/app/routes/shell_routes.dart` | S-60 Settings (`settings`, below every tab of both shells) and S-61 Appearance (`appearance`, Studio; in Simple it redirects to Settings, WI-027) are `RoutePlaceholderPage`s. Reached from Home's Settings button (both modes) |
| `lib/app/routes/mode_switch.dart` | `ModeSwitch.switchTo` (WI-027) stores the mode and moves to the same screen in the other shell; nothing calls it yet (the Mode switch control, `OffbeatModeSwitch`, WI-017, is used only by the debug gallery) |
| `lib/features/settings/**` | Store and providers only (WI-021): theme, accent source, fixed accent, true black, reduce motion, sleeve corners, crossfade, gapless, normalise volume, folders and more; no `presentation/`. Nothing but the theme mode is applied by the app (`OffbeatApp` reads `themeModeSettingProvider`) |
| `lib/features/library/presentation/**` | Album (S-20) and Artist (S-22) have no "More options" button: both artboards draw one, left out by WI-034 (BACKLOG row 2026-12-01; owner decision 2026-12-01: option A for the button only). Track options (S-34, WI-038) and Add to playlist (S-35, WI-035) act on one song |
| `lib/features/library/data/source/**` | The scanner keeps no time of the last scan |
| `lib/l10n/app_en.arb` | No Settings / Appearance copy beyond `modeSwitchLabel`, `modeSimple`, `modeStudio`, `modeSwitchTo` (WI-017) and Home's `homeSettings` |

Before results: `flutter analyze` → "No issues found! (ran in 12.4s)"; `flutter test` (emulator closed) → "+2277: All tests passed!" (02:33).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Session 1/4 done: (1) **Album / Artist "More options"** (carried over from WI-038, owner decision 2026-12-01, option A for the button only): a top-bar button (`ellipsis`, 48 px, `text-1`) on `A-S20`, `B-S20`, `A-S22`, `B-S22` opens `CollectionOptionsSheet` (`library/presentation/shared/collection_options.dart`, built from WI-038's sheet parts: the Track options head, now `LibraryOptionsHeader`, and `LibrarySheetItem`): Play next, Add to queue, Add to playlist (all its songs: `AddToPlaylistSheet.songs`, opened above the sheet; no Liked songs row, likes are per song), Pin / Unpin (Studio artist: Follow / Unfollow, as its page's button), Go to artist (album). The album heart stays out in v1 (intentional difference: liking a whole album would change Liked songs in bulk). Tests: `collection_options_test.dart` (19). Emulator (API 37, profile build): Studio album (sheet, Add to playlist above it, Go to artist), Studio artist (Follow), Simple artist (Pin → Unpin), Simple album (Add to queue: queue 10 → 20); BACKLOG row closed. (2) **BUG-011** logged `Deferred` (the WI-031 and WI-038 glitches, steps and repeat counts from their logs); neither glitch seen again this session. (3) **`A-S60-Settings`**: `features/settings/presentation/` (shared controller, parts, page; `simple/simple_settings_view.dart`), routed for Simple at `…/settings` (`shell_routes.dart`; Studio stays the placeholder until session 2): Mode switch in the top bar (`OffbeatModeSwitch`, WI-017; `ModeSwitch`, WI-027), theme segment (live), three playback switches (stored; applied to playback by WI-042 / WI-043), Music folders ("All folders" / "2 folders"), Scan for new music (incremental scan; the time of the last readable scan is stored as `settings.lastScanAt` by `libraryScannerProvider`'s new `LibraryScanner.onFinished`; "Today, 6:40 pm"), Version (`offbeatVersion`, tested against `pubspec.yaml`), Open-source licences (Flutter's `LicensePage` in the app's colours, over the shell). **Bug found and fixed here (blocks AC1, file in the list):** `ModeSwitch` read `currentConfiguration.uri`, which leaves out pushed screens; Home pushes Settings, so a switch from Settings landed on the other mode's Home; it now reads the top pushed match (`ImperativeRouteMatch`). Decisions taken (owner instruction 2026-12-02: recommended option): Music folders in Simple is information only (no chevron) until WI-045 builds choosing folders (S-24 Folders is Studio-only; options were a new undesigned sheet or no destination); the version is a constant checked by a test (no new package); the last scan time lives in the settings store (survives a relaunch); `test/app/routes/route_table_test.dart`, `mode_switch_test.dart`, `redirects_test.dart` now expect `SettingsPage` where they expected the S-60 placeholder (outside the file list, as in WI-035 / WI-037 / WI-038). Tests: `simple_settings_test.dart` (12), `settings_controller_test.dart` (6), `last_scan_at_test.dart` (3). Emulator: `A-S60` matches (dark and light, theme changed live), licence page, Mode switch from the pushed Settings → `/x/home/settings`, stored `studio`; emulator data restored as found, emulator closed. Screenshots (emulator): `screenshots/WI-039/A-S60-Settings-emulator.png` (+ `-light`, `A-S60-Licences`, `*-S20-AlbumOptions`, `*-S22-ArtistOptions`). `dart format` 0 changed, `flutter analyze` no issues, `flutter test` +2317 all passed. Unfinished by design: Studio Settings, Appearance, comparison renders, ARCHITECTURE / CHANGELOG, close. Next: session 2 — Studio Settings |
| 2026-12-02 | Session 2/4 done: **`B-S60-Settings`** — `studio/studio_settings_view.dart` on the same page, controller and parts as Simple (`SettingsPage` now routes both modes, `shell_routes.dart`): the Mode switch where Simple has it; "Settings" in display-m; Appearance (value: the theme) → S-61 (placeholder until session 3), Playback ("Crossfade, gapless, speed") → S-51, Equalizer → S-50, Sleep timer (Off / time left / Track end) → the S-36 sheet, Music folders → S-24, **Storage** (ADR-008, in place of "Downloads and storage"; no artboard: a sheet built from kit parts, `shared/storage_sheet.dart`: "Music on this phone" from the scanned file sizes (`librarySizeBytesProvider`), "Artwork and waveforms" (new `ArtworkCache` / `WaveformCache` `sizeBytes()` and `clear()`), Clear cache → both caches emptied, then a full scan makes the artwork again), Scan for new music, Car mode → S-40, About Offbeat (version) → the licence page; Account hidden (ADR-008). Decisions taken (owner instruction 2026-12-02: recommended option): Equalizer shows no value until WI-041 decides whose output's EQ it reads (the artboard's "Warm" is sample data; inventing a route id now would be wrong); Storage's icon is `smartphone` (the kit has no hard-drive icon; adding one would touch `lib/design/icons/`); sizes in decimal units as Android shows them; Music folders keeps the shared text ("All folders" / "2 folders") where the artboard's sample reads "2"; the cache size is not retried on failure. Tests: `studio_settings_test.dart` (15: rows, icons and values in order, no Account / Downloads, every row's target, theme value, sleep timer sheet, Storage sheet, About, Mode switch to Simple, 2 sizes × 2 text scales), `storage_sheet_test.dart` (3). `route_table_test.dart` expects `SettingsPage` in both modes now. Emulator (API 37, profile build): `B-S60` matches; Storage 57 MB / 44 KB; Clear cache → 0 KB, after the rescan 41 KB (artwork back); Sleep timer sheet; Mode switch Studio → Simple stays on Settings; data restored, emulator closed. Screenshots: `B-S60-Settings-emulator.png`, `B-S60-Storage-emulator.png` (taken before the Clear cache pill got its on-sheet fill, `secondaryOnSheet`). `dart format` 0 changed, `flutter analyze` no issues, `flutter test` +2334, one failure: WI-016's "UI isolate stays free" (known load-sensitive, BUG-006); that file alone: +16 all passed. Next: session 3 — Appearance |
| 2026-12-02 | Session 3/4 done: **`B-S61-Appearance`** — `AppearancePage` (`shared/appearance_page.dart`) and `StudioAppearanceView` (`studio/`), routed at `…/appearance` in Studio (`shell_routes.dart`): Theme; Accent colour (From the artwork / One fixed colour with its four swatches; while fixed is chosen a "Colour" row picks Brass, Periwinkle, Coral or Mint with 48 px targets); Display (True black background, Reduce motion); Sleeve corners (Square, Soft, Round). **Every change shows at once:** `accentPaletteProvider` returns `FixedAccent.palette` (new: the swatch as drawn, glow made from it; Brass = fallback) while the source is fixed, so both shells and Now Playing follow; `OffbeatApp` builds its themes from the settings (`OffbeatTheme.darkWith(trueBlack:, sleeveScale:)`, `lightWith(sleeveScale:)`) and turns `MediaQuery.disableAnimations` on with Reduce motion (builder always present, so toggling does not rebuild the navigator); sleeves read the new theme extension `OffbeatSleeveShape` (`lib/design/theme/sleeve_shape.dart`; `OffbeatArtwork`, `OffbeatCard`, `OffbeatRecordSleeve`, the sleeve Hero, the Library tiles and playlist mosaics). **Owner instruction 2026-12-02 (recommended option taken), files outside the list:** `lib/app/app.dart`, `lib/design/theme/offbeat_theme.dart`, new `lib/design/theme/sleeve_shape.dart`, `lib/design/components/music/{artwork,card,record_sleeve,sleeve_hero}.dart`, `lib/design/README.md`, tests `test/design/sleeve_shape_test.dart`, `test/app/routes/route_table_test.dart` (expects `AppearancePage`), `test/features/player/data/accent_providers_test.dart` (settings store override). Options considered: (A, taken) apply the four settings app-wide now, as the WI's objective says ("change the look live"); (B) store them only and leave applying to WI-051 (the objective would not be met). No ADR: no module boundary or package changes; ADR-007's theming is extended, not replaced. Other decisions (recommended option): corner radii Square 0, Soft 6 / 10 (§4), Round 12 / 20 (no design value exists); radio marks in `text-1` (the artboard's accent radio is not on §2.2's list); the swatch picker row (the artboard's 20 px swatches cannot take 48 px targets in the row); the light theme keeps its `bg` with true black on (a dark-theme option, §2.1); the Studio dock's focus ring, first-run illustrations and the "New playlist" plus tile keep the §4 radii (controls, not sleeves). Tests: `appearance_test.dart` (12: copy and defaults, theme live, fixed colour → palette and picker, true black bg, reduce motion MediaQuery, sleeve corners in the theme and on an Album sleeve, Back, Simple's location → Settings, 2 sizes × 2 text scales with the picker), `sleeve_shape_test.dart` (6), `fixed_accent_test.dart` (+1), `accent_providers_test.dart` (+1). Emulator (API 37, profile build, Studio): `B-S61` matches; One fixed colour → Coral: the dock's play button, progress and tab turned coral at once; True black → black background; Round → the mini-player's sleeve rounder; stored values checked in the prefs file; no Flutter exception in logcat; data restored, emulator closed. Screenshots: `B-S61-Appearance-emulator.png`, `B-S61-Appearance-changed-emulator.png`. `dart format` 0 changed, `flutter analyze` no issues, `flutter test` +2355 all passed. Next: session 4 — comparison screenshots, close-out, commit |
| 2026-12-02 | Session 4/4 done: `settings_screenshots_test.dart` renders `A-S60-Settings`, `B-S60-Settings`, `B-S61-Appearance` (the real views, the artboards' sample values, Low Tide accent, shadows on; `WRITE_SCREENSHOTS=true`) and the comparison is in §8. ARCHITECTURE.md v1.44 (snapshot `ARCH-046`), CHANGELOG, READMEs (`features/settings` new, `features/library`, `features`, `design`), BACKLOG Done. `dart format --set-exit-if-changed .` 0 changed, `flutter analyze` no issues, `flutter test` +2358 all passed (emulator closed). Committed as `WI-039: Settings (with the Mode switch) and appearance` |

## 8. After (filled when closing)

Closed 2026-12-02. Android only (ADR-009): the iOS simulator run and iOS screenshots are N/A (ADR-009).

**Files created:** `lib/features/settings/presentation/shared/{settings_controller.dart (+ .g.dart), settings_parts.dart, settings_page.dart, storage_sheet.dart, appearance_page.dart}`, `simple/simple_settings_view.dart`, `studio/{studio_settings_view.dart, studio_appearance_view.dart}`; `lib/features/settings/domain/app_version.dart`; `lib/features/settings/README.md`; `lib/features/library/presentation/shared/collection_options.dart`; `lib/design/theme/sleeve_shape.dart`; tests `test/features/settings/presentation/{settings_app.dart, simple_settings_test.dart, studio_settings_test.dart, appearance_test.dart, storage_sheet_test.dart, settings_controller_test.dart, settings_screenshots_test.dart}`, `test/features/settings/data/last_scan_at_test.dart`, `test/features/library/presentation/shared/collection_options_test.dart`, `test/design/sleeve_shape_test.dart`; `docs/features/FEAT-002-flutter-app/work-items/BUG-011-unexplained-navigation-glitches.md`; `docs/features/FEAT-002-flutter-app/screenshots/WI-039/*.png`; `docs/architecture/history/ARCH-046-2026-12-02.md`.

**Files modified:** `lib/app/routes/shell_routes.dart` (Settings, Appearance), `lib/app/routes/mode_switch.dart` (pushed screens); settings store (`lastScanAt`, `SleeveCorners.scale`, `FixedAccent.palette`); library (`add_to_playlist.dart` several songs, Album / Artist pages, parts, controllers and four views for "More options", `library_parts.dart` `LibraryOptionsHeader`, `playlist_parts.dart` sleeve radius, `library_providers.dart` `librarySizeBytesProvider`, `source/library_scanner.dart` `onFinished`, `source/scan_providers.dart`, `source/artwork_cache.dart`); player (`accent_providers.dart` fixed colour, `waveform_cache.dart` size / clear); `lib/l10n/app_en.arb` (+ generated); owner instruction 2026-12-02 (recommended option, see session 3 log): `lib/app/app.dart`, `lib/design/theme/offbeat_theme.dart`, `lib/design/components/music/{artwork,card,record_sleeve,sleeve_hero}.dart`, `test/app/routes/{route_table,mode_switch,redirects}_test.dart`; tests `playlist_screenshots_test.dart`, `accent_providers_test.dart`, `fixed_accent_test.dart`; READMEs (`lib/features`, `lib/features/library`, `lib/design`); docs (this file, BACKLOG, CHANGELOG, ARCHITECTURE.md v1.44). **Deleted:** none.

**Summary:** S-60 Settings in both modes (one page, two layouts) with the Mode switch in the top bar (WI-017's control, WI-027's service, fixed to see a pushed Settings); S-61 Appearance with every setting applied live; Studio's Storage (ADR-008); the licence page; Album / Artist "More options" (carried over); BUG-011 logged.

**Verification:** `dart format --set-exit-if-changed .` → "Formatted 541 files (0 changed)"; `flutter analyze` → "No issues found!"; `flutter test` (emulator closed) → "+2358: All tests passed!" (2277 before; +81). Session 2's one failure was WI-016's known load-sensitive test (BUG-006), which passed alone and in sessions 3 and 4.

**Evidence per criterion:**
- AC1 — Every row acts: `simple_settings_test.dart` (theme live and stored; three switches stored; Music folders' value; Scan: no access, "Scanning…", "Today, …" stored; Version; licences; Back; layouts), `studio_settings_test.dart` (each row's target: Appearance, Playback, Equalizer, Music folders, Car mode below the tab, Sleep timer sheet, Storage sheet, About → licences; layouts), `storage_sheet_test.dart` (sizes; Clear cache empties both caches and asks for a full scan), `appearance_test.dart` (theme, fixed colour → `accentPaletteProvider`, picker, true black `bg`, reduce motion `MediaQuery`, sleeve corners in the theme and on an Album sleeve, no restart). Mode switch: `simple_settings_test.dart` "the Mode switch opens Settings in Studio …, and the music plays on" (fake handler playing a 2-song queue: still playing, same queue, no engine call after the switch), `studio_settings_test.dart` (Studio → Simple), `test/app/routes/mode_switch_test.dart` (WI-027's tests now on the built page). Album / Artist options: `collection_options_test.dart` (19). Device (API 37 emulator, profile build): every screen above in both modes, Clear cache with the artwork back after the rescan, fixed colour / true black / round applied at once.
- AC2 — Comparison renders `A-S60-Settings.png`, `B-S60-Settings.png`, `B-S61-Appearance.png` (+ emulator shots `*-emulator.png`) compared with the contact sheets and the built `.dc.html`:
  - Same in all three: top bar 48 with back at 6 px, the Mode switch (44 px track, 36 px pills, "Mode" label 10 before it) ending 20 from the edge; heading display-l / display-m with 18 / 14 below; captions label type in `text-2` at 36, 24 above (none above the first); groups `surface-1`, radius 14, hairlines inset 16; rows 56 (switch and nav), values body `text-2`, chevrons 20 `text-3`; segment 52 track, 44 pills; Appearance's radio rows 60; swatches 20 px, 6 apart.
  - The dock is drawn over Settings and Appearance (the artboards leave it out; the app's shells float it over every tab screen) and the content scrolls clear of it — intentional.
  - Values are real data (Storage: the music's size; Music folders "All folders" / "2 folders" where Studio's sample reads "2"; Scan "Today, …"); Equalizer shows no value until WI-041 (the artboard's "Warm" is sample data) — intentional.
  - Account row hidden; "Downloads and storage" is Storage with the `smartphone` icon (no hard-drive icon in the kit) — intentional (ADR-008).
  - Simple's Music folders has no chevron and does not open anything until WI-045 (S-24 is Studio-only) — intentional.
  - Appearance: radio marks in `text-1` instead of the accent (§2.2); a "Colour" row with 48 px swatches appears while "One fixed colour" is chosen (the artboard draws only the artwork state) — intentional.
  - In the render, "Stops the turning sleeve and shape changes" wraps to a second line (one line on the emulator) — test-render text width; not a layout change.
  - Switch fills follow the accent (Low Tide in the render, the song's colour on the device), Ink in the light theme — as drawn / owner rule.
  - Touch targets 48 (not 44) — owner rule.
  - Album / Artist "More options": the sheet draws as Track options' head with items; no album heart (likes are per song) — intentional (owner decision 2026-12-01).
  - iOS screenshots: N/A (ADR-009).
