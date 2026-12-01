# app/shells/simple

Simple mode shell: three tabs (Home, Search, Library) and the fused dock
(ADR-003, WI-028). Routes live under `/s/...` (`../../routes/`).

| File | What |
|---|---|
| `simple_shell.dart` | `SimpleShell`: `DockedShellFrame` (`../shared/`, since WI-029): the current tab's navigator under the fade and the dock (16 px from the sides, 22 px from the bottom (`OffbeatDockGeometry.bottomMargin`; the bar's 64 px is `OffbeatDockGeometry.simpleBarHeight`, both in `lib/design/components/music/dock_parts.dart` since WI-032) or above a taller system navigation bar); carries the playing track's accent (`AnimatedAccent` on `accentPaletteProvider`); sets the status-bar icons per theme (dark on Bone, light on Ink). `_ConnectedDock` feeds the dock from `DockPlaybackBuilder` (`../shared/`; the playback providers, WI-025), shows a new track's title for `trackTitleDuration` (3 s) and switches tabs (`goBranch`; the open tab again → its first screen) |
| `simple_dock.dart` | `SimpleDock` (`kit.js` `K.dockA`, artboard `A-S31-Dock`): the three tabs (open one as a pill with its label, icon only when the label does not fit), the spinning sleeve in its progress ring (`OffbeatDisc`) and play / pause, in one translucent bar (`OffbeatDockSurface`, solid with reduce transparency; 1 px edge; light-theme shadow outside the bar). States: playing, paused (button morphs to a rounded square over 220 ms), track changed (open tab + "Now playing" and the title, a cross-fade), nothing queued (tabs only, centred, as wide as the longest label needs). Pill grows on tab change; selection tick on tab change, light tap on play / pause; reduce motion: no movement, 120 ms fades. Draws only; `DockTrack` (`../shared/`) is what it shows of the track; the play / pause button is `OffbeatPlayPauseButton` (`lib/design/components/music/dock_parts.dart`, shared with Studio since WI-029) |

WI-028 is built in three sessions: 1 dock layout (playing state), 2 dock states and tabs, 3 sleeve → Now Playing (Hero) and close-out.
