# Architecture — offbeat_music

**Version:** 1.65 (BUG-017: album covers carry a per-album artwork version in their image key, so a cover a later scan stores shows without a restart; previous: 1.64 (Cast UI: Cast devices in S-37 Output, connect before which Nearby devices is asked, the receiver's volume, casting shown on the chip, Studio tab, mini-player and Car mode; ADR-013; WI-063 closed) · **Last updated:** 2026-12-04 · **Changed by:** WI-063)

> This file describes the **current** system. Before editing, copy it to `history/ARCH-NNN-<date>.md` (CLAUDE.md §4).

## 1. Overview

Offbeat is an offline music player for Android (Android only since ADR-009) with two modes, Simple and Studio (FEAT-002, FEAT-003). The counter demo is gone. The app starts into a Riverpod `ProviderScope` and a `go_router` router (WI-026): S-01 Launch shows from the first frame while start-up (`lib/app/startup/`) opens the database, loads the settings store and starts the audio service, then restores the last session (paused), starts recording plays and, when access is already granted, rescans the library in the background; Launch then goes to S-02 Welcome (first run) or the chosen mode's Home (Simple's Home is built (WI-030: greeting by time of day, "Jump back in", the "Recently added" albums shelf and "Recently played" tracks from the shared Home controller in `features/home`), Studio's is built too (WI-031: greeting with History and Settings, mood chips from the library's genres, four tiles, "Daily mixes" made on the phone each day, "New for you" albums, a stats teaser for this week and "Recently played"); the Simple shell with its fused dock exists since WI-028, the Studio shell with its mini-player and five-tab bar since WI-029); Welcome's "Get started" opens S-06 Choose your mode, whose answer is stored and opens S-03 Music access, the only place that asks for access ("Allow access" → the first scan with progress and "Continue"; after a refusal "Open settings"; "Not now" finishes first run with an empty library); first run then ends on the chosen mode's Home, where the next launch opens. The theme is the stored one (`themeModeSettingProvider`; dark until the store is loaded, as S-01 and the native splash). The accent engine (WI-016) computes an accent palette from artwork bytes and can cross-fade a theme to it; `accentPaletteProvider` (WI-025) gives it the current track's artwork, cached per album; the Simple shell applies it (WI-028: `AnimatedAccent` around the shell, so the dock and every screen inside carry the song's colour; Now Playing, on the root navigator, carries its own `AnimatedAccent` and glow since WI-036). The Simple shell (WI-028) puts the fused dock over its tabs: the three tabs, the turning sleeve in its progress ring and play / pause in one translucent bar, in its four states (playing, paused, track changed, nothing queued), fed by the playback providers; tapping the sleeve pushes Now Playing above the open tab while the sleeve grows into its large sleeve (Hero, 360 ms; WI-036: S-30 Now Playing is built in `features/player/presentation/`, the sleeve landing in `OffbeatSleeveHero`). The Studio shell (WI-029) puts its dock over its five tabs: the mini-player row (sleeve, title and artist as one link to Now Playing, previous, play / pause, next, a 2 px progress line) above the five-tab bar, in one frosted panel, in its four states (playing, paused, track changed: "Now playing" in place of the artist for the same 3 s, nothing queued: the tab bar only); swiping the mini-player left / right plays the next / previous track, and tapping the track grows its square sleeve into Now Playing's sleeve (Hero, 360 ms). Both shells share their frame (accent, status-bar icons per theme, fade, dock placement) and their reading of the playback (`lib/app/shells/shared/`), and the dock's surface and play / pause button (`dock_parts.dart`). The first component kit (WI-017) holds the controls every screen uses (buttons, chips, rows, switches, fields, top bar) and the Lucide icon set; the second (WI-018) holds the music components (artwork, track rows, tiles, cards, shelves, seek bar, sheet, empty / error block, dock disc, glow, fade). No screen uses them yet; debug builds show all of them in a component gallery at `/debug/gallery`. Every tappable thing has a hit area of at least 48 × 48 (owner decision 2026-11-30). The local database exists (WI-020, ADR-004): domain models, a drift schema (v4 since WI-025) with 19 tables and an FTS5 search index, and a repository per model, tested against an in-memory database; `appDatabaseProvider` (WI-023) exposes it; start-up overrides it with the opened database (WI-026). The queries the library, detail and search screens list exist (WI-023): sorted Library lists, album / artist / genre / folder queries and pins as watched streams with Riverpod providers, and a ranked search (top result, groups, lyric lines) with recent searches; no screen uses them yet. The library scanner exists (WI-022, ADR-005): the app's own Kotlin plugin reads `MediaStore.Audio` (and each new or changed file once with `MediaMetadataRetriever`), `LibraryScanner` fills the library tables and an album artwork cache from it and rescans incrementally; providers for the source and scanner exist since WI-026, and start-up rescans when access is already granted (S-03 Music access asks and runs the first scan, WI-026 sessions 3–4). The settings store exists (WI-021, ADR-004): every user setting typed on `shared_preferences` with a provider each; start-up loads it (WI-026). The audio engine exists (WI-024, ADR-006): `OffbeatAudioHandler` (audio_service) drives one just_audio player with the queue as one gapless playlist (set queue, transport, the 3 s previous rule, shuffle with the start item first, repeat off / all / one), leaves out files that cannot be opened before they reach just_audio (the app's Kotlin `SourceCheckPlugin`), and checks again when playback stalls on a file deleted after its queue was set (stall watchdog, BUG-002), handles calls, other apps and unplugged headphones with the user's S-51 settings, and runs as a foreground media service with the notification, lock-screen controls and headset buttons; start-up starts it right after the first frame and hands it to `audioHandlerProvider` (WI-026; before, `main.dart` started it before the first frame). The application layer on top of it exists (WI-025), so screens never touch the handler: providers for the current track, playback status, a position throttled for the UI, the queue and Up Next (in play order), shuffle and repeat, the accent palette, and controls; queue edits without a break in playback (play next, add to queue, move, remove, clear, with shuffle on too), Studio's saved queues, the last session kept and restored paused (`playbackSessionProvider`), plays recorded in the history at 30 s or half the track (`playHistoryRecordingProvider`) with play counts per track, and likes with the "Liked songs" list. Seeks always complete, also into a deleted file. Start-up reads the session and history providers (WI-026); no screen uses any of it yet. A throwaway spike app in `spikes/library_access/` (WI-019) proved the ADR-005 music source on Android; the app does not depend on it.

## 2. Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter 3.47.2 stable (framework `d3b14c8769`), Dart 3.13.2; `sdk: ^3.13.2` |
| Identity | App name **Offbeat**, application id and Android `namespace` **`com.invospec.offbeatmusic`** (owner, FEAT-002 Q3, 2026-12-03; WI-053). The Dart package stays `offbeat_music` (imports only). Version from `pubspec.yaml` (`1.0.0+1`). Release builds are signed with the upload key in `android/key.properties` when that file exists (never committed), else with the debug key |
| Platforms (v1) | **Android only** (`minSdk = flutter.minSdkVersion`, 24 in Flutter 3.47.2) — ADR-009, amending ADR-001. The `ios/`, web, macOS, Windows and Linux folders stay in the repo untouched but are not built or tested |
| State management | Riverpod 3 with code generation — ADR-002 |
| Navigation | `go_router`, routes `/start`, `/s/...`, `/x/...` — ADR-003; debug builds only: `/debug/gallery` (WI-018) |
| Persistence | drift (SQLite) for data, `shared_preferences` for settings — ADR-004. drift bundles SQLite through `sqlite3` 3.x build hooks; `sqlite3_flutter_libs` is not used (end-of-life). Bundled SQLite on Android: 3.53.4 with FTS5 (checked on an API 37 emulator, WI-020). drift builder options in `build.yaml` (owner approvals 2026-11-30): `store_date_time_values_as_text: true`, `sqlite_modules: [fts5]` |
| Localisation | `flutter_localizations` + `intl`, ARB files in `lib/l10n/`, `flutter gen-l10n` (`generate: true`, `l10n.yaml`) |
| Theming and type | Material 3 `ThemeData` from the Lamplight tokens: `ColorScheme` + the `OffbeatColors` `ThemeExtension` (ADR-007). Bricolage Grotesque variable font bundled in `assets/fonts/` (no `google_fonts`, no run-time download); its OFL licence is registered with `LicenseRegistry`. Accent from artwork: `material_color_utilities` (quantise → score → HCT tones) in a background isolate, data tone by an OKLCH port of `design/gen/datatone.js` (`lib/design/accent/`) |
| Icons | Lucide through `flutter_lucide` 1.84.0 (font; Lucide 1.84.0, the release the design generator uses), chosen in WI-017 under ADR-007. The five shapes `design-direction.md` §5 draws filled (heart, play, pause, skip back, skip forward) are painted from the Lucide 1.84.0 path data in `lib/design/icons/` (owner decision 2026-11-30). Licences: package MIT, icons ISC (with MIT for the icons derived from Feather) |
| Audio | ADR-006: `just_audio` (one `AudioPlayer`; the queue is one playlist, gapless on ExoPlayer) under `audio_service` (foreground service of type `mediaPlayback`, media session, notification, lock screen, headset and Bluetooth buttons) and `audio_session` (set up for music). Only `OffbeatAudioHandler` drives the player (WI-024) |
| Networking | None. The app makes no network calls at run time (offline-only in v1); artwork reaches audio_service only as `file:` URIs |
| Version control | git, branch `main`, remote `origin` on GitHub |

### 2.1 Pinned packages (resolved 2026-11-30, latest stable on pub.dev)

| Package | Constraint | Locked | Kind | Why |
|---|---|---|---|---|
| `flutter_riverpod` | `^3.5.0` | 3.5.0 | dependency | ADR-002 |
| `riverpod_annotation` | `^4.0.8` | 4.0.8 | dependency | ADR-002 |
| `go_router` | `^18.1.4` | 18.1.4 | dependency | ADR-003 (planned as 17.x; 18 is the current major) |
| `drift` | `^2.35.4` | 2.35.4 | dependency | ADR-004 (pulls `sqlite3` 3.5.2) |
| `shared_preferences` | `^2.5.6` | 2.5.6 | dependency | ADR-004 |
| `path_provider` | `^2.1.6` | 2.1.6 | dependency | ADR-004 (database and artwork folders) |
| `intl` | `^0.20.3` | 0.20.3 | dependency | Localisation |
| `material_color_utilities` | `^0.13.0` | 0.13.0 | dependency | ADR-007, accent from artwork (WI-016). Pinned by the Flutter SDK (3.47.2 pins 0.13.0), so the constraint must accept that version; pub.dev latest is 0.13.1 |
| `flutter_lucide` | `^1.84.0` | 1.84.0 | dependency | ADR-007, icons (WI-017). Published 2026-11-30, 160/160 pub points; package MIT, icons ISC. Compared with `lucide_icons_flutter` 4.0.5 (Lucide 1.81.0, seven fonts); `lucide_icons` is unmaintained (2023) |
| `just_audio` | `^0.10.6` | 0.10.6 | dependency | ADR-006, the player (WI-024). Its own interruption handling is off (`handleInterruptions: false`, the handler applies the user's settings) and so is its error skipping (`maxSkipsOnError` 0) |
| `audio_service` | `^0.18.19` | 0.18.19 | dependency | ADR-006, background service, media session and notification (WI-024). Needs `MainActivity` to extend `AudioServiceActivity` |
| `audio_session` | `^0.2.4` | 0.2.4 | dependency | ADR-006, audio focus, calls and becoming noisy (WI-024) |
| `image_picker` | `^1.2.4` | 1.2.4 | dependency | WI-035 (named in its file list): the Studio playlist cover (S-63). Published 2026-10-06; on Android the system photo picker, no permission or manifest change. Its linux / macos / windows plugin registrants were regenerated by `pub get`; iOS not set up (ADR-009) |
| `share_plus` | `^13.3.1` | 13.3.1 | dependency | WI-038 (named in its file list): Track options' Share (system share sheet with "Title — Artist" text); WI-049: the lyric share card's PNG (`XFile.fromData`, image/png). Its linux / macos / windows plugin registrants were regenerated by `pub add`; iOS not set up (ADR-009). No network use |
| `home_widget` | `^0.10.0` | 0.10.0 | dependency | WI-050 (named in its scope: "home_widget package or equivalent"): the widgets' shared store (`HomeWidgetPreferences`) and the update broadcast per provider. Published 2026-09-17 (0.9.2–0.10.0 in May–Sept 2026). Android side brings Glance 1.2, WorkManager 2.11 and coroutines (unused: the widgets are plain `RemoteViews`), no media stack; Flutter warns that it applies the Kotlin Gradle Plugin itself (§6). iOS not set up (ADR-009) |
| `flutter_chrome_cast` | `^2.0.0` | 2.0.0 | dependency | WI-062 (ADR-013): Google Cast on Android (discovery, session, remote media client) with the Default Media Receiver. Published 2026-10-07, 150/160 pub points, BSD-3, eight releases in 2026. Brings `get`, `marquee` and `permission_handler` 13 transitively (the app uses none of them; `permission_handler_android` declares no permission) and `play-services-cast-framework` 21.5.0, which `android/app/build.gradle.kts` also names so the app's `CastOptionsProvider` compiles. Notes: load and seek positions are whole seconds; its append default (-1) is not Cast's "no item", so the app passes 0 |
| `flutter_localizations` | SDK | — | dependency | Localisation |
| `riverpod_generator` | `^4.0.10` | 4.0.10 | dev | ADR-002 |
| `drift_dev` | `^2.35.3` | 2.35.3 | dev | ADR-004 |
| `build_runner` | `^2.17.1` | 2.17.1 | dev | Code generation |
| `flutter_lints` | `^6.0.0` | 6.0.0 | dev | Lints |
| `flutter_test` | SDK | — | dev | Tests |
| `integration_test` | SDK | — | dev | WI-052: flows and profiling on a device (`integration_test/`) |
| `flutter_driver` | SDK | — | dev | WI-052: `test_driver/perf_driver.dart` writes the profiling timelines |

WI-015 added no package. WI-016 added `material_color_utilities` (until then a transitive dependency of the SDK). WI-017 added `flutter_lucide` (no native code, so the desktop plugin registrants did not change). WI-018 added no package (thumbnails use the framework's `ResizeImage` and image cache; sheets use `PinnedHeaderSliver`). WI-020 added no package (drift and drift_dev were pinned in WI-014; it added `build.yaml`, see §2). WI-019 added no package to the app; its throwaway spike (`spikes/library_access/pubspec.yaml`) uses `just_audio` `^0.10.6` (locked 0.10.6, latest stable, ADR-005 / ADR-006) with `audio_session` 0.2.4, `just_audio_platform_interface` 4.6.0 and `rxdart` 0.28.0 as transitive packages. WI-024 added `just_audio` 0.10.6, `audio_service` 0.18.19 and `audio_session` 0.2.4 (all published 2026-06-29, the latest stable); new transitive packages include `rxdart` 0.28.0 and, through audio_service, `flutter_cache_manager` 3.5.0 (with `sqflite` and `http`), which audio_service uses only for network artwork URIs: the app passes `file:` URIs only. `pub get` rewrote the macOS plugin registrant, committed with WI-024 (§5). BUG-002 and WI-025 added no package.

### 2.2 Bundled assets

| Asset | Source | Licence | sha256 |
|---|---|---|---|
| `assets/fonts/BricolageGrotesque-Variable.ttf` (family `Bricolage Grotesque`; axes `wght` 200–800, `wdth` 75–100, `opsz` 12–96) | `github.com/google/fonts`, `ofl/bricolagegrotesque/BricolageGrotesque[opsz,wdth,wght].ttf`, commit `6ce172f74aa3` | SIL OFL 1.1 | `413e7357809ddd12fd80a96a8a396de0e401638d4acd3cb3e37532f0472ac682` |
| `assets/fonts/OFL.txt` | same folder and commit | — | `4b5a7d8f37f5602621c8a8d7358a6a2e71317e6c231c661e15aef0275d3e07ba` |
| Lucide icon font (`packages/flutter_lucide/lucide`) | `flutter_lucide` 1.84.0 `lib/fonts/lucide.ttf`, declared by the package | ISC (licence text in `lib/design/icons/icon_licences.dart`, registered by `OffbeatApp` since WI-018) | — |

## 3. Code structure

Feature-first (ADR-001). Folders without code hold a short `README.md`.

```
lib/
  main.dart                 StartupTimeline first, then runApp(ProviderScope(overrides: startupTimeline + startedServiceOverrides, OffbeatApp))
                            at once (nothing awaited before the first frame, WI-026); marks the first frame
  app/
    app.dart                OffbeatApp: MaterialApp.router + themes + localisation delegates; registers the font and icon licences;
                            starts the app (watches appServicesProvider); themeMode = themeModeSettingProvider once started, dark before;
                            WI-039: themes from the Appearance settings (OffbeatTheme.darkWith(trueBlack, sleeveScale) / lightWith),
                            builder turns MediaQuery.disableAnimations on with "Reduce motion" (always installed)
    router.dart             routerProvider (@Riverpod keepAlive) → GoRouter (root navigator key; top-level redirect = AppRedirects):
                            /start → LaunchPage, /start/welcome → WelcomePage (fadeInPage: 220 ms fade, 120 ms with reduce motion),
                            /start/mode → ChooseModePage, /start/access → MusicAccessPage (first run, outside both shells);
                            shellRoute(simple) → SimpleShell, shellRoute(studio) → StudioShell (WI-027); the Home tabs → modeHome(mode)
                            (WI-030: Simple → SimpleHomePage; WI-031: Studio → StudioHomePage; S-06's previews render the same widget);
                            + /debug/gallery when kDebugMode
    debug/
      gallery_page.dart     GalleryPage (WI-018): every control and music component, dark / light, Low Tide sample accent;
                            ?section=…&theme=… opens a section directly; sample sleeves from design/components/sleeves/ (re-exported)
    router.g.dart           generated
    routes.dart             exports routes/app_routes.dart (kept so existing imports stay; WI-027)
    routes/                 route table (WI-027; README); later screen WIs replace placeholders here
      app_routes.dart       AppRoutes: /start, /start/welcome, /start/mode, /start/access, /s/home, /x/home; shell(mode) (/s, /x),
                            tab(mode, tab), home(mode), nowPlaying(mode) (= <home>/now-playing)
      route_table.dart      ShellTab (home, search, library; + studio, you in Studio) and ShellScreen / ShellScreens (inventory ID, name,
                            relative path, studioOnly, aboveShell, children; locationUnder fills and encodes :params). Every screen is
                            registered below every tab of each shell that has it, so the same screen has the same path in both shells
                            (/s/library/album/7 ↔ /x/library/album/7); aboveShell screens (Now Playing, sheets, car mode, visualizer) go on the root
                            navigator and cover the shell. 16 screens per Simple tab, 36 per Studio tab (51 + 185 locations; WI-060:
                            + the Visualizer below each tab and below Now Playing; the earlier "33 … 170" here was stale since WI-044);
                            ShellScreens.likedSongsId = 'liked' (WI-030: "Liked songs" is playlist/liked); WI-031:
                            dailyMixPlaylistId(id) = 'mix:<id>' (playlist/mix:genre:jazz), moodGenreId(mood) = 'mood:<mood>' (genre/mood:focus);
                            inSimpleSettings (S-51, S-61); ShellScreens.match(segments) (the screens a path names, as the router matches);
                            WI-032: searchResultsUnder(base, query:, genre:) → results?q= / results?genre=
      shell_routes.dart     shellRoute(mode, …): StatefulShellRoute.indexedStack, one branch per tab, placeholders for every page but Home,
                            the Library tab (LibraryPage, WI-033) and (WI-032) the Search tab (SearchPage) and results below every tab (SearchResultsPage: q / genre, the tab);
                            WI-034: album/:albumId → AlbumPage, artist/:artistId → ArtistPage below every tab (base = the path less the screen's segments, _baseOf);
                            WI-035: playlist/:playlistId → PlaylistPage (an app playlist's number, liked, mix:<mix id>); new-playlist and
                            playlist/:playlistId/edit → PlaylistEditorPage; track/:trackId/add-to-playlist → AddToPlaylistSheetPage (pageBuilder: a
                            ModalBottomSheetRoute on the root navigator);
                            nowPlayingPage (WI-028): Now Playing fades in over 360 ms (120 ms with reduce motion) as the dock sleeve flies;
                            WI-036: now-playing → NowPlayingPage(mode, base) (features/player);
                            WI-040: the Studio tab → StudioHubPage (features/player), the You tab → YouPage (features/history);
                            WI-045: folders → FoldersPage, genre/:genre → GenrePage (features/library), history → HistoryPage
                            (features/history), all Studio only
      deep_links.dart       DeepLinks: offbeat://now-playing → AppRoutes.nowPlaying(stored mode); before start-up is ready → /start and
                            followed when Launch reaches the Home; first run not finished → /start
      redirects.dart        AppRedirects (WI-027 session 2): deep link → /start/... and /debug/... stay → start-up or first run not
                            finished → /start → other mode's shell → locationInMode(uri, mode) (same tab and screens, query kept; Studio /
                            You tab → Simple Home; Studio-only screen → Simple Home, or that tab's Settings for S-51 / S-61)
      mode_switch.dart (+ .g.dart) ModeSwitch / modeSwitchProvider (@Riverpod keepAlive, WI-027 session 3): switchTo(mode) stores the
                            mode, then goes to locationInMode(current location) (Home when the screen has no equivalent); Settings stays
                            Settings; never touches the audio handler. The only way to change the mode after first run (S-60, WI-039).
                            WI-039: the current location includes a pushed screen (the top ImperativeRouteMatch; Home pushes Settings)
    placeholder_pages.dart  RoutePlaceholderPage (shows its location and, optionally, the screen's inventory ID and name, and a header),
                            RouteErrorPage (WI-036: Now Playing's stand-in, its tag and flight moved to design/components/music/sleeve_hero.dart)
    startup/                start-up (WI-026; README)
      app_startup.dart      AppServices (database, settings, audio handler), AppStartupSteps (.device(): openDefault + first query,
                            SharedPreferencesSettingsRepository.load, startOffbeatAudio; settings and audio kept once started
                            (keepSuccess); afterFirstFrame), StartupTimeline (marks from main: first frame, database, settings, audio,
                            ready, rescan; printed outside release); providers appStartupSteps, startupTimeline, appServices (after the
                            first frame; database ∥ settings → audio; no retry), startedServiceOverrides (appDatabase, settingsRepository,
                            audioHandler ← appServices), appReady (play recorder, WI-041: equalizer sync, session restore (a failure is
                            logged), ready, then
                            startupRescan), startupRescan (only when access already granted; never asks)
      app_startup.g.dart    generated
    first_run/              first run (WI-026; README)
      launch_page.dart      S-01: LaunchPage (always dark; leaves for launchDestination once appReady; error block + "Try again"),
                            LaunchBrand, OffbeatMark (same geometry as the native splash's splash_mark.xml), launchDestination
      welcome_page.dart     S-02: WelcomePage (one version, no sign-in link, ADR-008; scrolls when the copy needs room), WelcomeSleeveFan
      choose_mode_page.dart S-06: ChooseModePage (stores the answer, opens Music access; nothing pre-selected), ModeAnswerCard (the whole
                            card is one OffbeatPressable: label = mode, hint = sentence), ModeHomePreview (WI-054: SimpleHomeView /
                            StudioHomeView filled with ModePreviewSamples under the fade and the mode's dock playing Second Summer,
                            on a 390 × 844 phone, scaled; no pointer, focus, semantics or tickers; reads no provider)
      mode_preview_samples.dart ModePreviewSamples (WI-054): the previews' fixed content as the S-06 artboard's miniatures show it
                            (design's sample sleeves and titles, "Good evening", Studio's moods / mixes / week, the playing track)
      music_access_page.dart S-03: MusicAccessPage (one layout for both modes: the artboards differ only in which Home follows; asking,
                            denied, scan card (progress bar in text-1, counts, "Continue" while the scan goes on), failed scan; re-checks access
                            when the app resumes; "Not now" / "Continue" → finish, go to the mode's Home)
      music_access_controller.dart (+ .g.dart) MusicAccessController (@Riverpod keepAlive): MusicAccessStep asking → requesting →
                            denied | scanning → scanned | failed; allow, openSettings, recheck, retry, finish; waits for startupRescan
                            before its own scan; libraryCountsProvider (songs and distinct album ids in `tracks`, watched: the scan card's line)
    shells/simple/          Simple shell (WI-028; README)
      simple_shell.dart     SimpleShell (ConsumerWidget): AnimatedAccent(accentPaletteProvider) → AnnotatedRegion<SystemUiOverlayStyle> (dark icons
                            on light, light on dark) → Stack: the tab navigators, OffbeatFade, the dock (16 px from the sides, bottom = max(22 px,
                            system inset)); _ConnectedDock: currentTrack / playbackStatus / playbackPosition → SimpleDock, the track-changed title
                            for trackTitleDuration (3 s), goBranch (the open tab → its root), playPause, sleeve tap → push <tab>/now-playing
      simple_dock.dart      SimpleDock (kit.js K.dockA, A-S31-Dock; draws only) + DockTrack: tabs (open one a pill, icon only when its label does not
                            fit), OffbeatDisc (heroTag), play / pause (circle ↔ 14 px square, 220 ms); states playing / paused / track changed /
                            nothing queued (centred, as wide as the longest label needs); frosted bar (solid with reduce transparency), 1 px edge,
                            light shadow outside the bar; selection tick on tab change, light tap on play / pause; reduce motion: 120 ms fades
    shells/shared/          what both shells share (WI-029; README)
      docked_shell_frame.dart DockedShellFrame (ConsumerWidget): AnimatedAccent(accentPaletteProvider) → AnnotatedRegion<SystemUiOverlayStyle>
                            (dark icons on light, light on dark) → Stack: the tab navigators, OffbeatFade (height + raise), the dock (side
                            margin, bottom = max(bottom margin, system inset)); WI-052: PlaybackNoticeSlot (player feature) just above
                            the dock: songs skipped or not playable (playback_notices.dart groups the handler's failures)
      dock_playback.dart    DockTrack (title, artist, artwork; ==), trackTitleDuration (3 s, both modes), DockPlayback, DockPlaybackBuilder
                            (currentTrack / playbackStatus / playbackPosition → DockPlayback; "just changed" for trackTitleDuration, not when
                            a queue starts from nothing)
      shell_tabs.dart       ShellTabLook: labelIn(l10n), icon (house, search, library, sliders-vertical, user)
    shells/studio/          Studio shell (WI-029; README)
      studio_shell.dart     StudioShell: DockedShellFrame (12 px sides, 22 px bottom, 210 px fade); _ConnectedDock: DockPlaybackBuilder →
                            StudioDock, goBranch (the open tab → its root), play / pause, previous, next, track tap → push <tab>/now-playing,
                            sleeveHeroTag = nowPlayingSleeveTag
      studio_dock.dart      StudioDock (kit.js K.dockB, B-S31-Dock; draws only): mini-player row (40 px OffbeatArtwork as Hero, title, artist /
                            "Now playing", one link; previous, OffbeatPlayPauseButton, next; 48 px targets, circles where drawn), 2 px progress
                            line in the accent, five tabs (icon in a 52 × 28 pill over the name, open one on the soft accent; the name scales
                            down, never cut); frosted panel, 28 px corners; states playing / paused / track changed (cross-fade) / nothing
                            queued; swipe toward the start → next, toward the end → previous (48 px or a 700 px/s fling; the track follows the
                            finger and eases back; reduce motion: no movement); selection tick on tab change; one Hero per tag in a cross-fade
  core/                     README — logging, errors, result types, platform channels
    database/               local database (ADR-004), WI-020
      app_database.dart     AppDatabase (drift): schemaVersion 7 (v2: library_scan_marks, WI-022; v3: pins, WI-023; v4: saved_queues, saved_queue_entries, playback_sessions, WI-025; v5: source_kind / source_id on play_events and playback_sessions, WI-055; v6: replay_gain_* and replay_gain_read on tracks, WI-042; v7: no schema change, replay_gain_read = 0 on WAV tracks so the next scan reads their tags, WI-057), createAll + migration steps, PRAGMA foreign_keys = ON; openDefault() = app support folder, background isolate
      database_provider.dart appDatabaseProvider (@Riverpod keepAlive; throws unless overridden: the app's opened database, or an in-memory one in tests), WI-023
      app_database.g.dart   generated
      search.drift          FTS5 table track_search (title, artist, album, lyrics; unicode61, diacritics removed), view search_source
                            (overrides applied, lyrics joined), nine search_sync_* triggers on tracks / tag_overrides / lyrics_cache,
                            queries searchTracks, clearTrackSearch, fillTrackSearch
      stored_date_time.dart storedDateTime(): UTC, whole milliseconds (how every repository writes a timestamp)
      tables/               library_tables (tracks (v6: nullable replay_gain_track_db / _track_peak / _album_db / _album_peak; replay_gain_read, default true,
                            0 for the rows a v6 migration found, and for WAV rows in v7), albums, artists, genres, folders, library_scan_marks, tag_overrides, lyrics_cache, recent_searches, pins),
                            playlist_tables (playlists, playlist_entries, smart_playlist_rules, likes), history_tables (play_events; v5: nullable source_kind / source_id),
                            player_tables (eq_presets; WI-025: saved_queues, saved_queue_entries keyed by (queue, position), playback_sessions: one row,
                            CHECK (id = 0), track ids and play order as JSON; v5: the queue's source_kind / source_id); primitive columns only, no feature imports
  design/                   README — design system (ADR-007)
    tokens/
      colors.dart           OffbeatColors (ThemeExtension): .dark / .light, design-direction.md §2.1 + glow fallback
      typography.dart       OffbeatType: the eight roles of §3, textTheme; withTabularFigures()
      spacing.dart          OffbeatSpacing (§4)
      radii.dart            OffbeatRadii (§4), sleeveFor(size); WI-036: panel (20, Simple Now Playing's "Up next" line)
      elevation.dart        OffbeatElevation: blur, translucency, light-only shadow (§4)
      motion.dart           OffbeatMotion: durations and curve (§6)
    theme/
      offbeat_theme.dart    OffbeatTheme.dark / .light (ThemeData), colorSchemeFor(); WI-039: darkWith(trueBlack, sleeveScale) (bg
                            #000000 = trueBlackBg), lightWith(sleeveScale)
      sleeve_shape.dart     WI-039: OffbeatSleeveShape (ThemeExtension: scale of the §4 sleeve radii, 0 / 1 / 2 from "Sleeve corners";
                            scaleOf, radiusOf); read by OffbeatArtwork.borderRadiusFor(scale:), OffbeatCard, OffbeatRecordSleeve, the
                            sleeve Hero, the Library tiles and playlist mosaics
      font_licences.dart    registerFontLicences() (idempotent, called by OffbeatApp)
    accent/                 accent from artwork (§2.2, §2.5), WI-016
      accent_palette.dart   AccentPalette (ThemeExtension): accentDark, accentLight, glow, dataTone, onAccent; .fallback = Brass
      accent_extractor.dart AccentRules (tones 80 / 40, glow 14, chroma 16–48, grey < 12); paletteFromRgba, seedFromPixels, paletteFromSeed (pure Dart)
      accent_engine.dart    AccentEngine: decode scaled to ≤ 112 px (engine threads) → Isolate.run → per-album LRU cache (200)
      data_tone.dart        dataTone(accent), Oklch (port of design/gen/datatone.js)
      animated_accent.dart  AnimatedAccent (600 ms, 120 ms with reduce motion), themeWithAccent(theme, palette)
    icons/                  Lucide (§5), WI-017
      offbeat_icons.dart    OffbeatIcons: the 63 icons the design uses (lower camel case), byName
      offbeat_icon.dart     OffbeatIcon(icon, size, color, filled): font outline, or a painted filled shape
      filled_glyphs.dart    FilledGlyphs: heart, play, pause, skip back / forward from Lucide 1.84.0 path data (ISC)
      icon_licences.dart    lucideLicenceText (verbatim), registerIconLicences() (called by OffbeatApp)
    components/
      controls/             component kit 1 (kit.js controls), WI-017; controls.dart exports them all
        pressable.dart      OffbeatPressable: ≥ 48 × 48 hit area (the drawn part keeps the artboard size, centred), tap + Enter/Space, semantics, pressed/focused/selected/disabled states; FocusRing
        badge.dart          WI-034: OffbeatBadge (22 px outlined pill, micro text-2, line border: Studio Album's quality badge)
        control_colors.dart ControlColors.of(context): accent, primary fill (dark: accent; light: Ink + Bone), selected-chip fill (accentFill), pressed and disabled looks
        buttons.dart        OffbeatPillButton (primary / secondary / on sheet; 52 / 48 / 44 drawn), OffbeatIconButton (44 px circle), OffbeatLinkButton
        chips.dart          OffbeatChip (36 px pill in a 48 px target), OffbeatChipRow
        sections.dart       OffbeatSectionHeader, OffbeatCaption, OffbeatGroup
        segmented.dart      OffbeatSegmentedControl<T>, OffbeatModeSwitch
        slider.dart         WI-043: OffbeatSliderRow (s_studio.js `slider`: label + value, 6 px accent track and 16 px thumb on a 48 px target, end labels; whole steps, one change per gesture, arrow keys and screen-reader steps)
        rows.dart           OffbeatSwitchTrack, OffbeatSwitch, OffbeatSwitchRow, OffbeatNavRow
        text_field.dart     OffbeatTextField (search field with trailing action)
        fit_text.dart       OffbeatFitText (WI-031): one line that narrows along the font's wdth axis by at most 3 % before it
                            ellipsises (BUG-001: never cut by a sliver); OffbeatCard's one-line titles use it
        top_bar.dart        OffbeatTopBar (back, title, right slot)
      music/                component kit 2 (kit.js music parts), WI-018; music.dart exports them all; WI-052: notice_bar.dart
                            (OffbeatNoticeBar: message + optional link action; stacks at large text) for the error states
        artwork.dart        OffbeatArtwork: sleeve (6 / 10 px corners by size) or artist circle, placeholder, thumbnail decoded at display size (ResizeImage → image cache)
        list_row.dart       OffbeatRowDensity (simple 60 / 48, studio 52 / 40), OffbeatListRow (K.row; WI-032: subtitleHighlights, text-1 at 600), OffbeatTrackRow (K.trackRow: sleeve or number lead, more / duration / both / drag / none);
                            WI-034: optional minHeight on both (≥ 48; Studio Album's tracklist uses 48)
        record_sleeve.dart  WI-034: OffbeatRecordSleeve (S-20 header: sleeve over a vinyl record, label in accentFill, the sleeve's 10 / 0 / 24 shadow; Simple 200/184/96, Studio 168/152/78)
        artist_collage.dart WI-034: OffbeatArtistCollage (artist picture from album sleeves: 4+ → 2 × 2 square cells in a circle, 1–3 → the newest, none → placeholder)
        browse_tile.dart    WI-032: OffbeatBrowseTile (S-11 tile: 48 px sleeve, 64 tall, body-l 600), OffbeatBrowseTileGrid (two columns)
        top_result_card.dart WI-032: OffbeatTopResultCard (S-12: 72 px sleeve or artist circle, display-m name, 48 px play in the primary fill)
        eq_bars.dart        OffbeatEqBars: three bars in the accent, 0.9 s loop; stop when paused, still with reduce motion
        tile.dart, card.dart, shelf.dart   OffbeatTile (K.tile), OffbeatCard (K.card, round for artists), OffbeatShelf (header + horizontal row)
        seek_bar.dart       OffbeatSeekBar: start / change / end callbacks, thickens under the finger, time label above the thumb, slider semantics, arrow keys;
                            WI-036: OffbeatSeekBar.waveform (44 px band, times 6 below, 70 bars 3 / 5 px, 4–40 px tall, played part in the
                            accent, playhead under the finger; the plain bar centred in the band until the levels are known)
        track_time.dart     formatTrackTime (m:ss, h:mm:ss)
        frosted_surface.dart OffbeatFrostedSurface: surface-2 at 78 % over a 24 px blur; solid when MediaQuery.highContrast (stand-in for "reduce transparency")
        sheet.dart          OffbeatSheet: 28 px top corners, handle, pinned frosted header, content as box or slivers
        empty_state.dart    OffbeatEmptyState (S-72 layout; .error variant), OffbeatGhostSleeves
        disc.dart           OffbeatDisc: dock sleeve in a conic progress ring; turns every 9 s while playing, stops when paused, never with reduce motion;
                            optional heroTag makes the turning sleeve a Hero (WI-028)
        glow.dart, fade.dart OffbeatGlow (radial wash ≤ 60 %), OffbeatFade (K.fade, 150 / 210 px)
        dock_parts.dart     (WI-029, moved from Simple's dock) OffbeatDockSurface (frosted bar, 1 px line edge, light-theme shadow outside the
                            shape only; any OutlinedBorder; softAccentOf), OffbeatPlayPauseButton (44 px in a 48 px target, circle ↔ 14 px
                            square over 220 ms, light tap), OffbeatDockMotion (reduce motion: no movement, 120 ms fades);
                            WI-032: OffbeatDockGeometry (bottomMargin 22, simpleBarHeight 64, bottomOf(context) = the margin or a taller
                            navigation bar), read by SimpleDock / StudioDock and by screens that clear the dock (Home, Search)
        sleeve_hero.dart    WI-036 (moved from app/placeholder_pages.dart): nowPlayingSleeveTag, OffbeatSleeveHero (Now Playing's large
                            sleeve as the Hero the docks' sleeves grow into; the flight squares the dock sleeve off from round (Simple's disc)
                            or its own corners (Studio's square sleeve); no flight with reduce motion); WI-036: OffbeatPlayPauseButton takes
                            diameter / glyphSize / squaredRadius (Now Playing: 76 / 30 / 24)
      sleeves/
        sample_sleeves.dart SampleSleeve (the design's sample sleeves painted in code, pixel size per use; WI-018, in app/first_run/
                            from WI-026, here since WI-054 so features/ need not import app/): Welcome, S-06 previews, Home's
                            "Liked songs" and mix covers, the gallery (which re-exports it)
  features/                 README — per-feature layout: data/ domain/ presentation/{shared,simple,studio}
    library/
      domain/               MediaId (`ms:<id>`), Track, Album, Artist, Genre, Folder, TagOverride (+applyTo), LyricsCacheEntry, RecentSearch;
                            Track (with tag overrides), Album, Artist, Genre, Folder, LyricsCache, RecentSearch and TrackSearch repository interfaces;
                            WI-023: LibrarySort / LibraryList (orders per list) + sortKeyOf / compareText / TextOrder (case and Latin accents folded),
                            LibraryListings, CollectionQueries, FolderTree (StorageVolume: kind + number, FolderNode, FolderRoot, FolderContents),
                            PinTarget / PinnedItem + PinRepository, PlaylistSummary, SearchIndex (+ SongCandidate, LyricsCandidate);
                            WI-045: FolderRules (folder_rules.dart: included / excluded folder paths, each covering its subfolders),
                            FolderTree.tracksBelow (Play folder), GenreGroup (several genre tags, equal by value) + CollectionQueries
                            genreGroupPopularTracks / genreGroupNewAlbums / genreGroupArtists (a mood's genres together; the single-genre
                            queries call them with one genre), LibraryListings.playHistory (PlayedTrack: play id, track, time; S-26)
                            WI-046: MediaSource.tag (`tag:<n>`: an album or artist made by tag edits, ADR-010), WI-057: MediaSource.wav (`wav:<n>`:
                            an artist named by WAV tags that no other song has, ADR-015), TagOverride.between
                            (only what differs from the file), TrackRepository.watchById / fileTrack
      data/                 Drift…Repository for each; track reads apply the override; DriftTrackSearchRepository + ftsQueryFor (every word quoted);
                            WI-023: track_rows.dart (row → Track mapping), library_query_support.dart (track + override + plays SELECT, orders),
                            DriftLibraryListings, DriftCollectionQueries, DriftFolderTree (path ranges below a folder), DriftPinRepository,
                            DriftSearchIndex + ftsPrefixQueryFor (`"word"*`, column filters); library_providers.dart (+ .g.dart): services (WI-025: trackRepositoryProvider,
                            artworkCacheProvider, albumArtworkFinderProvider for the player) and
                            one stream provider per list; WI-030: LibraryListings.recentlyAddedAlbums, recentlyPlayed (tracks),
                            recentlyPlayedAlbums (PlayedAlbum: album + last play), likedSongsLastPlayed, with providers;
                            WI-055: recentSources (RecentSource = RecentAlbumSource | RecentArtistSource | RecentPlaylistSource |
                            RecentLikedSongsSource: what plays were started from, newest first, each once, gone ones left out), with
                            recentSourcesProvider; recentlyPlayedAlbums and likedSongsLastPlayed count only plays with no source;
                            WI-031: trackPlays(before:) (TrackPlays: every track with its plays before a time), listeningSince(since)
                            (ListeningSummary: listened time, top artist), with providers; (WI-040's listeningPerDay and its provider
                            were removed in WI-049, owner decision 2026-12-03: no screen read them since WI-048);
                            WI-048: listenedPlays(from, until) (ListenedPlay: every counted play of a span with its track, null when
                            removed), listenedPlaysProvider(from:, until:);
                            albumArtworkImagesProvider (AlbumArtworkImages: the small / large thumbnail of an album as an
                            AlbumArtworkImage, a FileImage whose key also holds the album's artwork version; BUG-017, was
                            albumArtworkFilesProvider giving the File), AlbumArtworkVersions (keep-alive: per album id, how many
                            times a scan stored or removed its artwork this app run); album_artwork_image.dart (AlbumArtworkImage);
                            WI-036: track_lyrics.dart (+ .g.dart): TrackLyricsReader (lyrics_cache while the file is unchanged, else the
                            music source, then cached, "none" too), trackLyricsProvider(trackId);
                            WI-045: DriftFolderTree.tracksBelow, the genre-group queries (`t.genre IN (…)`), DriftLibraryListings.playHistory
                            (one row per play, newest first, tracks gone from the library left out), with genreGroup… and playHistory
                            providers
                            WI-046 (ADR-010): every album / artist read uses the effective ids (library_query_support.dart:
                            effectiveAlbumIdSql / effectiveArtistIdSql, inAlbumSql / byArtistSql: an edited song joins the unedited
                            album with that title and album artist, or the artist with that name, else the songs edited alike form
                            `tag:<n>`); tag_edits.dart (+ .g.dart): TagEdits save / reset (override, picked artwork kept in
                            <app support>/track_artwork/, collections rebuilt), tagEditsProvider, trackArtworkStoreProvider
        source/             the phone's music library (ADR-005), WI-022:
          music_source.dart MusicSource (checkAccess, requestAccess, openSettings (WI-026), scan(baseline:) event stream, artwork(trackId, size),
                            lyrics(trackId)),
                            MusicAccess (granted / limited / denied / revoked), ScanBaseline.needsRead (DATE_MODIFIED + generation),
                            SourceTracks (+ albumArtwork), SourceScanEnd (+ volume marks), SourceArtwork, ArtworkSize (256 / 1024), SourceLyrics
          media_store_music_source.dart  MediaStoreMusicSource on channel offbeat/music_library (protocol table in its doc comment):
                            cheap listing → reads only what needsRead wants, in pages of 250 → per-file pass (genre on API 24–29, year when
                            MediaStore has none, one picture per album); trackFromMediaStore; folders volume first (folderOnVolume, folderFromFilePath)
          library_scanner.dart LibraryScanner: progress events, batched writes (250 per transaction), only differing rows, removal of
                            gone tracks, albums / artists / genres / folders rebuilt by diff, scan marks, artwork before its tracks;
                            WI-052: reads only stored keys up front (full rows per batch), skips the collections rebuild when nothing
                            changed (`#collections-pending` mark guards a stopped scan), artwork that cannot be stored is counted
                            (ScanResult.artworkNotStored) and the scan goes on; BUG-017: ScanResult.artworkChanged (albums whose artwork was stored or
                            removed; ArtworkCache.remove returns the albums that had some) → scan_providers raises their versions
                            and empties the accent engine's palette cache; needsRead after a MediaStore version change: date alone
          library_rows.dart trackRowFor, LibraryCollections (collections derived from the tracks; enclosing folders up to the volume;
                            WI-046: firstTracks)
          library_collections_sync.dart (WI-046, ADR-010) readGroupedTracks (edits applied, effective ids), CollectionChanges
                            (diff shared with the scanner), albumArtworkGone, copyEditedAlbumArtwork, LibraryCollectionsSync.rebuild
                            (after a tag edit, in one transaction); the scanner builds its collections from the grouped tracks
          artwork_cache.dart ArtworkCache: <app support>/artwork/{small,large}/<album id>, written via .part + rename; WI-046: copy;
                            WI-052: put / copy return false instead of throwing when the files cannot be written (storage full);
                            scan_providers.dart ArtworkNotStored (in memory) feeds the Library's banner
          scan_providers.dart (+ .g.dart, WI-026) musicSourceProvider (MediaStoreMusicSource), libraryScannerProvider (one scanner);
                            WI-045: the scanner reads the stored folder rules (settings includedFolders / excludedFolders) at the start of
                            each scan, leaves out tracks in excluded folders (removing stored ones) and remembers left-out items for the
                            app run
          folder_choices.dart (+ .g.dart, WI-045) FolderChoices / folderChoicesProvider (keep-alive; state = the stored FolderRules):
                            setIncluded(path, include:) stores the rules, then runs one library scan (waits while another runs)
      presentation/shared/  WI-033 (README in features/library): library_controller.dart (+ .g.dart): LibraryLayout (list / grid; in
                            domain/library_sort.dart since WI-040, re-exported), LibraryChip
                            (Playlists, Albums, Artists, Songs; + Folders in Studio, which opens S-24; no Downloads chip, ADR-008),
                            LibraryChoices (list, order per list, layout; Simple: default order, list), libraryNowProvider,
                            LibraryController / libraryControllerProvider (keep-alive; WI-040: state = each mode's LibraryChoices, read
                            from the settings store in build, choicesIn(mode); showList / sortBy / setLayout / toggleLayout take the mode,
                            show the change at once and store it in the background; pin, unpin, togglePin from the stored pins), libraryContentProvider(mode) → LibraryContent (sort, layout, Pinned
                            row, sealed LibraryItems of the shown list, libraryIsEmpty = no songs and no playlists); "Liked songs" leads
                            Playlists while it is not pinned; playSongs; session 2: library_page.dart (LibraryPage(mode), the wiring
                            once for both modes: navigation below the Library tab, sort and options sheets, long-press pin with a read-out,
                            retry), library_parts.dart (heading, chips, Pinned row, LibraryPinGesture, tiles three a row, lazy rows, sort
                            sheet, options sheet, showLibrarySheet: the first sheets a screen opens, above the shell on the scrim)
                            session 3: library_access_controller.dart (+ .g.dart): LibraryAccessStep checking / noAccess / refused /
                            ready / scanning, LibraryAccessController (recheck: on build and when the app resumes; allow, openSettings,
                            scan: a full rescan with the library feature's own scanner; a scan already running is not an error);
                            LibraryEmptyBlock (S-72 on Android: one action per step: Allow access, Open settings, Scan this phone)
                            WI-046 (Studio): track_info_controller.dart / track_info_page.dart (S-54 above the shell at
                            `…/track/:id/info`); tag_editor_controller.dart / tag_editor_page.dart (S-53 at `…/track/:id/tags`; Save
                            → TagEdits, then QueueControls.refresh for the queued song); song_artwork.dart (a song's chosen picture,
                            else its album's, on song rows); select_mode.dart (+ .g.dart: SelectItem, SongSelection, selectLengthText,
                            SelectModeActions / selectModeActionsProvider), select_mode_page.dart (openSelectMode: Select mode, S-75, as
                            a page on the root navigator, no route (a state of a list, WI-027), covering the dock with its bulk bar;
                            sources: the Library's Songs, a playlist; AddSongsTarget for a playlist's "Add songs"), select_parts.dart
                            (top bar, title, checkbox rows, bulk bar, SelectModeScaffold)
                            WI-047: select mode's Remove (`SelectBarAction.danger`; an app playlist that is not smart and Liked
                            songs; `PlaylistController.removeItems` + `undoRemovals`, UndoBar); PlaylistController lists a smart
                            playlist's songs from `smartPlaylistTracksProvider` (source PlaylistPlaySource(id)); S-52 Smart playlist
                            (Studio): smart_playlist_form.dart (SmartDraft, SmartField / SmartOperator, a rule's three parts, defaults,
                            labels, the Year / Plays sheets' parsing), smart_playlist_sheets.dart (SmartChoiceSheet, SmartNumbersSheet),
                            smart_playlist_page.dart (SmartPlaylistPage at `new-smart-playlist` and `playlist/:id/rules`: the draft, the
                            live preview, Save through SmartPlaylistEditing); ways in: the Studio Library's Playlists tool
                            (`sliders-vertical`) and a smart playlist's options ("Edit rules")
      presentation/studio/  (besides the earlier views) WI-047: StudioSmartPlaylistView (B-S52: bar, Name, All / Any, rule rows of
                            three menus that go two lines when narrow and stack at large text, Add a rule (dashed), limit and sort,
                            the live count, the songs with lengths)
      presentation/simple/  WI-033: SimpleLibraryView (A-S13: display-l, New playlist, four chips, 60 px rows); WI-046: SimpleSelectView
                            (Select mode from "Add songs" only)
      presentation/studio/  WI-033: StudioLibraryView (B-S13: display-m, Sort, Show as grid, New playlist, Folders chip, 52 px rows with
                            song lengths, grid of tiles); WI-046: Select on the Songs list and a song row's long-press open Select mode;
                            StudioTrackInfoView (B-S54), StudioTagEditorView (B-S53), StudioSelectView (B-S75)
      Album and Artist (S-20, S-22), WI-034 (one route, one controller set and two layouts each; files listed in features/library/README.md):
        shared/             collection_player.dart (+ .g.dart: CollectionPlayer: Play = shuffle off from the first song, Shuffle = shuffle on
                            from a random one, a tapped song = from it; every queue carries its PlaySource, WI-055); album_controller.dart
                            (+ .g.dart: AlbumContent, AlbumController(albumId): watched album + tracks, null when gone; play / shuffle /
                            playTrack as AlbumPlaySource); album_parts.dart (AlbumActions, AlbumLook, CollectionScaffold (the playing track's
                            glow, top bar, dock room; also the Artist's), AlbumHeader, AlbumArtistLink, AlbumTrackList, collectionStatusSlivers);
                            album_quality.dart (AudioFormat from the MIME type, AudioQuality.of: Studio's badge); album_page.dart (AlbumPage:
                            artist link, Studio's track options and credits → Track info); artist_controller.dart (+ .g.dart: ArtistContent,
                            ArtistController(artistId): songs, 5 popular, albums; play / shuffle / playPopular as ArtistPlaySource;
                            toggleFollow = pin; similarArtistsOfProvider); similar_artists.dart (artists sharing genres, scored by songs in
                            them); artist_parts.dart (ArtistHeader with OffbeatArtistCollage, Popular, Albums and Fans also like shelves);
                            artist_page.dart (ArtistPage); WI-035: CollectionPlayer.playAt (from an index);
                            WI-045 (Studio only): folders_parts.dart (volume and folder words, MusicFolderChoice), folders_page.dart
                            (FoldersPage: S-24 at `folders`; volumes, moving down in place, Back up one folder, Play folder, include /
                            exclude through FolderChoices) + studio/studio_folders_view.dart (B-S24); genre_controller.dart (+ .g.dart:
                            genreSubjectOf (`mood:<mood>` | a genre tag), GenreController(genreId): a mood = the library's genres that fit
                            it (genreFitsMood, features/home), GenreContent, GenreFilter; genreGlowProvider: the newest album's palette
                            through the accent engine), genre_page.dart (GenrePage: S-23 at `genre/:genre`, the glow = the genre's colour,
                            themeWithGenreGlow) + studio/studio_genre_view.dart (B-S23; chips New / Popular / Artists; editorial
                            playlists hidden, ADR-008)
      Playlist (S-21), WI-035 (one route for app playlists, Liked songs and daily mixes; files listed in features/library/README.md):
        shared/             playlist_controller.dart (+ .g.dart: PlaylistSubject.parse → AppPlaylistRef | LikedSongsRef | DailyMixRef;
                            PlaylistSubject = AppPlaylistSubject | LikedSongsSubject | DailyMixSubject (source, canReorder, canRemove, sorts);
                            PlaylistSort, PlaylistContent.itemsIn, PlaylistSortChoice(id), PlaylistController(id): play / shuffle / playAt in the
                            order shown with the list's PlaySource, move (optimistic, then stored), remove → PlaylistRemoval + undo; a mix is read
                            from home's homeDailyMixesProvider, read-only); playlist_parts.dart (PlaylistScaffold on bg, PlaylistBody, PlaylistCover:
                            chosen image or 2 × 2 mosaic of the first four different sleeves, PlaylistHeader, Studio's PlaylistSortRow and
                            PlaylistSortSheet, PlaylistTrackList: long-press drag (custom order only), swipe to remove, Move up / down / Remove
                            semantics actions; PlaylistUndoBar); playlist_page.dart (PlaylistPage: the wiring, undo bar above the dock, 6 s)
        simple/, studio/    SimplePlaylistView (A-S21: 140 px cover, 60 px rows), StudioPlaylistView (B-S21: 120 px cover, sort row, 52 px rows
                            with length; no download or collaborators, ADR-008)
        sessions 2–4:       "More options" (app playlists) → PlaylistOptionsSheet: Rename (Simple) / Edit playlist (Studio), Delete playlist;
                            playlist_editor.dart (+ .g.dart: PlaylistEditing create / save (trimmed names, picked cover copied, old one deleted),
                            delete / restore / forget (DeletedPlaylist), playlistCoverPickerProvider (image_picker), PlaylistNameSheet: Simple's
                            S-63 and the name step of Add to playlist); playlist_editor_page.dart (PlaylistEditorPage: Studio's full editor
                            studio/studio_playlist_editor_view.dart, Simple's name sheet under the top bar; Create replaces itself with the new
                            playlist); add_to_playlist.dart (+ .g.dart: AddToPlaylistController(trackId): find, toggle add / take back, like,
                            createWith; AddToPlaylistSheet (S-35, both modes), AddToPlaylistSheetPage); undo_bar.dart (UndoBar: one bar in the
                            root overlay above the dock, 6 s, untimed with a screen reader; removals and deletes); the Library's Simple "New
                            playlist" opens the name sheet, Studio's the editor route; WI-038: track_options.dart (+ .g.dart:
                            trackOptionsTrack(trackId), textSharer (share_plus), TrackOptionsActions (like, play next, add to queue, share
                            "Title — Artist"; read on tap), TrackOptionsNavigation (filled by the route: Add to playlist above it, album /
                            artist below the tab or, from Now Playing, closing the player, sleep timer in its place), TrackOptionsSheet
                            (S-34, both modes; Studio adds Track info and Edit tags; Download hidden, ADR-008), TrackOptionsSheetPage,
                            TrackOptionsTile); WI-039: collection_options.dart (CollectionOptionsSheet: an album's / artist's "More
                            options" from the S-20 / S-22 top bar: Play next, Add to queue, Add to playlist for all its songs, Pin /
                            Unpin (Studio artist: Follow / Unfollow), Go to artist; opened by openAlbumOptions / openArtistOptions),
                            LibraryOptionsHeader (library_parts.dart, shared with LibraryEntrySheet), AddToPlaylistSheet.songs (several
                            songs; key addToPlaylistSongsKey; no Liked songs row); librarySizeBytesProvider (data/; SUM of size_bytes);
                            LibraryScanner.onFinished (scan_providers.dart stores lastScanAt); ArtworkCache.sizeBytes / clear
        simple/, studio/    SimpleAlbumView (A-S20), StudioAlbumView (B-S20: 48 px rows with length and more, quality badge, Credits and
                            details; no download, ADR-008); SimpleArtistView (A-S22), StudioArtistView (B-S22: Follow / Following, shuffle icon,
                            Fans also like; no About, ADR-008)
    home/                   Home (S-10 / S-76), WI-030, WI-031; README; presentation only (reads the library's lists, plays through the player)
      presentation/shared/  home_content.dart (HomeGreeting: morning 05:00, afternoon 12:00, evening 17:00–05:00, nextChangeAfter;
                            HomeTile = HomeAlbumTile | HomePlaylistTile (WI-055) | HomeLikedSongsTile; jumpBackInTiles (recent sources
                            merged with WI-030's rule for plays with no source, WI-055); HomeLimits 6 / 10 / 5; HomeContent),
                            home_controller.dart (+ .g.dart): HomeClock / homeClockProvider, homeGreetingProvider (re-evaluates at the
                            next boundary), HomeController / homeControllerProvider (the five lists as one HomeContent; playRecentlyPlayed),
                            home_tiles.dart (HomeArtworkOf, HomeTileGrid: "Jump back in" in two columns, both modes; WI-031);
                            WI-031, Studio's sections (pure Dart, then providers): daily_mixes.dart (MixRules 6 / 25 / 30 / 10; DailyMix
                            (GenreMixKind | LibraryMixKind, 25 tracks, lead artists); dailyMixes(library, day): genre mixes by plays, then
                            library mixes; weighted by 1 + √plays with a hash of day, mix and track as the random numbers), home_moods.dart
                            (HomeMood focus / energy / unwind / commute, genre words, genreFitsMood), home_sections_controller.dart (+ .g.dart:
                            homeDay (re-evaluates at midnight), homeDailyMixes (plays before today), homeMoods, homeWeekListening (since
                            Monday); startOfDay, startOfWeek)
      presentation/simple/  simple_home_page.dart: SimpleHomePage (providers + navigation below /s/home) and SimpleHomeView (the A-S10-Home
                            layout; S-72 block for an empty library; error block)
      presentation/studio/  studio_home_page.dart (WI-031): StudioHomePage (providers + navigation below /x/home) and StudioHomeView (the
                            B-S10-Home layout: chips, four tiles, Daily mixes, New for you, stats teaser, Recently played; S-72 block; error
                            block)
    search/                 ranked search and recent searches (S-11, S-12), WI-023; the Search screens (S-11, S-12, S-73), WI-032; README
      domain/               search_text.dart (tokens, SearchQuery, MatchTier / matchName, findLyricLine → LyricLine with highlight ranges, LRC tags
                            removed), search_results.dart (SearchResults, sealed SearchHit, LyricMatch, SearchLimits), LibrarySearch (ranking,
                            top result rule, grouping), RecentSearches (order, dedupe, cap 10)
      data/                 search_providers.dart (+ .g.dart): librarySearchProvider, searchResultsProvider(query), recentSearchesProvider,
                            recentSearchListProvider
      presentation/shared/  WI-032: search_screen_controller.dart (+ .g.dart): searchClockProvider, SearchScreenController (SearchState:
                            text, SearchView browse / waiting / found / no results with suggestions / failed; 150 ms debounce, late results
                            dropped; recent searches recorded on submit, opened result, tapped recent), browseGenres + searchBrowseTilesProvider
                            (6 genres with most tracks, each with its newest album); search_suggestions.dart: SearchSuggester ("Did you
                            mean": names found by each word's first letter through the FTS index, edit distance with swaps); session 2:
                            browseGenre (a tile: the genre's songs, albums, artists), show (a link's query), retry, playSongs, playTop (WI-035: a
                            playlist with songs too, as the playlist);
                            session 3: SearchFilter + setFilter + filterResults (Studio's chips: one group, the top result back at its head);
                            search_page.dart: SearchPage (S-11) and SearchResultsPage (S-12 / S-73) wiring, once for both modes;
                            search_parts.dart: field row, field button, recent rows, result sections, No results block
      presentation/simple/  WI-032: SimpleSearchView (A-S11), SimpleSearchResultsView (A-S12, A-S73)
      presentation/studio/  WI-032: StudioSearchView (B-S11, no voice button: ADR-008; tiles open S-23), StudioSearchResultsView (B-S12 with
                            the filter chips, Studio rows with song lengths; B-S73)
    playlists/
      domain/               Playlist, PlaylistEntry, SmartPlaylistRule (+ sealed SmartCondition), Like; Playlist (with ordered entries),
                            SmartPlaylistRule and Like repository interfaces
      data/                 Drift…Repository for each (likes watched, WI-025; WI-047: SmartPlaylistRuleRepository.watchForPlaylist);
                            smart_condition_json.dart (conditions ↔ JSON); WI-047: smart_playlist_engine.dart (smartWhereSql: the
                            conditions as one WHERE over tracks + tag_overrides, All AND / Any OR, values bound; addedSince;
                            sortSmartTracks: seven orders, random stable per playlist id; watchSmartPlaylist / …Rule: SmartPlaylistResult
                            (songs after the limit, matched before it), re-run on tracks, tag edits, plays and likes);
                            smart_playlist_providers.dart (+ .g.dart: smartPlaylistClockProvider, smartPlaylistRuleRepositoryProvider,
                            smartPlaylistRuleProvider(id), smartPlaylistTracksProvider(id), smartPlaylistPreviewProvider(rule),
                            SmartPlaylistEditing: create / update a smart playlist with its rule in one transaction);
                            like_providers.dart (+ .g.dart, WI-025): likeRepositoryProvider, isLikedProvider(trackId), likedSongsProvider
                            (liked tracks still in the library, newest like first), likeControlsProvider (LikeControls: like, unlike, toggle);
                            WI-035: PlaylistRepository.watchById / watchEntries, PlaylistTrack (entry + track), playlistRepositoryProvider,
                            appPlaylistProvider(id), appPlaylistTracksProvider(id), watchPlaylistTracks (entries whose song left are left out);
                            PlaylistRepository.restore (Undo after a delete: same id, times, entries); PlaylistCoverStore (+ provider):
                            picked covers copied into <app support>/playlist_covers/, discard only its own files
    history/
      domain/, data/        PlayEvent, PlayEventRepository (+ watchPlayCount, WI-025), DriftPlayEventRepository; WI-025: PlayCountRule
                            (30 s or half the track, whichever first), history_providers.dart (+ .g.dart): playEventRepositoryProvider,
                            playCountProvider(trackId); WI-055: play_source.dart (PlaySource = Album | Artist | Playlist | LikedSongs |
                            Other PlaySource; storedKind / storedId, fromStored: anything unreadable is other), PlayEvent.source,
                            record(…, source:); WI-035: DailyMixPlaySource (kind playlist, stored id mix:<mix id>; left out of recentSources);
                            WI-045: PlayEventRepository.clear() (every play; S-26 "Clear")
                            WI-046: PlayEventRepository.watchLastPlayed + lastPlayedProvider(trackId) (S-54's "Last played")
                            WI-048 (pure Dart): listening_stats.dart: StatsPeriod (week, month, year), StatsRange (calendar dates;
                            columns: days, or months for a year; previous; readSpan), DayPart, ListeningStats.aggregate (plays on the
                            local date and hour they started, through a LocalTime zone function; totals, columns, day parts, previous
                            period, plays, track count, top 3 artists by time, top 5 tracks by plays)
      presentation/         S-15 You, WI-040 (Studio only; README in features/history): shared/you_controller.dart (+ .g.dart: YouWeek
                            (Monday start, seven days, listened, longestDay), youWeekProvider: since WI-048 the week of
                            listeningStatsProvider, one source with S-62), shared/you_page.dart (YouPage: links below /x/you to S-62, S-26, S-61, S-60; day
                            letters and the bars' read-out via intl DateFormat), studio/you_view.dart (B-S15-You: YouView, YouWeekCard,
                            YouDayBars in the accent palette's data tone; no Sign in, ADR-008);
                            S-26 History, WI-045 (Studio only): shared/history_controller.dart (+ .g.dart: historyDays, historyDayLabel,
                            historyTimeLabel, HistoryController: the newest 500 plays from playHistoryProvider, playFrom, clear),
                            shared/history_page.dart (HistoryPage at `history`, below Home and You; showHistoryClearSheet asks first),
                            studio/history_view.dart (B-S26: HistoryView, HistoryClearSheet);
                            S-62 Listening stats, WI-048 (Studio only): shared/listening_stats_controller.dart (+ .g.dart:
                            listeningStatsProvider(period) from homeDayProvider and listenedPlaysProvider), shared/listening_stats_page.dart
                            (ListeningStatsPage at `stats`, below You and Studio Home; period and picked column; listeningStatsValues),
                            studio/listening_stats_view.dart (B-S62: ListeningStatsView), studio/stats_charts.dart (StatsAxis,
                            StatsColumnChart: day / month columns in the data tone, tap or drag to pick, a cell per column for screen
                            readers; StatsRankedBar, statsShares, statsPercentages)
    player/
      domain/               EqPreset (7 bands, ±12 dB, five built-ins), EqPresetRepository (WI-020); WI-024 (pure Dart): PlaybackEngine
                            (+ EngineSnapshot, EngineProcessing, EngineRepeat, PlaybackEngineException), TransportRules (3 s previous
                            rule, next / previous in play order, wrap with repeat all only), SourceAvailability, AudioFocus
                            (+ AudioInterruption, InterruptionKind), InterruptionPreferences; WI-025: PlaybackEngine insertSources /
                            removeSources / moveSource / setPlayOrder (in-place edits with a play order), TransportRules.upNextIn,
                            PlaybackStatus + PlayerPhase, PlaybackProgress (estimate, uiTick 200 ms), RepeatMode, PlaybackSession
                            (+ repository), SavedQueue (+ repository)
      data/                 DriftEqPresetRepository (WI-020); WI-024: OffbeatAudioHandler (BaseAudioHandler: set queue, transport,
                            repeat, shuffle, failures stream, interruptions, onTaskRemoved; BUG-002: stall watchdog, defaultStallLimit
                            3.5 s, timer injectable), JustAudioEngine (ignores just_audio's aborted loads), StartFirstShuffleOrder (or a
                            given order),
                            ChannelSourceAvailability (channel offbeat/player_sources), AudioSessionFocus, SettingsInterruptionPreferences,
                            OffbeatMediaItems (fromTrack, sourceOf: URI in extras), PlaybackFailure (+ cause), audio_startup.dart
                            (offbeatAudioServiceConfig, startOffbeatAudio), audio_providers.dart (+ .g.dart): audioHandlerProvider;
                            WI-025: handler queue edits (playNext, addToQueue, moveUpNext, removeQueueItemAt, clearUpNext; one queue change
                            at a time, engine states held back during an edit), setQueue(playOrder:), playOrder, seeks that always complete;
                            JustAudioEngine edits and play order sent with a no-op move (StartFirstShuffleOrder.next); OffbeatMediaItems
                            artworkIdKey / artworkOf; play_queue.dart (PlayQueue, QueueEntry); playback_providers.dart (currentTrack,
                            playbackStatus, playbackPosition (auto-dispose, PlaybackClock), playQueue, upNext, shuffleEnabled, repeatMode,
                            playerControls); accent_providers.dart (accentEngine, artworkReader (file: only), accentPalette);
                            queue_controls.dart (QueueControls: tracks → items, edits, saved queues; WI-046: refresh(track), new
                            tags on a queued song through OffbeatAudioHandler.updateMediaItem); playback_session_keeper.dart
                            (PlaybackSessionKeeper, PlaybackSessionRestorer); play_history_recorder.dart (PlayHistoryRecorder);
                            WI-055: OffbeatAudioHandler.queueSource (setQueue(source:)), QueueControls.playTracks(source:),
                            PlaybackSession.source (kept and restored), the recorder writes the source of the play's queue;
                            Drift{PlaybackSession,SavedQueue}Repository; queue_providers.dart: playbackSessionRepository,
                            savedQueueRepository, savedQueues, queueControls, playbackSession (restore, then keep),
                            playHistoryRecording
      domain/ + data/       WI-041 (Equalizer, ADR-006): domain/eq_band_mapping.dart (DeviceEqBand, DeviceEqualizerInfo, DeviceEqualizer
                            port, EqBandMapping: device bands in the seven slots (own slot up to 7 bands, nearest slot above), presets
                            read at the device frequencies on a log axis, a curve set by hand slot by slot, curveFor, design mapping);
                            AudioOutput.routeId; data/android_device_equalizer.dart (AndroidDeviceEqualizer: just_audio AndroidEqualizer
                            in the player's AudioPipeline, built in audio_startup.dart); OffbeatAudioHandler.hasEqualizer /
                            equalizerMapping / applyEqualizer (one change at a time, off at once, on after the bands are known);
                            equalizer_providers.dart (+ .g.dart): equalizerOutput, currentEq (eqSettingProvider of that output's route
                            id), equalizerMapping, equalizerSync (read by appReady; a container listener, so never paused)
      domain/ + data/       WI-042 (Playback settings, ADR-006): domain/loudness.dart (NormalisedGain: volume ≤ 1 + boostDb ≥ 0;
                            Loudness.of: album gain while an album plays unshuffled, else track gain, clipping protection at the peak,
                            boost ≤ 12 dB; DeviceLoudness port); data/android_device_loudness.dart (AndroidDeviceLoudness: just_audio
                            AndroidLoudnessEnhancer after the equalizer in the AudioPipeline); PlaybackEngine.setSpeed / autoAdvances;
                            OffbeatMediaItems rg* extras + replayGainOf; OffbeatAudioHandler.setSpeed (0.5–2.0, playbackState.speed),
                            setNormaliseVolume (volume = sleep fade × duck × gain), setGapless (off: songGap 2 s after an item ends into
                            the next, shown as playing at speed 0); playback_settings_providers.dart (+ .g.dart): playbackSettingsSync
                            (read by appReady; speed, normalise, gapless now and on every change)
      domain/ + data/       WI-043 (Crossfade, ADR-006): domain/crossfade.dart (Crossfade: equal-power fadeIn / fadeOut, lengths 1–12 s,
                            plan (start = length + 100 ms before the end, real time at the speed), playsGapless + AlbumPlace: with gapless
                            on, the next track of the same album and disc does not fade); data/crossfade_engine.dart (CrossfadePlayer: an
                            engine with its own equalizer and loudness enhancer; CrossfadeEngine implements PlaybackEngine over two
                            players: off = one gapless playlist, the second player empty; on = the standby holds the queue and waits at the
                            next item, hand-over at the fade start, 50 ms ramps; during a fade: seek / new queue / stop / off cut it with
                            150 ms ramps, pause holds it on both, edits keep it, removing or moving the incoming item cancels it
                            (canRevertFade); gaplessBetween from the handler); OffbeatAudioHandler(secondPlayer:) builds and owns it
                            (setCrossfade, removeQueueItemAt accepts the incoming item during a fade); audio_startup.dart builds the second
                            just_audio player with its own AndroidDeviceEqualizer and AndroidDeviceLoudness; OffbeatMediaItems albumId /
                            discNumber / trackNumber extras + albumPlaceOf; playbackSettingsSync also plays crossfade (Studio: stored
                            length; Simple: the default 6 s). Device check: test/features/player/device/crossfade_harness.dart
      domain/ + data/       WI-058 (Bass boost, Wider stereo, Mono; ADR-011): domain/sound_effects.dart (SoundEffect: bassBoost 600,
                            widerStereo 700 of 1000; DeviceEffects port: available, apply(on); SystemMono port: isOn, openSettings);
                            data/channel_device_effects.dart (ChannelDeviceEffects, one per player: follows its androidAudioSessionIdStream,
                            sends the effects to each new session and releases the replaced one, one call at a time, only changes;
                            state() debug readback); data/channel_system_mono.dart (ChannelSystemMono); CrossfadePlayer.effects,
                            CrossfadeEngine.effects (both players as one), OffbeatAudioHandler(effects:), availableEffects, applyEffects
                            (only what the phone has); audio_startup.dart gives each player its own ChannelDeviceEffects;
                            effects_providers.dart (+ .g.dart): availableEffects, currentEffects (effectSettingProvider of the equalizer's
                            output), effectsSync (started by equalizerSync, so at appReady before playback; a container listener),
                            systemMono, monoAudio (invalidated on app resume by S-51)
      presentation/         WI-041: S-50 Equalizer (Studio only): shared/equalizer_controller.dart (slots, labels, edits, summary),
                            shared/equalizer_page.dart (EqualizerPage, route S-50 in shell_routes.dart), studio/studio_equalizer_view.dart
                            (B-S50-Equalizer; band fills text-2, §2.2; WI-058: Bass boost / Wider stereo switch rows for the effects the phone
                            has, between the summary and Reset; they play whether the equalizer is on or off)
      presentation/         WI-040: S-14 Studio tab (Studio only): shared/studio_hub_page.dart (StudioHubPage: live crossfade, speed,
                            sleep timer and output; WI-041: the current output's equalizer curve and "<preset>, for <output>"; links below /x/studio to S-50,
                            S-51, S-36, S-37, S-40; WI-060: S-39), studio/studio_hub_view.dart (B-S14-Studio: StudioHubView, StudioHubEqCard,
                            StudioHubEqBands, StudioHubTile; WI-060: the sixth tile, Visualizer)
      presentation/         S-30 Now Playing, WI-036 (README in features/player): one route above the shell, one controller set, two layouts
        shared/             now_playing_controller.dart (+ .g.dart: NowPlayingTrack (session 5: optional sleeve picture for previews and
                            renders); nowPlayingTrack / Next (first of Up Next) / LibraryTrack
                            (album and artist ids, format) / Liked / Playing / Modes / Progress / Accent (Brass until known) providers;
                            NowPlayingActions: play / pause, previous, next, seek, shuffle, repeat off → all → one, like);
                            now_playing_parts.dart (NowPlayingMetrics per mode: transport at y = 600 on 390 × 844 in both; NowPlayingFrame:
                            AnimatedAccent on the current palette, OffbeatGlow, status-bar icons per theme; NowPlayingTopBar (close, "Playing
                            from" album link, More options), NowPlayingSleeveRow (OffbeatSleeveHero + the next sleeve peeking at 55 % / 92 %,
                            tap = next), NowPlayingTitleBlock (title, artist link, like in the accent), NowPlayingSeek (keeps the asked place
                            until the seek completes), NowPlayingTransport (shuffle / repeat "on" as the kit's selected toggle, not the accent;
                            repeat one adds a "1"; the 76 px play / pause morph), NowPlayingSkeleton); now_playing_page.dart (NowPlayingPage:
                            close (pop, else the tab), album / artist → go below the tab (closes the player), More options → push
                            <now-playing>/track/:trackId; "Up next" → push <now-playing>/up-next); session 2: NowPlayingSwipeToClose (a pull
                            down from the top moves the screen and closes it past 96 px or a 700 px/s fling; springs back over 220 ms; no
                            movement with reduce motion), NowPlayingNothing ("Nothing playing" when the queue is empty)
        simple/, studio/    SimpleNowPlayingView (A-S30) + SimpleUpNextLine (56 px surface-1 panel, 20 px corners: next sleeve, "Up next",
                            title and artist, chevron; hidden when nothing plays next); StudioNowPlayingView (B-S30, session 3:
                            StudioNowPlayingChips: quality (format, bit depth or bitrate, kHz → Track info) and output (→ Output) as 28 px
                            outlined pills in 48 px targets; OffbeatSeekBar.waveform on nowPlayingWaveform (null → the plain bar in the same
                            band); StudioLyricLine (the line sung now, → Lyrics); StudioTool ×5: Up next, Output, Timer, Equalizer and
                            (WI-060) Visualizer → now-playing/visualizer); controller: nowPlayingQuality (NowPlayingQuality from the library track), nowPlayingOutput,
                            nowPlayingLyrics / LyricPreview, nowPlayingWaveform (session 4: trackWaveform of the current track)
                            WI-037: S-32 Up Next and S-33 Lyrics as one sheet over Now Playing (routes now-playing/up-next and
                            now-playing/lyrics open it on either tab; UpNextSheetPage, a modal bottom sheet on the scrim):
                            shared/up_next_controller.dart (upNextEntries, upNextSavedQueues, UpNextActions, kept alive),
                            up_next_parts.dart (UpNextSheetFrame (top 118), UpNextHeader (tabs with a selection tick, shuffle, repeat,
                            sleep timer), UpNextQueue (now-playing row; rows: tap plays, grip / long-press drag with UpNextReorderTicker
                            ticks, swipe to remove, screen-reader actions), UpNextAccent), up_next_page.dart (UpNextSheet: tab state, the
                            mode's layout; WI-044: opened over Car mode it has no Sleep timer or Share lines link), lyrics_controller.dart (lyricsLines, lyricsCurrentLine (changes with the line), LyricsActions
                            seekTo; WI-049: lyricsSelectionProvider (LyricsSelection: picked line indexes, at most 6, reset with the lyrics)),
                            lyrics_parts.dart (LyricsView: synced lines (current in the accent, sung text-3, coming text-2; slid to
                            30 % of the view; tap seeks), plain lines, "No lyrics for this song", Studio's "Share lines" → S-38;
                            WI-049, Studio: long press picks a line, then taps pick / unpick; picked lines on surface-3; "Share 2 lines");
                            WI-049: S-38 Lyric share card (Studio, a page above the shell at …/lyrics/share): shared/lyric_share_controller.dart
                            (LyricCardStyle sleeve / reversed / night / paper, LyricCardFormat portrait 360×450 / square 360×360 /
                            wide 640×360 logical at pixelRatio 3, LyricCardColors.of(style, AccentPalette), LyricShare.linesFor / render
                            (RepaintBoundary.toImage → PNG), imageSharerProvider (share_plus XFile.fromData)), shared/lyric_share_page.dart
                            (LyricSharePage: style / format state, share, inline error), studio/lyric_share_card.dart (LyricShareCard: the
                            card at its format's size, own text style, no text scaling, lines scaled to fit), studio/studio_lyric_share_view.dart
                            (B-S38: bar with Close / Share, scaled preview in its RepaintBoundary, style radio group, format chips);
                            simple/simple_up_next_view.dart (A-S32 / A-S33), studio/studio_up_next_view.dart (B-S32 / B-S33: Save queue +
                            StudioSaveQueueSheet, Clear, StudioSavedQueues (tap plays, delete with the UndoBar)); now_playing_controller:
                            NowPlayingSource + nowPlayingSource ("Playing from": the queue's playlist, daily mix, Liked songs or artist,
                            else / when gone the track's album; NowPlayingNavigation.openSource links there); the transport's toggles are
                            NowPlayingShuffleButton / NowPlayingRepeatButton, shared with the sheet's header
                            WI-038: swipe up (NowPlayingSwipeToClose.onSwipeUp: a push up past the bottom of the scroll, 64 px or a
                            fling) opens Up Next | Lyrics in both modes; S-36 Sleep timer as one sheet (route sleep-timer below a tab or
                            below Now Playing; SleepTimerSheetPage): shared/sleep_timer_controller.dart (presets, labels, summary,
                            SleepTimerActions: pick (Studio fades out by its setting), endOfTrack, turnOff, stepCustom ±5 min, setFadeOut),
                            sleep_timer_sheet.dart (SleepTimerSheet(mode): presets three a row, "When this track ends", Studio's Custom
                            stepper and Fade out switch, summary, "Turn timer off"; SleepTimerChoice, SleepTimerCustomRow,
                            SleepTimerNote: Simple's Now Playing shows the time left under the transport); Studio's Timer tool reads the
                            time left or "Track end"
      domain/ (WI-036)      lyric_lines.dart (LyricLines: LRC (several tags, [offset]; WI-037: malformed lines dropped, enhanced-LRC word
                            times removed, no timed line → plain) or plain; currentIndex, previewAt), audio_output.dart
                            (AudioOutput / Kind, choose: Bluetooth > USB > wired > other > speaker); WI-038: sleep_timer_state.dart
                            (SleepTimerOff | SleepTimerCountdown (endsAt, length, fadeOut) | SleepTimerEndOfTrack)
      data/ (WI-036)        WI-038: sleep_timer.dart (SleepTimer, owned by OffbeatAudioHandler.sleepTimer with the handler's timer
                            factory and clock, so it runs in the background: countdown, 30 s fade-out in 0.5 s steps, end of track by the
                            remaining time or the move to the next track, cancel; the handler plays at fade level × ducked level),
                            sleep_timer_providers.dart (+ .g.dart: sleepTimer, sleepTimerState, sleepTimerRemaining);
                            audio_output_providers.dart (+ .g.dart): audioSessionOutputs (audio_session getDevices + devicesChangedEventStream;
                            its experimental API allowed in this file only), audioOutputOf, audioOutputsSourceProvider, currentAudioOutputProvider;
                            session 4: channel_waveform_source.dart (ChannelWaveformSource, channel offbeat/waveform: levels(uri, count) →
                            {levels, ms}), waveform_cache.dart (WaveformCache: <app support>/waveforms/<track>_<modified ms>, one byte per
                            level, .part + rename, older versions removed), waveform_providers.dart (+ .g.dart): waveformSource,
                            waveformCache, trackWaveform(trackId) (cache while the file is unchanged, else made, normalised, shown at once and
                            cached in the background; null on failure); domain/waveform.dart (WaveformSource, Waveforms: 280 levels,
                            normalise)
                            WI-059 (ADR-011): channel_spectrum_source.dart (ChannelSpectrumSource, channel offbeat/waveform:
                            spectrum(uri, path) → {frames, ms}, cancelSpectrum(); `cancelled` → SpectrumCancelled), spectrum_cache.dart
                            (SpectrumCache: <app support>/spectra/<track>_<modified ms>, written by Kotlin, read here; prepare removes the
                            track's other versions and .part files), spectrum_scheduler.dart (SpectrumScheduler: one at a time in want()
                            order, cached ones skipped, one no longer wanted cancelled, failures not retried while wanted, spectrumOf
                            waits for a wanted one), spectrum_providers.dart (+ .g.dart): spectrumSource, spectrumCache,
                            spectrumScheduler, spectrumWantedIds (playing, then next), spectrumScheduling (makes them only while watched;
                            the visualizer, WI-060), trackSpectrum(trackId); domain/spectrum.dart (SpectrumSource, SpectrumCancelled,
                            Spectrum: file format v1, decode refuses other versions, sample(position) interpolated between frame
                            middles for a 60 fps animation)
                            WI-062 (ADR-013), casting (Android, Studio; the picker and UI are WI-063): domain/cast.dart (CastDevice,
                            CastConnection, CastSessionState, CastService port; WI-063: volume / volumeChanges / setVolume, CastProblem:
                            CastNoWifi, CastAccessRefused, CastConnectFailed, CastConnectionLost), domain/cast_media_server.dart (CastMediaEntry,
                            CastServedMedia, CastServerUnavailable, CastMediaServer port), domain/remote_player.dart (RemoteItem,
                            RemoteStatus, RemotePlayer port); data/chrome_cast_service.dart (ChromeCastService over flutter_chrome_cast:
                            set up once, discovery with an active scan only while devices() is listened, connect / disconnect; WI-063:
                            the receiver's volume from each session event, setVolume through setDeviceVolume),
                            chrome_cast_remote_player.dart (ChromeCastRemotePlayer: queue load / append, seek keeping play state, rate),
                            channel_cast_media_server.dart (ChannelCastMediaServer, channel offbeat/cast_server), cast_engine.dart
                            (CastEngine implements PlaybackEngine: queue, play order, shuffle and repeat kept in Dart; the receiver
                            holds the current song and, 15 s before its end, the next castable one; skips and edits that change the
                            sent next load it again at the position; songs it cannot play passed over and reported once on
                            notCastable; volume ignored, speed = the receiver's rate), cast_handover.dart (CastHandover: on connected
                            starts the server and OffbeatAudioHandler.castTo(CastEngine), on any other state endCast() then stops the
                            server; WI-063: connect(device) starts the server first (Android asks Nearby devices there, Wi-Fi
                            checked) and only then asks the device; problems as CastProblems, once per attempt: no Wi-Fi, refused,
                            the device not connecting, the connection lost (connected → off without `disconnecting`)),
                            cast_providers.dart (+ .g.dart: castService, castSession, castTarget (the device while connecting or
                            connected), castVolume, castAvailable, CastProblems (keepAlive: the latest problem, cleared by a new
                            connect or once the sheet that told it closes), castDevices (watching it starts castHandover),
                            castMediaServer, castRemotePlayer, castHandover). OffbeatAudioHandler: _engine = the CastEngine while casting, else the
                            phone's; castTo pauses the phone and hands queue, index, position, play order, repeat, shuffle and speed
                            over; endCast takes them back paused; audio focus, unplugged headphones and the pause between songs are
                            ignored while casting. PlaybackFailureCause.notCastable → PlaybackNotice.notCastable → "Skipped … the Cast
                            device can't play its format"
                            WI-044: domain/output_volume.dart (OutputVolume, OutputVolumeControl), domain/output_switcher.dart
                            (OutputSwitcher, OutputSwitcherPath), domain/screen_awake.dart (ScreenAwake); data/channel_output_volume.dart
                            and channel_output_switcher.dart (channel offbeat/output: volume, setVolume, showSwitcher; events
                            offbeat/output_volume), channel_screen_awake.dart (channel offbeat/screen: keepOn), output_volume_providers.dart
                            (+ .g.dart: outputVolumeControl, outputVolume (not retried), outputSwitcher), screen_awake_providers.dart
                            (+ .g.dart: screenAwake). S-37 Output (Studio, a sheet): shared/output_controller.dart (OutputRow, outputRowsOf,
                            outputRows, OutputActions setVolume / chooseAnotherDevice), shared/output_sheet.dart (OutputSheetPage,
                            OutputSheet), studio/studio_output_view.dart (B-S37: rows of the connected outputs, the one in use checked;
                            "Choose another device" (not on the artboard); the phone's media volume slider). WI-063 (ADR-013): the
                            Cast devices on the Wi-Fi as rows under the phone's outputs (CastDeviceRow, OutputRowFrame shared with
                            OutputDeviceRow: speaker or screen by model, "Wi-Fi speaker" / "Cast", "Connecting…", "Connected"
                            checked, "Disconnecting…"), one CastNoticeLine (searching, none found after 8 s with a Wi-Fi hint, the
                            Nearby devices reason 300 ms into a tap, no Wi-Fi, refused with "Open settings" (MusicSource.openSettings),
                            couldn't connect, lost connection), a live region; while casting the phone's rows stop casting and the
                            slider sets the receiver's volume (20 steps); shared/cast_picker_controller.dart (+ .g.dart:
                            CastPickerController (tap, playOnPhone, setVolume, openSettings), castRowsOf, castNoticeOf, CastRow,
                            CastNotice, castDeviceIsSpeaker, castDeviceIcon). Watched only on a phone that can cast (castAvailable).
                            Casting named elsewhere through nowPlayingCastTarget: Now Playing's output chip, the Studio tab's Output
                            tile, Car mode's label ("Car mode · On …"), the Studio mini-player ("Artist · On …", DockTrack.castingTo in
                            lib/app/shells). S-40
                            Car mode (Studio, a page above the shell, Up Next over it): shared/car_mode_page.dart (CarModePage: Now
                            Playing's frame and controller; keeps the screen on while open), studio/studio_car_mode_view.dart (B-S40:
                            title, progress, 96 / 136 / 96 transport shrinking to fit, Like, Up next; no voice search, ADR-008)
                            WI-060 (ADR-011): S-39 Visualizer (Studio, a page above the shell at …/visualizer and
                            …/now-playing/visualizer, ShellScreens.visualizer): shared/visualizer_page.dart (VisualizerPage: Now Playing's
                            frame; keeps the screen on while open; Close pops, else goes to base), studio/studio_visualizer_view.dart
                            (B-S39: close, the bars, the track line with a 60 px play / pause in the primary fill),
                            shared/visualizer_bars.dart (VisualizerBars: 24 bars in the accent, a Ticker sampling each frame, stopped
                            once paused bars settle, muted while hidden), shared/visualizer_motion.dart (VisualizerMotion, pure Dart:
                            Spectrum.sample at the position, contrast 1.5, eased 40 / 140 ms, waveform stand-in ≤ 0.32 then a 600 ms
                            cross-fade, resting line when paused, reduce motion: ≤ 4 changes a second with fades),
                            shared/visualizer_controller.dart (+ .g.dart: VisualizerFeed with positionAt(now), visualizerSpectrum
                            (watches spectrumScheduling, so spectra are made only while it is open), visualizerFeed)
    settings/               settings store on shared_preferences (ADR-004), WI-021; WI-040: the Library's choices per mode
                            (libraryListIn / librarySortsIn / libraryLayoutIn, keys settings.libraryList.<mode>, settings.librarySorts.<mode>
                            as JSON, settings.libraryLayout.<mode>), read and written by LibraryController (no provider of their own)
      domain/               AppMode, AccentSource, SleeveCorners (settings_values), FixedAccent (four B-S61 swatches; light = HCT tone 40),
                            EqSettings (enabled, preset id, 7 gains; initial = off, Flat), EffectSettings (WI-058: bassBoost, widerStereo;
                            initial = both off), SettingsRepository (typed getter + setter per setting),
                            SettingsDefaults (from the artboards and owner decisions), SettingsLimits, SettingsWriteException
      data/                 SharedPreferencesSettingsRepository + SettingsKeys (`settings.<name>`; enums by name, EQ per route as one JSON key,
                            folders as sorted lists); settings_providers.dart: settingsRepositoryProvider (throws unless overridden with the
                            loaded store) and one keep-alive Notifier per setting, eqSettingProvider(routeId) a family (WI-058:
                            effectSettingProvider(routeId), key `settings.effectsByRoute`, one JSON object per route); generated .g.dart;
                            WI-039: lastScanAt (`settings.lastScanAt`, ISO UTC, LastScanAtSetting), domain/app_version.dart (offbeatVersion,
                            tested against pubspec), SleeveCorners.scale, FixedAccent.palette
      presentation/         WI-039 (README): shared/ settings_controller.dart (settingsNow, SettingsScan: "Scan for new music", the rows'
                            value texts, settingsCacheBytes, clearSettingsCaches), settings_parts.dart (SettingsValues / Actions / Look,
                            SettingsScaffold: top bar with the Mode switch, SettingsCaption, SettingsThemeControl, showOffbeatLicences),
                            settings_page.dart (SettingsPage(mode, base) at `settings`, both modes; storeSetting; WI-045: Simple's
                            "Music folders" opens music_folders_sheet.dart, MusicFoldersSheet: each storage's top folders and every folder
                            left out, a switch each, through FolderChoices), storage_sheet.dart
                            (Studio's Storage, ADR-008), appearance_page.dart (AppearancePage at `appearance`, Studio), WI-042:
                            playback_settings_page.dart (PlaybackSettingsPage at `playback`, Studio); simple/ SimpleSettingsView (A-S60);
                            studio/ StudioSettingsView (B-S60), StudioAppearanceView (B-S61), StudioPlaybackSettingsView (B-S51: WI-043
                            Crossfade slider Off–12 s (0 = off, the length kept), gapless, normalise, speed steps 0.75× / Normal / 1.25× /
                            1.5×, interruptions; no Quality, ADR-008; WI-058: Mono audio row (PlaybackMonoRow) with the system setting, opens
                            Accessibility settings, read again on app resume). SettingsDefaults.crossfadeEnabled = false (ADR-006, WI-043)
    widgets/                WI-050 (README): home-screen widgets' data bridge (S-71; the widgets are native, Android host below).
      domain/               widget_snapshot.dart: WidgetTrack, WidgetSnapshot (song or none, play / pause, progress 0–1, accent / accent-light
                            / on-accent ARGB, Studio, up to 3 up next), WidgetKeys (store keys the Kotlin side reads), WidgetSizes (432 / 108 px)
      data/                 home_widget_bridge.dart: HomeWidgetBridge (one write at a time, newest snapshot wins, changed keys only, redraw
                            after a write, unused thumbnails removed, process id written); widget_store.dart: HomeWidgetStore,
                            PackageHomeWidgetStore (home_widget), OffbeatWidgetProviders; widget_thumbnails.dart: FileWidgetThumbnails
                            (square centre-cropped PNGs in <app support>/widgets, FNV-1a names), squarePng; widget_providers.dart (+ .g.dart):
                            homeWidgetSnapshotProvider (current track, status, accent palette, mode; Studio: progress every 10 s while
                            playing, upNext's first 3), homeWidgetSyncProvider (listens through the container; read by appReady after the
                            session restore), homeWidgetStoreProvider, widgetThumbnailsProvider, widgetProcessIdProvider
  l10n/
    app_en.arb              English strings (template)
    app_localizations*.dart generated by flutter gen-l10n (lookupAppLocalizations is used by start-up, AppStartupSteps.device, for the notification channel strings)
assets/fonts/               Bricolage Grotesque variable TTF + OFL.txt (§2.2)
test/                       mirrors lib/
  app/router_smoke_test.dart (WI-026: Launch → Welcome, placeholders, error page; WI-030: Simple Home at /s/home)
  app/shell/                simple/ (WI-028: simple_dock_test, simple_shell_test, screenshots_test → A-S31-Dock), studio/ (WI-029:
                            studio_dock_test: geometry vs B-S31-Dock, states, swipes, Hero, haptics, surface, 2 sizes × 2 text scales;
                            studio_shell_test: status bar per theme, placement, queue, track change, tabs, flight from the square sleeve;
                            screenshots_test → B-S31-Dock, B-S31-Dock-track-changed; WRITE_SCREENSHOTS=true writes the PNGs)
  app/routes/               route_table_test.dart (WI-027: every route of both shells resolves to its placeholder, on the root navigator
                            when above the shell; tabs keep their stacks; table covers the inventory), deep_link_test.dart (warm and cold link),
                            redirects_test.dart (AC1, AC4), mode_switch_test.dart (AC2, AC3), support.dart (launchApp, shellLocations,
                            allScreens)
  app/startup/              fake_startup.dart (FakeStartup: in-memory database (WI-030: drift streams close synchronously), Home's clock
                            with fake timers and homeStart, mock preferences, handler on the fake engine, FakeMusicSource,
                            the same startedServiceOverrides as main.dart; gate and failures per step), app_startup_test.dart (WI-026)
  app/first_run/            launch_welcome_test.dart (WI-026: S-01 / S-02 in the app on fakes, 2 sizes × 2 text scales), choose_mode_test.dart (S-06, AC2; WI-054: filled previews on an empty library, no provider read), choose_mode_screenshots_test.dart (WI-054: S-06 on a fresh install and each preview at full size; PNGs with --dart-define=WRITE_SCREENSHOTS=true), support.dart (answerLabel: a mode's pill label outside the previews), music_access_test.dart (S-03 controller and screen, AC3),
                            first_run_flow_test.dart (AC1: the whole first run in both modes; scan card; failed scan)
  design/                   colours (§2.1), contrast (§9), typography, tokens, themes; support.dart (hex, WCAG ratio)
    accent/                 data tone (§2.5), extraction rules, engine (isolate, cache, AC4 timing), cross-fade; images.dart generates test artwork
    components/             icons (set, filled shapes vs the font glyph, licence); controls/ per component, layout at 2 sizes × 2 text scales × 2 themes, screenshots_test.dart (writes PNGs with --dart-define=WRITE_SCREENSHOTS=true);
                            music/ per component + screenshots_test.dart; gallery_test.dart (every section × 2 themes × 2 sizes × 2 text scales, the debug route); icon_licence_registration_test.dart
  core/database/             schema object list, foreign keys, dates; migration_test.dart (harness, see §5; every older version → v7, v3 → v4, v4 → v5 and v5 → v6 keep data, v6 → v7 marks WAV tracks, one-row session); schemas/drift_schema_v{1,2,3,4,5,6,7}.json; generated/ (verifier helpers)
  features/                 domain/ model tests and data/ repository tests per feature, on NativeDatabase.memory(); value_equality.dart;
                            settings/ on SharedPreferences.setMockInitialValues (support.dart: freshStore, restartApp, RefusingPreferences);
                            library/data/source/: FakeMusicSource + WriteCounter (counts writes), the channel source against a fake plugin
                            (FakeMediaStorePlatform; WI-057: WAV tags, wavRow), scanner, artwork cache, wav_artists_test; device/ (not run by flutter test): library_scan_harness.dart
                            (flutter run -t …; --dart-define=EMULATE_SDK=29|28) and make_scan_audio.py (fictional 1000-track test library);
                            library/data/seeded_library.dart (WI-023: 240 fictional tracks, two volumes, plays, likes, playlists) for the
                            listing, folder, pin, search-index and provider tests (closeStreamsSynchronously for widget tests, WI-030);
                            home/ (WI-030): presentation/shared/ (pure parts; the controller on the seeded library), presentation/simple/
                            (Simple Home in the app on fakes: sections, taps, empty library, 2 sizes × 2 text scales; screenshots_test →
                            A-S10-Home, A-S76a-LightHome, WRITE_SCREENSHOTS=true writes the PNGs); WI-031: shared/ daily_mixes (AC1),
                            home_moods, home_sections_controller; studio/ (Studio Home in the app on fakes; screenshots_test → B-S10-Home,
                            B-S76a-LightHome, B-S10-Home-scrolled); search/: search_samples.dart, ranking, text, recent searches,
                            providers, search_benchmark_test.dart (AC3: 10 000 tracks, prints the medians); WI-032:
                            presentation/shared/ (the controller on the seeded library, debounce on FakeTimers; suggestions);
                            presentation/ search_app.dart (the app on fakes at a mode's Search), simple/ and studio/ (each mode's Search in
                            the app: AC1, chips, taps, 2 sizes × 2 text scales), screenshots_test.dart → A- and B-S11, S12, S73;
                            player/: support/ (FakePlaybackEngine with stalls, FakeSourceAvailability, FakeAudioFocus +
                            FakeInterruptionPreferences, FakeTimers, sine_wav.dart: a sine cut in two WAV files at a peak, for gapless
                            checks), handler (+ offbeat_audio_handler_stall_test.dart, BUG-002) / engine / shuffle order / channel / focus /
                            start-up tests; WI-025: providers, accent (AC4), queue operations (AC1), queue controls, session (AC2: kill and
                            relaunch on a database file), history recorder (AC3), storage; support/: FakePlaybackClock, the fake engine's
                            edits (editGate) and stuck seeks; device/ (not run by flutter test): playback_harness.dart (gapless, missing
                            files, source-check speed, shuffle, repeat, queue edits (WI-025), CALL_TEST), service_harness.dart (the service as main.dart starts it, TONE_AMPLITUDE for
                            the listening check), stall_harness.dart + push_stall_audio.py (BUG-002: stall-limit measurement, deletions
                            with adb); WI-036: presentation/now_playing_support.dart (NowPlayingFakes: the handler on the fake engine made in
                            the test's zone, the seeded library, a fake palette per album; nowPlayingHost on the 390 × 844 phone),
                            presentation/shared/ (controller; parts in both modes: geometry, controls, seek, links, accent cross-fade, light,
                            2 sizes × 2 text scales), now_playing_app.dart (the app on FakeStartup with fake outputs and waveforms),
                            simple/, studio/ (each mode's Now Playing in the app), now_playing_screenshots_test.dart → A- / B-S30,
                            A- / B-S76b (WRITE_SCREENSHOTS=true); data/ waveform_test, audio_output_test; domain/ lyric_lines_test;
                            device/ waveform_harness.dart + push_waveform_audio.py (AC2); WI-059: data/spectrum_test.dart (file,
                            sample, cache, channel, scheduler, providers), device/spectrum_harness.dart (AC2 timings, cancel); WI-037: presentation/up_next_test.dart,
                            lyrics_test.dart (both modes in the app), shared/up_next_controller_test.dart (source, commands, ticker),
                            up_next_screenshots_test.dart → A- / B-S32, A- / B-S33; WI-038: data/sleep_timer_test.dart (AC1),
                            presentation/shared/sleep_timer_sheet_test.dart, now_playing_swipe_up_test.dart,
                            sleep_timer_screenshots_test.dart → A- / B-S34, A- / B-S36; library/presentation/shared/track_options_test.dart
l10n.yaml                   gen-l10n settings (output class AppLocalizations, non-nullable getter)
build.yaml                  drift builder options only (§2)
  features/widgets/         WI-050: support/fake_widget_store.dart (FakeWidgetStore, FakeThumbnails); data/ home_widget_bridge_test,
                            widget_thumbnails_test (real dart:ui decode), widget_providers_test (real handler on the fake engine; AC2)
```

`integration_test/` and `test_driver/` (WI-052; ADR-001, ADR-009: Android only):

```
integration_test/
  support/synthetic_library.dart  10 000 fictional tracks (1 000 albums, 200 artists, 12 genres), SyntheticMusicSource;
                                  also used by test/features/library/data/source/synthetic_library_test.dart
  app_flows_test.dart             AC3 flows on the widget-test fakes (FakeStartup): first run per mode; play / pause / skip;
                                  mode switch while playing; new playlist with a song; search and play
                                  (`flutter test integration_test/app_flows_test.dart -d <device>`; it uninstalls the app after)
  large_library_perf_test.dart    profiling on 10 000 tracks: scan, Library scroll (FrameTiming + timeline), search; a plain-list control
test_driver/perf_driver.dart      flutter drive --profile driver: timeline summaries + build/large_library_perf.json
```

Error states (WI-052): Library watches access whether empty or not (banner LibraryNotice accessLost → accessRefused,
artworkNotSaved; LibraryNoticeBanner in library_parts.dart); access given back runs an incremental scan.

Android host (WI-022, WI-024; identity, icon and signing WI-053):

```
android/app/build.gradle.kts  namespace / applicationId com.invospec.offbeatmusic; release signingConfig from android/key.properties
                            (storeFile, storePassword, keyAlias, keyPassword; ignored by git) if present, else the debug key;
                            WI-057: testImplementation junit:junit:4.13.2 for the JVM unit tests in android/app/src/test/
android/app/src/test/kotlin/com/invospec/offbeatmusic/library/
                            WI-057, not run by flutter test (`cd android && ./gradlew :app:testDebugUnitTest`): TagTestFiles.kt
                            (WAV, ID3v2, MP3 and FLAC files built byte by byte, fictional tags), WavTagsTest.kt, ReplayGainTagsTest.kt
android/app/src/test/kotlin/com/invospec/offbeatmusic/player/
                            WI-059: SpectrumTest.kt (generated tones: 1 kHz in its band at 44.1 / 48 / 96 kHz, each band's tone,
                            per-track peak, silence, frame count = duration × 20, chunking, file round trip and version check)
assets/branding/            WI-053, not bundled: offbeat-mark.svg, offbeat-icon-512.png (Play listing), generate_icons.py (pure
                            Python: the legacy launcher PNGs and the Play icon), README.md
```

```
android/app/src/main/
  AndroidManifest.xml       READ_MEDIA_AUDIO (API 33+), READ_EXTERNAL_STORAGE (maxSdkVersion 32), requestLegacyExternalStorage (Android 10 sidecar reads);
                            WI-024: WAKE_LOCK, FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK; audio_service's AudioService
                            (foregroundServiceType mediaPlayback, MediaBrowserService) and MediaButtonReceiver;
                            WI-027: VIEW intent filter for offbeat://now-playing on MainActivity (not BROWSABLE);
                            WI-050: widgets.SmallWidgetProvider, WideWidgetProvider / LargeWidgetProvider (enabled=false until Studio),
                            WidgetActionReceiver (not exported)
                            WI-062 (ADR-013): INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE, ACCESS_LOCAL_NETWORK (Android 17,
                            the app's target 37: local traffic, incoming included, needs it; asked at runtime before the server starts);
                            meta-data OPTIONS_PROVIDER_CLASS_NAME = player.CastOptionsProvider
  res/layout/widget_{small,wide,large}.xml  WI-050: A/B-S71 widgets as RemoteViews (card surface-2 r28, 48 dp buttons, system
                            sans-serif); res/xml/widget_*_info.xml (2×2, 4×2, 4×3, resizable, no periodic update, preview = layout);
                            res/drawable/widget_* (card, disc, empty sleeve, Lucide play / pause / skip icons); res/values/strings.xml
                            (widget copy, the app's words); colors.xml + the dark tokens the widgets use
  res/drawable/ic_stat_offbeat.xml  notification small icon: the S-01 mark in one colour (final since WI-053)
  res/mipmap-anydpi-v26/ic_launcher.xml  WI-053: adaptive launcher icon: bg @color/offbeat_bg, drawable/ic_launcher_foreground.xml
                            (the S-01 mark × 0.36 = 50.4 × 33.1 dp, centred in 108 dp), drawable/ic_launcher_monochrome.xml (themed
                            icon, Android 13+: the ic_stat shape); res/mipmap-*dpi/ic_launcher.png: legacy PNGs (before API 26) drawn by
                            assets/branding/generate_icons.py
  res/drawable/splash_mark.xml      native splash mark (WI-026): the S-01 mark at 140 × 92 dp in a 288 dp icon
  res/drawable{,-v21}/launch_background.xml  splash before Android 12: bg #131110 + splash_mark, centred
  res/values/styles.xml, values-v31/styles.xml  LaunchTheme / NormalTheme always dark (values-night removed); Android 12+:
                            windowSplashScreenBackground + windowSplashScreenAnimatedIcon; res/values/colors.xml: offbeat_bg
  res/raw/keep.xml          keeps ic_stat_offbeat and audio_service_* in release builds (found by name at run time)
  kotlin/com/invospec/offbeatmusic/   (package com.invospec.offbeatmusic since WI-053; widget actions
                            com.invospec.offbeatmusic.widgets.PLAY_PAUSE / NEXT / PREVIOUS)
    MainActivity.kt         extends AudioServiceActivity (one engine shared with the audio service, WI-024); configureFlutterEngine adds
                            MusicLibraryPlugin and SourceCheckPlugin (WI-036: and WaveformPlugin; WI-044: OutputPlugin, ScreenPlugin; WI-058: EffectsPlugin; WI-062: CastServerPlugin) (the app's own plugins cannot be registered otherwise);
                            BUG-004: getInitialRoute() = the whole offbeat:// URI (audio_service creates its engine with it on a cold
                            start); onCreate pushes it as route information when the activity attaches to an engine already running;
                            not for a relaunch from Recents (FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY). onNewIntent: Flutter's own push
    widgets/                WI-050: WidgetState.kt (reads HomeWidgetPreferences; live = audio_service's engine up in this process and the
                            stored process id is this one, else shown paused), OffbeatWidgetViews.kt (small / wide / large RemoteViews:
                            card → offbeat://now-playing, accent-tinted disc, rounded thumbnails at the drawn size, progress bitmap, up
                            next), OffbeatWidgetProviders.kt (the three AppWidgetProviders; Small turns Wide / Large on in Studio, off in
                            Simple; redrawAll), WidgetActionReceiver.kt (play-pause / next / previous → KeyEvent to audio_service's
                            MediaButtonReceiver while the engine is up; else redraw, buttons then open Now Playing)
    player/
      CastOptionsProvider.kt  WI-062 (ADR-013): the Cast SDK's options (named in the manifest, read whenever Cast starts, also
                            before Dart): Default Media Receiver, no Cast notification or Cast media session (audio_service's shows the
                            cast state), no session resumed after a restart, receiver app stopped with the session
      CastFileServer.kt     WI-062: plain Kotlin (JVM-tested): HTTP/1.1 on one address (the Wi-Fi's), any free port, a new 128-bit
                            token per start (403 when wrong, constant-time compare), only registered keys (letters, digits, - _) → a
                            source, GET / HEAD, one byte range (a-b, a-, -n; 416 past the end; several ranges or a bad header → whole
                            file), Connection: close, 4 worker threads; stop() closes the socket and every open connection, forgets
                            keys and token
      CastFormats.kt        WI-062: plain Kotlin (JVM-tested): what the Default Media Receiver plays: MP3, FLAC, Ogg (Vorbis / Opus),
                            WAV, AAC, WebM by MediaStore type; MP4-family files by their codec (AAC, MP3, FLAC, Opus yes; ALAC, AMR
                            no); anything else no. Pictures by their first bytes (JPEG, PNG, WebP)
      CastServerPlugin.kt   WI-062: channel offbeat/cast_server: start (asks ACCESS_LOCAL_NETWORK on API 37+ first: localNetworkDenied;
                            the Wi-Fi / Ethernet IPv4 address: noWifi), serve(entries {key, source, kind}) → {key, url, contentType,
                            castable} (MediaStore type, MediaExtractor codec for MP4 files; only castable ones get a URL), stop;
                            content:// read through ContentResolver file descriptors, file paths for pictures; one worker thread
      EffectsPlugin.kt      WI-058 (ADR-011): channel offbeat/effects: available (queryEffects + getStrengthSupported on a generated
                            session, once), apply(session, bassBoost, widerStereo strengths; 0 releases), release, state (debug
                            readback; also logged, tag OffbeatEffects); BassBoost and Virtualizer (deprecated API 35, kept in four
                            helpers) per audio session, priority 0; monoAudio (Settings.System master_mono; null on SecurityException);
                            openAccessibilitySettings. API 37 emulator: both effects available, master_mono readable
      OutputPlugin.kt       WI-044: channel offbeat/output (+ events offbeat/output_volume): STREAM_MUSIC volume (a Settings.System
                            content observer sends changes); showSwitcher: MediaRouter2.showSystemOutputSwitcher() on API 34+, System UI's
                            media output dialog broadcast on 31+, Settings' media output panel on 30, Bluetooth settings last; answers
                            and logs (tag OffbeatOutput) the path. API 37 emulator: mediaRouter; API 30 emulator: settingsPanel
      ScreenPlugin.kt       WI-044: channel offbeat/screen: keepOn(on) sets / clears FLAG_KEEP_SCREEN_ON on the activity's window
                            (no wake lock, no permission; set again on a reattached activity)
      WaveformPlugin.kt     WI-036: channel offbeat/waveform: levels(uri, count) on one worker thread; raw PCM from the extractor
                            (FLAC, WAV: one 150 ms window per level, no codec), compressed audio through MediaCodec (one 100 ms
                            window per bar, 70); RMS of all channels, 0–1. 5-minute track on the API 37 emulator: MP3 1.6–1.7 s, FLAC
                            0.4–0.5 s, UI thread free
                            WI-059: spectrum(uri, path) on a second worker (whole track: raw PCM from the extractor, else MediaCodec,
                            MP3 packing up to 500 ms of frames per input buffer), mixed to mono and fed to Spectrum.kt; file written
                            through .part; cancelSpectrum() interrupts it (each call answered once). Decode loops shared with levels
                            (openAudio, decodeSpan, readRawSpan, Pcm.of / mono)
      Spectrum.kt           WI-059: plain Kotlin (JVM-tested): SpectrumBuilder (Hann FFT 2048 samples ≤ 48 kHz, 4096 ≤ 96 kHz…,
                            20 frames/s, 24 log bands 40 Hz–16 kHz, loudest bin per band or interpolated below a bin's width, dB
                            scaled to the track's loudest band over 60 dB, silence 0), Spectrum file v1 ("OBSP", version, bands,
                            fps, 0, u32 frames LE, frames × 24 bytes), Fft (radix 2)
      SourceCheckPlugin.kt  channel offbeat/player_sources: canOpen(uris) on one worker thread; MediaStore audio URIs in bulk (one query per
                            volume, pages of 500, then whether each row's file exists), other URIs opened one by one
    library/
      MusicLibraryPlugin.kt channel offbeat/music_library: permission request, openSettings (WI-026: ACTION_APPLICATION_DETAILS_SETTINGS), one
                            worker thread, SecurityException → noAccess, others → queryFailed
      MediaStoreReader.kt   listItems / readItems (MediaStore.Audio, IS_MUSIC, columns by API level, maxSdk for the harness), readFiles
                            (MediaMetadataRetriever: genre, year, embedded picture scaled to JPEG; WI-042: ReplayGainTags, the ReplayGain tag
                            texts read from the file's bytes: ID3v2 TXXX, FLAC / Ogg Vorbis / Opus comments, MP4 freeform atoms;
                            WI-052: files read on a 4-thread pool, one album's files on one thread, answers in order;
                            WI-057: the `wav` ids read first with WavTags, the retriever then asked only for what they lacked),
                            readLyrics (sidecar .lrc by DATA path); ReplayGainTags uses Id3v2 and TagBytes since WI-057
      WavTags.kt            WI-057: a RIFF / RF64 WAVE file walked to its end: LIST/INFO (INAM, IART, IPRD, IGNR, ICRD, ITRK else IPRT;
                            UTF-8 when valid, else Windows-1252; a BOM followed) and the first `id3 ` / `ID3 ` chunk (title, artist, album,
                            album artist, genre, year, track, disc, APIC front cover else first, ReplayGain TXXX); ID3 over INFO per field
      Id3v2.kt              WI-057: the ID3v2.2–2.4 frame walker (moved from ReplayGainTags; unsynchronisation, extended header,
                            compressed / encrypted frames skipped) and decoders: text (first value), TXXX, APIC / PIC, genre (ID3v1 0–79)
      TagBytes.kt           WI-057: ByteSource, readAt, and the byte / number helpers of the tag readers
```

Outside the app:

```
spikes/
  library_access/           WI-019 throwaway Flutter app (own pubspec, package library_access_spike); never imported by lib/.
                            Kotlin channel offbeat.spike/library (MediaStore.Audio, MediaMetadataRetriever), just_audio playback,
                            tool/make_test_audio.sh, evidence/ screenshots. Its ios/ Swift channel is unverified and not pursued (ADR-009).
                            Report: docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md. Delete after WI-022 (in a later WI)
```

## 4. Modules

| Module | Responsibility | Status |
|---|---|---|
| `app` | App widget, router, start-up, first run, (later) shells | Start-up wiring (WI-026, `startup/`); S-01 Launch, S-02 Welcome (WI-026 session 1), S-06 Choose your mode (session 2), S-03 Music access (sessions 3–4): first run complete; route table and both shells as placeholders, `offbeat://now-playing` deep link (WI-027 session 1); redirects for first run and mode (session 2); mode switching service (session 3): WI-027 done. Debug-only component gallery (WI-018); the Home tab of Simple shows Simple Home (WI-030, `modeHome`) |
| `core` | Cross-cutting utilities | `database/`: drift database (schema v7), tables, FTS5 search index (WI-020, WI-022, WI-023, WI-025, WI-055, WI-042, WI-057); `appDatabaseProvider` (WI-023). `core/platform/` is not used: the only platform channel belongs to the library feature (`features/library/data/source/`) |
| `design` | Tokens, theme, accent, icons, components | Tokens, dark and light themes (WI-015; the in-memory theme-mode provider was retired in WI-026 for the stored setting). Accent engine and cross-fade helper (WI-016); `accentPaletteProvider` (WI-025, in `features/player`) feeds it the current artwork; WI-036 adds the cross-fade on track change. Icons and control components (WI-017); music components (WI-018), shown in the debug gallery |
| `features/*` | Product features | `library`, `playlists`, `history`, `player`: `domain/` (models, repository interfaces) and `data/` (drift repositories) only, from WI-020; `player`: the audio engine (WI-024) and the playback layer for screens: state providers, queue edits, saved queues, session restore, play recording (WI-025); `history`: play counts; `playlists`: likes and Liked songs (WI-025); `settings`: the settings store and its providers (WI-021); `library/data/source/`: music source, Kotlin plugin, scanner and artwork cache (WI-022); library queries, pins and the search index with providers (WI-023); `search`: ranking, top result, lyric lines, recent searches and providers (WI-023); no presentation yet; `home` (WI-030): the first `presentation/` — the shared Home controller and Simple's layout; WI-031: Studio's layout, daily mixes, mood chips, stats teaser; `library/presentation/` (WI-033): the shared Library controller (chips, order, layout, pins, empty library), the Library page and both layouts, sort and options sheets, the empty Library per access state (S-72); WI-034: Album (S-20) and Artist (S-22), shared controllers and both layouts; `player/presentation/` (WI-036): S-30 Now Playing, shared controller and parts, both layouts; WI-037: S-32 Up Next and S-33 Lyrics as one sheet, shared controllers and parts, both layouts; `queueSourceProvider` for "Playing from"; WI-038: S-34 Track options (`library/presentation/`) and S-36 Sleep timer (`player/presentation/`) as sheets, the sleep timer owned by the audio handler (`player/data/sleep_timer.dart`), swipe up on Now Playing; WI-039: `settings/presentation/` (S-60 Settings in both modes with the Mode switch, S-61 Appearance, Storage), the Album / Artist options sheet; WI-050: `widgets/` (home-screen widgets' data bridge; the widgets in the Android host) |
| `l10n` | Strings | `appTitle`, `routeNotFoundTitle`, `routeNotFoundBody`; control defaults (WI-017): `controlBack`, `modeSwitchLabel`, `modeSimple`, `modeStudio`, `modeSwitchTo`; music components (WI-018): `trackNowPlaying`, `trackMoreOptions`, `seekLabel`, `seekValue`, `discOpenPlayer`, the S-72 copy (`emptyLibrary…`) and `errorState…`; notification channel (WI-024): `playbackChannelName`, `playbackChannelDescription`; first run (WI-026): `launchLabel`, `welcomeTitle`, `welcomeBody`, `welcomeGetStarted`, `chooseModeTitle`, `chooseModeBody`, `chooseModeSimpleSentence`, `chooseModeStudioSentence`, `musicAccess…` (title, body, three points, allow, not now, denied title / body, open settings, scan title / progress / counts (plurals, grouped numbers), continue); Home (WI-030): `homeGreetingMorning`, `homeGreetingAfternoon`, `homeGreetingEvening`, `homeSettings`, `homeRecentlyAdded`, `homeRecentlyPlayed`, `likedSongs`; Studio Home (WI-031): `homeHistory`, `homeMood…` ×5, `homeDailyMixes`, `homeGenreMix`, `homeLibraryMix`, `homeMixArtistsTwo`, `homeMixArtistsMore`, `homeNewForYou`, `homeSeeAll`, `homeSeeAllNewForYou`, `homeListened…` ×3, `homeStatsThisWeek`, `homeStatsMostly`, `homeStatsSee`; WI-039: `collectionMoreOptions`, `collectionUnfollow`, `settings…` (Settings both modes, Storage, sizes, scan times), `appearance…` (S-61, the four colour names) |

## 5. Conventions

- **Lints:** `flutter_lints` plus `always_declare_return_types`, `avoid_print`, `prefer_const_constructors`, `prefer_const_constructors_in_immutables`, `prefer_const_declarations`, `prefer_const_literals_to_create_immutables`, `unawaited_futures` (`analysis_options.yaml`). `require_trailing_commas` is left out because it conflicts with the current `dart format` style.
- **Formatting:** `dart format`.
- **Code generation:** `dart run build_runner build -d` (Riverpod, drift) and `flutter gen-l10n` (also run by `flutter pub get` / builds). Generated files (`*.g.dart`, `lib/l10n/app_localizations*.dart`) are committed so the repo builds without running the generators.
- **Providers:** live next to the code that owns them; services are providers and are overridden with fakes in tests (ADR-002). Tests that need the router use a `ProviderContainer` with `UncontrolledProviderScope`.
- **Routes:** locations are constants in `AppRoutes`, and screens inside the shells are `ShellScreens` entries (`locationUnder(base, params)`); no string literals in navigation calls. A new shell screen is added to the route table (`lib/app/routes/route_table.dart`), never as a one-off `GoRoute`.
- **Strings:** user-facing text comes from `AppLocalizations`.
- **Features:** logic, models and repositories exist once; only layouts differ by mode; features never import each other's `data/` (ADR-001). From `lib/app/`, code under `lib/features/` imports only the app's navigation API, `lib/app/routes/**` (`AppRoutes`, `ShellScreens`, `ShellTab`), and nothing else; what a feature needs from the shells' look (e.g. where the dock sits, `OffbeatDockGeometry`) lives in `lib/design/` (owner decision 2026-12-01, WI-032).
- **Design tokens:** widgets read colours from `Theme.of(context).extension<OffbeatColors>()!` (or the `ColorScheme`) and type from `OffbeatType` / the text theme; no colour literals or ad-hoc font sizes in features. Token names follow `design-direction.md` (`bg`, `surface1…3`, `text1…3`, `line`, `brass`, `onAccent`, …). Spacing, radius, elevation and motion are constants (`OffbeatSpacing`, `OffbeatRadii`, `OffbeatElevation`, `OffbeatMotion`); they do not change with the theme.
- **Icons and controls:** features draw icons with `OffbeatIcon(OffbeatIcons.x)`, never `Icon(LucideIcons.x)` or Material icons, and build interactive pieces from `lib/design/components/controls/` (or a component built on `OffbeatPressable`), so every tappable thing has a ≥ 48 × 48 target (owner decision 2026-11-30; the drawn part keeps its artboard size and sits centred, and containers the kit owns shrink their padding so drawn positions stay as on the artboards), a semantic label or role, and the kit's pressed / focused / disabled looks. Icon-only buttons take a required `semanticLabel`. Component copy comes from the caller (localised); the kit's own defaults ("Back", "Mode", …) are in `app_en.arb`.
- **Type styles:** weight is set with `fontWeight` only (the engine drives the `wght` axis from it, so `copyWith(fontWeight:)` works). Width and optical size are `FontVariation`s (`wdth`, `opsz` = font size); a style copied with a new `fontSize` keeps its old optical size. Times and counts use `withTabularFigures()` (`micro` has it already).
- **Settings (ADR-004, WI-021):** settings live in `shared_preferences` behind `SettingsRepository`, under fixed keys `settings.<name>` that are part of the stored format (never rename a key or an enum value's name). The store is loaded once before the first frame and `settingsRepositoryProvider` is overridden with it, so every setting provider is synchronous. A setter stores first and then updates the provider's state: listeners hear a change once, only after it is stored, and not for an equal value. Getters never throw: missing, unreadable or out-of-range values read as the default; out-of-range input throws `ArgumentError` before writing; a refused write throws `SettingsWriteException` and reloads the cache. Sound settings are one value for both modes.
- **Database (ADR-004, WI-020):** tables live in `lib/core/database/tables/` with primitive columns only (media ids as `MediaId.value` text, durations in ms, enums by `name`, smart conditions and EQ gains as JSON), so `core` imports no feature code; each feature's `data/` maps rows ↔ domain models and repositories never return drift rows. Interfaces are in `domain/`, `Drift…Repository` implementations in `data/`. Every timestamp is written through `storedDateTime` (UTC, whole milliseconds; dates are ISO-8601 text and only sort correctly with one offset) and comes back in UTC. Rows that point at a track (overrides, lyrics, likes, entries, history) have no foreign key to `tracks`, so a track missing from one scan keeps the user's data; playlist entries and rules cascade with their playlist. Playlist positions stay 0…n-1: shifts park rows at negative positions first because `UNIQUE(playlist_id, position)` is checked row by row. The search index is kept in step by triggers, whoever writes; nothing but FTS5's own shadow tables may be named `track_search_*` (drift's schema validation skips that prefix). Search input is never passed raw to `MATCH` (`ftsQueryFor`).
- **Music library (ADR-005, WI-022):** the Kotlin side stays thin and read-only (never writes audio files): it answers plain values; what to read, mapping, paging and storage happen in Dart. Channel methods and argument shapes are documented on `MediaStoreMusicSource`; Kotlin work runs on the plugin's single worker thread. A rescan reads only items whose `DATE_MODIFIED` differs from the stored track's, or (API 30+) whose `GENERATION_MODIFIED` is past the volume mark kept after the last completed scan; a scan stopped part-way loses nothing. Artwork is per album (`Track.artworkPath` stays the tag editor's override) and lives in `ArtworkCache`, not the database. `Folder.path` / `Track.folderPath` start with the MediaStore volume name (`external_primary`, a card's `1234-abcd`), so each volume is a top folder. Lyrics come from a sidecar `.lrc` (Android exposes no embedded lyrics) and are read on demand; the scan does not fill `lyrics_cache`. ReplayGain (WI-042): no MediaStore column or `MediaMetadataRetriever` key has it, so every file the scan reads is opened once more for its tags (`ReplayGainTags` in Kotlin returns the raw texts, `ReplayGain.fromTags` in Dart reads the numbers) and the values are stored on `tracks`; tracks stored before schema v6 are read once more by the next scan (`replay_gain_read`, `ScanBaseline.gainUnread`). WAV tags (WI-057, ADR-015): Android reads none, so WAV files (`isWavFile`) are read by the plugin's `WavTags` (RIFF `LIST`/`INFO` and `id3 ` chunk, ID3 over INFO) and the texts go over MediaStore's values (`applyWavTags`); MediaStore gives every WAV one "unknown" artist id and a per-folder album, so a WAV song whose artist tag differs from MediaStore's gets the provisional artist id `wav:<own id>` and, after a scan that wrote or removed tracks, `groupWavArtists` moves it to the smallest artist id of the other songs with that exact file artist name, else to `wav:<smallest id>`; albums keep MediaStore's per-folder id with the tag names; a re-read WAV song keeps its artist id when the name is unchanged; schema v7 marks the WAV tracks stored before for one re-read. Kotlin tag readers have JVM unit tests (`android/app/src/test/`, Gradle), outside `flutter test`.
- **Library queries (WI-023):** lists for screens are streams watched by drift over every table they read (tracks, overrides, plays, likes, playlists, pins), so screens refresh while a scan fills the library. Text order is done in Dart with `sortKeyOf` / `TextOrder` (SQLite `NOCASE` folds ASCII only); every order ends with the id. Folders "below" a path are matched with a range (`>= 'P/' AND < 'P0'`), never `LIKE`. The domain names a storage volume by kind and number (`StorageVolume`), never by display text; screens localise it. Providers: services keep-alive, lists auto-dispose, all from `appDatabaseProvider`; other features read the library through `library/data/library_providers.dart`.
- **Search (WI-023):** words are runs of letters, digits and marks; each matches the start of a word, case and accents ignored, every word required. Typed words reach FTS5 only as quoted prefixes (`ftsPrefixQueryFor`). Ranking by `MatchTier` of the item's own name (exact > prefix > contains > all words > found by artist or album); top result = best tier, artist > album > playlist > song on a tie, none when no name matches; lyric matches need every word on one line. Songs found only by artist or album are read only when title matches leave room (AC3).
- **Audio (ADR-006, WI-024):** only `OffbeatAudioHandler` talks to the player, through `PlaybackEngine`; everything the UI needs comes from the handler's streams (`playbackState`, `queue`, `mediaItem`, `failures`). Queue items are `MediaItem`s built with `OffbeatMediaItems.fromTrack` (id = `MediaId`, `extras.uri` = the track's URI, artwork only as a `file:` URI). Before a queue reaches just_audio every URI is checked (`SourceAvailability`) and unopenable items are left out and reported: just_audio 0.10.6 never finishes loading a playlist with a missing file after the first item, and reports nothing. When playback makes no progress for `OffbeatAudioHandler.defaultStallLimit` (3.5 s: loading, buffering, or idle between an engine error and its skip, timed from when playback stopped and not restarted by moving to another item) on a local file, the handler checks the queue again and, if items are gone, stops the engine (just_audio otherwise takes new sources only after its ~3 s of retries) and rebuilds the playlist without them at the same item and position (else the next playable item in play order), keeping the shuffle order (`setSources(playOrder:)`) and repeat; each gone item is reported once (BUG-002; just_audio 0.10.6 stalls on a file deleted after the queue was set, or reports it only after about 3 s). A file still present is never skipped. Skips follow the engine's play order; previous restarts the item after 3 s; repeat one loops only on its own (skips move as with repeat off). Interruptions follow Android conventions plus S-51's "Resume after a call" and "Pause when headphones disconnect"; just_audio's own handling stays off. The service stays in the foreground while paused (Android 12+ refuses to bring it back from the background after a call). Device checks: the harnesses in `test/features/player/device/`.
- **Playback settings (WI-042, ADR-006):** speed, "Normalise volume" and "Gapless playback" are stored settings that `playbackSettingsSyncProvider` (started by `appReady`) hands to the handler at start-up and on every change; screens only store them. Normalise: the player's volume only turns down (just_audio caps it at 1.0), so a positive gain goes to the loudness enhancer; the gain follows the current item, whose tags travel in the `MediaItem` extras. Gapless off is a pause made by the handler on the engine's `autoAdvances` (no silence sources in the playlist, so queue indices stay the engine's); gapless on stays ADR-006's one just_audio playlist.
- **Crossfade (WI-043, ADR-006):** the handler drives one `PlaybackEngine`; with a second player it is a `CrossfadeEngine`, so the queue, transport, stall and gap rules are unchanged. Off by default (ADR-006): the second player holds nothing and the queue is exactly the gapless playlist. On, both players hold the same playlist; at a fade's start the incoming player becomes the active one (the current item, position and lock screen move to the next song then), and the outgoing one fades out on its own. Speed and equalizer go to both players; volume and loudness boost to the active one. Owner decisions 2026-12-02 for a fade under way: skip / seek / pick cut it (150 ms ramp), pause holds it, edits keep it except removing or moving the incoming song (cancels it). With gapless on, consecutive tracks of one album never fade.
- **Playback for screens (WI-025):** screens read `playback_providers.dart` / `queue_providers.dart` / `like_providers.dart` / `history_providers.dart` and call `playerControlsProvider` / `queueControlsProvider` / `likeControlsProvider`; they never touch `OffbeatAudioHandler`. Values are synchronous and notify only when they change (value classes with `==`); the position moves every `PlaybackProgress.uiTick` only while playing and listened to. Queue edits go through the handler and never reload the playlist; with shuffle on the handler computes the whole new play order and the engine sends it with the edit (just_audio 0.10.6 on Android takes a new shuffle order only with an insert, removal or move, never with `shuffle()`, so a bare order change is sent with a move of the current item onto its own place). Queue changes run one at a time in the order asked, each checking its files inside its turn. Every handler seek completes, also when the stall rebuild or a new queue releases the player it was made in. Up Next positions are in play order (wrapping with repeat all). Persistent playback state lives in drift (saved queues, the one-row session); the session is restored before it is kept, and the keeper writes nothing until the queue changes. A play counts at 30 s or half the track of time heard (pauses, buffering and seeks do not count); items whose id is not a `MediaId` are not recorded.
- **Where a play started (WI-055):** a queue carries its source (`PlaySource`: an album, an artist, an app playlist, Liked songs or other), owned by `OffbeatAudioHandler` (`queueSource`). Every new queue sets it; edits, shuffle, repeat and stall rebuilds keep it; it is saved and restored with the session and written with each counted play (`play_events.source_kind` / `source_id`; other and history from before v5 are null). Screens that play an album's, an artist's or a playlist's songs (or Liked songs) pass it to `QueueControls.playTracks(source:)`; any other list of songs is other. Home's "Jump back in" shows albums, playlists and Liked songs by source and keeps WI-030's album-from-plays rule for plays with no source.
- **Start-up (WI-026):** nothing is awaited before `runApp`; S-01 shows from the first frame and start-up runs after it (`AppStartupSteps.afterFirstFrame`). Services that must be started (database, settings store, audio handler) reach the feature providers only through `startedServiceOverrides`; reading them before `appServicesProvider` is done throws. Start-up never asks for permissions. Tests start the app on `FakeStartup` with the same overrides. Measured on the API 37 emulator (profile build, settled): S-01 0.52–0.61 s after `main()`, ready 0.58–0.75 s (first run, database created: 0.66 s / 1.72 s); `am start` "Displayed" 1.36–1.64 s against 1.55–1.59 s before WI-026.
- **Schema changes:** bump `AppDatabase.schemaVersion`, add the migration step, then `dart run build_runner build`, `dart run drift_dev schema dump lib/core/database/app_database.dart test/core/database/schemas/` and `dart run drift_dev schema generate test/core/database/schemas/ test/core/database/generated/`; `test/core/database/migration_test.dart` then checks a fresh install and an upgrade from every older version. Data tests of a step migrate to the current version and validate against it (the verifier ignores tables a later version adds, but not columns).
- **Version control:** one commit per work item, message `WI-NNN: <title>` (CLAUDE.md §3.7). The design generator's output (`docs/**/design/node_modules/`, `docs/**/design/project/`) is ignored; its sources are tracked.
- **Desktop plugin registrants:** `flutter pub get` rewrites `linux/`, `macos/` and `windows/` plugin registrant files when plugins change. Those folders are out of scope in v1 (ADR-001), but the regenerated files are committed (owner decision 2026-11-30; first commit `6167f7f`): whenever `pub get` changes them, they go into the commit of the WI that ran it, even though they are outside its file list.

## 6. Known gaps / open decisions

- Routing (ADR-003) is built (WI-027): route table, shells as placeholders, redirects, `ModeSwitch`. The Mode switch control itself is S-60 (WI-039). A location opened before start-up has finished (e.g. a cold start at `/x/library/album/7`) is not kept: Launch decides Welcome or the Home; the shells' docks are built (WI-028, WI-029). Sheets (S-34 to S-37, S-63 in Simple) have placeholder routes above the shell; their modal presentation is decided by WI-038 / WI-035.
- `offbeat://now-playing` (WI-027, BUG-004) reaches the router as the whole URI in every case: while the app runs (Flutter's `onNewIntent` pushes it), on a cold start (`MainActivity.getInitialRoute()`, used by audio_service when it creates its engine; audio_service alone would pass only the URI's empty path) and when a new activity attaches to audio_service's running engine, e.g. after Back while playing (`MainActivity.onCreate` pushes it; Flutter sends a running engine no route). `DeepLinks` then decides (cold start: after Launch; first run not finished: `/start`). A relaunch from Recents does not follow the link again.
- Studio and You tabs (WI-040) are built. The Studio tab's equalizer card shows the initial state (Off, flat) until WI-041 exposes the current route's EQ (BACKLOG note); its other cards open placeholders until WI-041 to WI-044. You's links open Listening stats (WI-048) and History (WI-045). The You tab shows the week's time and day bars only, as `B-S15-You` draws it; top artists, top songs and the track count are on Listening stats (WI-048), whose week is You's source. S-62's artist rows use the placeholder face (the app has no artist photos, as Search and Album).
- Now Playing (WI-036) is built in both modes. Track options and Sleep timer are built (WI-038). Output is built (WI-044, a sheet; the system output switcher changes where sound plays; cast hidden, ADR-008), and so is Car mode (WI-044, from the Studio tab and Settings). Track info and the Tag editor are built (WI-046; also from Studio's Track options); the Equalizer is built (WI-041). Up Next and Lyrics are built (WI-037); the Lyric share card (S-38) is a placeholder until WI-049. "Playing from" names the queue's source (WI-037). A tap on the media notification opens Now Playing (`MainActivity.kt`, WI-037). Up Next | Lyrics also opens with a swipe up on Now Playing in both modes (WI-038, owner decision 2026-12-02), so Simple reaches it when the "Up next" line is hidden. A waveform already queued on the Kotlin worker is not cancelled when the person skips on (each takes ≤ 1.7 s on the emulator).
- Audio engine (ADR-006): built in WI-024 and checked on the API 30 and API 37 emulators (10 minutes screen off, lock screen, notification, calls, gapless joins with 0 underruns). Queues from the library, playback-state providers and restore on launch: built in WI-025 (album artwork looked up for `OffbeatMediaItems.fromTrack`). Start-up reads `playbackSessionProvider` and `playHistoryRecordingProvider` (WI-026). On the API 37 emulator a session comes back paused at its place, also after a kill while playing (5 s back), and keeps its shuffle order (BUG-003: just_audio 0.10.6 reshuffles every playlist it loads; `StartFirstShuffleOrder` keeps the loaded order through that reshuffle, also for BUG-002's rebuild). A file deleted after its queue was set no longer stalls playback (BUG-002: stuck 3.5–3.6 s on the API 37 emulator, then the next playable item plays); a seek that ran into such a stall now completes when the playlist is rebuilt (WI-025). The notification icon is a placeholder (WI-053). Left for a phone (BACKLOG `Proposed`): headphones unplugged, listening at the join.
- Music source on the device (ADR-005): built in WI-022 (Android; the iOS source is dropped, ADR-009). Providers for the scanner and source and the start-up rescan exist (WI-026); the first scan with permission request is S-03 (WI-026 sessions 3–4). Not yet done: filling `lyrics_cache` (lyrics screens). Checked on API 30 and API 37 emulators (plus the API 24–29 column paths emulated on them), not on a phone: real-device timing and sidecars copied by MTP are left to WI-051. Logged `Proposed`: WAV `LIST INFO` tags (Android reads none), a faster per-file pass. Stored folder paths only take the volume-first form when a track is read again (no migration: no library existed outside dev harnesses). `spikes/library_access/` can now be deleted (a later WI).
- Accent from artwork, glow and data tone (ADR-007): built in WI-016 (`lib/design/accent/`), not wired yet. `accentPaletteProvider` (WI-025, `AccentEngine` as its service, cached per album by `OffbeatMediaItems.artworkOf`) gives the palette of the playing track; the app theme still shows Brass and its fixed glow until the shell wraps its content in `AnimatedAccent`. The "One fixed colour" setting is applied where the theme is built (WI-039), not in the provider. A rescan that replaces an album's artwork keeps the cached palette until the app restarts.
- The app shows the stored theme since WI-026 (dark until the settings store is loaded, a few tens of ms after the first frame). Since WI-039 the other Appearance settings apply live as well: true black, sleeve corners, reduce motion (`OffbeatApp`) and the fixed accent colour (`accentPaletteProvider`); the WI-021 note that the fixed colour is "applied where the theme is built" is superseded: it is applied in `accentPaletteProvider`. Status-bar icons follow the theme: S-01 / S-02 set their own, both shells set them for every screen inside (WI-028, WI-029); screens above the shells (Now Playing, sheets) are checked in WI-051's light-theme pass.
- Native splash hand-over (WI-026): on Android 12+ the system splash fades to the plain window about 0.25 s before S-01 appears. WI-053 showed that holding the splash in `MainActivity` until Flutter's first frame changes nothing (Flutter's first frame does not carry S-01 yet): BUG-016 (Deferred).
- Script fallback for titles the font does not cover (ADR-007 names Noto Sans) relies on the platform's font fallback; nothing extra is bundled. Owner decision 2026-11-30: keep it for now; WI-051 checks a Devanagari and a Tamil title on Android (iOS N/A, ADR-009).
- Database (ADR-004): built in WI-020; `appDatabaseProvider` since WI-023 (the app overrides it from WI-026). Tag edits of album and artist regroup albums and artists (WI-046, ADR-010); Disc and Genre are not editable (no `tag_overrides` columns; BACKLOG `Proposed`). Not yet done: storing the built-in EQ presets (WI-041). `VACUUM` can renumber the rowids the search index is keyed on; the app never runs it, and `TrackSearchRepository.rebuild()` repairs the index if it ever does. Synced lyrics are indexed as LRC source, so their timestamps are searchable numbers.
- Playback layer (WI-025): "Liked songs" looks each liked track up by id (one query per like on each change of the likes); fine for hundreds, to be measured with WI-052's large library. A play's heard time is written when the play ends, so a kill mid-play keeps the time heard up to the count (30 s or half). The session keeper writes the position every 10 s while playing, so a kill loses up to 10 s.
- "Reduce transparency" is not passed to apps by Flutter 3.47; frosted surfaces turn solid on `MediaQuery.highContrast` instead (Android "High-contrast text"). The Proposed native reading of the iOS setting (BACKLOG) no longer applies under ADR-009.
- Library queries and search (WI-023): smart playlists list "Smart playlist" in place of a track count (WI-047 evaluates rules on S-21 and S-52, not in the Library list); the folder roots' display names ("Internal storage", "SD card", "SD card 2") come with the Folders screen (WI-045); the top result rule was defined in WI-023 (no document had one) and approved by the owner as built (2026-11-30); search results are read once per query (not watched); pins have no cap and no reordering (none drawn). Search benchmark (desktop, 10 000 tracks): median 3.7–32 ms per query, broadest one letter.
- Home (WI-030): "Jump back in" shows albums and "Liked songs" only, since a play does not record where it was started from (owner decision 2026-12-01; recording the source is logged `Proposed`). S-06's previews render the real Home layouts (`SimpleHomeView`, `StudioHomeView`) with fixed sample content (`ModePreviewSamples`, WI-054), so on first run, with the library still empty, they show a filled Home; the pages feed the same views the real library. `features/home` imports `lib/app/routes` (locations) and, for its layout, `SimpleDock`'s / `StudioDock`'s geometry (bottom clearance); logged `Proposed` (WI-054: owner narrowed its AC3 to the sample sleeves). The "Liked songs" cover and the mix covers are the design's sample sleeves (`SampleSleeve`, in `lib/design/components/sleeves/` since WI-054). A mix opens `playlist/mix:<id>` and a mood `genre/mood:<mood>`; S-21 and S-23 are still placeholders (logged `Proposed`). Daily mixes are recomputed on the UI isolate whenever `trackPlays` emits (about 25 ms for 10 000 tracks on the development Mac; logged `Proposed`).
- Select mode (S-75, WI-046) has no route: it opens on the root navigator from the Studio Library's Songs list (Select, or a song's long-press), a Studio playlist's Select, and a playlist's "Add songs" (both modes; in Simple the only way in). Its bar holds the actions WI-046 scopes (Add to playlist, Play next, Add to queue, Like) and, since WI-047 (owner decision 2026-12-02), Remove on an app playlist that is not smart and on Liked songs; the artboard's Download is hidden (ADR-008). Other song lists (album, artist, search, genre, history) have no Select mode (owner: not in v1).
- Smart playlists (WI-047): "Added within" counts from the moment a list starts watching (a screen opened again counts from then); genres have no tag edit (WI-046), so Genre rules read the file's genre; S-52 is Studio only (Simple lists and plays smart playlists but cannot edit rules).
- Sheets are a scaffold only; the modal presentation (route, scrim, slide or 120 ms fade with reduce motion) comes with the first screen that opens one (WI-038).

- Home-screen widgets (WI-050, S-71, Android only): the wide widget's Like is not built (toggling a like from the launcher would need Dart and the database without the app; WI-050 log); the widgets draw in the system sans-serif, not Bricolage Grotesque (RemoteViews), always in the dark theme as the artboards; the wide progress bar has square ends and moves every 10 s; after the app's process has ended, the widgets show the last song paused and their buttons open the app (a media button then would start audio_service without the app); a widget tap then opens where the app was, not Now Playing (BUG-013, Deferred). `home_widget` applies the Kotlin Gradle Plugin itself, which a future Flutter will refuse (build warning; revisit on a Flutter upgrade).

## Revision history

| Version | Date | Snapshot | Cause (WI / ADR) | Summary |
|---|---|---|---|---|
| 0 | 2026-11-29 | `history/ARCH-000-2026-11-29.md` | Project setup | Baseline: Flutter counter template |
| 0.1 | 2026-11-30 | `history/ARCH-001-2026-11-30.md` (the file as it was before this change) | WI-013 | Toolchain versions, version control and baseline check results recorded. No structure change |
| 1 | 2026-11-30 | `history/ARCH-002-2026-11-30.md` (v0.1, as it was before this change) | WI-014; ADR-001, ADR-002, ADR-003, ADR-004 | Counter removed. Feature-first structure, Riverpod 3 + codegen, go_router with placeholder routes, drift and shared_preferences pinned, localisation, stricter lints |
| 1.1 | 2026-11-30 | `history/ARCH-003-2026-11-30.md` (v1, as it was before this change) | WI-015; ADR-007 | Design layer added: `lib/design/tokens/` and `lib/design/theme/`, bundled Bricolage Grotesque in `assets/fonts/`, `OffbeatApp` wired to dark/light themes through `themeModeControllerProvider` (default dark). No package added |
| 1.2 | 2026-11-30 | `history/ARCH-004-2026-11-30.md` (v1.1, as it was before this change) | Owner decisions 2026-11-30 (BACKLOG Proposed table; no WI) | Desktop plugin registrants are now committed whenever `pub get` changes them; script fallback note points to the WI-051 check. No structure change |
| 1.3 | 2026-11-30 | `history/ARCH-005-2026-11-30.md` (v1.2, as it was before this change) | WI-016; ADR-007 | `lib/design/accent/` added: accent palette from artwork in a background isolate with a per-album cache, data tone, cross-fade helper. `material_color_utilities` 0.13.0 added as a direct dependency |
| 1.4 | 2026-11-30 | `history/ARCH-006-2026-11-30.md` (v1.3, as it was before this change) | WI-017; ADR-007 (icon note) | `lib/design/icons/` (Lucide via `flutter_lucide` 1.84.0, five painted filled shapes, licence text) and `lib/design/components/controls/` (pressable shell, buttons, chips, section header, caption, group, segmented control, mode switch, switch and navigation rows, text field, top bar). Five control strings in `app_en.arb`. Conventions for icons and controls |
| 1.5 | 2026-11-30 | `history/ARCH-007-2026-11-30.md` (v1.4, as it was before this change) | WI-018; owner decisions 2026-11-30 (48 px targets, Lucide licence) | `lib/design/components/music/` (artwork, rows, tiles, cards, shelf, seek bar, frosted surface, sheet, empty / error block, disc, glow, fade); debug-only `lib/app/debug/gallery_page.dart` at `/debug/gallery`; control hit areas 44 → 48 with the drawn sizes unchanged; Lucide licence registered by `OffbeatApp`; twelve strings in `app_en.arb`. No package added |
| 1.6 | 2026-11-30 | `history/ARCH-008-2026-11-30.md` (v1.5, as it was before this change) | WI-019; ADR-009, ADR-005 | Platforms: Android only (ADR-009). Throwaway `spikes/library_access/` app added outside `lib/` (spike-only `just_audio` 0.10.6); ADR-005 music source confirmed on Android. No app code or package change |
| 1.7 | 2026-11-30 | `history/ARCH-009-2026-11-30.md` (v1.6, as it was before this change) | WI-020; ADR-004 | Database: `lib/core/database/` (drift schema v1, 14 tables, FTS5 search index with triggers), first features `library`, `playlists`, `history`, `player` (domain models, repository interfaces, drift repositories), `build.yaml` drift options, database conventions and schema-change procedure. No package added |
| 1.8 | 2026-11-30 | `history/ARCH-010-2026-11-30.md` (v1.7, as it was before this change) | WI-021; ADR-004 | `lib/features/settings/` (settings store on `shared_preferences`, a provider per setting, fixed accent swatches, EQ per output route); settings conventions; theme-mode gap restated. No package added |
| 1.9 | 2026-11-30 | `history/ARCH-011-2026-11-30.md` (v1.8, as it was before this change) | WI-022; ADR-005, ADR-004; owner decisions 2026-11-30 (schema v2, `MainActivity` hook, volume as top folder) | Library scanner: `lib/features/library/data/source/` (MusicSource, MediaStoreMusicSource, LibraryScanner, ArtworkCache), Kotlin plugin `MusicLibraryPlugin` + `MediaStoreReader` on channel `offbeat/music_library`, registered in `MainActivity`; manifest permissions; drift schema v2 (`library_scan_marks`) with migration; album artwork cache in the app support folder; folder paths volume first; music-library convention (§5) and Android host tree (§3) added |
| 1.10 | 2026-11-30 | `history/ARCH-012-2026-11-30.md` (v1.9, as it was before this change) | WI-023; ADR-004; owner decisions 2026-11-30 (pins table, `appDatabaseProvider` in `core/`) | Drift schema v3 (`pins`, migration tested); `appDatabaseProvider`; library queries (sorted lists, album / artist / genre / folder tree, pins) as watched streams with providers; `SearchIndex` on FTS5 prefixes; new feature `search` (ranking, top result, lyric lines, recent searches); library-queries and search conventions. No package added |
| 1.11 | 2026-12-01 | `history/ARCH-013-2026-12-01.md` (v1.10, as it was before this change) | WI-024; ADR-006, ADR-009; owner decisions 2026-11-30 / 2026-12-01 (`AudioServiceActivity`, option A source check, channel strings in `app_en.arb`, `res/raw/keep.xml`) | Audio layer: `just_audio`, `audio_service`, `audio_session` added; `player` domain (engine port, transport rules, source availability, audio focus) and data (`OffbeatAudioHandler`, `JustAudioEngine`, start-first shuffle order, source check channel, audio-session focus, media items, start-up and `audioHandlerProvider`); `main.dart` starts audio; Android: `MainActivity` → `AudioServiceActivity`, Kotlin `SourceCheckPlugin`, manifest service / receiver / permissions, notification icon, keep rules; audio convention (§5); top result rule settled |
| 1.12 | 2026-12-01 | `history/ARCH-014-2026-12-01.md` (v1.11, as it was before this change) | BUG-002; ADR-006 | `OffbeatAudioHandler` stall watchdog (re-check the queue, rebuild without gone files, report once); `PlaybackEngine.setSources` takes an optional play order (`StartFirstShuffleOrder(order:)`); `JustAudioEngine` ignores aborted loads; stall test, fake timers, stall harness. No package added |
| 1.13 | 2026-12-01 | `history/ARCH-015-2026-12-01.md` (v1.12, as it was before this change) | WI-025; ADR-002, ADR-004, ADR-006; owner decisions 2026-12-01 (seek fix first; schema v4; two library providers; restore wired in WI-026; WI-024 shuffle defect fixed here) | Playback layer for screens: state, position, queue / Up Next, shuffle / repeat and accent providers, controls; handler queue edits (one change at a time, edits held back), seeks that always complete, `setQueue(playOrder:)`; engine in-place edits and play order sent to the platform with a no-op move (also for turning shuffle on); drift schema v4 (saved queues, one-row playback session) with migration; saved queues, session keeper / restorer, play history recorder (30 s / half), play counts, likes and Liked songs; library providers for tracks and album artwork. No package added |
| 1.14 | 2026-12-01 | `history/ARCH-016-2026-12-01.md` (v1.13, as it was before this change) | WI-026 session 1; ADR-003, ADR-004, ADR-006, ADR-008; owner approvals 2026-12-01 (`main.dart` and app bootstrap, theme controller retired, scan providers in `features/library`, `SampleSleeve` moved, three existing tests) | Start-up off the first frame (`lib/app/startup/`: services, overrides, ready, session restore, play recorder, start-up rescan, timeline); S-01 Launch and S-02 Welcome (`lib/app/first_run/`), routes `/start/welcome`, `/start/mode`; stored theme in `OffbeatApp`, `themeModeControllerProvider` removed; `musicSourceProvider` / `libraryScannerProvider`; Android native splash (dark, the S-01 mark; `values-v31`, `values-night` removed); start-up convention and timings. No package added |
| 1.15 | 2026-12-01 | `history/ARCH-017-2026-12-01.md` (v1.14, as it was before this change) | WI-026 session 2; ADR-003 | S-06 Choose your mode (`choose_mode_page.dart`: answer cards, Home previews), route `/start/mode` built and `/start/access` added, `modeHome(mode)` shared by the Home routes and the previews; four strings. No package added |
| 1.16 | 2026-12-01 | `history/ARCH-018-2026-12-01.md` (v1.15, as it was before this change) | WI-026 session 3; ADR-005; owner approvals 2026-12-01 (`openSettings` in the plugin and `MusicSource`; denied-state copy) | S-03 Music access (`music_access_page.dart`, `MusicAccessController`), route `/start/access` built; `MusicSource.openSettings` with the Kotlin `openSettings` method; ten strings. No package added |
| 1.17 | 2026-12-01 | `history/ARCH-019-2026-12-01.md` (v1.16, as it was before this change) | WI-026 session 4 (WI-026 closed) | S-03's scan card and failed scan, `libraryCountsProvider`; first run complete. No package added |
| 1.18 | 2026-12-01 | `history/ARCH-020-2026-12-01.md` (v1.17, as it was before this change) | WI-027 session 1; ADR-003, ADR-008; owner decisions 2026-12-01 (paths `lib/app/routes.dart` / `routes/`, `lib/app/shells/`; one `offbeat` intent filter) | Routing: route table (`lib/app/routes/`), two `StatefulShellRoute.indexedStack` shells (`SimpleShell`, `StudioShell` placeholders), every inventory screen as a placeholder route below every tab, `offbeat://now-playing` deep link (`DeepLinks`, manifest intent filter); `routes.dart` now an export. No package added |
| 1.19 | 2026-12-01 | `history/ARCH-021-2026-12-01.md` (v1.18, as it was before this change) | WI-027 session 2; ADR-003 | Redirects: `redirects.dart` (`AppRedirects`, `locationInMode`), `ShellScreens.match`, `ShellScreen.inSimpleSettings`; the router's redirect is `AppRedirects`. No package added |
| 1.20 | 2026-12-01 | `history/ARCH-022-2026-12-01.md` (v1.19, as it was before this change) | WI-027 session 3 (WI-027 closed); ADR-003 | Mode switching: `mode_switch.dart` (`ModeSwitch`, `modeSwitchProvider`). No package added |
| 1.21 | 2026-12-01 | `history/ARCH-023-2026-12-01.md` (v1.20, as it was before this change) | BUG-004; ADR-003, ADR-006; owner decision 2026-12-01 (fix now, `MainActivity.kt`) | Start-up deep link: `MainActivity` gives audio_service's engine the whole `offbeat://` URI as its initial route and pushes it when attaching to a running engine (§3 Android host); the §6 note now says the gap is closed. No package added, no Dart change |
| 1.22 | 2026-12-01 | `history/ARCH-024-2026-12-01.md` (v1.21, as it was before this change) | WI-028 (WI-028 closed); ADR-003; owner decisions 2026-12-01 (status-bar icons per theme; file exceptions `app_en.arb`, `mode_switch_test.dart`, `disc.dart`, `shell_routes.dart`, `placeholder_pages.dart`) | Simple shell: `simple_dock.dart` (`SimpleDock`, four states), `simple_shell.dart` (accent, status bar, fade, dock on the playback providers, track-changed title); `OffbeatDisc.heroTag`; Now Playing's 360 ms page and `NowPlayingPlaceholderPage` (Hero target). No package added |
| 1.23 | 2026-12-01 | `history/ARCH-025-2026-12-01.md` (v1.22, as it was before this change) | WI-029 (WI-029 closed); ADR-003; owner decisions 2026-12-01 (share WI-028's parts; `lib/app/shells/shared/`, `app_en.arb` +4 strings, `placeholder_pages.dart`; previous button as drawn; Studio's track change) | Studio shell: `studio_dock.dart` (`StudioDock`: mini-player, progress line, five tabs, four states, swipes, Hero), `studio_shell.dart` on the playback providers; new `lib/app/shells/shared/` (`DockedShellFrame`, `DockPlaybackBuilder`, `DockTrack`, `trackTitleDuration`, `ShellTabLook`) used by both shells; `lib/design/components/music/dock_parts.dart` (`OffbeatDockSurface`, `OffbeatPlayPauseButton`, `OffbeatDockMotion`) moved out of `simple_dock.dart`; Now Playing's flight starts from the dock sleeve's own corners. No package added |
| 1.24 | 2026-12-01 | `history/ARCH-026-2026-12-01.md` (v1.23, as it was before this change) | WI-030 (WI-030 closed); ADR-001, ADR-002, ADR-003; owner decisions 2026-12-01 (Jump back in from play history; shelf = recently added albums, list = recently played; `router.dart`; `playlist/liked`; recommended answers taken; test-harness exceptions `fake_startup.dart`, `router_smoke_test.dart`, `route_table_test.dart`, `first_run_flow_test.dart`) | `features/home` (first `presentation/`): shared Home controller (greeting, Jump back in, Recently added, Recently played, play a row) and Simple Home (`SimpleHomePage` / `SimpleHomeView`); `modeHome(simple)` → Simple Home; four `LibraryListings` queries + providers, `albumArtworkFilesProvider`; `ShellScreens.likedSongsId`; 7 strings. No package added |
| 1.25 | 2026-12-01 | `history/ARCH-027-2026-12-01.md` (v1.24, as it was before this change) | WI-031 (WI-031 closed); ADR-001, ADR-002, ADR-003, ADR-007; owner instruction 2026-12-01 (recommended options taken: `router.dart`, `OffbeatCard`, three app tests) | Studio Home (`presentation/studio/`), daily mixes and mood chips (`presentation/shared/daily_mixes.dart`, `home_moods.dart`, `home_sections_controller.dart`), `HomeTileGrid` shared; `LibraryListings.trackPlays` / `listeningSince`; route ids `mix:` / `mood:`; `OffbeatFitText` (BUG-001 fix in cards); `modeHome(studio)` → `StudioHomePage`. No package added |
| 1.26 | 2026-12-01 | `history/ARCH-028-2026-12-01.md` (v1.25, as it was before this change) | WI-054 (WI-054 closed); ADR-001; owner decision 2026-12-01 (AC3 narrowed to the sample sleeves) | `ModeHomePreview` builds `SimpleHomeView` / `StudioHomeView` with `ModePreviewSamples` (new `lib/app/first_run/mode_preview_samples.dart`), the fade and the mode's dock playing Second Summer, instead of `modeHome`; `SampleSleeve` moved from `lib/app/first_run/` to the new `lib/design/components/sleeves/`, so `lib/features/` no longer imports `lib/app/first_run/`. No package added |
| 1.27 | 2026-12-01 | `history/ARCH-029-2026-12-01.md` (v1.26, as it was before this change) | WI-032 session 1; ADR-001; owner decision 2026-12-01 (feature → app imports limited to `lib/app/routes/**`; no ADR, the module list is unchanged) | Convention: features import only `lib/app/routes/**` from `lib/app/`. `OffbeatDockGeometry` in `lib/design/components/music/dock_parts.dart` (the docks and both Home views read it; `lib/features/home` no longer imports `lib/app/shells/`). `search/presentation/shared/`: Search screen controller, browse tiles, "Did you mean" suggestions. No package added |
| 1.28 | 2026-12-01 | `history/ARCH-030-2026-12-01.md` (v1.27, as it was before this change) | WI-032 session 2; ADR-001, ADR-003; owner decisions 2026-12-01 (field opens Results; Simple tiles open genre results; `OffbeatListRow` highlights; new components; `route_table_test.dart` updated) | Simple's Search, Results and No results (`search/presentation/simple/`, wiring in `presentation/shared/search_page.dart`); routes: Simple Search tab and `results?q=` / `results?genre=`; `OffbeatBrowseTile` / grid, `OffbeatTopResultCard`, `OffbeatListRow.subtitleHighlights`. No package added |
| 1.29 | 2026-12-01 | `history/ARCH-031-2026-12-01.md` (v1.28, as it was before this change) | WI-032 session 3; ADR-001, ADR-003, ADR-008 | Studio's Search, Results and No results (`search/presentation/studio/`); the routes build Search in both modes; Studio's filter chips in the shared controller (`SearchFilter`, `filterResults`); song rows are `OffbeatTrackRow`s (lengths in Studio). No package added |
| 1.30 | 2026-12-01 | `history/ARCH-032-2026-12-01.md` (v1.29, as it was before this change) | WI-033 session 1; ADR-001, ADR-002, ADR-008 | `features/library/presentation/shared/library_controller.dart`: the shared Library controller (type chips per mode without Downloads, order per list and grid / list in Studio only, pins with the long-press toggle, "Liked songs" in Playlists while unpinned, empty library); `features/library/README.md`. No package added |
| 1.31 | 2026-12-01 | `history/ARCH-033-2026-12-01.md` (v1.30, as it was before this change) | WI-033 session 2; ADR-001, ADR-003, ADR-007, ADR-008; owner approval 2026-12-01 (`test/app/routes/route_table_test.dart`) | Simple's and Studio's Library (`library/presentation/simple/`, `studio/`, wiring in `shared/library_page.dart`, parts in `shared/library_parts.dart`); routes: the Library tab of both shells builds `LibraryPage`; the first sheets opened by a screen (sort, item options: `showModalBottomSheet` above the shell with `OffbeatSheet`); long-press pins with a screen-reader action. No package added |
| 1.32 | 2026-12-01 | `history/ARCH-034-2026-12-01.md` (v1.31, as it was before this change) | WI-033 session 3 (WI-033 closed); ADR-001, ADR-005, ADR-009 | The empty Library (S-72) on Android: `LibraryAccessController` (access checked on build and on resume, asks, opens the settings after a refusal, rescans) driving the library feature's own scanner and source (features do not import S-03's controller in `lib/app/first_run/`); one action per access state. No package added |
| 1.33 | 2026-12-01 | `history/ARCH-035-2026-12-01.md` (v1.32, as it was before this change) | WI-055; ADR-004, ADR-005; owner decision 2026-12-01 (`lib/features/history/**` added to the files) | Drift schema v5 (`source_kind` / `source_id` on `play_events` and `playback_sessions`, migration tested with v4 data); `PlaySource` in `history/domain/`; the queue's source owned by `OffbeatAudioHandler`, kept with the session and written with each play; `LibraryListings.recentSources`; Home's "Jump back in" shows playlists (`HomePlaylistTile`); convention "Where a play started". No package added |
| 1.34 | 2026-12-01 | `history/ARCH-036-2026-12-01.md` (v1.33, as it was before this change) | WI-034; ADR-001, ADR-003, ADR-007, ADR-008, ADR-009; owner approvals 2026-12-01 (`test/app/routes/route_table_test.dart`; design kit: `OffbeatRecordSleeve`, `OffbeatBadge`, list-row `minHeight`, `OffbeatArtistCollage`) | Album (S-20) and Artist (S-22) in both modes in `features/library/presentation/` (shared controllers, parts and page wirings; Simple and Studio layouts); `album/:albumId` and `artist/:artistId` build them below every tab; design kit additions above |
| 1.35 | 2026-12-02 | `history/ARCH-037-2026-12-02.md` (v1.34, as it was before this change) | WI-035 session 1; ADR-001, ADR-003, ADR-008, ADR-009 | Playlist (S-21) in `features/library/presentation` (`playlist_controller`, `playlist_parts`, `playlist_page`, Simple / Studio views) for app playlists, Liked songs and daily mixes; `playlist/:playlistId` → `PlaylistPage`; watched playlist reads and providers in `features/playlists`; `DailyMixPlaySource`; `CollectionPlayer.playAt`; Search's playlist top result plays |
| 1.36 | 2026-12-02 | `history/ARCH-038-2026-12-02.md` (v1.35, as it was before this change) | WI-035 sessions 2–4 (WI-035 closed); ADR-001, ADR-003, ADR-007, ADR-008, ADR-009; owner approvals 2026-12-02 (`route_table_test.dart`) | New / Edit playlist (S-63: Simple name sheet, Studio editor routes), Add to playlist (S-35, a sheet route on the root navigator), playlist options with Rename / Edit / Delete, the root-overlay undo bar, `PlaylistEditing`, `PlaylistCoverStore`, `PlaylistRepository.restore`; package `image_picker` 1.2.4 |
| 1.37 | 2026-12-02 | `history/ARCH-039-2026-12-02.md` (v1.36, as it was before this change) | WI-036 session 1; ADR-001, ADR-002, ADR-003, ADR-007; owner instruction 2026-12-02 (recommended options taken: `placeholder_pages.dart`, the shells' imports, five `test/app/**` tests) | `features/player/presentation/`: Now Playing's shared controller and parts, `NowPlayingPage` on the `now-playing` route, Simple / Studio skeletons; `OffbeatSleeveHero` + `nowPlayingSleeveTag` moved to `lib/design/components/music/sleeve_hero.dart`; `OffbeatPlayPauseButton` sizes; ten strings. No package added |
| 1.38 | 2026-12-02 | `history/ARCH-040-2026-12-02.md` (v1.37, as it was before this change) | WI-036 session 2; ADR-001, ADR-007 | Simple's Now Playing layout (`SimpleUpNextLine` → Up Next), swipe down to close and "Nothing playing" in the shared parts, `OffbeatRadii.panel`; five strings. No package added |
| 1.39 | 2026-12-02 | `history/ARCH-041-2026-12-02.md` (v1.38, as it was before this change) | WI-036 session 3; ADR-001, ADR-005, ADR-006, ADR-007, ADR-008 | Studio's Now Playing layout (chips, waveform seek with fallback, lyric line, tools row without Visualizer); `OffbeatSeekBar.waveform`; `LyricLines`, `AudioOutput` and the audio_session output reader in `features/player`; `TrackLyricsReader` filling `lyrics_cache` in `features/library/data`; thirteen strings. No package added |
| 1.40 | 2026-12-02 | `history/ARCH-042-2026-12-02.md` (v1.39, as it was before this change) | WI-036 session 4; ADR-005, ADR-006; owner instruction 2026-12-02 (recommended option taken: the app's own Kotlin decoder, `MainActivity.kt` + `WaveformPlugin.kt`, instead of a waveform package) | Studio's waveform: Kotlin `WaveformPlugin` (channel `offbeat/waveform`, registered in `MainActivity`), `ChannelWaveformSource`, `WaveformCache` in the app support folder, `trackWaveformProvider`; device harness `waveform_harness.dart` + `push_waveform_audio.py`. No package added |
| 1.41 | 2026-12-02 | `history/ARCH-043-2026-12-02.md` (v1.40, as it was before this change) | WI-036 session 5 (WI-036 closed); ADR-001, ADR-007 | `NowPlayingTrack.sleeve` (sample sleeves in renders); comparison renders of the four artboards; §6 note on Now Playing's links. No package added |
| 1.42 | 2026-12-02 | `history/ARCH-044-2026-12-02.md` (v1.41, as it was before this change) | WI-037 (WI-037 closed); ADR-001, ADR-003, ADR-007, ADR-008; owner decisions 2026-12-01 / 2026-12-02 (notification tap → Now Playing in `MainActivity.kt`; "Playing from" names the queue's source) | Up Next and Lyrics sheet (`up_next_*`, `lyrics_*` in `features/player/presentation/`, both layouts), `queueSourceProvider`, `NowPlayingSource`, the shared shuffle / repeat toggles, LRC parser hardening, `MainActivity` reads audio_service's notification click as `offbeat://now-playing`. No package added |
| 1.43 | 2026-12-02 | `history/ARCH-045-2026-12-02.md` (v1.42, as it was before this change) | WI-038 (WI-038 closed); ADR-001, ADR-003, ADR-007, ADR-008, ADR-009; owner decision 2026-12-02 (swipe up → Up Next \| Lyrics); owner instruction 2026-12-02 (recommended options: `route_table_test.dart`, plugin registrants) | Track options sheet (`track_options.dart`), Sleep timer sheet and controller, `SleepTimer` owned by `OffbeatAudioHandler` (fade level × duck level), `SleepTimerState`, sleep timer providers, swipe up on Now Playing, time left on Now Playing; package `share_plus` 13.3.1 |
| 1.44 | 2026-12-02 | `history/ARCH-046-2026-12-02.md` (v1.43, as it was before this change) | WI-039 (WI-039 closed); ADR-001, ADR-003, ADR-007, ADR-008, ADR-009; owner decision 2026-12-01 (Album / Artist "More options", option A for the button only); owner instruction 2026-12-02 (recommended options: `lib/app/app.dart`, `lib/design/theme/**`, four `lib/design/components/music/*` files, `test/app/routes/*`, `test/design/sleeve_shape_test.dart`) | `features/settings/presentation/` (Settings both modes, Appearance, Storage); `ModeSwitch` reads pushed screens; Appearance applied live (`OffbeatTheme.darkWith` / `lightWith`, `OffbeatSleeveShape`, reduce-motion `MediaQuery`, `FixedAccent.palette` in `accentPaletteProvider`); `lastScanAt` setting and `LibraryScanner.onFinished`; cache sizes / clear; `librarySizeBytesProvider`; `CollectionOptionsSheet`, `AddToPlaylistSheet.songs`. No package added |
| 1.45 | 2026-12-02 | `history/ARCH-047-2026-12-02.md` (v1.44, as it was before this change) | WI-040 (WI-040 closed); ADR-001, ADR-003, ADR-007, ADR-008, ADR-009; owner decision 2026-12-01 (Library choices stored, carried from WI-033 / WI-039); owner instruction 2026-12-02 (recommended options taken: `test/app/routes/route_table_test.dart`; You without top artists / track count) | Studio tab (`features/player`: StudioHubPage / StudioHubView), You tab (new `features/history/presentation/`: YouPage, YouView, youWeekProvider), `LibraryListings.listeningPerDay`; the Library's choices stored per mode in the settings store (`LibraryLayout` moved to the library domain; `LibraryController` per mode); shell routes no longer placeholders for the Studio and You tabs. No package added |
| 1.46 | 2026-12-02 | `history/ARCH-048-2026-12-02.md` (v1.45, as it was before this change) | WI-041 (WI-041 closed); ADR-006, ADR-008, ADR-009; owner instruction 2026-12-02 (recommended options taken: `lib/app/startup/app_startup.dart` + README, `test/app/routes/route_table_test.dart`; per-output gain rule; phone-only checks to WI-052) | Device equalizer in the player's audio pipeline (`AndroidDeviceEqualizer`), `EqBandMapping` and `OffbeatAudioHandler.applyEqualizer`, `equalizer_providers.dart` (per-output settings by `AudioOutput.routeId`, sync started by `appReady`), S-50 Equalizer screen and route; Studio tab card and Studio Settings row show the current output's equalizer. No package added (`AndroidEqualizer` is part of just_audio 0.10.6) |
| 1.47 | 2026-12-02 | `history/ARCH-049-2026-12-02.md` (v1.46, as it was before this change) | WI-042 (WI-042 closed); ADR-004, ADR-005, ADR-006, ADR-008, ADR-009; owner approvals 2026-12-02 (Kotlin plugin `MediaStoreReader.kt` / `MusicLibraryPlugin.kt`, `lib/core/database/**` with their tests, `lib/app/startup/app_startup.dart` + README, `test/app/routes/route_table_test.dart`) | ReplayGain read by the scan (Kotlin `ReplayGainTags`, `ReplayGain` in library domain) and stored in drift schema v6 with a one-time re-read of existing tracks; `Loudness` and `AndroidDeviceLoudness` (loudness enhancer in the audio pipeline); engine speed and auto-advance; handler speed, normalise and gapless-off pause; `playbackSettingsSync` started by `appReady`; S-51 Playback settings screen and route; convention "Playback settings". No package added (`AndroidLoudnessEnhancer` is part of just_audio 0.10.6) |
| 1.48 | 2026-12-02 | `history/ARCH-050-2026-12-02.md` (v1.47, as it was before this change) | WI-043 (WI-043 closed); ADR-006, ADR-009; owner decisions 2026-12-02 (behaviour during a fade, same-album rule); owner instruction 2026-12-02 (recommended options taken: crossfade off by default per ADR-006, `OffbeatSliderRow` in `lib/design/components/controls/` with its test, the by-ear check to WI-052) | `CrossfadeEngine` + `Crossfade` (two players behind the engine port, owned by the handler), the second just_audio player in `audio_startup.dart`, album place extras on queue items, crossfade in `playbackSettingsSync`, the S-51 Crossfade slider (`OffbeatSliderRow`), crossfade default off. No package added |
| 1.49 | 2026-12-02 | `history/ARCH-051-2026-12-02.md` (v1.48, as it was before this change) | WI-044 (WI-044 closed); ADR-006, ADR-008, ADR-009; owner guidance 2026-12-02 (output switcher per Android version, Kotlin plugins registered in `MainActivity.kt`); owner decision 2026-12-02 (Car mode's Up Next as a route, route totals updated) | S-37 Output sheet and S-40 Car mode in `features/player`; Kotlin `OutputPlugin` (media volume, output switcher) and `ScreenPlugin` (keep the screen on); `OutputVolumeControl`, `OutputSwitcher`, `ScreenAwake` ports with channel adapters; `ShellScreens.carMode` gains Up Next as a child. No package added |
| 1.50 | 2026-12-02 | `history/ARCH-052-2026-12-02.md` (v1.49, as it was before this change) | WI-045 (WI-045 closed); ADR-001, ADR-008, ADR-009; owner decisions 2026-12-02 (Simple's Music folders sheet, option A; take the recommended option) | S-24 Folders (folder rules applied at scan time by the scanner, FolderChoices, Simple's Music folders sheet), S-23 Genre and mood (GenreGroup queries, mood = genres that fit it, glow from the genre's newest album), S-26 History (playHistory listing, PlayEventRepository.clear); routes folders, genre/:genre, history now real pages. No package added |
| 1.51 | 2026-12-02 | `history/ARCH-053-2026-12-02.md` (v1.50, as it was before this change) | WI-046 (WI-046 closed); ADR-005, ADR-008, ADR-009, ADR-010 (new, owner 2026-12-02); owner decisions 2026-12-02 (Credits not in v1; take the recommended option) | S-54 Track info, S-53 Tag editor (tag edits regroup albums and artists through effective ids computed in SQL, app-made `tag:<n>` albums and artists, collections rebuilt after scans and edits, a picked picture per song, new tags pushed to the queued song) and S-75 Select mode (a page on the root navigator, no route) with a playlist's Add songs. No package added |
| 1.52 | 2026-12-03 | `history/ARCH-054-2026-12-03.md` (v1.51, as it was before this change) | WI-047 (WI-047 closed); ADR-001, ADR-004; owner decisions 2026-12-02 (Select mode Remove, option A; Select mode on other lists not in v1; take the recommended option) | Smart playlist rules engine in `features/playlists/data` (SQL translation, sort, limit, live stream, providers, editing in one transaction; no schema change: `smart_playlist_rules` since v1); S-21 lists a smart playlist's songs; S-52 Smart playlist (Studio) at `new-smart-playlist` and `playlist/:id/rules`; Select mode's Remove with Undo. No package added |
| 1.53 | 2026-12-03 | `history/ARCH-055-2026-12-03.md` (v1.52, as it was before this change) | WI-048 (WI-048 closed); ADR-001, ADR-002, ADR-003, ADR-007, ADR-009; owner decisions 2026-12-02 (top artists and track count on S-62) and 2026-12-03 (S-21 smart playlist sort label, option A); recommended options taken | Listening stats aggregation (`history/domain/listening_stats.dart`), `LibraryListings.listenedPlays`, `listeningStatsProvider`; You's week reads it (one source); S-62 Listening stats (Studio) at `stats` with day-column and ranked-bar charts in the data tone; S-21's sort row names a smart playlist's rule sort. No package added |
| 1.54 | 2026-12-03 | `history/ARCH-056-2026-12-03.md` (v1.53, as it was before this change) | WI-049 (WI-049 closed); ADR-001, ADR-002, ADR-003, ADR-007, ADR-009; owner decision 2026-12-03 (remove `listeningPerDay`); recommended options taken | S-38 Lyric share card (Studio) at `…/lyrics/share` replaces its placeholder: line picking in Studio's Lyrics tab (`lyricsSelectionProvider`), card in four styles from the song's accent and three formats, rendered through a `RepaintBoundary` at 3× and handed to the system share sheet (share_plus, already pinned in WI-038); `LibraryListings.listeningPerDay` and `listeningPerDayProvider` removed. No package added |
| 1.55 | 2026-12-03 | `history/ARCH-057-2026-12-03.md` (v1.54, as it was before this change) | WI-050 (WI-050 closed); ADR-006, ADR-009; owner guidance 2026-12-03 (Android only, package choice, media-button intents, approval for `android/app/src/main/**`); recommended options taken (start-up wiring in `app_startup.dart`, widget copy in Android resources, buttons through the app's receiver) | Home-screen widgets: `features/widgets/` (snapshot, bridge, thumbnails, providers; started by `appReady`), Android `widgets/` Kotlin (providers, views, action receiver), layouts, widget infos, drawables, `strings.xml`, manifest receivers; package `home_widget` 0.10.0 |
| 1.56 | 2026-12-03 | `history/ARCH-058-2026-12-03.md` (v1.55, as it was before this change) | WI-052 (WI-052 closed); ADR-001, ADR-005, ADR-009; owner instruction 2026-12-03 (no questions: recommended options taken) | `integration_test` and `flutter_driver` dev dependencies; `integration_test/` (synthetic 10 000-track library, AC3 flows, profiling) and `test_driver/`; library queries grouped per album / artist; scanner reads stored keys only and skips an unchanged rebuild (`#collections-pending`); `needsRead` by date after a MediaStore version change; Kotlin per-file pass on 4 threads; error states: `PlaybackNoticeSlot` above the dock, Library banners (access lost / refused, artwork not saved), `ArtworkCache` no longer throws on a full disk; `OffbeatNoticeBar` in the music kit |
| 1.57 | 2026-12-03 | `history/ARCH-059-2026-12-03.md` (v1.56, as it was before this change) | WI-053 (WI-053 closed); ADR-001, ADR-009; owner answer 2026-12-03 (FEAT-002 Q3: `com.invospec.offbeatmusic`, Offbeat); owner instruction: no questions, recommended options taken | Identity: application id / namespace `com.invospec.offbeatmusic`, label Offbeat, Kotlin sources moved to `kotlin/com/invospec/offbeatmusic/` (widget actions and `OffbeatWidgetProviders` names follow); launcher icon from the S-01 mark (adaptive with themed layer, legacy PNGs, 512 px Play icon) and `assets/branding/`; release signing from an optional `android/key.properties`; README rewritten. Native splash hold tried and removed (BUG-016) |
| 1.58 | 2026-12-03 | `history/ARCH-060-2026-12-03.md` (v1.57, as it was before this change) | WI-056 (WI-056 closed); ADR-007; owner decision 2026-12-03 (remove if unused) | Dependency `cupertino_icons` 1.0.9 removed from `pubspec.yaml` (no `CupertinoIcons` use in `lib/` or `test/`); its 848-byte font no longer ships in the bundle. No code change |
| 1.59 | 2026-12-03 | `history/ARCH-061-2026-12-03.md` (v1.58, as it was before this change) | WI-057 (WI-057 closed); ADR-004, ADR-005, ADR-010, ADR-015 (new, owner 2026-12-03: "Artists by name"); owner instruction 2026-12-02 (recommended options: Kotlin JVM tests) | WAV tags read by the scan: Kotlin `WavTags.kt`, `Id3v2.kt` (ID3v2 walker moved out of `ReplayGainTags`), `TagBytes.kt`; `readFiles` takes `wav` ids and answers `wav`; Dart `isWavFile`, `applyWavTags`; `MediaSource.wav` (`wav:<n>`) and `groupWavArtists` (`data/source/wav_artists.dart`) called by `LibraryScanner`; schema v7 (no schema change; WAV tracks marked for one re-read); `junit:junit:4.13.2` test dependency and JVM tests in `android/app/src/test/` |
| 1.60 | 2026-12-03 | `history/ARCH-062-2026-12-03.md` (v1.59, as it was before this change) | WI-058 (WI-058 closed); ADR-011, ADR-006, ADR-008, ADR-009; owner instruction 2026-12-02 (recommended options: effects sync started by `equalizerSyncProvider`, summaries unchanged) | Audio effects: Kotlin `EffectsPlugin` (channel `offbeat/effects`) registered in `MainActivity`; `SoundEffect`, `DeviceEffects`, `SystemMono`; `ChannelDeviceEffects` per player, `CrossfadeEngine.effects`, `OffbeatAudioHandler(effects:)`; `EffectSettings` per route (`settings.effectsByRoute`, `effectSettingProvider`); `effects_providers.dart`; S-50 Bass boost / Wider stereo switches, S-51 Mono audio row (system state, opens Accessibility). |
| 1.61 | 2026-12-03 | `history/ARCH-063-2026-12-03.md` (v1.60, as it was before this change) | WI-059 (WI-059 closed); ADR-011; owner answer 2026-12-03 (AC2 relaxed to < 15 s, recommended option) | Visualizer data: Kotlin `Spectrum.kt` (FFT, 24 bands, file v1) and `WaveformPlugin` methods `spectrum` / `cancelSpectrum` on a second worker (decode loops shared with `levels`; MP3 frames packed per buffer); Dart `domain/spectrum.dart`, `ChannelSpectrumSource`, `SpectrumCache` (`<app support>/spectra/`), `SpectrumScheduler`, `spectrum_providers.dart`; Storage size and Clear cache include spectra; JVM tests `player/SpectrumTest.kt` |
| 1.62 | 2026-12-03 | `history/ARCH-064-2026-12-03.md` (v1.61, as it was before this change) | WI-060 (WI-060 closed); ADR-011, ADR-008; recommended options taken (bars in the accent as WI-060's scope and the artboard say, opacity by level, the play button's paused corners 19 px) | S-39 Visualizer in `features/player/presentation` (page, view, bars, motion, feed); `ShellScreens.visualizer` below each tab and below Now Playing (route totals 36 per Studio tab, 51 + 185); the Studio tab's Visualizer tile and Now Playing's fifth tool; four strings. No package added |
| 1.63 | 2026-12-04 | `history/ARCH-065-2026-12-04.md` (v1.62, as it was before this change) | WI-062 (WI-062 closed); ADR-013, ADR-008; owner approvals 2026-12-04 (`android/app/build.gradle.kts`, `android/app/src/test/**`); owner instruction 2026-12-04 (recommended options taken) | Casting: `flutter_chrome_cast` 2.0.0; Kotlin `CastOptionsProvider`, `CastFileServer`, `CastFormats`, `CastServerPlugin`; Dart cast service, file-server channel, remote player, `CastEngine` behind `PlaybackEngine`, `CastHandover`, handler `castTo` / `endCast`; INTERNET, network state, Wi-Fi state and ACCESS_LOCAL_NETWORK permissions |
| 1.64 | 2026-12-04 | `history/ARCH-066-2026-12-04.md` (v1.63, as it was before this change) | WI-063 (WI-063 closed); ADR-013, ADR-008; owner decisions 2026-12-04 (Nearby devices asked before connecting; the slider sets the Cast device's volume; approval for the cast service in `lib/features/player/**`); recommended option taken (owner rule): the mini-player in `lib/app/shells/` | Cast UI: `CastService` gains the receiver's volume; `CastHandover.connect` (server first, then the session) and typed `CastProblem`s; providers `castTarget`, `castVolume`, `castAvailable`, `CastProblems`; S-37 Cast rows, notice line and the receiver's volume (`cast_picker_controller.dart`); `nowPlayingCastTarget` on Now Playing's chip, the Studio tab, Car mode; `DockTrack.castingTo` on the Studio mini-player. No new package, no Kotlin change |
| 1.65 | 2026-12-04 | `history/ARCH-067-2026-12-04.md` (v1.64, as it was before this change) | BUG-017 (BUG-017 closed); owner instruction 2026-12-04 (recommended option taken: Search, History and Listening stats call sites changed with the rest) | Album covers: `albumArtworkFilesProvider` → `albumArtworkImagesProvider` giving `AlbumArtworkImage` (FileImage + per-album artwork version in ==), `AlbumArtworkVersions` raised by `scan_providers` from `ScanResult.artworkChanged`, which also clears the accent engine's cache; 16 screens use the image directly. Option A (evict) alone could not work: the cached key is a private `ResizeImageKey` and an on-screen `Image` with an equal provider never resolves again |
