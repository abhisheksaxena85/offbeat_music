# app/shells/shared

What both mode shells use (ADR-003; shared since WI-029, owner decision
2026-12-01), so Simple and Studio read the playback and frame their tabs the
same way. Drawing parts both docks use (`OffbeatDockSurface`,
`OffbeatPlayPauseButton`, `OffbeatDockMotion`) live in
`lib/design/components/music/dock_parts.dart`.

| File | What |
|---|---|
| `docked_shell_frame.dart` | `DockedShellFrame`: the tab navigators, the fade and the floating dock; carries the playing track's accent (`AnimatedAccent` on `accentPaletteProvider`), sets the status-bar icons per theme (dark on Bone, light on Ink), raises the dock above a taller system navigation bar |
| `dock_playback.dart` | `DockTrack` (title, artist, sleeve), `trackTitleDuration` (3 s, the one "for a moment" of both modes), `DockPlayback` and `DockPlaybackBuilder`: the current track, playing or paused, progress, and "just changed" from the playback providers (WI-025) |
| `shell_tabs.dart` | `ShellTabLook`: each tab's name and icon (house, search, library, sliders-vertical, user) |
