# BUG-010 — An album whose artist tag is missing reads "Album by" with nothing after it

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done (bug-fix phase 2/16; option A) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-033 (found in session 3 on the API 37 emulator), WI-032 (Search shows the same line), WI-022 (`trackFromMediaStore` stores a missing artist blank) |
| Prompt | Owner's session prompt "Bug-fix phase 2/16 · BUG-010" (2026-12-04): option A |
| Related ADR | none |
| Created | 2026-12-01 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

## 1. Objective

An album without an artist tag never shows a sentence cut short: the Library's rows and tiles, and Search's album rows and top-result card, show a placeholder for the missing artist (or leave the artist out), as WI-022 intends ("a missing artist or album is stored blank; screens show their own placeholder").

## 2. Steps to reproduce

1. Put an audio file with no artist tag on the phone (the API 37 emulator's dev library has one: album "a004") and let Offbeat scan it.
2. Library (either mode) → Albums: its row reads "a004" / "Album by". Studio's grid tile and a pinned album tile with a sub-line do the same.
3. Search for "a004": the album row and the top-result card read "Album by".

## 3. Evidence

- WI-033 session 3 device check (2026-12-01, Pixel_8 API 37 emulator, debug build): `docs/features/FEAT-002-flutter-app/screenshots/WI-033/device-android-library-simple.png` (row "a004 — Album by") and `device-android-grid-studio.png` (tile "a004 — Album by").
- Code: `lib/features/library/data/source/media_store_music_source.dart` (`trackFromMediaStore` doc comment: a missing artist is stored blank, "screens show their own placeholder"); `lib/features/library/presentation/shared/library_parts.dart` (`l10n.libraryAlbumBy(album.artist)` in `pinnedEntries` / `listEntries`); `lib/features/search/presentation/shared/search_parts.dart` (`l10n.searchAlbumBy(album.artist)`, two places). Home's "Recently added" shelf already leaves a blank artist out (no sub-line under "a004").
- Song rows with a blank artist show an empty sub-line (not checked on the device in this session).

## 4. Suspected cause and options

- Cause: the "Album by {artist}" strings were written for tagged albums; no screen applies WI-022's placeholder rule.
- Options: (A) a shared "Unknown artist" string, used wherever an artist name is shown (Library, Search, rows, cards, dock, Now Playing) — one helper, e.g. `displayArtist(name, l10n)`; (B) leave the artist out: "Album" alone, as Home's shelf does; (C) store a placeholder at scan time (rejected by WI-022's rule: stored data stays the tag's). A or B; A covers song rows too.

## 5. Acceptance criteria (confirmed 2026-12-04, owner's session prompt; they replace the draft below)

- [x] AC1 — Tests: an album and a song with a blank artist read "Unknown artist" on every surface listed: Library rows and tiles (and Pinned), Search rows and top result, Home, Album, the dock / mini-player, Now Playing, the media notification and the widgets.
- [x] AC2 — No user-facing string ends in "by " or shows an empty artist. (Except History and Listening stats, outside this session's files: logged as BUG-022.)

Fix chosen by the owner: option A — one helper (e.g. `displayArtist(name, l10n)`) gives "Unknown artist" wherever an artist name is shown; stored data stays blank (WI-022's rule). Files allowed to change: a new shared display helper, `app_en.arb` (one string), the screens that show an artist name (`lib/features/library/**`, `lib/features/search/**`, `lib/features/home/**`, `lib/features/player/**`, `lib/features/playlists/**`, `lib/features/widgets/**`, `lib/app/shells/**`, `lib/design/components/music/**`) with their tests; this file, BACKLOG, CHANGELOG; ARCHITECTURE.md only if the structure changes.

Draft (2026-12-01, superseded):

- [ ] AC1 — An album with a blank artist shows no "Album by" without a name in the Library (rows, tiles, Pinned) and in Search (rows, top result).
- [ ] AC2 — Song rows with a blank artist show the same placeholder (or no sub-line) everywhere.
- [ ] AC3 — Tests with a blank-artist album and track; screenshots of tagged albums unchanged.

## 6. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no new issues, `flutter test` green (except BUG-007's known load-sensitive benchmark, which passes alone)
- [x] Tests added/updated for new logic
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

---

## 7. Before (filled when starting, 2026-12-04)

- Files and their current behaviour: a missing artist tag is stored blank (`trackFromMediaStore`, WI-022), and a blank-artist song also forms an `Artist` row with an empty name. No string or helper gives a placeholder, so every screen shows the blank as it is:
  - "Album by {artist}" with a blank artist reads "Album by": Library album rows, tiles and Pinned (`library_parts.dart`), the Album options sheet (`album_page.dart`), Search's album rows and top result (`search_parts.dart`); "Song by" on Search's song top result.
  - Empty sub-lines: song rows in the Library (`library_parts.dart`), Search, Playlists (`playlist_parts.dart`), Select (`select_parts.dart`), Studio's Genre and Smart playlist views, Home's cards and "Recently played" (`simple_home_page.dart`, `studio_home_page.dart`); an empty name on the Library's and Search's artist rows, the Artist page and its sheet (`artist_page.dart`, `artist_parts.dart`).
  - Hidden: the Album page's artist link (`album_parts.dart`, `if (album.artist.trim().isNotEmpty)`), Now Playing's artist line and Up Next sub-lines (`now_playing_parts.dart`, `up_next_parts.dart`), the visualizer.
  - The queue item (`OffbeatMediaItems.fromTrack`) carries the blank artist, so the media notification, lock screen, widgets, dock / mini-player and cast show no artist.
  - Evidence: WI-033's device screenshots (section 3). On 2026-12-04 the emulator's "a004" no longer reproduces on its own: its files are WAVs, and since WI-057 their INFO tags give "Scan Album 004 / Scan Artist 01". The check below uses an untagged tone pushed for this session.
- Current test status: `flutter analyze` no issues; `flutter test` +3311, all passed (emulator closed). The new test `test/features/library/presentation/blank_artist_surfaces_test.dart` fails on the unfixed code in both modes at its first check (Home: `Found 0 widgets with text "Unknown artist"`).

## 7b. After (2026-12-04)

- Files created: `lib/features/library/presentation/shared/display_names.dart` (`displayArtist(name, l10n)`, `isBlankArtist`); tests `test/features/library/presentation/blank_artist_surfaces_test.dart` (both modes, app on fakes: Home, Library albums / artists / songs, Search top results "Album by" / "Song by" and song rows, Album and Artist pages, the queue item (media notification), the widget snapshot, dock / mini-player, Now Playing; on every screen no text or screen-reader label ends in "by"; the stored artist stays blank) and `test/features/library/presentation/shared/display_names_test.dart`; screenshots `docs/features/FEAT-002-flutter-app/screenshots/BUG-010/` (5 device screenshots).
- Files modified:
  - `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): `unknownArtist` "Unknown artist".
  - Queue items: `lib/features/player/data/media_items.dart` (`fromTrack(…, unknownArtist:)`: a blank artist becomes the placeholder), `queue_controls.dart` (passes it), `queue_providers.dart` (the string in the phone's language, as start-up names the notification channel). The notification, lock screen, widgets and cast read it from the item.
  - Screens through `displayArtist`: Library `library_parts.dart`, `album_page.dart`, `album_parts.dart` (the artist link now always shows), `artist_page.dart`, `artist_parts.dart`, `folders_parts.dart`, `playlist_parts.dart`, `select_parts.dart`, `track_info_controller.dart`, `track_options.dart` (header and share text), `studio/studio_genre_view.dart`, `studio/studio_smart_playlist_view.dart`; Search `search_parts.dart`; Home `simple_home_page.dart`, `studio_home_page.dart` (cards, rows, daily-mix artists, stats teaser); player `now_playing_parts.dart` (artist line and link, "Playing from"), `up_next_parts.dart`, `simple_now_playing_view.dart`, `studio_visualizer_view.dart`, `studio_car_mode_view.dart`, `lyric_share_page.dart`; `lib/app/shells/shared/dock_playback.dart`.
  - Tests: `QueueControls` gets `unknownArtist` in `queue_controls_test.dart`, `select_mode_test.dart`, `studio_tag_editor_test.dart`; `media_items_test.dart` adds a blank-artist case.
- Files deleted: none.
- Summary: one helper and one string. Every screen that shows an artist's name goes through `displayArtist`, and queue items carry the placeholder for the platform surfaces. Stored data stays blank (WI-022's rule; checked in the test).
- Device check (Pixel_8 API 37 emulator, debug build, Studio + light as stored): an untagged 3 s tone pushed to `Music/OffbeatBlank/` (MediaStore artist `<unknown>`). Home "New for you": "OffbeatBlank / Unknown artist". Search: "blanktone / Song by Unknown artist", "OffbeatBlank / Album by Unknown artist". Mini-player: "Unknown artist" ("Open player. blanktone by Unknown artist"). Now Playing: "Unknown artist". Notification and media session: "blanktone, Unknown artist, OffbeatBlank". Afterwards the tone was removed from MediaStore and storage, the app data was restored from the `run-as tar` backup (`pm clear`, `READ_MEDIA_AUDIO` granted again), the md5 of the database and preferences matched the backup, and the emulator was closed.
- Comparison with the artboards: the artboards only show tagged artists, so the layouts are unchanged. The placeholder is drawn in the same sub-line style (`text-2`) where the artist would be, with no accent.
- Architecture: unchanged (no ARCHITECTURE.md edit). The helper sits next to `song_artwork.dart`, which Search already imports from the Library's shared presentation; the shells already import features.
- Verification: `dart format --set-exit-if-changed .` 0 changed (785 files); `flutter analyze` no issues; `flutter test` (emulator closed) +3316 −1. The one failure is `search_benchmark_test.dart` "AC3: search over 10 000 tracks returns in under 50 ms" (known load-sensitive, BUG-007); run alone: +1, all passed.
- Follow-up bugs: BUG-022 (History and Listening stats, outside this session's files), BUG-023 (a blank album name, suspected from the code).

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Opened `Deferred` under the owner rule of 2026-12-01 (found in WI-033 session 3 on the emulator). No code changed. |
| 2026-12-04 | Started (bug-fix phase 2/16). The owner's prompt confirmed the acceptance criteria and option A. The new surfaces test fails on the unfixed code in both modes. |
| 2026-12-04 | Helper placed in `presentation/shared/display_names.dart`, not `domain/` as the prompt's example suggested: it needs `AppLocalizations` (Flutter), and the domain layer is plain Dart. The queue item gets the placeholder in `player/data` from a string, so the data layer imports no presentation code. Recommended option taken, as the owner instructed (2026-12-02 / 2026-12-04). |
| 2026-12-04 | `lib/features/history/**` (History rows, Listening stats) is outside this session's files. An edit there was refused, so those screens are left as they are and logged as BUG-022 (Deferred). BUG-023 logged from code reading (blank album). |
| 2026-12-04 | Fix and tests in; full verification; device check with an untagged tone; emulator data restored. Done. |

## 9. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
