# WI-044 — Output device and car mode

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-043 |
| Prompt | `../prompts/WI-044.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

The output sheet shows where sound is playing and opens the system picker; car mode gives very large controls for driving.

## 2. Scope

**In scope**
- Output: current route name and type (phone speaker, wired, Bluetooth name), volume slider, "Choose another device" → iOS route picker (platform view) / Android output switcher
- Car mode: very large transport, title, next up; keeps the screen on; exit control
- Hidden per ADR-008: cast targets

**Out of scope**
- Anything not listed above

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| ios/Runner/** (route picker platform view), android/app/src/main/kotlin/** (output switcher intent) | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-044/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Widget tests; manual check with Bluetooth or wired headphones recorded. (Widget tests: Output and Car mode. Headphones: not possible on the emulator; the check is in BACKLOG "Open device checks", WI-052.)
- [x] AC2 — Screenshots of both artboards compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-044: Output device and car mode`

---

## 6. Before (filled when starting)

Checked 2026-12-02: no other WI In Progress (BACKLOG: "None. Last closed: WI-043"); dependency WI-043 Done; ADR-001, -002, -003, -006, -007, -008 Accepted (ADR-009: Android only).

Files that will change and what they do now:
- `lib/app/routes/shell_routes.dart`: S-37 `output` (Studio, above the shell, below Now Playing and each tab) and S-40 `car-mode` build `RoutePlaceholderPage`.
- `lib/features/player/presentation/**`: no Output or Car mode screen. Now Playing's output chip and Output tool (WI-036), the Studio tab's Output and Car mode tiles (WI-040) and the Equalizer's "Saved for …" (WI-041) already push `…/output` / `…/car-mode`.
- `lib/features/player/{domain,data}/`: `AudioOutput` / `AudioOutputKind` / `choose` / `routeId` and `audioOutputsSourceProvider` / `currentAudioOutputProvider` (audio_session's devices, WI-036 / WI-041); nothing reads or sets the phone's media volume; no output switcher.
- `android/app/src/main/kotlin/**`: `MainActivity` adds `MusicLibraryPlugin`, `SourceCheckPlugin`, `WaveformPlugin`; no output plugin.
- `lib/l10n/app_en.arb`: output words for Now Playing (`nowPlayingOutput…`) and the Studio tab; none for S-37 / S-40.
- `test/features/player/**`, `test/app/routes/route_table_test.dart` (outside the list; expects placeholders at `/output` and `/car-mode`).

State before any change: `flutter analyze` No issues found; `flutter test` (emulator not running Flutter tests; run started before the first edit) 2609 passed, 0 failed — 2607 as WI-043 closed, plus the two WI-043 follow-up tests written at the start of this session, which the run picked up.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Started (session 1 of 3: Output sheet). Status In Progress in this file and BACKLOG. |
| 2026-12-02 | WI-043 follow-up (output and audio focus during a fade): `offbeat_audio_handler_crossfade_test.dart` +2 with fake players: a call (transient loss, `InterruptionKind.pause`) pauses both players, they stay paused 10 s, and the fade goes on after the call; headphones unplugged / Bluetooth gone (becoming noisy) pauses both and they stay paused. Both pass (the handler's interruption path calls `CrossfadeEngine.pause`, which holds the fade on both players): no BUG logged. |
| 2026-12-02 | `B-S37-OutputDevice` built (spec from the built `.dc.html`): sheet "Play on" + Close (`title`, 20 px x), one 60 px row per connected output (44 px `surface-3` circle, 22 px icon; name `body-l`; kind `label` 400 `text-2`; 22 px check on the one in use), volume line (`volume-1`, slider, `volume-2`, 22 px `text-2`), bottom 30. Decisions (owner instruction 2026-12-02: recommended options taken, alternatives in brackets): **(1) Rows** = the outputs Android lists (audio_session devices, WI-036): the phone's speaker first, each other output once, the one Android plays on (`AudioOutput.choose`) checked; not tappable in session 1 — Android lets no app route its music to another output, the system output switcher does (session 2) [a list of the current output only; rows that pretend to switch]. **(2) Second line** = the kind ("Speaker", "Wired", "Bluetooth", "USB", "Connected"): Android reports no battery level for "Connected, battery 82%". **(3) Accent:** the row in use is marked by its check and a `text-1` icon, not the artboard's accent tint (§2.2 does not list it); the volume's filled part is the accent, drawn as the seek bar and S-51's slider (WI-043 precedent), in the current track's accent (`UpNextAccent`, as Up Next). **(4) Volume** = the phone's media volume (`STREAM_MUSIC`), not the player's (which carries normalise, ducking, the sleep fade): new Kotlin `OutputPlugin` (`android/.../player/OutputPlugin.kt`, in the list) + `ChannelOutputVolume` + providers; set live while dragging (heard as it moves), no system panel; the phone's buttons move the slider (content observer). No package added [volume_controller-type package: not named in an ADR]. The slider is a feature part (`OutputVolumeSlider`), not a `lib/design` component: `OffbeatSliderRow` commits once per gesture and draws a label row; nothing in `lib/design/` changed. **(5)** `outputVolumeProvider` is not retried (a failing plugin keeps failing; Riverpod's retry timer also left a timer pending in widget tests without the plugin); `watch` asks the method channel first so a missing plugin ends the stream instead of `FlutterError.reportError` from the event channel. **(6)** `test/app/routes/route_table_test.dart` (outside the list) expects `OutputSheet` at `/output`, as WI-040 / WI-041 did for their screens. A `build_runner` run also regenerated `playback_settings_providers.g.dart` (a doc comment WI-043 changed); restored, not part of this WI. |
| 2026-12-02 | Tests (session 1): `test/features/player/data/channel_output_volume_test.dart` (5: values, protocol, change once, set, missing plugin), `presentation/shared/output_controller_test.dart` (5: rows, order, duplicates, two Bluetooth devices, words and icons), `presentation/studio/studio_output_test.dart` (9: opened from Now Playing's chip, no cast rows, semantics; outputs live; tap / drag live / screen-reader steps / phone buttons; Close; disabled until known; 360 × 640 and 430 × 932 × text 1.0 and 2.0 with four long-named outputs, 48 px targets), `presentation/output_screenshots_test.dart` (B-S37 capture); fakes `FakeOutputVolume` in `now_playing_support.dart` and the `NowPlayingApp` harness. |
| 2026-12-02 | Screenshots: `screenshots/WI-044/B-S37-OutputDevice.png` (test render over Studio Now Playing, Studio Buds in use, 9 / 15) and `B-S37-OutputDevice-emulator.png` (Pixel_8 API 37, Studio tab → Output: "This phone · Speaker" checked, the real volume). Compared with the artboard: header, rows, circle and icon sizes, volume line and sheet shape match. Differences: no "Living room" / "Kitchen display" cast rows (intentional, ADR-008); the row in use not tinted in the accent (intentional, §2.2); "Bluetooth" in place of "Connected, battery 82%" (intentional, Android gives no battery level); the slider target 48 tall (intentional, standing rule); the volume line 12 below the rows instead of 14 so the 48 px target keeps the track where the 44 px one has it (intentional). Emulator check: tapping the slider's right end set `STREAM_MUSIC` to 15/15 (`dumpsys audio` streamVolume:15); five volume-down key presses took it to 10 and the slider followed; no Flutter errors in logcat. The emulator app's stored prefs (Simple, light) were backed up, set to Studio / dark for the check, and restored. Manual check with Bluetooth / wired headphones (AC1): not possible on the emulator (WI-041 note); left for a phone (session 3 / WI-052). |
| 2026-12-02 | Docs: `lib/features/player/README.md` gains the Output section. ARCHITECTURE.md (snapshot first) and CHANGELOG are updated when the WI closes (session 3). |
| 2026-12-02 | Verification (session 1, emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2629 passed, 0 failed. |
| 2026-12-02 | Session 1/3 done: Output sheet (B-S37) built — connected outputs with the one in use checked, live; the phone's media volume slider via the new Kotlin `OutputPlugin`; cast hidden (ADR-008); WI-043 follow-up checked (transient focus loss and becoming noisy pause both players during a fade; no BUG); screenshots compared; Bluetooth / wired manual check left for a phone; next: session 2 — System output switcher |
| 2026-12-02 | Session 2 started (System output switcher). Checked: WI-044 In Progress, log says "Session 1/3 done". |
| 2026-12-02 | "Choose another device" → Android's output switcher. Kotlin: `OutputPlugin` (session 1's plugin, already added in `MainActivity.kt`; now also `ActivityAware`) gains `showSwitcher`, which opens the supported way for the running version (owner guidance 2026-12-02, order as androidx.mediarouter's `SystemOutputSwitcherDialogController`): `MediaRouter2.getInstance(context).showSystemOutputSwitcher()` on API 34+; System UI's `com.android.systemui.action.LAUNCH_MEDIA_OUTPUT_DIALOG` broadcast (extra `package_name`) on 31+, sent only when a system app has the receiver; Settings' `com.android.settings.panel.action.MEDIA_OUTPUT` panel for this package on 30; `Settings.ACTION_BLUETOOTH_SETTINGS` last on every version; answers the path (or error `unavailable`) and logs it under tag `OffbeatOutput`. `MainActivity.kt`: comment only. Dart: `domain/output_switcher.dart` (`OutputSwitcher`, `OutputSwitcherPath`), `data/channel_output_switcher.dart`, `outputSwitcherProvider`, `OutputActions.chooseAnotherDevice` (a failure is swallowed: the sheet stays). Decisions (recommended options taken, owner instruction 2026-12-02): **(7)** The artboard has no "Choose another device"; it is a row under the outputs, above the volume, drawn as an output row (44 px `surface-3` circle with a 22 px `plus` in `text-2`, `body-l` `text-1` label, no second line, pressed `surface-2`, 60 tall), a button to screen readers [making the output rows themselves open the switcher; a text button]. **(8)** The sheet stays open under the switcher; its rows follow the output chosen there (audio_session's device stream). New string `outputChooseAnother`. Tests: `test/features/player/data/channel_output_switcher_test.dart` (3: paths, protocol, unavailable / missing plugin), `output_controller_test.dart` +2 (answers the path; null on failure), `studio_output_test.dart` +2 (row placement, 48 px, semantics, one `show` per tap, sheet stays; no switcher: no error) and the four layout cases now check the row; `FakeOutputSwitcher` in `now_playing_support.dart` and the `NowPlayingApp` harness. `screenshots/WI-044/B-S37-OutputDevice.png` re-rendered (now with the row); `B-S37-OutputDevice-emulator.png` re-taken on Pixel_8 API 37 (Studio light: "This phone" checked, "Choose another device", volume 47 %). `build_runner` again regenerated `playback_settings_providers.g.dart` (WI-043 doc comment); restored. |
| 2026-12-02 | Device check of the switcher: **Pixel_8 API 37** → path `mediaRouter` (logcat `output switcher: mediaRouter (API 37)`), System UI's "Media" output dialog over the sheet (`mCurrentFocus` `SystemUIDialog`), `screenshots/WI-044/B-S37-OutputSwitcher-API37.png`. **Offbeat_API_30** → path `settingsPanel` (logcat `output switcher: settingsPanel (API 30)`), Settings' "Media · Switch output" panel (`com.android.settings/.MediaOutputSlice`), `B-S37-OutputSwitcher-API30.png`. Not exercised: the System UI path (API 31–33; no such emulator image here; on API 37 `cmd package query-receivers` finds System UI's receiver, but whether this app can see it under package visibility on 12–13 is unverified: if it cannot, those phones fall to the Settings panel / Bluetooth settings, so the row still opens something) and the Bluetooth-settings fallback (API < 30); both left for a phone (WI-052's list). Emulator state: Pixel_8 prefs backed up, set to Studio, restored (Simple, light); Offbeat_API_30 had no prefs (first run never done): a Studio prefs file was written for the check and deleted after. |
| 2026-12-02 | Verification (session 2, emulators closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2636 passed, 0 failed. Unfinished by design: car mode (session 3); the Bluetooth / wired manual check (AC1) still for a phone. |
| 2026-12-02 | Session 2/3 done: "Choose another device" opens Android's output switcher via `OutputPlugin.showSwitcher` (MediaRouter2 on API 34+, System UI dialog on 31+, Settings panel on 30, Bluetooth settings last); checked on Pixel_8 API 37 (mediaRouter) and Offbeat_API_30 (settingsPanel); tests added; next: session 3 — Car mode and close |
| 2026-12-02 | Session 3 started (Car mode and close). Checked: log says "Session 2/3 done". |
| 2026-12-02 | `B-S40-CarMode` built (spec from the built `.dc.html` / `gen/s_studio.js` `car()`): `presentation/shared/car_mode_page.dart` (`CarModePage(base)` on Now Playing's frame (accent, glow) and its providers / actions; Leave = pop, else `base`) and `presentation/studio/studio_car_mode_view.dart` ("Car mode" `label` `text-2` + 56 px Leave (28 px x) reaching 12 px into the margin; title `display-xl` over the artist `title` 500 `text-2`; 10 px progress, played part in the accent; 96 / 136 / 96 transport (skip: `surface-1` rounded squares, 28 px corners, 40 px filled glyphs; play / pause: `OffbeatPlayPauseButton`, primary fill, 56 px glyph); Like (112 wide) and Up next (next song's title) tiles, 92 tall, 20 px corners, `surface-1`). Keeps the screen on: new Kotlin `ScreenPlugin` (`android/.../player/ScreenPlugin.kt`, channel `offbeat/screen`, `FLAG_KEEP_SCREEN_ON` on the window; registered in `MainActivity.kt`) + `ScreenAwake` port, `ChannelScreenAwake`, `screenAwakeProvider`; on from `initState`, off in `dispose`. Routes: `CarModePage` at `…/car-mode` (`shell_routes.dart`), `ShellScreens.carMode` gains `children: [upNext]` (`route_table.dart`); Up Next over Car mode gets no Sleep timer / Share lines links. Decisions (recommended options taken, owner instruction 2026-12-02): **(9)** "Say a song or artist" not shown: voice search is hidden (ADR-008) [a disabled button]. **(10)** Up next tile opens Up Next over Car mode as a route (owner decision 2026-12-02, asked this session: this adds 5 Studio locations, so the totals in `test/app/routes/redirects_test.dart` (outside the list) went 221 → 226 and 170 → 175 and `route_table_test.dart`'s per-tab count walks only each mode's screens (Car mode's Up Next is Studio only)). **(11)** The progress is not a seek bar (no seeking while driving); read as "1:24 of 3:42" with the seek bar's words. **(12)** The paused play button's corners 44 (Now Playing's 24 on 76, scaled; the artboard shows only "playing"). **(13)** On phones narrower than 344 px of content (360 px phones) the three transport buttons shrink together (89 / 127 / 89 at 360), never under 48. **(14)** Nothing queued: "Nothing playing" (Now Playing's words) and Leave. No package added. New strings `carModeTitle`, `carModeLeave`, `carModeUpNextLabel`. `build_runner` again regenerated `playback_settings_providers.g.dart`; restored. |
| 2026-12-02 | Tests (session 3): `test/features/player/data/channel_screen_awake_test.dart` (2), `presentation/studio/studio_car_mode_test.dart` (9: opened from the Studio tab, copy / sizes / semantics, no voice search; screen kept on and released on Leave; play, pause, next, previous, Like toggles; Up next opens Up Next over Car mode and closes back; nothing queued; 360 × 640 and 430 × 932 × text 1.0 and 2.0 with long names, 48 px targets, transport inside the margins), `output_screenshots_test.dart` + B-S40 capture; `FakeScreenAwake` in `now_playing_support.dart` and the `NowPlayingApp` harness. `test/app/routes/route_table_test.dart`: `CarModePage` at `/car-mode`, `UpNextSheet` at `/car-mode/up-next` (standing approval), counts as in (10). |
| 2026-12-02 | Screenshots: `screenshots/WI-044/B-S40-CarMode.png` (test render, dark, "Salt in the Wiring" at 1:24 of 3:42, playing, "Night Bus to Nowhere" next) compared with the artboard (`previews/studio-4-playback.png`): header, title / artist sizes, progress, transport sizes and shapes, tiles match. Differences: no "Say a song or artist" (intentional, ADR-008); with the voice button gone the transport and tiles sit lower (the space above them grows). `B-S40-CarMode-emulator.png` (Pixel_8 API 37, Studio light, "Scan Song 0011" paused: Ink play square with Bone glyph). Emulator check: `dumpsys window` shows `fl=KEEP_SCREEN_ON` on the app's window in Car mode and none after Leave; Next / Previous moved the media session's active item 2 → 3 → 2; no Flutter errors in logcat. Emulator prefs: this boot came up as Studio / light (the snapshot's state, as memory notes); it ran with `-no-snapshot-save`, so nothing stays. |
| 2026-12-02 | Docs: ARCHITECTURE.md snapshot `history/ARCH-051-2026-12-02.md`, then v1.49 (player files, the two Kotlin plugins, routes, the Now Playing gap line); CHANGELOG entry; `lib/features/player/README.md` gains the Car mode section; BACKLOG "Open device checks" → WI-052 gains "Output with headphones" and "Output switcher on Android 12–13 and below 11". |
| 2026-12-02 | Verification (session 3, emulators closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found (after one `prefer_const_declarations` fix in the new test); `flutter test` 2648 passed, 0 failed. |
| 2026-12-02 | Closed: Done. |

## 8. After (filled when closing)

Closed 2026-12-02 (three sessions).

**Files created**
- `android/app/src/main/kotlin/com/example/offbeat_music/player/OutputPlugin.kt`, `.../player/ScreenPlugin.kt`
- `lib/features/player/domain/output_volume.dart`, `output_switcher.dart`, `screen_awake.dart`
- `lib/features/player/data/channel_output_volume.dart`, `channel_output_switcher.dart`, `channel_screen_awake.dart`, `output_volume_providers.dart` (+ `.g.dart`), `screen_awake_providers.dart` (+ `.g.dart`)
- `lib/features/player/presentation/shared/output_controller.dart` (+ `.g.dart`), `output_sheet.dart`, `car_mode_page.dart`; `presentation/studio/studio_output_view.dart`, `studio_car_mode_view.dart`
- `test/features/player/data/channel_output_volume_test.dart`, `channel_output_switcher_test.dart`, `channel_screen_awake_test.dart`; `test/features/player/presentation/shared/output_controller_test.dart`, `studio/studio_output_test.dart`, `studio/studio_car_mode_test.dart`, `output_screenshots_test.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-044/` (B-S37 render and emulator, switcher on API 37 and API 30, B-S40 render and emulator); `docs/architecture/history/ARCH-051-2026-12-02.md`

**Files modified**
- `android/.../MainActivity.kt` (adds `OutputPlugin`, `ScreenPlugin`)
- `lib/app/routes/shell_routes.dart` (Output sheet, Car mode page, Up Next over Car mode), `lib/app/routes/route_table.dart` (Car mode's child Up Next)
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): 15 strings
- `lib/features/player/README.md`
- `test/features/player/presentation/now_playing_support.dart`, `now_playing_app.dart` (fakes), `test/features/player/data/offbeat_audio_handler_crossfade_test.dart` (WI-043 follow-up, +2)
- `test/app/routes/route_table_test.dart` (standing approval), `test/app/routes/redirects_test.dart` (owner decision 2026-12-02)
- `docs/architecture/ARCHITECTURE.md` (v1.49), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md`, this file

**Files deleted:** none. No package added.

**Summary:** S-37 Output (Studio sheet): the connected outputs with the one in use checked, live; the phone's media volume slider; "Choose another device" opens Android's output switcher in the supported way per version (MediaRouter2 on 14+, System UI dialog on 12–13, Settings panel on 11, Bluetooth settings otherwise); no cast (ADR-008). S-40 Car mode (Studio page): very large title and transport, progress, Like, Up next; the screen kept on while open; no voice search (ADR-008).

**Verification:** `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2648 passed, 0 failed (2609 before the WI).

**Acceptance criteria evidence**
- AC1: Android: widget tests (Output: `studio_output_test.dart` 11, `output_controller_test.dart` 7, channel tests; Car mode: `studio_car_mode_test.dart` 9, channel test). Manual check with headphones: not possible on the emulator (no headset can be connected, WI-041 note); in BACKLOG "Open device checks" for WI-052 ("Output with headphones"). Emulator device checks recorded instead: volume (session 1), output switcher on API 37 (`mediaRouter`) and API 30 (`settingsPanel`) (session 2), Car mode keeps the screen on and drives the player (session 3). iOS: N/A (ADR-009).
- AC2: `B-S37-OutputDevice.png` and `B-S40-CarMode.png` compared with the artboards (§7 lists every difference, each intentional), plus emulator captures. iOS: N/A (ADR-009).

