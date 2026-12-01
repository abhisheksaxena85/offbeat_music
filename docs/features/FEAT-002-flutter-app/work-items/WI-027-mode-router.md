# WI-027 — Mode-aware router and mode switching

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | D |
| Status | Done |
| Depends on | WI-026 |
| Prompt | `../prompts/WI-027.prompt.md` |
| Related ADR | ADR-003 |
| Created | 2026-11-30 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

## 1. Objective

The router builds the Simple or the Studio shell from the stored mode, first run redirects work, every detail route exists under both shells, and switching mode moves the person to the same screen in the other shell without touching playback.

## 2. Scope

**In scope**
- Redirect rules from ADR-003
- Two `StatefulShellRoute.indexedStack` placeholders (tabs: Simple = Home, Search, Library; Studio = Home, Search, Library, Studio, You)
- Route table for every screen in `screen-inventory.md` (placeholder pages until each screen WI)
- Mode switch service: set mode → navigate to the equivalent location; Settings stays Settings
- Deep links: `offbeat://now-playing` (used by the notification and widgets)

**Out of scope**
- Dock and mini-player (WI-028, WI-029)
- The Settings screen (WI-039)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/app/router.dart, lib/app/routes.dart, lib/app/routes/**, lib/app/shells/** | New / Modify |
| lib/app/placeholder_pages.dart | Modify |
| android/app/src/main/AndroidManifest.xml | Modify (one `offbeat` scheme intent filter for `offbeat://now-playing`) |
| test/app/** | New / Modify (incl. the existing `router_smoke_test.dart`, `first_run/`, `startup/`) |

Paths corrected 2026-12-01 (owner decision, session 1 instructions): the repo already had `lib/app/routes.dart` (`AppRoutes`), `lib/app/placeholder_pages.dart`, `lib/app/shells/simple/` and `lib/app/shells/studio/` (WI-013 skeleton, used by WI-026) and tests in `test/app/`. Earlier value: "lib/app/router.dart, lib/app/routes/**, lib/app/shell/** — New / Modify; test/app/** — New". `routes.dart` is kept as an export of `lib/app/routes/app_routes.dart` (the split chosen in session 1). The manifest line: owner approval 2026-12-01. The same `lib/app/shell/` → `lib/app/shells/` fix was made in WI-028 and WI-029 (owner approval for that one fix).
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — Tests: first run incomplete → any location redirects to `/start`; mode simple + `/x/...` → `/s/...` (and reverse) for every route that exists in both.
- [x] AC2 — Test: start playback (fake handler), switch mode, assert the handler received no stop/pause and the queue is unchanged.
- [x] AC3 — Switching from Settings lands on Settings in the other shell (test).
- [x] AC4 — Studio-only routes (e.g. Equalizer) opened in Simple redirect to Simple Home (or to Settings for settings pages), per a table written in the WI.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: routing (v1.18–v1.20, `ARCH-020` to `ARCH-022`)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-027: Mode-aware router and mode switching`

---

## 6. Before (filled when starting)

Started 2026-12-01. No other WI was `In Progress`; dependency WI-026 is `Done`; ADR-003 is `Accepted`. Android only (ADR-009): iOS steps skipped, iOS criteria "N/A (ADR-009)".

**Files that will change and what they do now**

| File | Now |
|---|---|
| `lib/app/router.dart` | `routerProvider` → `GoRouter`: `/start` (Launch), `/start/welcome`, `/start/mode`, `/start/access`, flat `/s/home` and `/x/home` → `modeHome(mode)` placeholders, `/debug/gallery` in debug builds; no shells, no redirects, no deep links |
| `lib/app/routes.dart` | `AppRoutes`: the four `/start` locations, `simpleHome`, `studioHome` |
| `lib/app/routes/` | Does not exist |
| `lib/app/shells/simple/`, `lib/app/shells/studio/` | README only (WI-013) |
| `lib/app/placeholder_pages.dart` | `RoutePlaceholderPage` (shows its location), `RouteErrorPage` |
| `android/app/src/main/AndroidManifest.xml` | `MainActivity` has only the MAIN / LAUNCHER intent filter |
| `test/app/` | `router_smoke_test.dart` (Launch → Welcome, the two Home placeholders, error page), `first_run/`, `startup/` |

**Checks at start** (emulator closed): `flutter analyze` → No issues found (17.1 s); `flutter test` → 1291 passed, 0 failed (1 min 0 s). Git tree clean at `a2f4f4b`.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Session 1/3 started (route table and shells). Owner decisions 2026-12-01: the paths above; one `offbeat` intent filter in `AndroidManifest.xml`; first run stays as WI-026 built it (`/start` decides Welcome or the chosen Home; `/start/...` outside both shells). |
| 2026-12-01 | **Route table** (`lib/app/routes/`, §9): `route_table.dart` (`ShellTab`, `ShellScreen`, `ShellScreens`), `shell_routes.dart` (`shellRoute(mode)`: one `StatefulShellRoute.indexedStack` per mode, a branch per tab, every screen of the mode below every tab), `app_routes.dart` (`AppRoutes` moved here from `routes.dart`, which now re-exports it; `shell`, `tab`, `home`, `nowPlaying`). Simple: 3 tabs × (tab + 16 screens) = 51 locations; Studio: 5 × (tab + 33) = 170. Screens above the shell (Now Playing and what it opens, the sheets, car mode) are on the root navigator. `SimpleShell` / `StudioShell` placeholders (`lib/app/shells/*/`) show the current tab's navigator only. `RoutePlaceholderPage` also shows the screen's inventory ID and name. |
| 2026-12-01 | **Deep link** `offbeat://now-playing` (`deep_links.dart`, top-level redirect; manifest: VIEW + DEFAULT, scheme `offbeat`, host `now-playing`, not BROWSABLE). go_router keeps scheme and host (path normalised to `/`), so the redirect recognises it: ready and first run finished → `AppRoutes.nowPlaying(stored mode)` (`/s/home/now-playing`, `/x/home/now-playing`); not ready (cold start) → `/start`, remembered and followed when Launch goes to the Home (dropped if Launch goes to Welcome); first run not finished → `/start`. |
| 2026-12-01 | **Tests** `test/app/routes/`: `route_table_test.dart` (6: every one of the 221 locations resolves to its placeholder inside its shell, on the root navigator exactly when above the shell; counts per tab; same path below the same tab in both shells; the table covers all 46 inventory entries (§9) and the Studio-only set matches the inventory's A column; tabs keep their stacks; parameters filled and encoded), `deep_link_test.dart` (8: recognised URIs; link while running and cold start in both modes, Back → Home; before first run finished; unknown `offbeat://` → error page). The cold-start tests set the platform's initial route to the whole URI, as Flutter's own `FlutterActivity` sends it. |
| 2026-12-01 | **Emulator** (Pixel 8, API 37, debug build over WI-026's install: first run done, Studio). Intent filter registered (`dumpsys package`: scheme `offbeat`, authority `now-playing`). App running + `adb shell am start -d offbeat://now-playing` → `/x/home/now-playing` placeholder ("S-30 Now Playing") ✔; Back → `/x/home` ✔. **Cold start** (`am force-stop`, then the same command) → `/x/home` ✘. **Activity closed with Back, process alive**, then the command → `/x/home` ✘. Cause: `MainActivity` is an `AudioServiceActivity` (WI-024), whose cached engine takes only `intent.data.getPath()` as its initial route (empty for `offbeat://now-playing`: "now-playing" is the host), and Flutter gives a cached engine no initial route from the intent at all when a new activity attaches to it. Fix needs `android/app/src/main/kotlin/.../MainActivity.kt` (outside §3): override `getInitialRoute()` to return the full `offbeat://` URI, and push it as route information when a new activity attaches to an engine that is already running. A path-style link (`offbeat:///now-playing`) would fix only the cold start. **Owner question, open.** |
| 2026-12-01 | **Checks** (emulator closed): `dart format --set-exit-if-changed .` exit 0 (0 of 327 files changed); `flutter analyze` no issues; `flutter test` 1305 passed (1291 before, +14), 0 failed. Unfinished by design: no CHANGELOG entry yet (written when the WI closes, as WI-026 did); ARCHITECTURE.md v1.18 (snapshot `ARCH-020`). Files changed: `lib/app/router.dart`, `lib/app/routes.dart`, new `lib/app/routes/` (4 files + README), new `lib/app/shells/*/…_shell.dart` (+ READMEs), `lib/app/placeholder_pages.dart`, `AndroidManifest.xml`, new `test/app/routes/` (2 files); docs: this WI, WI-028 / WI-029 (path line), BACKLOG, ARCHITECTURE.md. |
| 2026-12-01 | Session 1/3 done: route table for every inventory screen under both shells (two `StatefulShellRoute.indexedStack` placeholders, 221 placeholder routes, all resolving), `offbeat://now-playing` deep link (works while the app runs; cold start / re-attach waits for the owner's answer on `MainActivity.kt`), WI-028 / WI-029 paths corrected; next: session 2 — Redirects |
| 2026-12-01 | Session 2/3 started (Redirects: AC1, AC4). The owner's answer on `MainActivity.kt` for the cold-start deep link is still open; that part is left as it is. |
| 2026-12-01 | **Redirects** (`lib/app/routes/redirects.dart`): `AppRedirects` replaces `DeepLinks` as the router's redirect and keeps it as its first step; order and the AC4 table in §9. `locationInMode(uri, mode)` swaps the shell and keeps tab, screens and query; Studio / You tab → Simple Home; a Studio-only screen → Simple Home, or that tab's Settings for S-51 / S-61 (`ShellScreen.inSimpleSettings`). `ShellScreens.match(segments)` finds the screens a path names. Before start-up is ready the settings are not read (→ `/start`). Decision recorded: a location opened before start-up / first run finished is not kept; Launch decides Welcome or the Home, as WI-026 built it (only the Now Playing link is remembered). Found by a test and fixed: a location that names no screen of its *own* shell (`/s/home/equalizer`) was mapped into Studio; it is now left to the error page. |
| 2026-12-01 | **Tests**: new `test/app/routes/redirects_test.dart` (11) — AC1: all 221 shell locations, an unknown one and `/` → `/start` with first run not finished (ready or not); `/start/...` and `/debug/gallery` stay; settings not read before start-up; in the app, a shell location before first run ends on Welcome with nothing to go back to; a cold start at `/x/library/album/7` shows Launch, then the Home. AC1 mode: each of the 51 Simple locations ↔ its Studio twin both ways, and stays in its own mode; query and encoded parameters kept; six locations that name no screen left alone. AC4: the 22-row table; every one of the 170 Studio locations lands on a registered Simple location, 85 keep their screen (51 shared + Studio / You roots and their 16 shared screens each), 85 fall back to Home or Settings; in the app (`/x/studio/equalizer` → `/s/home`, `/x/you/appearance` → `/s/home/settings` showing S-60, album both ways). New `test/app/routes/support.dart` (`launchApp`, `shellLocations`, `allScreens`), used by the session 1 tests too. Existing tests changed (allowed): `router_smoke_test.dart` (the Homes and the error page now after a finished first run, one Home per mode), `route_table_test.dart` (stores each mode before visiting its shell), `deep_link_test.dart` ("forgets the link" now finishes first run before going Home). |
| 2026-12-01 | **Checks** (emulator closed): `dart format --set-exit-if-changed .` exit 0 (0 of 330 files changed); `flutter analyze` no issues; `flutter test` 1317 passed (1305 after session 1, +12), 0 failed. ARCHITECTURE.md v1.19 (snapshot `ARCH-021`). No emulator run this session: the redirects are pure Dart and covered in the app on fakes. |
| 2026-12-01 | Session 2/3 done: redirects (first run → `/start`, `/s` ↔ `/x` for every shared route, Studio-only routes in Simple per the §9 table: AC1 and AC4 met in tests); the cold-start deep link still waits for the owner's answer on `MainActivity.kt`; next: session 3 — Mode switching (AC2, AC3) and close |
| 2026-12-01 | Session 3/3 started (mode switching, close). The owner's answer on `MainActivity.kt` is still open; logged in BACKLOG "Proposed / parked" so WI-027 can close without it. |
| 2026-12-01 | **Mode switch** (`lib/app/routes/mode_switch.dart`, `modeSwitchProvider`, `@Riverpod keepAlive`; `mode_switch.g.dart` generated, `router.g.dart` regenerated: only its copied doc comment and hash, stale since session 1): `ModeSwitch.switchTo(mode)` stores the mode (`appModeSettingProvider`, so the next launch opens that mode), then goes to `locationInMode(current location, mode)`, or the new Home when the screen has no equivalent (an unknown location). Nothing when the mode is already stored; nothing to move outside a shell. No refresh listener on the mode: changing the setting directly would leave the person in the old shell until the next navigation, so `ModeSwitch` is documented as the only way (S-60, WI-039). Found by a test and fixed: `GoRouter.state` throws on the error page (empty match list); the current location is read from `routerDelegate.currentConfiguration.uri`. |
| 2026-12-01 | **Tests** new `test/app/routes/mode_switch_test.dart` (9). AC3: Simple → Studio → Simple from `/s/home/settings` (S-60 placeholder in the right shell each time, the other shell gone, mode stored in the settings store; Back → that shell's Home); `/x/you/settings` → `/s/home/settings` → `/x/home/settings`; `/x/library/settings` → `/s/library/settings`. AC2 (both directions): fake engine playing item 2 of 3 fictional items; three switches through Settings; then `engine.calls` is empty (no stop, pause, seek or new sources), engine not disposed, still playing, `queue`, `mediaItem` and play order unchanged. Others: search results with query kept; `/x/studio/equalizer` → `/s/home`, `/x/you/appearance` → `/s/home/settings`; switching to the stored mode does nothing; from the error page → the new Home. `support.dart`'s `launchApp` takes a caller's `FakeStartup`. |
| 2026-12-01 | **Checks** (emulator closed): `dart format --set-exit-if-changed .` exit 0 (0 of 333 files changed); `flutter analyze` no issues; `flutter test` 1326 passed (1291 at start, +35), 0 failed. |

## 8. After (filled when closing)

Closed 2026-12-01 after three sessions (route table and shells; redirects; mode switching).

**Files**

| File | Change |
|---|---|
| `lib/app/router.dart` (+ `router.g.dart`, regenerated) | Two shells (`shellRoute(simple / studio)`) instead of the flat Home routes; root navigator key; top-level redirect `AppRedirects` |
| `lib/app/routes.dart` | Now `export 'routes/app_routes.dart';` (imports elsewhere unchanged) |
| `lib/app/routes/` (new: `app_routes.dart`, `route_table.dart`, `shell_routes.dart`, `deep_links.dart`, `redirects.dart`, `mode_switch.dart` + `.g.dart`, `README.md`) | Route locations, the route table, the shell routes, the deep link, the redirects, the mode switch |
| `lib/app/shells/simple/simple_shell.dart`, `lib/app/shells/studio/studio_shell.dart` (new; READMEs updated) | `SimpleShell`, `StudioShell` placeholders |
| `lib/app/placeholder_pages.dart` | `RoutePlaceholderPage.screen` (inventory ID and name) |
| `android/app/src/main/AndroidManifest.xml` | VIEW intent filter for `offbeat://now-playing` (owner approval) |
| `test/app/routes/` (new: `route_table_test.dart`, `deep_link_test.dart`, `redirects_test.dart`, `mode_switch_test.dart`, `support.dart`) | 34 new tests |
| `test/app/router_smoke_test.dart` | Homes and error page after a finished first run, one Home per mode (+1 test) |
| Docs | This WI; WI-028 / WI-029 (one path line each, owner approval); BACKLOG; ARCHITECTURE.md v1.18–v1.20 (snapshots `ARCH-020`, `ARCH-021`, `ARCH-022`); CHANGELOG |

No package added. Nothing deleted.

**Summary.** The router builds the Simple or the Studio shell (`StatefulShellRoute.indexedStack`, placeholders until WI-028 / WI-029) with every inventory screen below every tab (§9: 51 + 170 locations, each resolving to a placeholder). Redirects: first run or start-up not finished → `/start`; a location in the other mode's shell → the same screen in the stored mode's shell; Studio-only screens in Simple → Simple Home or Settings (§9 table). `ModeSwitch` stores the mode and moves the person to the same screen in the other shell without touching playback. `offbeat://now-playing` opens Now Playing in the stored mode's shell while the app runs.

**Acceptance criteria — evidence**

| AC | Result | Evidence |
|---|---|---|
| AC1 | ✔ | `redirects_test.dart`: all 221 shell locations (and unknown ones) → `/start` while first run is not finished, before and after start-up; `/start/...` stays; in the app a shell location ends on Welcome. Each of the 51 Simple locations ↔ its Studio twin in both directions, query and encoded parameters kept |
| AC2 | ✔ | `mode_switch_test.dart` "AC2" (both directions): fake engine `calls` empty after three switches, still playing, queue, current item and play order unchanged |
| AC3 | ✔ | `mode_switch_test.dart` "AC3": Settings → Settings in both directions, from Home, You and Library tabs; mode stored |
| AC4 | ✔ | Table in §9; `redirects_test.dart` "AC4": 22 table rows, all 170 Studio locations land on a registered Simple location (85 keep their screen, 85 fall back), and in the app |
| iOS steps / criteria | N/A (ADR-009) | — |

**Verification** (emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` no issues; `flutter test` 1326 passed, 0 failed (1291 before). On the API 37 emulator (session 1): intent filter registered; link while running → `/x/home/now-playing`, Back → `/x/home`.

**Left open.** `offbeat://now-playing` is lost on a cold start and when a new activity attaches to audio_service's running engine (session 1 log: `AudioServiceActivity` passes only the URI's path; Flutter gives a cached engine no intent route). The fix needs `MainActivity.kt`, outside this WI; the owner has not decided yet, so it is in BACKLOG "Proposed / parked" (WI-027 follow-up or WI-050). The Dart side already handles a cold-start link (tested with the full URI as the initial route).

## 9. Route table (session 1, 2026-12-01)

Prefix `/s` = Simple, `/x` = Studio. Tabs: Simple `home`, `search`, `library`; Studio adds `studio`, `you`. Every screen below is registered below **every** tab of each shell that has it (e.g. `/s/library/album/:albumId`, `/x/you/settings`), so a tab keeps its own stack and the same screen has the same path in both shells. "Above" = on the root navigator, covering the shell (and the dock); its children too.

| ID | Screen | Path below a tab | Simple | Studio | Above |
|---|---|---|---|---|---|
| S-10 | Home | (tab) `home` | ● | ● | |
| S-11 | Search: browse | (tab) `search` | ● | ● | |
| S-13 | Library | (tab) `library` | ● | ● | |
| S-14 | Studio | (tab) `studio` | — | ● | |
| S-15 | You | (tab) `you` | — | ● | |
| S-12 | Search: results | `results` (query `?q=` for the screen WI) | ● | ● | |
| S-20 | Album | `album/:albumId` | ● | ● | |
| S-22 | Artist | `artist/:artistId` | ● | ● | |
| S-21 | Playlist (also Liked songs) | `playlist/:playlistId` | ● | ● | |
| S-63 | Edit playlist | `playlist/:playlistId/edit` | ● | ● | |
| S-52 | Smart playlist (rules of one) | `playlist/:playlistId/rules` | — | ● | |
| S-63 | New playlist | `new-playlist` | ● | ● | |
| S-52 | New smart playlist | `new-smart-playlist` | — | ● | |
| S-23 | Genre | `genre/:genre` | — | ● | |
| S-24 | Folders | `folders` (query `?path=` for the screen WI) | — | ● | |
| S-26 | History | `history` | — | ● | |
| S-50 | Equalizer | `equalizer` | — | ● | |
| S-51 | Playback settings | `playback` | — (inside Settings) | ● | |
| S-60 | Settings | `settings` | ● | ● | |
| S-61 | Appearance | `appearance` | — (inside Settings) | ● | |
| S-62 | Listening stats | `stats` | — | ● | |
| S-30 | Now Playing | `now-playing` | ● | ● | ● |
| S-32 | Up Next | `now-playing/up-next` | ● | ● | ● |
| S-33 | Lyrics | `now-playing/lyrics` | ● | ● | ● |
| S-38 | Lyric share card | `now-playing/lyrics/share` | — | ● | ● |
| S-34 | Track options | `track/:trackId`, also `now-playing/track/:trackId` | ● | ● | ● |
| S-35 | Add to playlist | `…track/:trackId/add-to-playlist` | ● | ● | ● |
| S-54 | Track info | `…track/:trackId/info` | — | ● | ● |
| S-53 | Tag editor | `…track/:trackId/tags` | — | ● | ● |
| S-36 | Sleep timer | `sleep-timer`, also `now-playing/sleep-timer` | ● | ● | ● |
| S-37 | Output device | `output`, also `now-playing/output` | — | ● | ● |
| S-40 | Car mode | `car-mode` | — | ● | ● |

Deep link: `offbeat://now-playing` → `<shell>/home/now-playing` of the stored mode.

**Inventory entries without a route of their own**

| ID | Screen | Why |
|---|---|---|
| S-01, S-02, S-06, S-03 | Launch, Welcome, Choose your mode, Music access | First run: `/start`, `/start/welcome`, `/start/mode`, `/start/access`, outside both shells (WI-026) |
| S-04, S-05 | Pick your taste, Sign in | Deferred: streaming and accounts (requirement §4, ADR-008) |
| S-25, S-74 | Downloads, Offline | Deferred (ADR-008) |
| S-39 | Visualizer | Hidden (ADR-008) |
| S-31 | Dock | Part of each shell (WI-028, WI-029) |
| S-70, S-71 | Lock screen player, Home-screen widget | System surfaces (WI-024, WI-050) |
| S-72, S-73, S-75 | Empty library, No results, Select mode | States inside Library, Search results and lists (WI-033, WI-032, WI-046) |
| S-76 | Light theme sample | The light theme, not a screen (WI-051) |

The sheets (S-34 to S-37, S-63 in Simple) have placeholder routes so the table is complete; how they are presented (modal sheet over the current page) is for WI-035 / WI-038. The redirect table for Studio-only routes opened in Simple (AC4) follows.

### Redirects (session 2, 2026-12-01)

Order (`lib/app/routes/redirects.dart`, `AppRedirects`): (1) the `offbeat://now-playing` deep link; (2) `/start/...` (first run) and `/debug/...` stay; (3) start-up not finished or first run not finished → `/start` (S-01 Launch then decides Welcome or the chosen Home, as WI-026 built it; the original location is not kept); (4) a location in the other mode's shell → `locationInMode`: same tab, same screens, query kept (`/x/library/album/7` ↔ `/s/library/album/7`). A location that names no screen of its own shell is left to the error page.

**AC4: Studio locations opened in Simple**

| Studio location | In Simple |
|---|---|
| A shared screen below a shared tab (`/x/<home·search·library>/…`) | The same path under `/s` |
| `/x/studio`, `/x/you` (tab roots) | `/s/home` |
| A shared screen below Studio or You (`/x/you/settings`, `/x/studio/sleep-timer`, `/x/you/album/7`) | The same screens below Simple Home (`/s/home/settings`, …) |
| A path containing S-51 Playback settings or S-61 Appearance (in Simple "inside Settings") | Settings of that tab (`/x/library/appearance` → `/s/library/settings`; below Studio / You → `/s/home/settings`) |
| A path containing any other Studio-only screen: S-23 Genre, S-24 Folders, S-26 History, S-37 Output device, S-38 Lyric share card, S-40 Car mode, S-50 Equalizer, S-52 Smart playlist (new or rules), S-53 Tag editor, S-54 Track info, S-62 Listening stats, also when it sits below a shared one (`/x/home/now-playing/output`, `/x/library/playlist/7/rules`) | `/s/home` (Simple Home) |

Simple → Studio: every Simple location exists in Studio, so `/s/…` → `/x/…` always keeps the screen.
