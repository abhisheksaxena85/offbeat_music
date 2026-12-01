# WI-034 — Album and artist

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Done |
| Depends on | WI-033 |
| Prompt | `../prompts/WI-034.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

Album and artist pages work in both modes with play, shuffle, tracklists and the Studio additions that have local data.

## 2. Scope

**In scope**
- Album: sleeve, glow, title, artist link, year, play, shuffle, tracklist with current track; Studio: quality badge (from file format/bitrate), credits link → Track info (WI-046 placeholder until then)
- Artist: photo (album art collage when no photo), play, popular tracks (by play count), albums; Studio: follow (= pin), similar artists (shared genres)
- Hidden per ADR-008: download button (Album Studio), artist "About"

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-034/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests for play/shuffle, track tap, navigation to artist/album, Studio additions.
- [x] AC2 — Screenshots of the four artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-034: Album and artist`

---

## 6. Before (filled when starting)

Started 2026-12-01. No other WI In Progress; dependency WI-033 Done (and WI-055, which this WI's queues use, Done); ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 Accepted (ADR-009: Android only).

Files that will change and what they do now:

| File | Now |
|---|---|
| `lib/features/library/presentation/` | The Library tab only (WI-033): `shared/` (controller, page wiring, parts, access controller), `simple/`, `studio/` Library views. No Album or Artist screen |
| `lib/features/library/data/library_providers.dart` | Watched `albumProvider(id)`, `albumTracksProvider(albumId)`, `artistProvider(id)` and the artist lists over `CollectionQueries` (WI-023) exist; no screen reads them |
| `lib/app/routes/shell_routes.dart` | `album/:albumId` and `artist/:artistId` below every tab of both shells build `RoutePlaceholderPage` |
| `lib/l10n/app_en.arb` | No Album or Artist strings |
| `test/features/library/presentation/` | Library tests (WI-033); no Album or Artist tests |
| `test/app/routes/route_table_test.dart` (owner approval 2026-12-01, outside the list) | Expects every route but Home, Search, Results and Library to be a placeholder |

Checks at the start (emulator closed, `adb devices` empty): `flutter analyze` → "No issues found!" (11.2 s). `flutter test` → `+1871`, "All tests passed!".

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/4 done: Album controller and Simple layout (`A-S20-Album`). `lib/features/library/presentation/shared/`: `collection_player.dart` (+ `.g.dart`; `CollectionPlayer`, `collectionPlayerProvider`, `shuffleStartRandomProvider`: Play = shuffle off then the songs from the first; Shuffle = shuffle on then the songs from a random one; a tapped song = from it, shuffle as it is; every queue passes its source to `QueueControls.playTracks`, WI-055; reused by the artist in session 3), `album_controller.dart` (+ `.g.dart`; `AlbumContent`, `AlbumController(albumId)`: the watched album + tracks, null when gone; `play`, `shuffle`, `playTrack` with `AlbumPlaySource`), `album_parts.dart` (`AlbumActions`, `AlbumLook`, `AlbumScaffold` (the playing track's glow, top bar, dock room), `AlbumHeader`, `AlbumArtistLink` (24 px artist placeholder face: no artist photos locally), `AlbumTrackList`, gone / failed blocks, `albumLengthText`, `albumDetailsText`), `album_page.dart` (`AlbumPage`: wiring once for both modes; artist link → `artist/:artistId` below the same tab; Studio shows Simple's layout until session 2, by design); `simple/simple_album_view.dart` (`SimpleAlbumView`). Route: `album/:albumId` below every tab of both shells builds `AlbumPage` (`lib/app/routes/shell_routes.dart`, `_baseOf`). 10 strings in `app_en.arb`. **Owner approvals 2026-12-01 (outside the file list):** (1) `test/app/routes/route_table_test.dart` gains the Album case (and the Artist case in session 3); (2) new design component `OffbeatRecordSleeve` in `lib/design/components/music/record_sleeve.dart` (exported from `music.dart`; record colours `#0E0D0C` / `#26221F`, label in `accentFill`, the sleeve's shadow 10 px right / 24 blur / black 35 %), test `test/design/components/music/record_sleeve_test.dart`, `lib/design/README.md` line updated. **Decisions taken (owner may override):** the page keeps the playing track's accent and glow (as the shell and `OffbeatGlow`; one accent source, the S-61 fixed colour stays in one place for WI-039); Play turns shuffle off; Play / Shuffle / a track play without opening Now Playing (as Home, Search, Library); tracklist numbers are positions 1…n; an album with a blank artist tag shows no artist link (BUG-010 decides the placeholder); the artboard's "More options" and album heart are left out (no album options screen, no album likes), logged `Proposed` in BACKLOG. Tests: `record_sleeve_test.dart` (7), `shared/album_controller_test.dart` (8), `simple/simple_album_test.dart` (10: copy, Play / Shuffle / track tap with the album source, current track, artist link and back, gone album, 360 × 640 and 430 × 932 at text × 1.0 and 2.0), `album_screenshots_test.dart` (1). Screenshot `screenshots/WI-034/A-S20-Album.png` compared with `acoustic-3-collections.png`: sleeve, title, artist line, buttons, rows and dock within 1 px; differences: no "More options", no heart (intentional, above), artist face is the placeholder (intentional, no photos), bars still (intentional: the screenshot runs with reduce motion). Checks: `dart format --set-exit-if-changed .` exit 0; `flutter analyze` "No issues found!"; `flutter test` (emulator closed) `+1897`, all passed. CHANGELOG, ARCHITECTURE and "After" at close-out (session 4). Next: session 2 — Album: Studio layout |
| 2026-12-01 | Session 2/4 done: Studio's Album (`B-S20-Album`). `presentation/studio/studio_album_view.dart` (`StudioAlbumView`: 168 px sleeve over a 152 px record, title 16 below, 48 px Play / Shuffle, rows 48 px (the artboard's 46 raised to the target) with length and "more" → Track options (S-34 placeholder), the quality badge after the artist line, "Credits and details" under the tracklist → Track info (S-54 placeholder until WI-046) of the album's first song; `qualityText`, `AlbumCreditsLink`); `presentation/shared/album_quality.dart` (`AudioFormat` from the MIME type, `AudioQuality.of(tracks)`: one format for all files or no badge; bit depth (lossless) or bitrate rounded to kbps (lossy) only when every file has the same, else the format alone). `AlbumActions` gained `onTrackOptions`, `onCredits`; `AlbumLook` gained `rowHeight`, `dockClearance` (Simple 120 − 22, Studio 172 − 22 − the credits target below its text); `AlbumPage` builds `StudioAlbumView` in Studio. 3 strings in `app_en.arb`. **Owner approval 2026-12-01 (outside the file list):** design kit: `OffbeatListRow` / `OffbeatTrackRow` get an optional `minHeight` (default the density's; asserted ≥ 48), `OffbeatBadge` (`lib/design/components/controls/badge.dart`, exported from `controls.dart`); tests `test/design/components/controls/badge_test.dart` (3) and 4 more in `test/design/components/music/list_row_test.dart`; `lib/design/README.md` updated. **Decisions taken (owner may override):** the download button is left out (ADR-008); the credits line is the link alone (release date and record label are not in the tags the scan reads); credits open Track info of the album's first song; an M4A file is labelled "M4A" (AAC or ALAC cannot be told from the MIME type). Tests: `shared/album_quality_test.dart` (5), `studio/studio_album_test.dart` (8: copy and badge, sizes, Play / Shuffle / track with the album source, more → Track options, credits → Track info, artist link, 360 × 640 / 430 × 932 at text × 1.0 / 2.0), `album_screenshots_test.dart` now both artboards. Screenshot `screenshots/WI-034/B-S20-Album.png` compared with `studio-3-collections.png`: sleeve, title, artist line with "FLAC 24-bit", buttons, first row within 1 px; differences: rows 2 px taller each (48 vs 46, owner rule: row 5 is 8 px lower), no download / "More options" / heart (intentional, above), artist face the placeholder, bars still (reduce motion in the screenshot), the credits line below the fold in both. Checks: `dart format --set-exit-if-changed .` exit 0; `flutter analyze` "No issues found!"; `flutter test` (emulator closed) `+1918`, all passed. Next: session 3 — Artist: controller and both layouts |
| 2026-12-01 | Session 3/4 done: Artist, controller and both layouts (`A-S22-Artist`, `B-S22-Artist`); owner asked for sessions 2 and 3 in one go ("continue with session 2, 3"). `presentation/shared/`: `artist_controller.dart` (+ `.g.dart`; `ArtistContent`, `ArtistController(artistId)`: watched artist, songs (album order), 5 popular songs (WI-023: most played), albums (newest first), null when gone; `play` (every song, shuffle off), `shuffle`, `playPopular` (the popular songs from the tapped one), all as `ArtistPlaySource`; `toggleFollow` = `LibraryController.togglePin(ArtistPin)`; `SimilarArtist`, `similarArtistsOfProvider`), `similar_artists.dart` (`genresOf`, `similarArtists`: other artists scored by this artist's song count in each shared genre, ties in the order met, at most 10), `artist_parts.dart` (`ArtistActions`, `ArtistLook`, `ArtistHeader`, `artistPopularSlivers`, `ArtistAlbumsShelf`, `ArtistFansShelf`), `artist_page.dart` (`ArtistPage`: wiring once for both modes; Follow read out); `simple/simple_artist_view.dart`, `studio/studio_artist_view.dart` (Follow / Following beside Play, shuffle as an icon button, "Fans also like"). Album's frame and gone / failed blocks generalised for both screens (`CollectionScaffold`, `collectionStatusSlivers`). Route: `artist/:artistId` builds `ArtistPage` (`shell_routes.dart`); `route_table_test.dart` gains the Artist case (owner approval of session 1). 12 strings in `app_en.arb`. `lib/features/library/README.md` lists the WI-034 files. Test helper `test/features/library/presentation/screenshot_support.dart` (phone, fonts, capture) now shared by both screenshot tests. **Owner approval 2026-12-01 (outside the file list):** `OffbeatArtistCollage` (`lib/design/components/music/artist_collage.dart`, exported from `music.dart`): 4+ sleeves → 2 × 2 square cells in a circle, 1–3 → the newest fills it, none → the artist placeholder; test `test/design/components/music/artist_collage_test.dart` (6); `lib/design/README.md` updated. **Decisions taken (owner may override):** Play / Shuffle play every song by the artist; a popular song plays the popular list from it; Popular shows 5 songs in both modes (the artboards show 4 / 3 samples; the screenshots use those counts); "Fans also like" cards show each artist's newest sleeve (no photos); Follow is announced ("Following {artist}. Pinned to your Library"); "More options" left out (the BACKLOG `Proposed` row now covers the Artist too); "About" left out (ADR-008). Tests: `shared/similar_artists_test.dart` (3), `shared/artist_controller_test.dart` (5), `simple/simple_artist_test.dart` (8), `studio/studio_artist_test.dart` (8: parts, Follow / unfollow stored as a pin, shuffle icon, fans card → artist, four layouts), `artist_screenshots_test.dart` (2). Screenshots `A-S22-Artist.png`, `B-S22-Artist.png` compared with the contact sheets: name, counts, buttons, Popular, rows and Albums within 1 px in both; differences: the picture is the newest sleeve, not a photo (intentional, no artist photos; three albums → one sleeve), no "More options" (intentional), "Fans also like" below the fold in Studio as in the artboard. Checks: `dart format --set-exit-if-changed .` exit 0; `flutter analyze` "No issues found!"; `flutter test` (emulator closed) `+1950`, all passed. Next: session 4 — device check on the Android emulator, "After", CHANGELOG, ARCHITECTURE (snapshot first), close and commit |
| 2026-12-01 | Session 4/4 done: device check on the Pixel_8 API 37 emulator (debug build, the emulator's fictional scanned library; stored settings Studio + light, set by `run-as` and put back): Simple dark: Album from Home's "Recently added" (record, glow, "2001, 10 songs, 1 min", tracklist), a track tap plays the album (current track marked; the database shows each counted play with `source_kind` album and the album's id, and the saved session the same source), the artist link opens the Artist (2 × 2 collage from 4 albums, "4 albums, 40 songs in your library", Popular with the current track, Albums shelf); Studio dark: Album with "FLAC 16-bit" from the scanned files and 48 px rows, "Credits and details" → S-54 placeholder at `/x/home/track/…/info` and back, Artist with Follow → Following (pin stored; unfollowed again afterwards, no pins left), "Fans also like" hidden for an artist whose genres no one shares and shown for Test Artist 2 (Test Artists 3–6), a fan card opens that artist; Studio light: Album with the Ink / Bone Play button. No Flutter exceptions in logcat. Eight `device-android-*.png` saved. Close-out: ARCHITECTURE v1.34 (snapshot `history/ARCH-036-2026-12-01.md`), CHANGELOG, "After", Done in WI and BACKLOG, commit. |

## 8. After (filled when closing)

Closed 2026-12-01 in four sessions (sessions 2 and 3 run together at the owner's request). Android only (ADR-009): every iOS step (simulator run, iOS screenshots, VoiceOver) **N/A (ADR-009)**.

**Owner approvals (2026-12-01), outside the file list:** `test/app/routes/route_table_test.dart` (Album and Artist cases); design kit in `lib/design/components/`: `music/record_sleeve.dart` (`OffbeatRecordSleeve`), `controls/badge.dart` (`OffbeatBadge`), `music/list_row.dart` (optional `minHeight` on `OffbeatListRow` / `OffbeatTrackRow`), `music/artist_collage.dart` (`OffbeatArtistCollage`), their exports (`music.dart`, `controls.dart`), tests in `test/design/components/`, and `lib/design/README.md`.

**Files created**
- `lib/features/library/presentation/shared/`: `collection_player.dart` (+ `.g.dart`), `album_controller.dart` (+ `.g.dart`), `album_parts.dart`, `album_quality.dart`, `album_page.dart`, `artist_controller.dart` (+ `.g.dart`), `similar_artists.dart`, `artist_parts.dart`, `artist_page.dart`
- `lib/features/library/presentation/simple/`: `simple_album_view.dart`, `simple_artist_view.dart`; `studio/`: `studio_album_view.dart`, `studio_artist_view.dart`
- `lib/design/components/music/record_sleeve.dart`, `lib/design/components/music/artist_collage.dart`, `lib/design/components/controls/badge.dart`
- Tests: `test/design/components/music/record_sleeve_test.dart` (7), `test/design/components/music/artist_collage_test.dart` (6), `test/design/components/controls/badge_test.dart` (3); `test/features/library/presentation/shared/album_controller_test.dart` (8), `album_quality_test.dart` (5), `artist_controller_test.dart` (5), `similar_artists_test.dart` (3); `simple/simple_album_test.dart` (10), `simple/simple_artist_test.dart` (8); `studio/studio_album_test.dart` (8), `studio/studio_artist_test.dart` (8); `album_screenshots_test.dart` (2), `artist_screenshots_test.dart` (2), helper `screenshot_support.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-034/`: `A-S20-Album.png`, `B-S20-Album.png`, `A-S22-Artist.png`, `B-S22-Artist.png` (renders); `device-android-album-simple.png`, `device-android-album-playing-simple.png`, `device-android-artist-simple.png`, `device-android-album-studio.png`, `device-android-album-credits-studio.png`, `device-android-artist-studio.png`, `device-android-artist-following-studio.png`, `device-android-artist-fans-studio.png`, `device-android-album-light-studio.png`
- `docs/architecture/history/ARCH-036-2026-12-01.md`

**Files modified:** `lib/app/routes/shell_routes.dart` (`album/:albumId` → `AlbumPage`, `artist/:artistId` → `ArtistPage`, `_baseOf`); `lib/l10n/app_en.arb` (25 strings) and the generated `app_localizations*.dart`; `lib/design/components/music/list_row.dart`, `music.dart`, `controls/controls.dart`, `lib/design/README.md`; `lib/features/library/README.md`; `test/app/routes/route_table_test.dart`; `test/design/components/music/list_row_test.dart` (+4); `docs/architecture/ARCHITECTURE.md` (v1.34), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md` (status; `Proposed` row: "More options" and the album heart), this file. **Deleted:** none.

**Summary.** Album and Artist work in both modes with one route, one controller set and two layouts each (ADR-001). Play plays in order with shuffle off, Shuffle starts at a random song with shuffle on, a tapped song plays from there; every queue passes `AlbumPlaySource` / `ArtistPlaySource` to `QueueControls.playTracks` (WI-055). Studio adds the quality badge, per-row length and "more" (Track options), "Credits and details" (Track info, WI-046 placeholder), Follow (= pin) and "Fans also like" (shared genres). Hidden per ADR-008: the download button and "About". Decisions the owner may override are in the session log lines (shuffle off on Play, credits → first song, 5 popular songs, fan cards by newest sleeve, the page keeps the playing track's accent and glow, blank artist → no link pending BUG-010).

**Acceptance criteria**
- AC1 ✔ — widget tests through the app on the seeded library: Play / Shuffle / track tap with the source (`simple_album_test.dart`, `studio_album_test.dart`, `simple_artist_test.dart`, `studio_artist_test.dart`), navigation album → artist, artist → album, fan card → artist, back, Studio additions (badge, more → Track options, credits → Track info, Follow / unfollow stored as a pin, shuffle icon, Fans also like), gone album / artist, and layout at 360 × 640 and 430 × 932 at text × 1.0 and 2.0 without overflow; controller and pure-logic tests for `CollectionPlayer`, `AlbumController`, `ArtistController`, `AudioQuality`, `similarArtists`.
- AC2 ✔ — the four artboards rendered with the artboards' sample content and compared with `acoustic-3-collections.png` / `studio-3-collections.png`. Differences:
  - `A-S20-Album`: no "More options" and no album heart — intentional (no album options screen or album likes; BACKLOG `Proposed`); artist face is the placeholder — intentional (no artist photos); bars still — intentional (the render runs with reduce motion). Everything else within 1 px.
  - `B-S20-Album`: rows 48 px instead of 46 — intentional (owner's 48 px target rule; row 5 is 8 px lower); no download (ADR-008), no "More options" or heart, placeholder face, still bars — intentional; credits line is the link alone — intentional (release date and label are not read by the scan). Else within 1 px.
  - `A-S22-Artist`: picture is an album sleeve, not a photo — intentional (scope: collage when no photo; 3 albums → the newest sleeve); no "More options" — intentional. Else within 1 px.
  - `B-S22-Artist`: same as A; no "About" — intentional (ADR-008); "Fans also like" cards show sleeves, not photos — intentional. Else within 1 px.
- iOS simulator run and iOS screenshots: N/A (ADR-009).

**Verification** (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` → 440 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → `+1950`, all passed (1871 at the start: +79 = 20 design kit, 59 Album / Artist). Device check on the Pixel_8 API 37 emulator: see the session 4 log line (no Flutter exceptions).
