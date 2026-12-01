# app/shells/studio

Studio mode shell: five tabs (Home, Search, Library, Studio, You) and the
mini-player (ADR-003, WI-029). Routes live under `/x/...` (`../../routes/`).
Shares its frame and playback reading with Simple (`../shared/`).

| File | What |
|---|---|
| `studio_shell.dart` | `StudioShell`: `DockedShellFrame` (accent, status-bar icons per theme, 210 px fade) with the dock 12 px from the sides and 22 px from the bottom (`OffbeatDockGeometry.bottomMargin`, `lib/design/components/music/dock_parts.dart`, since WI-032). `_ConnectedDock` feeds the dock from `DockPlaybackBuilder`, switches tabs (`goBranch`; the open tab again → its first screen), calls play / pause, previous and next, and pushes Now Playing above the open tab when the track is tapped |
| `studio_dock.dart` | `StudioDock` (`kit.js` `K.dockB`, artboard `B-S31-Dock`): mini-player row (40 px sleeve, title, artist as one link to Now Playing; previous, play / pause (`OffbeatPlayPauseButton`), next; 48 px targets with the circles where drawn), 2 px progress line in the accent, five-tab bar (icon in a 52 × 28 pill over its name; open tab on the soft accent). States: playing, paused (button squares off), track changed (new track cross-fades in, "Now playing" in place of the artist), nothing queued (tab bar only). Frosted panel with 28 px corners (`OffbeatDockSurface`). Selection tick on tab change, light tap on play / pause; reduce motion: 120 ms fades. Draws only |

WI-029 is built in two sessions: 1 mini-player and tab bar; 2 gestures (swipe for next / previous, the sleeve's Hero into Now Playing) and close-out.
