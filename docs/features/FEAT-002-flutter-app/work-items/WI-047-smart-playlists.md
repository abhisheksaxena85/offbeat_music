# WI-047 — Smart playlists

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-046 |
| Prompt | `../prompts/WI-047.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-004, ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-03 |

## 1. Objective

People build playlists from rules (genre, year, plays, date added, liked), see a live count, set a limit and sort, and the playlist updates itself.

## 2. Scope

**In scope**
- Rule model and SQL translation (all / any), live count, limit, sort
- Smart playlists listed with normal playlists, marked as smart, editable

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-047/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Unit tests for every rule type and combination against a seeded database.
- [x] AC2 — Widget test and screenshot compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-047: Smart playlists`

---

## 6. Before (filled when starting)

Started 2026-12-02 (session 1 of 2: Rules engine). No other WI In Progress; dependency WI-046 Done (2026-12-02); ADR-001, ADR-002, ADR-003, ADR-004, ADR-007 Accepted. Android only (ADR-009): iOS criteria are N/A (ADR-009).

Files that will change and what they do now:
- `lib/features/playlists/domain/smart_playlist_rule.dart`, `smart_playlist_rule_repository.dart`, `data/drift_smart_playlist_rule_repository.dart`, `data/smart_condition_json.dart`: the rule model (sealed `SmartCondition`: genre is / is not, year between, plays fewer / more than, added within days / weeks / months, liked / not liked; `SmartMatch` all / any; limit; `SmartSort`) and its storage in `smart_playlist_rules` (one row per playlist, conditions as JSON, cascade with the playlist) exist since WI-020 (schema v1); nothing turns a rule into songs, no watched read.
- `lib/features/library/presentation/shared/playlist_controller.dart` (S-21): a smart playlist (`is_smart`) opens with no songs ("no songs until WI-047"), read-only (no drag, no remove, no Add songs).
- `lib/features/library/presentation/shared/select_mode_page.dart`, `select_parts.dart` (S-75, WI-046): the bulk bar has Add to playlist, Play next, Add to queue, Like; no Remove.
- `lib/app/routes/shell_routes.dart`: `…/new-smart-playlist` and `…/playlist/:id/rules` (S-52, Studio only) build `RoutePlaceholderPage` (session 2).
- Library lists (`library_parts.dart`): a smart playlist reads "Smart playlist" in place of a song count (session 2).
- `lib/l10n/app_en.arb`, `test/features/**`, `test/app/routes/route_table_test.dart` (standing approval: placeholder → real page).

Baseline (2026-12-02, emulator closed, `adb devices` empty): `flutter analyze` → No issues found; `flutter test` → 2820 passed, 0 failed (03:25). (The test run overlapped the first data-layer edits of this session; nothing failed.)

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Started (session 1/2: Rules engine). Before recorded (analyze clean, 2820 tests passed). |
| 2026-12-02 | Owner decisions (2026-12-02) on WI-046's BACKLOG rows: (1) **Select mode "Remove", option A**: `SelectBarAction.danger` (icon and name in `danger`, `trash`, as `B-S75` draws it); on an app playlist that is not smart and on Liked songs the bar adds Remove: `PlaylistController.removeItems` takes the selected songs out (Liked songs: unlikes), Select mode leaves, `UndoBar` shows "Removed N songs from <name>" (string `selectRemoved`) and Undo runs `undoRemovals` (entries back in the order of their old places, so each lands where it was; likes with their times). No Remove on the Library's Songs or a smart playlist. Row closed. (2) **Select mode on other song lists**: row marked "Decided: not in v1". |
| 2026-12-02 | **No schema v7 (deviation from the session note, recommended option taken, owner rule):** the rules are already stored on the playlist: `smart_playlist_rules` (one row per playlist: match, conditions as JSON, limit, sort; cascades with the playlist) exists since schema v1 (WI-020), with its model and repository. Nothing the engine needs is missing (genre, year, date added on `tracks`; overridden year on `tag_overrides`; plays in `play_events`; likes), so no migration was written and `lib/core/database/**` is untouched (the conditional approval was not used). |
| 2026-12-02 | Rules engine: `lib/features/playlists/data/smart_playlist_engine.dart`: `smartWhereSql` turns the conditions into one `WHERE` over `tracks t LEFT JOIN tag_overrides o` (All → `AND`, Any → `OR`, none → every song; values bound, never written into the SQL): genre `t.genre = ?` (is not: also songs without a genre), year `COALESCE(o.year, t.year) BETWEEN ? AND ?` (tag edits apply; songs without a year match no range; genres have no tag edit, WI-046), plays a count of `play_events` (so Clear history, WI-045, resets them), added `t.date_added >= ?` (`addedSince`: days / weeks back, calendar months with the day clamped), liked `EXISTS likes`. `sortSmartTracks` sorts in Dart like every Library list (`TextOrder`): newest / oldest added, title, artist, most / least played, random (stable per playlist id: FNV hash of the song id, so the list does not reshuffle at each play); ties by title then id; the limit takes the first N. `watchSmartPlaylist` re-runs on tracks, tag edits, plays and likes ("Updates as you listen"); `SmartPlaylistResult` has the songs (after the limit) and `matched` (before it), the live count. |
| 2026-12-02 | Providers (`smart_playlist_providers.dart`): `smartPlaylistRuleRepositoryProvider`, `smartPlaylistRuleProvider(id)` (new `SmartPlaylistRuleRepository.watchForPlaylist`), `smartPlaylistTracksProvider(id)` (rebuilt when the rule is saved; first written with `asyncExpand`, which never moves to a new rule because the inner watch never ends: caught by a test, fixed before the end of the session), `smartPlaylistPreviewProvider(rule)` (S-52's live count before saving), `smartPlaylistClockProvider`, `SmartPlaylistEditing` (create a smart playlist with its rule, update name and rule; one transaction each). S-21: `PlaylistController` lists a smart playlist's songs from its rule (no entries; date added as "added"), so Play / Shuffle / a row start the queue with `PlaylistPlaySource(id)` (WI-055); still read-only (no drag, no remove). |
| 2026-12-02 | Tests (AC1): `smart_playlist_engine_test` (27, seeded library of 240 fictional songs with a year tag edit): each rule type and variant with exact expected songs, All / Any, the same type twice, **every set of up to three of 11 conditions (231 sets) in All and in Any, plus all 11 at once, against a plain Dart reading of the seed's facts**; every sort, the limit and `matched`, random stable per playlist; live updates after a play, a like, a tag edit and Clear history, a song leaving the library; bound values; `addedSince` (month clamp, leap year, local time). `smart_playlist_providers_test` (5), `drift_smart_playlist_rule_repository_test` (+1 `watchForPlaylist`), `playlist_controller_test` (+3: a smart playlist's songs and source; `removeItems` / `undoRemovals` for a playlist, Liked songs, none for a smart playlist), `studio_select_mode_test` (+3: Remove in `danger` with Undo on a playlist, on Liked songs, none on a smart playlist or the Songs list). Generated: `smart_playlist_providers.g.dart`, `playlist_controller.g.dart`, `lib/l10n/app_localizations*.dart` (2 strings). |
| 2026-12-02 | Verification (session 1, emulator closed): `dart format .` → 670 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 2859 passed, 0 failed (03:34). Unfinished by design: S-52 screen, the routes and the Library's smart mark are session 2. |
| 2026-12-02 | Session 1/2 done: owner decisions on WI-046's rows applied (Select mode Remove with Undo on playlists and Liked songs; other lists not in v1); rules engine (genre, year with tag edits, plays from the history, date added, liked; all / any; SQL translation; live count; limit; sort) with providers and S-21 listing a smart playlist's songs with its source; no schema change needed (rules table since v1); every rule type and combination tested; next: session 2 — Smart playlist screen and close |
| 2026-12-03 | Session 2/2 started (Smart playlist screen and close). |
| 2026-12-03 | S-52 built (`B-S52-SmartPlaylist`, Studio only as the inventory says): `smart_playlist_form.dart` (SmartDraft, a rule's three parts, defaults, labels, sheet parsing), `smart_playlist_sheets.dart`, `smart_playlist_page.dart`, `studio/studio_smart_playlist_view.dart`; routes `new-smart-playlist` and `playlist/:id/rules` build it in place of the placeholders (`shell_routes.dart`). Save creates the playlist with its rule in one transaction and opens it (edit: saves and goes back); Close discards. |
| 2026-12-03 | Decisions (recommended option taken, owner rule): (1) **Ways in** (no artboard draws one): a `sliders-vertical` tool "New smart playlist" on the Studio Library's Playlists list (beside +, which keeps opening S-63), and "Edit rules" in a smart playlist's options (Studio); Simple has neither (S-52 is Studio only). (2) **What the menus open** (the artboard draws chevrons only): choice sheets with a tick (field, operator, genre, period, liked, limit, sort) and number sheets for Year (from / to) and Plays, with errors; a field with one operator (Year, Added, Liked) opens its value from the operator too; "Add a rule" opens the field sheet and adds that field's default (biggest genre, this decade, fewer than 5 plays, within 6 months, liked); Genre is not offered without genres. (3) **Liked** reads "Liked is Yes / No". (4) **Count**: "N songs match" counts every match; the list under it is the playlist (sorted, up to the limit). (5) New smart playlist starts with no rules (every song) and No limit. (6) Limits offered: No limit, 25, 50, 100, 250, 500; periods 1 / 2 weeks, 1 / 3 / 6 / 12 months (a stored other value is kept and shown). (7) Smart playlists stay marked "Smart playlist" in the Library (no count there). (8) An empty smart playlist says "Songs that match its rules show up here." |
| 2026-12-03 | Found and fixed while building (own code, before close): the rule row first capped each menu at a quarter of the row ("G…"); now field and operator take their words' width and the value the rest, measured, the value going under them when there is no room (360 px phones) and all three stacking above text × 1.3; years were formatted "2,015" (decimal pattern) → plain text; S-52 is inside the shell (WI-027's route table), so its list ends with the dock's clearance (seen on the emulator). |
| 2026-12-03 | Route test: `test/app/routes/route_table_test.dart` expects `SmartPlaylistPage` at `…/new-smart-playlist` and `…/playlist/7/rules` (standing approval 2026-12-02). `lib/app/routes/shell_routes.dart` changed (allowed: placeholders replaced). New `lib/features/playlists/README.md` (folder with code of this WI, standing rule); `features/library/README.md` updated. Generated: `lib/l10n/app_localizations*.dart` (55 strings over the WI). |
| 2026-12-03 | Screenshot `screenshots/WI-047/B-S52-SmartPlaylist.png` (test `smart_playlist_screenshots_test.dart`, the artboard's form and songs) compared with `previews/studio-5-tools.png`: top bar, Name field, All / Any (150 px), three rule rows with menus and remove, dashed Add a rule, limit and sort with chevrons at the end, "38 songs match" / "Updates as you listen", rows with lengths: match. Differences: menus 48 tall (drawn 44, owner rule) and the card radius 14 (drawn 12, no token for 12; feature code uses tokens only); the remove button's target 48; "Loose Change" sleeve is a stand-in (no `postcards` sample). Emulator (Pixel_8 API 37, Studio, light): `B-S52-SmartPlaylist-light-emulator.png` (Plays and Added rules, 142 songs match); Save opened the new smart playlist with its 142 songs; "Edit rules" opened its form; no Flutter exceptions in logcat. Found: S-21's sort row says "Custom order" for a smart playlist → BACKLOG `Proposed`. Emulator closed for the tests. |
| 2026-12-03 | Verification (session 2, emulator closed): `dart format .` → 677 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 2878 passed, 0 failed (03:32). New tests: `smart_playlist_form_test` (6), `studio_smart_playlist_test` (12: way in and copy, rules through the menus with the count, Year / Plays sheets, limit and sort, Save and the Library's mark, Close, Edit rules, no Edit rules on a plain playlist, 360 × 640 / 430 × 932 at text × 1 and × 2 with tap targets), `smart_playlist_screenshots_test`. |
| 2026-12-03 | Session 2/2 done: S-52 Smart playlist built and reached from the Library and a smart playlist's options; screenshot and emulator compared; ARCHITECTURE v1.52 (snapshot ARCH-054), CHANGELOG, BACKLOG; WI-047 closed. |

## 8. After (filled when closing)

Closed 2026-12-03 (two sessions). Android only (ADR-009).

**Files created:** `lib/features/playlists/data/smart_playlist_engine.dart`, `smart_playlist_providers.dart` (+ `.g.dart`), `lib/features/playlists/README.md`; `lib/features/library/presentation/shared/smart_playlist_form.dart`, `smart_playlist_sheets.dart`, `smart_playlist_page.dart`, `presentation/studio/studio_smart_playlist_view.dart`; tests `test/features/playlists/data/smart_playlist_engine_test.dart`, `smart_playlist_providers_test.dart`, `test/features/library/presentation/shared/smart_playlist_form_test.dart`, `studio/studio_smart_playlist_test.dart`, `smart_playlist_screenshots_test.dart`; `docs/features/FEAT-002-flutter-app/screenshots/WI-047/B-S52-SmartPlaylist.png`, `B-S52-SmartPlaylist-light-emulator.png`; `docs/architecture/history/ARCH-054-2026-12-03.md`.

**Files modified:** `lib/features/playlists/domain/smart_playlist_rule_repository.dart`, `data/drift_smart_playlist_rule_repository.dart` (watched rule); `lib/features/library/presentation/shared/playlist_controller.dart` (+ `.g.dart`: smart songs, `removeItems`, `undoRemovals`), `select_mode_page.dart`, `select_parts.dart` (Remove), `library_page.dart`, `library_parts.dart`, `studio/studio_library_view.dart` (way in), `playlist_page.dart` (Edit rules), `playlist_parts.dart` (empty text); `lib/app/routes/shell_routes.dart`; `lib/l10n/app_en.arb` (+ generated); `lib/features/library/README.md`; tests `drift_smart_playlist_rule_repository_test.dart`, `playlist_controller_test.dart`, `studio_select_mode_test.dart`, `test/app/routes/route_table_test.dart`; docs (this file, BACKLOG, CHANGELOG, ARCHITECTURE). **Deleted:** none. No schema change, no package added.

**Summary:** a rules engine turns a smart playlist's rules into one SQL query (genre, year with tag edits, plays from the history, date added, liked; all / any), sorted and cut to the limit in Dart, watched so the list updates as you listen; S-21 plays a smart playlist's songs with its source; S-52 edits the rules with a live count; Select mode gained Remove with Undo (owner decision).

**Evidence:**
- [x] AC1 — `smart_playlist_engine_test` (27): each rule type and variant with exact songs, All / Any, every set of up to three of 11 conditions (231) in All and Any plus all 11, against a Dart reading of the seeded facts; sorts, limit, live updates, tag edit, Clear history. Plus providers (5), controller (+3), repository (+1).
- [x] AC2 — `studio_smart_playlist_test` (12) and `smart_playlist_screenshots_test`; screenshot compared (log 2026-12-03), emulator screenshot.
- iOS steps and criteria: N/A (ADR-009).

**Verification:** `dart format .` 0 changed; `flutter analyze` no issues; `flutter test` 2878 passed, 0 failed (emulator closed).
