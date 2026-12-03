# WI-063 — Cast UI: devices in Output, casting state

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Done |
| Depends on | WI-062 |
| Prompt | `../prompts/WI-063.prompt.md` |
| Related ADR | ADR-013, ADR-008 |
| Created | 2026-12-03 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

## 1. Objective

Studio's Output screen lists Cast devices next to the phone's outputs, and the app shows clearly when and where it is casting.

## 2. Scope

**In scope**
- `B-S37-OutputDevice` cast targets section (hidden by ADR-008 until now): discovered devices with name and type, connect, disconnect, the remote's volume.
- Now Playing's output chip (WI-036) and the mini-player show the Cast device name while casting; Car mode and widgets show the remote state.
- States: searching, no devices (with a hint about Wi-Fi), connecting, connected, lost connection (falls back to the phone, paused).

**Out of scope**
- Group casting, multi-room.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (Output sheet, Now Playing chip, mini-player) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| docs/features/FEAT-004-studio-extras/screenshots/WI-063/ | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-063/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — Screen matches `B-S37-OutputDevice` with cast targets (render with fake devices).
- [x] AC2 — Widget tests for every state; TalkBack labels for devices and states.
- [x] AC3 — Phone + Cast device check listed for the owner (connect, play, skip, disconnect, lost Wi-Fi).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic
- [x] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [x] BACKLOG status = Done

---

## 6. Before (filled when starting)

Checked 2026-12-04: no other WI In Progress (WI-061 Paused by the owner); WI-062 Done (2026-12-04); ADR-013 and ADR-008 Accepted.

- **Output sheet (S-37, WI-044):** `presentation/shared/output_sheet.dart` (`OutputSheet`), `output_controller.dart` (`OutputRow`, `outputRowsOf`, `outputRowsProvider`, `OutputActions`: phone volume, "Choose another device"), `studio/studio_output_view.dart` ("Play on" + Close, one row per phone output with the one in use checked, "Choose another device", the volume slider for the phone's media volume). No cast rows (ADR-008); rows are not tappable.
- **Cast engine (WI-062):** `domain/cast.dart` (`CastDevice`, `CastConnection`, `CastSessionState`, port `CastService`: `start`, `devices`, `session`, `sessionChanges`, `connect`, `disconnect`; no volume), `data/chrome_cast_service.dart`, `data/cast_handover.dart` (`CastHandover`: server start + `castTo` on connected, `endCast` + server stop otherwise; `problems` stream of `Object`, emits `CastServerUnavailable` (`noWifi`, `localNetworkDenied`); no UI listens), `data/cast_providers.dart` (`castSessionProvider`, `castDevicesProvider` (watching it starts the hand-over), `castHandoverProvider`). The Nearby devices permission is asked by `CastServerPlugin.start` (Kotlin) when the server starts, i.e. after the receiver connected.
- **Now Playing's output chip** (`studio_now_playing_view.dart` `StudioNowPlayingChips`) and the Studio tab's Output tile (`studio_hub_page.dart`) name the phone's output only. **Mini-player** (`lib/app/shells/studio/studio_dock.dart`, fed by `lib/app/shells/shared/dock_playback.dart`): title and artist only. **Car mode** (`studio_car_mode_view.dart` `CarModeHeader`): "Car mode" only. Notification, lock screen and the Android widget follow `OffbeatAudioHandler`, which already plays through `CastEngine` while casting (WI-062).
- **Tests:** `test/features/player/presentation/studio/studio_output_test.dart`, `output_screenshots_test.dart` (WI-044, no cast rows); WI-062's cast tests in `test/features/player/data/` with `support/fake_cast_service.dart`, `fake_cast_media_server.dart`.
- **Test status (WI-062 close, 2026-12-04, emulator closed):** 3262 passed, 1 failed = BUG-020 (load-sensitive, passes alone). `flutter analyze` no issues; `dart format` clean.

Owner decisions 2026-12-04 (session prompt): ask Nearby devices before connecting (first tap of a Cast device, one-line reason; refusal keeps the phone playing and shows how to allow it); the Output sheet's volume slider controls the Cast device's volume while casting; approval for the cast service in `lib/features/player/**` for both.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (1 session). |
| 2026-12-04 | Session 1/1: Output sheet devices and close. Owner decisions (session prompt, 2026-12-04): Nearby devices asked before connecting (first tap of a Cast device, one-line reason; refusal keeps the phone playing and shows how to allow it); the Output slider sets the Cast device's volume while casting; approval for the cast service in `lib/features/player/**` for both. **How "before connecting" is built without Kotlin:** `CastHandover.connect(device)` starts the phone's file server first. Its start is where `CastServerPlugin` asks `ACCESS_LOCAL_NETWORK` on Android 17 (WI-062), so the question (and the Wi-Fi check) comes before the device is asked for a session. Refused → `CastAccessRefused`, nothing sent, the phone plays on. The one-line reason shows 300 ms into the tap while the server has not answered (when the permission is granted the start answers at once and no line flashes; Dart cannot ask Android whether it is granted without a Kotlin change). "Open settings" uses the library feature's `MusicSource.openSettings` (the app's settings page). **Cast volume:** `CastService.volume` / `volumeChanges` / `setVolume`; the SDK sends the volume with session events only, so `ChromeCastService` shows the value set until the next event; the slider has 20 steps (5 %). **States:** searching (8 s window), none found (Wi-Fi hint), connecting, connected (checked; phone rows become buttons back to the phone), disconnecting, the Nearby devices reason, refused, no Wi-Fi, couldn't connect, lost connection (a connected session ending without `disconnecting`; the phone has it back, paused, WI-062). The latest problem is kept (keep-alive `CastProblems`) so a loss while the sheet is closed is told when it opens, and forgotten once that sheet closes. Speaker or screen from the model (no capability in the plugin's device): Audio / Home / Mini / Max / speaker / sound → "Wi-Fi speaker", otherwise (Hub, TV, Chromecast, unknown) "Cast" (the artboard's words). Casting named on Now Playing's output chip and the Studio tab's tile (`nowPlayingCastTargetProvider`), Car mode's label "Car mode · On …", the Studio mini-player "Artist · On …". **Recommended option taken (owner rule 2026-12-02/04, files outside §3):** the mini-player lives in `lib/app/shells/studio/studio_dock.dart`, fed by `lib/app/shells/shared/dock_playback.dart` (`DockTrack.castingTo`); options were (A) edit them (taken; the WI's scope names the mini-player) or (B) leave the mini-player out. Also outside `presentation/**` under the owner's approval: `domain/cast.dart`, `data/chrome_cast_service.dart`, `data/cast_handover.dart`, `data/cast_providers.dart` (+ `.g.dart`); `lib/features/player/README.md` (folder changed). Widgets (Android home-screen) are unchanged: they already follow `OffbeatAudioHandler`, which plays through `CastEngine` while casting (WI-062); naming the device there would need Kotlin, not in scope. Picker only watched when `castAvailable` (tests and phones without Play services see no Cast section). `test/**` updated: `fake_cast_service.dart` (volume; `disconnect` goes through `disconnecting` as the app's service does), `cast_handover_test.dart` (the WI-062 no-Wi-Fi test now expects `CastNoWifi`), the WI-044 test comments (no cast rows: Cast not available in tests). Found and fixed in this WI's own code: the sheet's search timer outlived the tree on phones without Cast (now only with Cast); `forget` after the scope was disposed (guarded). |
| 2026-12-04 | Closed. Verification: `dart format --set-exit-if-changed .` 782 files, 0 changed; `flutter analyze` no issues; `flutter test` (emulator closed) **3309 passed, 0 failed**. Screenshots written with `--dart-define=WRITE_SCREENSHOTS=true` to `screenshots/WI-063/` (10). No emulator check: the emulator has no Cast device and the states are covered on fakes; the phone + Cast device checks are in BACKLOG "Open device checks" → WI-063. ARCHITECTURE v1.64 (snapshot `history/ARCH-066-2026-12-04.md`), CHANGELOG, BACKLOG. |

## 8. After (filled when closing)

**Created** — `lib/features/player/presentation/shared/cast_picker_controller.dart` (+ `.g.dart`); tests `test/features/player/presentation/studio/studio_output_cast_test.dart` (15), `test/features/player/presentation/shared/cast_picker_controller_test.dart` (6), `test/features/player/presentation/cast_output_screenshots_test.dart` (10); screenshots `docs/features/FEAT-004-studio-extras/screenshots/WI-063/` (`B-S37-OutputDevice-cast-dark.png`, `-light.png`, `S-37-casting-connected-dark.png`, `S-37-casting-connecting-dark.png`, `S-37-cast-searching-dark.png`, `S-37-cast-none-found-dark.png`, `S-37-cast-asking-dark.png`, `S-37-cast-refused-dark.png`, `S-37-cast-lost-light.png`, `B-S40-CarMode-casting-dark.png`); `docs/architecture/history/ARCH-066-2026-12-04.md`.

**Modified** — `lib/features/player/domain/cast.dart` (receiver volume on `CastService`; `CastProblem` types), `data/chrome_cast_service.dart` (volume), `data/cast_handover.dart` (`connect`, typed problems once per attempt, lost / failed detection), `data/cast_providers.dart` (+ `.g.dart`: `castTarget`, `castVolume`, `castAvailable`, `CastProblems`), `presentation/shared/output_sheet.dart`, `presentation/studio/studio_output_view.dart` (`CastDeviceRow`, `CastNoticeLine`, `OutputRowFrame`, tappable phone rows, slider label), `presentation/shared/now_playing_controller.dart` (+ `.g.dart`: `nowPlayingCastTarget`), `presentation/studio/studio_now_playing_view.dart` (chip), `presentation/shared/studio_hub_page.dart` (Output tile), `presentation/studio/studio_car_mode_view.dart` + `shared/car_mode_page.dart` (label), `lib/app/shells/shared/dock_playback.dart` + `lib/app/shells/studio/studio_dock.dart` (mini-player line; recommended option), `lib/l10n/app_en.arb` + generated localisations (20 strings), `lib/features/player/README.md`; tests `fake_cast_service.dart`, `cast_handover_test.dart` (+10), `chrome_cast_service_test.dart` (+3), `studio_dock_test.dart` (+2), comments in `output_screenshots_test.dart`, `studio_output_test.dart`; ARCHITECTURE v1.64, CHANGELOG, BACKLOG.

**Deleted** — none.

**Evidence per criterion**
- AC1 — `cast_output_screenshots_test.dart` renders S-37 with fake devices. `B-S37-OutputDevice-cast-dark.png` and `-light.png` match the artboard's state: "This phone / Speaker", "Studio Buds / Bluetooth" checked, "Living room / Wi-Fi speaker" (speaker icon), "Kitchen display / Cast" (tv icon), 60 / 44 px rows, the volume at 60 %. "Choose another device" (WI-044, not on the artboard) sits between the rows and the volume. The row in use keeps WI-044's check and `text-1` icon instead of the artboard's accent tint (§2.2). Each state the artboard does not draw has its own PNG.
- AC2 — `studio_output_cast_test.dart`, in the app on fakes: devices and kinds, order and button semantics ("Kitchen display\nCast", hint "Cast to this device"); searching, then none found after 8 s, then a device found; connecting → connected (checked, `selected`, hint "Stop casting"; phone row a button with hint "Play on this phone"; the chip names the device); the slider ("Volume on Kitchen display", 50 %, steps to the device, not the phone); stop by the device or the phone (no loss told); the Nearby devices reason only after 300 ms and connect only after allowed; refused (the phone plays on, "Open settings" opens the settings page); no Wi-Fi; couldn't connect, then a new tap clears it; lost while the sheet is closed (paused on the phone, told on the next open, once); Car mode's label and the Studio tab's tile. The line is a live region in its own semantics node. Layout at 360 × 640 and 430 × 932, text × 1 and × 2, with no overflow and targets ≥ 48. Also `cast_picker_controller_test.dart`, `cast_handover_test.dart` "connect (WI-063)" group, `chrome_cast_service_test.dart` "volume (WI-063)", `studio_dock_test.dart` (mini-player line and its label).
- AC3 — BACKLOG "Open device checks" → WI-063: connect (with the Nearby devices question first), refuse, play / skip / volume, disconnect, lost Wi-Fi.

**Verification** — `dart format --set-exit-if-changed .` 782 files, 0 changed; `flutter analyze` no issues; `flutter test` (emulator closed) 3309 passed, 0 failed.
