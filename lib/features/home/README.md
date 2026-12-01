# features/home

Home (S-10; S-76 is the same screen in the light theme), from WI-030. One
controller for both modes; Simple's layout (WI-030) and Studio's (WI-031)
differ only as layouts (ADR-001); Studio's extra sections have their own
providers beside the controller, which Simple does not watch. Home has no `domain/` or
`data/` of its own: it reads the library's watched lists
(`library/data/library_providers.dart`) and plays through the player's
`queueControlsProvider`.

| File | What |
|---|---|
| `presentation/shared/home_content.dart` | Pure Dart: `HomeGreeting` (morning from 05:00, afternoon from 12:00, evening from 17:00 until 05:00, local time; `nextChangeAfter`), `HomeTile` (`HomeAlbumTile`, `HomeLikedSongsTile`, each with its last play), `jumpBackInTiles` (albums by their last play, "Liked songs" placed by the last play of a liked track, the album first on a tie), `HomeLimits` (6 tiles, 10 albums on the shelf, 5 recently played tracks), `HomeContent` (`libraryIsEmpty` = no albums) |
| `presentation/shared/home_controller.dart` (+ `.g.dart`) | `HomeClock` / `homeClockProvider` (now and a one-shot timer; tests move time), `homeGreetingProvider` (changes by itself at the next boundary while Home is shown), `HomeController` / `homeControllerProvider` (the four lists as one `HomeContent`, rebuilt when any changes: a scan, a counted play, a like; `playRecentlyPlayed(track)`: the "Recently played" list as shown becomes the queue from that track) |
| `presentation/shared/daily_mixes.dart` | Pure Dart (WI-031): Studio's "Daily mixes". `MixRules` (up to 6 mixes of 25 tracks, none under 30 tracks, 10 tracks for a genre mix, 3 lead artists), `DailyMix` (`GenreMixKind` / `LibraryMixKind`, tracks in play order, lead artists, duration), `dailyMixes(library, day)`: genre mixes (most played genres first), then "Daily mix n" from tracks in no mix; weighted by plays (1 + √plays) with a hash of day, mix and track as the random numbers, so a day's mixes are the same for the same library. Plays count up to the start of the day (`LibraryListings.trackPlays(before:)`). Rules in the file's top comment and in WI-031 §7 |
| `presentation/shared/home_moods.dart` | Pure Dart (WI-031): Studio's mood chips. `HomeMood` (Focus, Energy, Unwind, Commute) with its genre words; `genreFitsMood` (whole words, case and accents folded, "&" = "and"), `moodsOfGenre`, `genresForMood`. The table is in WI-031 §7 |
| `presentation/shared/home_sections_controller.dart` (+ `.g.dart`) | WI-031, Studio's sections: `startOfDay`, `startOfWeek` (Monday 00:00); `homeDayProvider` (today; changes by itself at midnight), `homeDailyMixesProvider` (`dailyMixes` of `trackPlays(before: today)`: the same all day), `homeMoodsProvider` (the moods the library's genres fit), `homeWeekListeningProvider` (`ListeningSummary` since Monday: listened time and top artist) |
| `presentation/shared/home_tiles.dart` | `HomeArtworkOf`, `HomeTileGrid` ("Jump back in" in two columns; Simple shows six tiles, Studio four). Moved out of Simple's page in WI-031 |
| `presentation/simple/simple_home_page.dart` | `SimpleHomePage` (`A-S10-Home`, `A-S76a-LightHome`; `modeHome(AppMode.simple)` in `lib/app/router.dart`): reads the greeting, the controller, the artwork files (`albumArtworkFilesProvider`) and the playing track; pushes the album (S-20), "Liked songs" (`playlist/liked`), Settings and Track options (S-34) below `/s/home`; a row plays through the controller. `SimpleHomeView`: the layout from its content (greeting with Settings, 2-column "Jump back in" tiles, "Recently added" shelf of 148 px cards, "Recently played" rows with the current one in the accent; S-72 block for an empty library with "Find something to play" → Search and "Scan this phone" → Music access; error block with "Try again"; bottom padding clears the dock as the artboard's 120 px) |

| `presentation/studio/studio_home_page.dart` | `StudioHomePage` (`B-S10-Home`, `B-S76a-LightHome`; `modeHome(AppMode.studio)`): reads the controller, the Studio sections, the artwork files and the playing track; pushes History (S-26), Settings, a mood's genres (S-23, `genre/mood:<mood>`), an album, "Liked songs" and a mix (S-21, `playlist/mix:<mix id>`), Listening stats (S-62) and Track options below `/x/home`; "See all" → Library tab. `StudioHomeView`: display-m greeting with History and Settings, the chip row ("For you" selected + moods; left out when no mood fits), four tiles, "Daily mixes" (132 px cards with the design's generated mix sleeves by position; left out under 30 tracks), "New for you" (recently added albums, 132 px), the stats teaser (`surface-1` card; chart icon in `text-2`, not the accent, `design-direction.md` §2.2), "Recently played" (Studio rows with length and "more"; "History" link); S-72 block for an empty library; error block |

S-06's mode previews (`lib/app/first_run/choose_mode_page.dart`) build
`SimpleHomeView` and `StudioHomeView` with fixed sample content
(`ModePreviewSamples`), so on first run, before any music is found, they show
a filled Home (WI-054). The pages feed the views the real library, as before.

The "Liked songs" cover and the mix covers are the design's sample sleeves
(`lib/design/components/sleeves/sample_sleeves.dart`, moved out of
`lib/app/` in WI-054). The pages import only the app's navigation API,
`lib/app/routes/` (locations), as every feature may (ARCHITECTURE §5); the
views read the docks' geometry from `OffbeatDockGeometry`
(`lib/design/components/music/dock_parts.dart`, moved there in WI-032).

"Jump back in" lists albums and "Liked songs" only: a play does not record
where it was started from, so each play counts toward its track's album (and
toward "Liked songs" when the track is liked). App playlists join once plays
record their source (owner decision 2026-12-01; BACKLOG `Proposed`).

Tests: `test/features/home/presentation/shared/` (pure parts; the controller
on WI-023's seeded library with the audio handler on the fake engine),
`test/features/home/presentation/simple/` (Simple Home in the app on fakes
with the seeded library: sections, taps, empty library, sizes and text
scales), `test/features/home/presentation/studio/` (the same for Studio
Home, plus small libraries and missing genres).
