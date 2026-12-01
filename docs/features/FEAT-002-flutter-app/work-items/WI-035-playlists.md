# WI-035 — Playlists: playlist, new/edit, add to playlist

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-034 |
| Prompt | `../prompts/WI-035.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-02 |

## 1. Objective

People can create, edit, reorder and delete playlists, add tracks in one tap, and Liked songs works as a playlist.

## 2. Scope

**In scope**
- Playlist page (also Liked songs): cover (mosaic of first 4 sleeves or chosen image), play, shuffle, tracks, reorder, remove; Studio: sort
- New/edit: Simple = name sheet; Studio = cover, name, description
- Add to playlist sheet: recent playlists, search, "New playlist", added confirmation
- Delete playlist with undo snackbar
- Hidden per ADR-008: download, collaborators (Playlist Studio), collaborative switch (New playlist Studio)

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
| pubspec.yaml | Modify (image_picker, for the Studio cover only) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-035/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for create, rename, reorder (drag), remove with undo, add-to-playlist from a track.
- [x] AC2 — Screenshots of the six artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-035: Playlists: playlist, new/edit, add to playlist`

---

## 6. Before (filled when starting)

Started 2026-12-01 (session 1 of 4). No other WI In Progress; dependency WI-034 Done (2026-12-01); ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 Accepted (ADR-009: Android only).

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/app/routes/shell_routes.dart` | `playlist/:playlistId` (S-21) below every tab is a `RoutePlaceholderPage`; so are `new-playlist`, `playlist/:id/edit` (S-63) and `add-to-playlist` (S-35) |
| `lib/features/playlists/domain/playlist_repository.dart`, `playlist_entry.dart` | `PlaylistRepository`: create, byId, all, update, delete, entries, insert, move, removeEntry; nothing watched; no type pairing an entry with its track |
| `lib/features/playlists/data/drift_playlist_repository.dart` | drift implementation of the above |
| `lib/features/playlists/data/like_providers.dart` | likes and "Liked songs" providers; no playlist provider exists (no screen reads app playlists' tracks yet) |
| `lib/features/history/domain/play_source.dart` | `PlaySource`: album, artist, app playlist (int id), Liked songs, other; a daily mix cannot be a source |
| `lib/features/library/data/drift_library_listings.dart` | `recentSources` switches over every `PlaySource` |
| `lib/features/search/presentation/shared/search_screen_controller.dart` | `canPlay` is false for a playlist top result (no play button: "an app playlist's songs are read by its own screen, S-21") |
| `lib/features/library/presentation/**`, `lib/features/library/README.md` | Album and Artist (WI-034); no Playlist page |
| `lib/l10n/app_en.arb` | no playlist page strings |
| `test/features/**` | no playlist page tests |

**Current results (2026-12-01, before any change)**

- `flutter analyze`: No issues found (11.3 s).
- `flutter test`: All tests passed (+1950), emulator closed.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Session 1/4 done: Playlist page (S-21, `A-S21` / `B-S21`) in `features/library/presentation` for app playlists, Liked songs and daily mixes (`playlist/mix:<id>`, read-only; BACKLOG row of 2026-12-01: S-21 part closed): shared `PlaylistController`, cover = chosen image or 2 × 2 mosaic, Play / Shuffle / row with the list's source (WI-055; new `DailyMixPlaySource`, stored as playlist `mix:<id>`), long-press drag reorder (custom order only), swipe remove with undo bar (Liked songs: unlike / like again with its time; no reorder: likes have no stored order), Studio sort (Custom order, A to Z, Artist, Album, Date added; none for a mix); download and collaborators hidden (ADR-008); Search's playlist top result now plays it (as the playlist); watched playlist reads + providers in `features/playlists`; tests (controller, both modes, search, repository, PlaySource) and comparison screenshots `A-S21-Playlist.png` / `B-S21-Playlist.png`. Left out, logged `Proposed`: "Add songs" (no destination designed), daily mixes in "Jump back in"; "More options" comes with session 2; no tick as a dragged row passes another (Flutter's reorderable list gives no such callback; ticks on pick-up and drop). Owner approval 2026-12-02: `test/app/routes/route_table_test.dart` (outside the file list) now expects `PlaylistPage` at `playlist/7`, as for WI-034. Test helper `screenshot_support.dart` takes the folder, so WI-035's PNGs go to `screenshots/WI-035/`. Verification: `dart format --set-exit-if-changed .` clean, `flutter analyze` no issues, `flutter test` all passed (+1993, emulator closed). Next: session 2 — New / edit playlist |
| 2026-12-02 | Session 2/4 done: New / edit playlist (S-63). Simple: the name sheet (`PlaylistNameSheet`: title, focused name field with the list icon, Cancel / Create off while blank) from the Library's New playlist (was the `new-playlist` route; `simple_library_test` updated) and the playlist's new "More options" → Rename; the `new-playlist` / `edit` routes in Simple show the same sheet under the top bar (the dock covers the bottom). Studio: full editor at `new-playlist` and `playlist/:id/edit` (`StudioPlaylistEditorView`: close without saving, Create / Save, 96 px cover with Change cover and "Made from your songs", Name, Description); Create opens the new playlist in place of the editor. `PlaylistEditing` (trimmed names, blank description = none), `PlaylistCoverStore` (picked picture copied to `<app support>/playlist_covers/`, the replaced one deleted), `PlaylistRepository.restore` (for session 4's undo). Package: `image_picker` 1.2.4 (latest stable, named in this WI's file list; Android's system photo picker, no permission or manifest change); `flutter pub get` also regenerated the linux / macos / windows plugin registrants (generated from the allowed pubspec change; `ios/` untouched). Owner approval 2026-12-02: `route_table_test.dart` also expects the editor at `new-playlist`, `playlist/7/edit` and (session 3) the sheet at `add-to-playlist`. Left out: "Let friends add songs" and "Download to this phone" (ADR-008), "Add a few songs" (not in scope). Comparison render `B-S63-NewPlaylist.png` (differences: the dock floats over it, the artboard draws none; `mix-rain` stands in for the kit's missing `mix-radio`). Tests: editor unit tests, Simple and Studio editor in the app, cover picking on a router of its own. Next: session 3 — Add to playlist |
| 2026-12-02 | Session 3/4 done: Add to playlist (S-35), one sheet for both modes at `…/track/:trackId/add-to-playlist` (`AddToPlaylistSheetPage`: a modal sheet on the root navigator, scrim, drag to close, no slide with reduce motion). Title and Done, "Find a playlist" (each word starts a word of the name; "No playlist called …"), "New playlist" (the name sheet; makes the playlist with the song in it), Liked songs (like / unlike), then app playlists that are not smart, most recently changed first, order kept while the sheet is open. One tap adds the song ("Added", ticked, read out), a second tap takes that addition back. Differences, intentional: the tick is `text-1`, not the accent (§2.2 does not list it); Studio's "New playlist" here is the name sheet, not the full editor (`B-S35` links to `B-S63`: from a song a name is all that is needed, P12); rows show a chosen cover or the placeholder (the list carries no songs for a mosaic, as the Library's rows). Entry point: Track options (S-34) is WI-038's; until then the route is reached directly (tests). Tests: `add_to_playlist_test.dart` (parts, add / take back, Liked songs, find, new playlist, Done, Studio, 2 sizes × 2 text scales); `route_table_test.dart` expects the sheet (owner approval 2026-12-02). Next: session 4 — delete with undo, screenshots, close |
| 2026-12-02 | Session 4/4 done: Delete playlist ("More options" → Delete playlist: back to where it was opened, deleted, "Deleted …" with Undo; Undo restores it with its id, times and entries via `PlaylistRepository.restore`, so pins and plays find it; the cover file is removed once the bar goes without Undo). The undo bar moved to the root overlay (`UndoBar`), so it stays when the playlist screen goes; song removals use it too. Defect found on the emulator and fixed in this WI (own code, not logged as a BUG): the bar's text had Flutter's "missing Material" underline in the overlay; it now sits on a transparent `Material`, with a test. Comparison renders for all six artboards (the test phone can now draw a sheet over the dock) and emulator screenshots (Pixel_8, API 37; a test playlist seeded into a copy of the emulator's database, original data and Studio + light settings restored after). WI closed |

## 8. After (filled when closing)

Closed 2026-12-02 after four sessions (execution log above). Android only (ADR-009).

**Files created**
- `lib/features/library/presentation/shared/`: `playlist_controller.dart` (+ `.g.dart`), `playlist_parts.dart`, `playlist_page.dart`, `playlist_editor.dart` (+ `.g.dart`), `playlist_editor_page.dart`, `add_to_playlist.dart` (+ `.g.dart`), `undo_bar.dart`
- `lib/features/library/presentation/simple/simple_playlist_view.dart`; `lib/features/library/presentation/studio/studio_playlist_view.dart`, `studio_playlist_editor_view.dart`
- `test/features/library/presentation/`: `shared/playlist_controller_test.dart`, `shared/playlist_editor_test.dart`, `shared/add_to_playlist_test.dart`, `simple/simple_playlist_test.dart`, `simple/simple_playlist_editor_test.dart`, `studio/studio_playlist_test.dart`, `studio/studio_playlist_editor_test.dart`, `playlist_screenshots_test.dart`
- `docs/architecture/history/ARCH-037-2026-12-02.md`, `ARCH-038-2026-12-02.md`; `docs/features/FEAT-002-flutter-app/screenshots/WI-035/` (6 artboard renders, 10 emulator screenshots)

**Files modified**
- `lib/app/routes/shell_routes.dart` (Playlist, New / Edit playlist, Add to playlist sheet), `lib/app/routes/README.md`
- `lib/features/playlists/domain/playlist_repository.dart`, `playlist_entry.dart` (`PlaylistTrack`); `lib/features/playlists/data/drift_playlist_repository.dart` (watchById, watchEntries, restore), `like_providers.dart` (+ `.g.dart`: playlist providers, `PlaylistCoverStore`)
- `lib/features/history/domain/play_source.dart` (`DailyMixPlaySource`); `lib/features/library/data/drift_library_listings.dart` (its case)
- `lib/features/library/presentation/shared/collection_player.dart` (`playAt`), `library_page.dart` (Simple's New playlist sheet); `lib/features/library/README.md`
- `lib/features/search/presentation/shared/search_screen_controller.dart` (+ `.g.dart`: playlist top result plays)
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`); `pubspec.yaml`, `pubspec.lock` (`image_picker` 1.2.4); generated by `pub get`: `linux/flutter/generated_plugin_registrant.cc`, `generated_plugins.cmake`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin_registrant.cc`, `generated_plugins.cmake`
- Tests: `test/app/routes/route_table_test.dart` (owner approvals 2026-12-02), `test/features/history/domain/play_source_test.dart`, `test/features/playlists/data/drift_playlist_repository_test.dart`, `test/features/search/presentation/shared/search_screen_controller_test.dart`, `test/features/search/presentation/simple/simple_search_test.dart`, `test/features/library/presentation/simple/simple_library_test.dart`, `test/features/library/presentation/screenshot_support.dart` (folder and sheet parameters)
- Docs: this WI, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.35, v1.36)

**Files deleted:** none.

**Summary:** S-21 Playlist (app playlists, Liked songs, daily mixes), S-63 New / Edit playlist (Simple name sheet, Studio editor), S-35 Add to playlist, delete with undo, in both modes from one controller set per screen (ADR-001). Every queue carries its source (WI-055).

**Verification (2026-12-02, emulator closed)**
- `dart format --set-exit-if-changed .`: 461 files, 0 changed.
- `flutter analyze`: No issues found.
- `flutter test`: All tests passed, +2037 (1950 before; 87 new).
- Emulator (Pixel_8, API 37, debug build): Simple and Studio, dark: playlist, remove + Undo, New playlist sheet and editor, Edit, sort sheet, options, delete + Undo (playlist back with 12 songs), a daily mix; no exceptions in `logcat -s flutter`. iOS simulator: N/A (ADR-009).

**Acceptance criteria evidence**
- AC1: create (`simple_playlist_editor_test` "New playlist…", "the new-playlist route…"; `studio_playlist_editor_test` "…Create makes the playlist…", "a picked picture…"; `add_to_playlist_test` "New playlist…"), rename (`simple_playlist_editor_test` "More options → Rename…", `studio_playlist_editor_test` "More options → Edit playlist…"), reorder by drag (`simple_playlist_test` "reorder: a long press…", plus Move up for screen readers; `playlist_controller_test` "move…"), remove with undo (`simple_playlist_test` "remove: … Undo…", Liked songs unlike / undo, delete + Undo), add to playlist from a track (`add_to_playlist_test` "one tap adds the song…", Studio).
- AC2: `screenshots/WI-035/` A- and B-S21, A- and B-S63, A- and B-S35 (`playlist_screenshots_test.dart`, `WRITE_SCREENSHOTS=true`) and the `device-android-*.png` set. Differences:
  - S-21: no download button or collaborators row in Studio — intentional (ADR-008); no "Add songs" — intentional (not in scope; owner decision logged `Proposed`); no "Find in playlist" / "Select" in Studio's sort row — intentional (not in scope; Select is S-75, WI-046); the dock shows the Home tab (test phone) — intentional (harness, as WI-034); `summer` / `lanterns` stand in for the kit's missing `sunlight` / `postcards` sleeves — intentional; the details read the real songs and length (the render uses 24 songs so it reads as drawn).
  - Liked songs and mixes on S-21 show the mosaic, while Home and the Library show the design's `liked` / mix sleeves — intentional (WI scope: "mosaic of first 4 sleeves or chosen image"); cells of albums without artwork stay `surface-3` (seen on the emulator).
  - S-63 (B): no "Let friends add songs" / "Download to this phone" — intentional (ADR-008); no "Add a few songs" — intentional (not in scope); the dock floats over the editor (the artboard draws none; the route lives below a tab) — intentional; `mix-rain` stands in for `mix-radio`.
  - S-63 (A): the render shows a playlist behind the sheet (the artboard shows the Library) and the field unfocused (focus needs a live frame; the emulator shows the accent outline) — intentional (harness).
  - S-35: the tick is `text-1`, not the accent — intentional (§2.2 does not allow it there); rows show a chosen cover or the placeholder, not the playlist's sleeves — intentional (the list carries no songs, as the Library's rows); Studio's "New playlist" from the sheet is the name sheet, not the full editor — intentional (P12, one quick step); a playlist behind instead of an album — intentional (harness). Not reachable on the device until S-34 (WI-038) links it.
  - Reorder haptics: a tick on pick-up and drop, not as the row passes others — intentional (Flutter's reorderable list gives no such callback).

**Residual risks / follow-up**
- S-34 Track options (WI-038) must push `…/track/:trackId/add-to-playlist` for its "Add to playlist" item (BACKLOG note).
- If the app is killed during the 6 s after a delete, the deleted playlist's cover file stays in `playlist_covers/` (a stray file, no user effect).
- Owner decisions logged `Proposed`: "Add songs" on S-21; daily mixes in "Jump back in".
