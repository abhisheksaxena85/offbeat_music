# Variant A — "Acoustic"

**WI-005 · FEAT-001 · 2026-11-30** · Clean, simple, compact.

Canvas: <https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC> (left-hand block of every row) · Previews: [`design/previews/`](design/previews/) (`acoustic-*.png`)

## The idea

Open the app, press play, and nothing gets in the way. Three places to go, one bar at the bottom that is both navigation and player, and a Now Playing screen that shows only the record, its name, a seek bar and the transport.

## Navigation model

- **One dock.** Home, Search, Library, then the player: a small sleeve that turns while music plays, wrapped in a progress ring, and a play/pause button. Tap the sleeve to open the player. When the track changes, the dock shows the new title for a moment, then goes back to the tabs.
- **Three destinations.** No slot is spent on anything that is not a place.
- **Queue and lyrics** live in one sheet, one swipe up from the player, as two tabs.
- **Everything else** (sleep timer, add to playlist, go to album or artist) is in the track's options sheet.
- **Settings** is one short page behind the gear on Home.

## Screens (26 artboards)

| ID | Screen | Artboard | Interactive |
|---|---|---|---|
| S-01 | Launch | `A-S01-Launch` | Tap to continue |
| S-02 | Welcome | `A-S02-Welcome` | Link |
| S-03 | Music access | `A-S03-MusicAccess` | "Allow access" switches to the scanning state |
| S-10 | Home | `A-S10-Home` | Links |
| S-11 | Search | `A-S11-Search` | Links |
| S-12 | Search results | `A-S12-Results` | Links |
| S-13 | Library | `A-S13-Library` | Links |
| S-20 | Album | `A-S20-Album` | Links |
| S-21 | Playlist | `A-S21-Playlist` | Links |
| S-22 | Artist | `A-S22-Artist` | Links |
| S-30 | Now Playing | `A-S30-NowPlaying` | Play/pause, previous/next (colour follows the track), like, shuffle, repeat, running seek bar, "Up next" opens the sheet |
| S-31 | Dock states | `A-S31-Dock` | — (four states shown) |
| S-32 | Up Next | `A-S32-UpNext` | Same screen with the sheet open; tap a track to jump to it |
| S-33 | Lyrics | `A-S33-Lyrics` | Same screen on the Lyrics tab; tap a line to seek |
| S-34 | Track options | `A-S34-TrackOptions` | Links |
| S-35 | Add to playlist | `A-S35-AddToPlaylist` | Links |
| S-36 | Sleep timer | `A-S36-SleepTimer` | Choose a time; summary updates |
| S-60 | Settings (includes S-51 playback switches and S-61 theme) | `A-S60-Settings` | Link |
| S-63 | New playlist | `A-S63-NewPlaylist` | Links |
| S-70 | Lock screen player | `A-S70-LockScreen` | — |
| S-71 | Home-screen widget | `A-S71-Widget` | Link |
| S-72 | Empty library | `A-S72-EmptyLibrary` | Links |
| S-73 | No results | `A-S73-NoResults` | Links |
| S-74 | Offline | `A-S74-Offline` | Links |
| S-76 | Light theme: Home | `A-S76a-LightHome` | Links |
| S-76 | Light theme: Now Playing | `A-S76b-LightNowPlaying` | As S-30 |

## Design decisions

| Decision | Why | Principle |
|---|---|---|
| Navigation and player fused into one 64 px dock | Removes a whole row of chrome; the player stays one tap away | P4 |
| No title in the dock at rest | The sleeve identifies the track; the title appears on track change. Keeps the bar to five items | P6 |
| Now Playing has no extra rows | Only an "Up next" line under the transport; lyrics and queue are a swipe away | P5, P6 |
| Next sleeve peeks in from the right | Shows that swiping skips | Signature 6 |
| Album tracklists have no sleeves, playlists do | An album has one sleeve; a playlist has many | P8 |
| Home has three blocks only | Jump back in, Made for you, Recently added | P6 |
| Settings on one page | Three playback switches cover what most listeners change | P6 |

## What Acoustic does not have

Equalizer, crossfade length and speed, multiple queues, smart playlists, folders, tag editor, track info, downloads manager, listening stats, appearance options beyond the theme, in-app output picker, car mode, visualizer, accounts. All are in Variant B.

## Trade-offs to weigh

- The title is not visible in the dock most of the time. Listeners who glance at the bar to read the track name must open the player.
- Power listeners will miss the equalizer and queue tools.
- With three tabs, Settings is two taps away (Home, then the gear).

## Verification (2026-11-30)

| Check | Result |
|---|---|
| Inventory coverage | All 27 A-scoped entries covered: 25 as their own screens (S-76 as two artboards), S-51 and S-61 inside Settings |
| Runtime errors in offline preview | 0 across 26 artboards |
| Touch targets under 44 × 44 px | 0 (30 found and fixed) |
| Content overflowing the artboard | 0 |
| Text below WCAG AA against a solid background | 0 |
| Truncated single-line text | 0 (2 found and fixed) |
| Links between artboards | 263, none dead |
| Colours outside the token and sleeve palette | 0 |
| Interaction test (offline) | Play/pause, next, like, sheet, lyrics tab, sleep timer choice and "Allow access" behave as designed |
| Live canvas | Published (version `1795979501-9c79`). **Not checked in a browser**: see `design-artifact.md` |
