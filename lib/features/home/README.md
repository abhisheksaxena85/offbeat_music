# features/home

Home (S-10; S-76 is the same screen in the light theme), from WI-030. One
controller for both modes; Simple's layout is built (WI-030), Studio's comes
with WI-031 (ADR-001: only layouts differ by mode). Home has no `domain/` or
`data/` of its own: it reads the library's watched lists
(`library/data/library_providers.dart`) and plays through the player's
`queueControlsProvider`.

| File | What |
|---|---|
| `presentation/shared/home_content.dart` | Pure Dart: `HomeGreeting` (morning from 05:00, afternoon from 12:00, evening from 17:00 until 05:00, local time; `nextChangeAfter`), `HomeTile` (`HomeAlbumTile`, `HomeLikedSongsTile`, each with its last play), `jumpBackInTiles` (albums by their last play, "Liked songs" placed by the last play of a liked track, the album first on a tie), `HomeLimits` (6 tiles, 10 albums on the shelf, 5 recently played tracks), `HomeContent` (`libraryIsEmpty` = no albums) |
| `presentation/shared/home_controller.dart` (+ `.g.dart`) | `HomeClock` / `homeClockProvider` (now and a one-shot timer; tests move time), `homeGreetingProvider` (changes by itself at the next boundary while Home is shown), `HomeController` / `homeControllerProvider` (the four lists as one `HomeContent`, rebuilt when any changes: a scan, a counted play, a like; `playRecentlyPlayed(track)`: the "Recently played" list as shown becomes the queue from that track) |
| `presentation/simple/simple_home_page.dart` | `SimpleHomePage` (`A-S10-Home`, `A-S76a-LightHome`; `modeHome(AppMode.simple)` in `lib/app/router.dart`): reads the greeting, the controller, the artwork files (`albumArtworkFilesProvider`) and the playing track; pushes the album (S-20), "Liked songs" (`playlist/liked`), Settings and Track options (S-34) below `/s/home`; a row plays through the controller. `SimpleHomeView`: the layout from its content (greeting with Settings, 2-column "Jump back in" tiles, "Recently added" shelf of 148 px cards, "Recently played" rows with the current one in the accent; S-72 block for an empty library with "Find something to play" → Search and "Scan this phone" → Music access; error block with "Try again"; bottom padding clears the dock as the artboard's 120 px) |

The S-06 mode previews render `modeHome` too, so on first run (library still
empty) Simple's preview shows the empty Home (BACKLOG `Proposed`).

"Jump back in" lists albums and "Liked songs" only: a play does not record
where it was started from, so each play counts toward its track's album (and
toward "Liked songs" when the track is liked). App playlists join once plays
record their source (owner decision 2026-12-01; BACKLOG `Proposed`).

Tests: `test/features/home/presentation/shared/` (pure parts; the controller
on WI-023's seeded library with the audio handler on the fake engine),
`test/features/home/presentation/simple/` (Simple Home in the app on fakes
with the seeded library: sections, taps, empty library, sizes and text
scales).
