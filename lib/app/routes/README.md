# app/routes

The route table (ADR-003, WI-027). `lib/app/routes.dart` re-exports
`app_routes.dart`, so older imports keep working.

| File | What |
|---|---|
| `app_routes.dart` | `AppRoutes`: first-run locations (`/start/...`), `shell(mode)` (`/s`, `/x`), `tab`, `home`, `nowPlaying` |
| `route_table.dart` | `ShellTab` (the tabs of each shell) and `ShellScreens` (every inventory screen that is a route inside the shells: ID, name, relative path, Studio-only, above the shell, children) |
| `shell_routes.dart` | `shellRoute(mode, …)`: one `StatefulShellRoute.indexedStack` per mode, a branch per tab, every screen below every tab; `nowPlayingPage` (WI-028): Now Playing fades in over 360 ms (120 ms with reduce motion) while the dock's sleeve grows into it; its page is `NowPlayingPage` (WI-036, `features/player/presentation/`; the sleeve Hero is `OffbeatSleeveHero` in `lib/design/components/music/sleeve_hero.dart`) |
| `deep_links.dart` | `DeepLinks`: `offbeat://now-playing` → Now Playing in the stored mode's shell |
| `mode_switch.dart` | `ModeSwitch` (`modeSwitchProvider`): stores the mode and opens the same screen in the other shell; Settings stays Settings; playback untouched. The only way to change the mode after first run |
| `redirects.dart` | `AppRedirects`, the router's redirect: deep link → first run stays → `/start` until start-up and first run are finished → the other mode's shell to the stored one (`locationInMode`; WI-027 §9 has the table) |

Rules:

- Every screen sits below **every** tab of each shell that has it, so a tab
  keeps its own stack and switching mode only swaps `/s/` and `/x/`
  (`/s/library/album/7` ↔ `/x/library/album/7`).
- Screens marked `aboveShell` (Now Playing, the sheets, car mode, the visualizer) and their
  children go on the root navigator and cover the shell.
- Pages are `RoutePlaceholderPage`s until each screen's work item replaces
  its placeholder here (Home: `modeHome` in `../router.dart`; Simple's Home
  is `SimpleHomePage` since WI-030, Studio's since WI-031). The Search tab
  is `SearchPage` and `results` (below every tab, `?q=` or `?genre=`,
  `ShellScreens.searchResultsUnder`) `SearchResultsPage` in both modes
  since WI-032.
- "Liked songs" is the playlist route with `ShellScreens.likedSongsId`
  (`playlist/liked`; WI-030); a daily mix is `playlist/mix:<mix id>`
  (`ShellScreens.dailyMixPlaylistId`, WI-031). `playlist/:playlistId` is
  `PlaylistPage` in both modes since WI-035 (an app playlist's number,
  `liked` or `mix:<mix id>`).
- Navigate with `AppRoutes` and `ShellScreen.locationUnder`, never with a
  string literal.

Inventory entries without a route, and why, are listed in WI-027 ("Route
table").
