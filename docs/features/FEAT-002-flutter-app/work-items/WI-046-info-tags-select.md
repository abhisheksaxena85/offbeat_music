# WI-046 — Track info, tag editor and select mode

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-045 |
| Prompt | `../prompts/WI-046.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-005, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

Studio shows a track's technical details and credits, lets the person correct tags inside the app, and supports selecting many tracks for bulk actions.

## 2. Scope

**In scope**
- Track info: format, bitrate, sample rate, size, file path, date added, play count
- Tag editor: title, artist, album, year, track number, artwork (stored as overrides, ADR-005), reset to file tags
- Select mode: long-press to enter, checkboxes, count, bulk bar (add to playlist, play next, add to queue, like)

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-046/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Unit tests for overrides propagating to lists and search.
- [x] AC2 — Widget tests for each screen; screenshots compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-046: Track info, tag editor and select mode`

---

## 6. Before (filled when starting)

Started 2026-12-02 (session 1 of 3: Track info). No other WI In Progress; dependency WI-045 Done (2026-12-02). Android only (ADR-009): iOS criteria are N/A (ADR-009).

Files that will change and what they do now:
- `lib/app/routes/shell_routes.dart`: `…/track/:trackId/info` (S-54) and `…/track/:trackId/tags` (S-53) build `RoutePlaceholderPage` (Studio only, above the shell). Ways in already wired: Track options' "Track info" / "Edit tags" (WI-038), Studio Album's "Credits and details" (WI-034, the album's first song), Studio Now Playing's quality chip (WI-036).
- `lib/features/library/domain/track_repository.dart`, `data/drift_track_repository.dart`: `byId` (a Future) applies the tag override (ADR-005); overrides are stored (`saveOverride`, `deleteOverride`) but nothing in the app writes them yet; no watched read of one song.
- `lib/features/history/domain/play_event_repository.dart`, `data/drift_play_event_repository.dart`, `data/history_providers.dart`: play count per track (`watchPlayCount`, `playCountProvider`); no "last played" for one song.
- Library lists and search (session 2, AC1), the Songs list and S-21 "Add songs" (session 3, select mode).
- `lib/l10n/app_en.arb`, `test/features/**`, `test/app/routes/route_table_test.dart` (standing approval: placeholder → real page).

Baseline (2026-12-02, emulator closed): `flutter analyze` → No issues found; `flutter test` → 2726 passed, 0 failed (03:10). (The test run overlapped the first data-layer edits of this session; nothing failed.)

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Started (session 1/3). Before recorded (analyze clean, 2726 tests passed). |
| 2026-12-02 | S-54 Track info built (`B-S54-TrackInfo`): `TrackInfoPage` / `StudioTrackInfoView` / `track_info_controller.dart` in `features/library/presentation`; the route builds it in place of the placeholder; its tag button opens `…/track/:id/tags` (still the placeholder until session 2). New data: `TrackRepository.watchById` (so a tag edit shows at once), `PlayEventRepository.watchLastPlayed` + `lastPlayedProvider` (newest row, not `max(played_at)`: drift's aggregate on a text-stored date dropped the milliseconds). The fake `RecordingHistory` in `test/features/player/data/play_history_recorder_test.dart` got the new method. |
| 2026-12-02 | Decisions (recommended option taken, owner rule): (1) **ReplayGain shown**: the artboard is a scrolling list of name / value lines and the real Credits group has fewer lines than the drawn four, so a "ReplayGain" line fits in the file group, only when the file has a gain tag ("Track −6.5 dB, album −7.1 dB"). (2) **Credits** shows what the scan reads: Album artist (when it differs from the artist), Genre, Track ("Disc 2, track 7" from disc 2), Released (year); "Written by", "Produced by", "Label" and a full release date are not read by the scan → BACKLOG row `Proposed` (composer via MediaStore / retriever, schema change). (3) **Location** is the folder path then the file name (scope: "file path"), the phone's storage unnamed, a card named "SD card". (4) Format writes bit depth only for lossless files (lossy: sample rate; bitrate has its own line); unknown values leave their line out; "Last played" is left out before the first play. (5) Sample rate sits in the Format line, as drawn. |
| 2026-12-02 | Route test: `test/app/routes/route_table_test.dart` expects `TrackInfoPage` at `…/track/7/info` (standing approval 2026-12-02: placeholder → real page). Generated: `build_runner` regenerated `lib/features/player/data/playback_settings_providers.g.dart` (stale doc comment from WI-043); kept, to be committed with this WI (standing rule). READMEs of `features/library` and `features/history` updated. |
| 2026-12-02 | Screenshot `screenshots/WI-046/B-S54-TrackInfo.png` (test `track_info_screenshots_test.dart`, the artboard's song through the app's formatting) compared with `previews/studio-5-tools.png`: top bar, 64 px sleeve header, groups, captions, 44 px lines and type match. Differences: Credits lines are the tags' (Genre, Track, Released "2025") instead of Written by / Produced by / Label / "14 March 2025" (intentional, decision 2); Location ends with the file name and wraps to two lines (intentional, decision 3); the tag button's target is 48 (owner rule). Emulator run left for the WI's close (session 3), as in WI-045. |
| 2026-12-02 | Verification (session 1): `dart format --set-exit-if-changed .` → 0 changed; `flutter analyze` → No issues found; `flutter test` → 2751 passed, 0 failed (emulator closed). New tests: `track_info_controller_test` (13: the artboard's song, Format lossless / lossy / unknown, Bitrate, Size, Location phone / card / partial, ReplayGain, Credits, Your listening), `studio_track_info_test` (9: from Track options, Back / Edit tags, from Album's Credits and details, a tag override shown at once, a gone song, 360 × 640 / 430 × 932 at text × 1 and × 2), `track_info_screenshots_test`, `drift_track_repository_test` (`watchById`), `drift_play_event_repository_test` (`watchLastPlayed`). |
| 2026-12-02 | Session 1/3 done: S-54 Track info (`B-S54-TrackInfo`) built and reached from Track options' "Track info", Studio Album's "Credits and details" and Now Playing's quality chip, with format, bitrate, sample rate, size, path, date added, play count, last played and ReplayGain (when tagged); screenshot compared; not committed (one commit per WI, last session); next: session 2 — Tag editor |
| 2026-12-02 | Session 2/3 started (Tag editor). `docs/work-items/BACKLOG.md` had been overwritten by a stale editor buffer (session 1's edits gone); rebuilt from HEAD plus session 1's two edits (owner: "go"). Credits row marked **Decided: not in v1 (owner, 2026-12-02)** (possible later: read them with WI-042's tag reader). |
| 2026-12-02 | **ADR-010** (`docs/decisions/ADR-010-tag-edits-regroup-albums-artists.md`, Accepted, owner chose "Move to matching group"): an album / artist edit moves the song into the unedited album with that title and album artist (artist with that name), else the songs edited alike form an app-made `tag:<n>` album / artist (`MediaSource.tag`); effective ids computed in SQL (`library_query_support.dart`), collections rebuilt after each scan and edit (`LibraryCollectionsSync`), app-made albums copy their first song's album artwork. Row added to `docs/decisions/README.md` (outside the files list; part of the owner-approved ADR). |
| 2026-12-02 | S-53 Tag editor built (`B-S53-TagEditor`): `TagEditorPage` / `StudioTagEditorView` / `tag_editor_controller.dart`, reached from Track options' "Edit tags" and Track info's tag button; the route builds it in place of the placeholder. Save → `TagEdits.save` (override per ADR-005; search follows through the `tag_overrides` FTS triggers; lists through watched queries; albums / artists per ADR-010) → `QueueControls.refresh` → `OffbeatAudioHandler.updateMediaItem` (queue, Now Playing and the media notification; `CurrentTrack.updateShouldNotify` now `!identical`, since `MediaItem ==` compares ids only). Rescans keep overrides (a changed file keeps its edits; Reset then shows the new file tags). Artwork picked with WI-035's picker (`image_picker`), kept in `<app support>/track_artwork/` (`PlaylistCoverStore` gained a `folder` parameter). |
| 2026-12-02 | Decisions (recommended option taken, owner rule): (1) **Disc and Genre left out** of the editor: `tag_overrides` has no columns for them → BACKLOG row `Proposed` (schema change). (2) An emptied field means the file's tag (no edit). (3) Reset to file tags fills the form with the file's values; Save then removes the override (so Close still cancels). (4) Year 1–9999 and Track 1–999, digits only, error under the field. (5) A chosen picture shows on the song wherever its sleeve is drawn (`songArtwork`): song rows of Library, Home (Studio, Simple), Artist, Genre, Playlist, Search, History, plus Track options and Track info; album cards keep the album's artwork. Files touched outside `features/library`: `features/player/data` (`offbeat_audio_handler.dart`, `queue_controls.dart`, `playback_providers.dart`), `features/player/presentation/shared/now_playing_controller.dart`, `features/playlists/data/like_providers.dart`, the song rows in `features/home`, `features/search`, `features/history` presentation (all within the files list). |
| 2026-12-02 | Route test: `test/app/routes/route_table_test.dart` expects `TagEditorPage` at `…/track/7/tags` (standing approval 2026-12-02). Generated: `tag_edits.g.dart`, `tag_editor_controller.g.dart`, `now_playing_controller.g.dart`, `playback_providers.g.dart`, `lib/l10n/app_localizations*.dart`; `playback_settings_providers.g.dart` regenerated earlier (session 1), kept. `drift_track_repository_test` updated for ADR-010 (two override tests now expect `tag:101`). READMEs of `features/library` and `features/player` updated. |
| 2026-12-02 | Screenshot `screenshots/WI-046/B-S53-TagEditor.png` (test `tag_editor_screenshots_test.dart`) compared with `previews/studio-5-tools.png`: top bar (close, title, Save), 96 px artwork with Change artwork, labelled fields, file line and type match. Differences: no Disc and Genre fields, so Year and Track sit two across (intentional, decision 1); Reset to file tags shows only when the fields differ from the file's tags; targets 48 (owner rule). |
| 2026-12-02 | Verification (session 2): `dart format --set-exit-if-changed .` → 0 changed; `flutter analyze` → No issues found; `flutter test` → 2793 passed, 0 failed (emulator closed). New tests: `tag_edits_test` (16: lists and search; joining an existing album, a new `tag:` album with copied artwork, same title by another artist kept apart, a whole album renamed, artist moves and a new artist, reset; a changed file keeps its edits, a full rescan keeps app-made albums, a removed song; artwork pick / replace / reset), `tag_editor_controller_test` (9), `studio_tag_editor_test` (12: from Track options and Track info, Save shown in Track options / Track info / the Library / the playing song, an album and artist move, Year / Track errors, Reset, Close, a gone song, artwork, sizes and text scale), `tag_editor_screenshots_test`, `queue_controls_test` (`refresh`, 3), `playback_providers_test` (the playing song re-sent with new tags notifies). ARCHITECTURE and CHANGELOG are left for the WI's close (session 3), as in session 1. |
| 2026-12-02 | Session 2/3 done: S-53 Tag editor (`B-S53-TagEditor`) built: title, artist, album, year, track number and artwork as overrides (ADR-005) with Reset to file tags, reached from Track options' "Edit tags" and Track info; edits show in lists, search, Now Playing and the media notification, regroup albums / artists (ADR-010), and survive rescans; screenshot compared; Disc / Genre logged `Proposed`; not committed; next: session 3 — Select mode and close |
| 2026-12-02 | Session 3/3 started (Select mode and close). BACKLOG "Currently in progress" set to session 3 of 3. |
| 2026-12-02 | S-75 Select mode built (`B-S75-SelectMode`): `select_mode.dart` (rules and bulk actions), `select_mode_page.dart` (wiring, `openSelectMode`), `select_parts.dart` (top bar, title, checkbox rows, bulk bar), `StudioSelectView`, `SimpleSelectView`. Ways in: Studio Library's Songs list (a song's long-press, with a screen-reader "Select" action, and a Select tool `list-checks` on the Songs list), a Studio playlist's sort row (Select), and a playlist's "Add songs" (`circle-plus` at the end of the Play / Shuffle row; an app playlist that is not smart; both modes, per the owner's 2026-12-02 decision on WI-035's row: Library's songs in Select mode with one action, "Add to <playlist>"). Bar: Add to playlist (S-35 for the selection), Play next, Add to queue, Like (Unlike when every selected song is liked); each reads out what it did and leaves Select mode. |
| 2026-12-02 | Decisions (recommended option taken, owner rule): (1) **No route for Select mode**: a route would touch `test/app/routes/*` (outside the files list: route counts, S-75 listed as "not routed") and go against WI-027's table (S-75 is a state inside lists); it opens as a page on the root navigator, as the sheets do, covering the dock with the bulk bar as the artboard draws. (2) **Bar actions as scoped** (add to playlist, play next, add to queue, like): the artboard's Download is hidden (ADR-008), Remove → BACKLOG `Proposed`. (3) **No accent on selection**: ticks in `text-1`, selected rows on `surface-2` (§2.2 does not list them; as S-35's ticks, WI-035). (4) **Top bar stays** while the list scrolls (the artboard scrolls it): leave, count and Select all stay in reach; a long-pressed song below the bar's top is scrolled to (found on the emulator: a song already in view moved the title away; fixed, test added). (5) **Library's Select tool on the Songs list only** (the others hold albums, artists, playlists); other song lists (album, artist, genre, search, history) have no Select mode → BACKLOG `Proposed`. (6) Like likes only songs not liked yet (a liked song keeps its place in Liked songs); a song twice in a playlist is two rows. (7) Simple's layout (no artboard): Studio's in Simple's density, display-l, a stadium bar. |
| 2026-12-02 | Test change outside the new files: `test/features/library/presentation/studio/studio_library_test.dart` "grid toggle" scrolled back to "Show as grid" with `scrollUntilVisible` only, which stopped with the button partly off screen once the Songs heading had a fourth tool; added `ensureVisible` (as `showChip` does). Generated: `select_mode.g.dart`, `lib/l10n/app_localizations*.dart` (25 strings). The arb was first rewritten whole by a script (compact placeholder entries reformatted); rebuilt as HEAD plus the appended keys, so its diff is additions only. |
| 2026-12-02 | Screenshot `screenshots/WI-046/B-S75-SelectMode.png` (test `select_mode_screenshots_test.dart`, the artboard's list) compared with `previews/studio-7-states.png`: top bar (x, "3 selected", Select all), "Monday, gently" in display-m with "11 min 38 s selected", 52 px rows with 22 px marks, 40 px sleeves, lengths, the bar on the dock surface 12 px from the sides with 60 px actions: match. Differences: ticks `text-1` and selected rows `surface-2` instead of the accent (intentional, decision 3); bar actions Add to queue / Like instead of Download / Remove (intentional, decision 2); "Borrowed Sunlight" and "Loose Change" sleeves are stand-ins (the sample set has no `sunlight` / `postcards`); the top bar stays when scrolling (intentional, decision 4); targets 48 (owner rule). Emulator (Pixel_8 API 37, Studio, light theme): `B-S75-SelectMode-light-emulator.png`: long-press, two more taps, "3 selected", "8 s selected", the bar over the dock; Play next leaves to the Library; no Flutter exceptions in logcat. Emulator closed for the tests. |
| 2026-12-02 | Verification (session 3, emulator closed): `dart format --set-exit-if-changed .` → 665 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 2820 passed, 0 failed (03:24). New tests: `select_mode_test` (12: selection by key, order, Select all / none, rows that leave the list, the 11 min 38 s length, length text, Like / Unlike rule, play next / add to queue in the queue, like keeps earlier dates, unlike, add to a playlist's end), `studio_select_mode_test` (14: long-press, a far-down song shown, taps and Select all, the Songs Select tool and the screen-reader action, Add to queue / Play next, Like / Unlike, Add to playlist, a playlist's Select and Add songs, a smart playlist without Add songs, Simple, four sizes × text scales with tap targets), `select_mode_screenshots_test`. |
| 2026-12-02 | Session 3/3 done: S-75 Select mode built (long-press, checkboxes, count, bulk bar: add to playlist, play next, add to queue, like) with a playlist's Add songs in both modes; screenshot and emulator compared; ARCHITECTURE v1.51 (snapshot ARCH-053), CHANGELOG, BACKLOG; WI-046 closed. |

## 8. After (filled when closing)

Closed 2026-12-02 (three sessions, one commit).

**Files created**
- Library data: `lib/features/library/data/tag_edits.dart` (+ `.g.dart`), `data/source/library_collections_sync.dart`
- Library presentation: `shared/track_info_controller.dart` (+ `.g.dart`), `track_info_page.dart`, `tag_editor_controller.dart` (+ `.g.dart`), `tag_editor_page.dart`, `song_artwork.dart`, `select_mode.dart` (+ `.g.dart`), `select_mode_page.dart`, `select_parts.dart`; `studio/studio_track_info_view.dart`, `studio_tag_editor_view.dart`, `studio_select_view.dart`; `simple/simple_select_view.dart`
- Tests: `test/features/library/data/tag_edits_test.dart`; `presentation/shared/track_info_controller_test.dart`, `tag_editor_controller_test.dart`, `select_mode_test.dart`; `presentation/studio/studio_track_info_test.dart`, `studio_tag_editor_test.dart`, `studio_select_mode_test.dart`; `presentation/track_info_screenshots_test.dart`, `tag_editor_screenshots_test.dart`, `select_mode_screenshots_test.dart`
- Screenshots: `docs/features/FEAT-002-flutter-app/screenshots/WI-046/B-S54-TrackInfo.png`, `B-S53-TagEditor.png`, `B-S75-SelectMode.png`, `B-S75-SelectMode-light-emulator.png`
- `docs/decisions/ADR-010-tag-edits-regroup-albums-artists.md` (Accepted), `docs/architecture/history/ARCH-053-2026-12-02.md`

**Files modified**
- Library: `domain/media_id.dart` (`tag:` source), `domain/tag_override.dart` (`between`), `domain/track_repository.dart` (`watchById`, `fileTrack`); `data/drift_track_repository.dart`, `data/library_query_support.dart` (effective album / artist ids), `data/track_rows.dart`, `data/drift_library_listings.dart`, `data/drift_collection_queries.dart`, `data/source/library_scanner.dart`, `data/source/library_rows.dart`, `data/source/artwork_cache.dart` (`copy`); presentation `shared/library_page.dart`, `library_parts.dart`, `playlist_page.dart`, `playlist_parts.dart`, `track_options.dart`, `artist_parts.dart`, `studio/studio_library_view.dart`, `studio_genre_view.dart`, `studio_playlist_editor_view.dart` (`PlaylistLabelledField`: hint, number keyboard, error); `README.md`
- History: `domain/play_event_repository.dart`, `data/drift_play_event_repository.dart`, `data/history_providers.dart` (+ `.g.dart`) (`watchLastPlayed`, `lastPlayedProvider`), `presentation/studio/history_view.dart` (song sleeves); `README.md`
- Player: `data/offbeat_audio_handler.dart` (`updateMediaItem`), `data/queue_controls.dart` (`refresh`), `data/playback_providers.dart` (+ `.g.dart`; `CurrentTrack.updateShouldNotify`), `presentation/shared/now_playing_controller.dart` (+ `.g.dart`); `data/playback_settings_providers.g.dart` (regenerated: stale doc comment from WI-043, kept); `README.md`
- Playlists: `data/like_providers.dart` (`PlaylistCoverStore` folder)
- Home and search song sleeves: `home/presentation/simple/simple_home_page.dart`, `studio/studio_home_page.dart`, `search/presentation/shared/search_parts.dart`
- `lib/app/routes/shell_routes.dart` (`…/track/:id/info` and `…/tags` → real pages)
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`)
- Tests: `test/app/routes/route_table_test.dart` (standing approval), `test/features/library/data/drift_track_repository_test.dart` (ADR-010 ids), `test/features/history/data/drift_play_event_repository_test.dart`, `test/features/player/data/play_history_recorder_test.dart`, `playback_providers_test.dart`, `queue_controls_test.dart`, `test/features/library/presentation/studio/studio_library_test.dart`
- Docs: this file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.51), `docs/decisions/README.md` (ADR-010 row; with the owner's ADR approval)

**Files deleted:** none.

**Summary:** Studio shows a song's file details, credits and listening (S-54), corrects its tags in the app (S-53: title, artist, album, year, track number, a picked picture; stored as overrides, ADR-005; lists, search, Now Playing and the notification follow; album and artist edits move the song between groups, ADR-010; edits survive rescans; Reset to file tags), and selects many songs for bulk actions (S-75: long-press, checkboxes, count and length, Select all, bar with add to playlist, play next, add to queue, like), with a playlist's "Add songs" in both modes. No package added.

**Verification (2026-12-02, emulator closed for tests)**
- `dart format --set-exit-if-changed .` → 665 files, 0 changed
- `flutter analyze` → No issues found
- `flutter test` → 2820 passed, 0 failed (03:24); baseline 2726, 94 new
- Android emulator (Pixel_8 API 37): Select mode run in session 3 (see the log); S-54 and S-53 were compared from their renders (sessions 1–2); iOS: N/A (ADR-009)

**Acceptance criteria**
- AC1 ✔ — overrides propagating to lists and search: `tag_edits_test` (16: lists and search, album and artist regrouping, rescans, artwork), `studio_tag_editor_test` (Save shown in Track options, Track info, the Library and on the playing song), `drift_track_repository_test`, `queue_controls_test` (`refresh`), `playback_providers_test`.
- AC2 ✔ — widget tests for each screen: `studio_track_info_test` (S-54), `studio_tag_editor_test` (S-53), `studio_select_mode_test` (S-75), each with 360 × 640 / 430 × 932 at text × 1 and × 2; screenshots `B-S54-TrackInfo.png`, `B-S53-TagEditor.png`, `B-S75-SelectMode.png` compared with `previews/studio-5-tools.png` / `studio-7-states.png`, differences listed in the log (each intentional, with its reason) plus the emulator capture of S-75.
- iOS criteria and steps: N/A (ADR-009).
