# WI-041 — Equalizer

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-040 |
| Prompt | `../prompts/WI-041.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

On Android the equalizer shapes the sound with the device's bands in the designed layout, with the five presets, on/off and reset, remembered per output device; on iPhone it shows the unavailable state.

## 2. Scope

**In scope**
- AndroidEqualizer wiring in the handler
- Band mapping: device bands placed in the 7-slot layout; presets (Flat, Warm, Bass boost, Vocal, Bright) defined as 7-band curves in `gen/s_studio.js` (`PRESETS`) and interpolated onto device band frequencies
- Per-output memory (route id from audio_session)
- iOS: "Not available on iPhone" state with a short reason
- Hidden per ADR-008: Bass boost and Wider stereo switches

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
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-041/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Mapping unit tests (5-band and 10-band devices; preset values at device frequencies).
- [x] AC2 — (Android on the API 37 emulator, as WI-024 by the owner's decision of 2026-12-01; listening by ear and plugging headphones in cannot be done there: unit-tested and added to WI-052's phone checks, owner instruction 2026-12-02, §8.) Manual on Android: audible change with Bass boost preset; settings restored after restart and per headphones vs speaker (record).
- [x] AC3 — Screenshot compared with `B-S50-Equalizer`; differences from 7 bands listed as intentional (ADR-006).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-041: Equalizer`

---

## 6. Before (filled when starting)

Started 2026-12-02. No other WI In Progress; dependency WI-040 Done (2026-12-02); ADR-001, -002, -003, -006, -007, -008 Accepted (ADR-009: Android only).

**Files that will change and what they do now:**

| File | Now |
|---|---|
| `lib/features/player/data/offbeat_audio_handler.dart` | Drives one `PlaybackEngine`; no equalizer |
| `lib/features/player/data/audio_startup.dart` | Builds `JustAudioEngine()` with a plain `AudioPlayer(handleInterruptions: false)`; no audio pipeline |
| `lib/features/player/domain/eq_preset.dart` | `EqPreset`: 7 bands (60 Hz … 15 kHz, ±12 dB), the five built-ins from `gen/s_studio.js` `PRESETS`; not applied to any device |
| `lib/features/settings/domain/eq_settings.dart`, `data/settings_providers.dart` | `EqSettings` (on, preset id, 7 gains) per route id, `eqSettingProvider(routeId)`; nothing reads it for playback |
| `lib/features/player/presentation/shared/studio_hub_page.dart`, `lib/features/settings/presentation/**` | Equalizer card / row show `EqSettings.initial` (Proposed note, BACKLOG 2026-12-02) |
| `lib/app/routes/**` | S-50 `/x/studio/equalizer` is a placeholder |
| `lib/l10n/app_en.arb` | No equalizer screen strings |
| New: `lib/features/player/domain/eq_band_mapping.dart`, `lib/features/player/data/android_device_equalizer.dart`, the S-50 screen files, tests under `test/features/player/` | — |

**Checks before the change** (HEAD `c93fed3`, a clean worktree so this session's edits could not mix in): `flutter analyze` — No issues found (after `pub get` in `spikes/library_access`, which a fresh worktree lacks). `flutter test` — 2409 passed, 2 failed: only the known load-sensitive ones (WI-016 "UI isolate stays free (AC4)": quantising, and the search benchmark, BUG-007).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Session 1/3 done: `EqBandMapping` (`player/domain/eq_band_mapping.dart`: the 7-slot curve read at the device's band frequencies, log-frequency, flat beyond 60 Hz / 15 kHz, clamped to the device range and ±12 dB; up to 7 bands each get their own slot, nearest in pitch and in order, more than 7 go to their nearest slot) with the `DeviceEqualizer` port; `AndroidDeviceEqualizer` (just_audio `AndroidEqualizer`) in the player's `AudioPipeline` (`audio_startup.dart`); `OffbeatAudioHandler.applyEqualizer(EqSettings)` / `equalizerMapping`; player README updated. Model decided (recommended option, owner rule): the person always edits the 7-slot curve stored per route (`EqSettings`, WI-021), so presets sound alike on every device; device bands show in their slots on the screen. New tests: `eq_band_mapping_test.dart` 9 (5-band 60/230/910/3.6k/14k and 10-band 31 Hz–16 kHz: slots and all five presets at device frequencies, expected values worked out separately), `offbeat_audio_handler_equalizer_test.dart` 8 (fake `fake_device_equalizer.dart`). Not done yet, by design: nothing calls `applyEqualizer` yet, and the per-route provider and screen come later, so playback sounds unchanged; ARCHITECTURE.md is updated at close. `AndroidDeviceEqualizer` has no unit test because just_audio's `AndroidEqualizerBand` has a private constructor; the device run covers it (AC2). Checks (emulator closed): `dart format --set-exit-if-changed .` exit 0 (557 files); `flutter analyze` No issues found; `flutter test` 2426 passed, 2 failed, only the known load-sensitive ones (WI-016 "UI isolate stays free": quantising; search benchmark, BUG-007). Alone: `accent_engine_test.dart` 16/16; the benchmark failed its first solo run and passed the second ("s" 45 ms). Next: session 2 — Equalizer screen |
| 2026-12-02 | Owner: "continue with session 3 and 3", read as sessions 2 and 3 (no session briefs given; scope = the WI's remaining scope: session 2 the Equalizer screen, session 3 per-output memory, device check, screenshots, close-out). |
| 2026-12-02 | Session 2 decisions (owner instruction 2026-12-02: recommended options taken, options considered in brackets). **(1) What a slider shows:** presets play their 7-slot curve read at the device's frequencies (AC1); a curve set by hand sets each device band to its slot's value (`EqBandMapping.directGains`, back with `curveFor`), so a slider always shows what plays [alternatives: always interpolate, which makes a slider show a value that differs from what its band plays; store device gains, which breaks the 7-gain `EqSettings` of WI-021]. **(2) Layout:** the device's bands in their slots, labelled with the device's frequencies ("230", "3.6k"; "31–63" for a shared slot), empty slots left blank (ADR-006); the designed seven until the player has loaded audio once. **(3) Band fills** `text-2` (`text-3` off), not the artboard's accent (§2.2, as WI-040's preview); the selected preset chip is the accent fill (§2.2). **(4) Touch:** each band's target is at least 48 wide, centred on its slot (overlapping its neighbours by up to 3 px on a 360 px screen), and 176 tall; tap or drag in whole dB; screen readers get a slider with 1 dB steps. **(5) Editing a band, or picking a preset, turns the equalizer on**; Reset keeps on / off (artboard script). **(6) A curve that only cuts** reads "Custom: cuts up to −3 dB" (the artboard's line covers boosts and flat only). **(7) Start-up:** `appReady` reads `equalizerSyncProvider` (one line in `lib/app/startup/app_startup.dart`, outside the WI's list, recommended option) [alternative: start it from a player provider start-up already reads, which mixes concerns]. It listens through the container: Riverpod pauses a provider's own `ref.listen` while nothing listens to it, and after S-01 nothing listens to `appReady` (found while testing). **(8) Route id per output:** `AudioOutput.routeId` = `speaker`, `wired`, `bluetooth:<name>`, `usb:<name>`, `other`. **(9)** `test/app/routes/route_table_test.dart` updated (S-50 is now its page; outside the list, as in WI-040). The now unused `studioHubOn` ("On") string removed (its description named WI-041 as its replacement). |
| 2026-12-02 | Session 2/3 done: S-50 screen (`equalizer_controller.dart`, `equalizer_page.dart`, `studio_equalizer_view.dart`), route, per-output providers and sync (`equalizer_providers.dart`, `AudioOutput.routeId`), Studio tab card and Studio Settings row with the current output's equalizer; 20 strings added, one removed. Checks (emulator closed): `dart format --set-exit-if-changed .` exit 0 (566 files); `flutter analyze` 1 info (a deprecated test call, fixed, then No issues found); `flutter test` 2464 passed, 0 failed. Next: session 3 — device check, close-out |
| 2026-12-02 | Session 3 device check (API 37 Pixel_8 emulator, debug build, the emulator's stored data backed up first and restored after; Studio, dark): the player's audio session carries the NXP `Equalizer` effect (`dumpsys media.audio_flinger`, session 57), `Enabled n` at start (speaker: off, Flat). The screen shows the device's 5 bands at 60, 230, 910, 3.6k, 14k Hz, the 400 Hz and 6 kHz slots empty (`B-S50-Equalizer-emulator.png`). Bass boost → `Enabled y`, gains on screen +8 / +5 / 0 / 0 / 0, stored as `settings.eqByRoute` `{"speaker": {"enabled": true, "preset": "bass-boost", …}}`; the Studio card read "Equalizer. Bass boost, for Phone speaker". `am force-stop` + relaunch → new session 65 with the equalizer `Enabled y` before play and after `MEDIA_PLAY`. Not possible on the emulator: listening (I cannot hear the output) and headphones (`adb emu event send EV_SW:2:1` accepted, no wired device added; `cmd audio` has no device command). Both added to WI-052's phone checks (owner instruction 2026-12-02: recommended option, as WI-024's). No exception in `logcat -s flutter`. |
| 2026-12-02 | Session 3/3 done: device check, screenshots compared, "After", ARCHITECTURE v1.46 (snapshot `ARCH-048`), CHANGELOG, BACKLOG; WI-041 Done and committed. |

## 8. After (filled when closing)

Closed 2026-12-02 (three sessions in one day; owner instruction 2026-12-02: recommended options taken, each listed in §7).

**Files created**
- `lib/features/player/domain/eq_band_mapping.dart` — `DeviceEqBand`, `DeviceEqualizerInfo`, `DeviceEqualizer` port, `EqBandMapping` (slots, preset gains at device frequencies, curves set by hand, `curveFor`, `design`)
- `lib/features/player/data/android_device_equalizer.dart` — `AndroidDeviceEqualizer` (just_audio `AndroidEqualizer`)
- `lib/features/player/data/equalizer_providers.dart` (+ `.g.dart`) — `equalizerOutput`, `currentEq`, `equalizerMapping`, `equalizerSync`
- `lib/features/player/presentation/shared/equalizer_controller.dart`, `shared/equalizer_page.dart`, `studio/studio_equalizer_view.dart` — S-50
- Tests: `test/features/player/domain/eq_band_mapping_test.dart` (13), `data/offbeat_audio_handler_equalizer_test.dart` (9), `data/equalizer_providers_test.dart` (6), `presentation/equalizer_controller_test.dart` (11), `presentation/studio/studio_equalizer_test.dart` (11), `presentation/equalizer_screenshots_test.dart` (2), `support/fake_device_equalizer.dart`
- Screenshots: `docs/features/FEAT-002-flutter-app/screenshots/WI-041/B-S50-Equalizer.png`, `B-S50-Equalizer-5band.png`, `B-S50-Equalizer-emulator.png`
- `docs/architecture/history/ARCH-048-2026-12-02.md`

**Files modified**
- `lib/features/player/data/offbeat_audio_handler.dart` (`hasEqualizer`, `equalizerMapping`, `applyEqualizer`), `data/audio_startup.dart` (the equalizer in the player's `AudioPipeline`), `domain/audio_output.dart` (`routeId`)
- `lib/features/player/presentation/shared/studio_hub_page.dart` (the card shows the current output's curve and "Warm, for Studio Buds")
- `lib/features/settings/presentation/shared/settings_page.dart`, `settings_parts.dart`, `settings_controller.dart`, `studio/studio_settings_view.dart` (the Equalizer row's value)
- `lib/app/routes/shell_routes.dart` (S-50 → `EqualizerPage`)
- `lib/app/startup/app_startup.dart` + `README.md` (`appReady` reads `equalizerSyncProvider`; outside the list, recommended option)
- `lib/l10n/app_en.arb` (20 strings added, `studioHubOn` removed) and the generated `app_localizations*.dart`
- READMEs: `lib/features/player/README.md`, `lib/features/settings/README.md`
- Tests: `test/features/player/data/audio_output_test.dart`, `presentation/studio/studio_hub_test.dart`, `presentation/studio/studio_now_playing_test.dart`, `test/features/settings/presentation/studio_settings_test.dart`, `test/app/routes/route_table_test.dart` (outside the list, recommended option, as in WI-040)
- Docs: this file, `BACKLOG.md`, `CHANGELOG.md`, `ARCHITECTURE.md` (v1.46)

**Files deleted:** none. **Packages:** none added (`AndroidEqualizer` is part of just_audio 0.10.6).

**Summary.** The player's audio session carries Android's equalizer. The person edits a seven-slot curve kept per output (`AudioOutput.routeId`); a preset is played as its curve read at the device's band frequencies, a curve set by hand slot by slot. `equalizerSyncProvider` (from start-up) plays the current output's settings and follows every change of settings or output. S-50 shows the device's bands in the seven-slot layout with the five presets, the on / off switch, the summary line, "Reset to flat" and "Saved for <output>" (→ Output). The Studio tab and Studio Settings show the current output's equalizer.

**Acceptance criteria**
- AC1 ✔ — `eq_band_mapping_test.dart`: 5-band (60, 230, 910, 3.6k, 14k Hz: slots 0, 1, 3, 4, 6) and 10-band (31 Hz–16 kHz: slots 0, 0, 1, 2, 2, 3, 4, 5, 5, 6) devices; all five presets at the device frequencies against values computed separately (e.g. Bass boost on 5 bands: 8, 4.69, 0.31, 0, 0); range clamping; curves set by hand and back. Also `equalizer_controller_test.dart` (labels, slots, edits on 5 and 10 bands).
- AC2 ✔ (emulator, §7 session 3) — Android, API 37 emulator: Bass boost turned the NXP Equalizer on the player's session from `Enabled n` to `y` with the gains shown (+8 / +5 / 0 / 0 / 0) and stored for `speaker`; restored after `am force-stop` and relaunch (`Enabled y` on the new session, before and after play; the screen showed Bass boost). Per headphones vs speaker: unit-tested (`equalizer_providers_test.dart`: speaker Vocal, buds Bass boost, switching both ways, restart with the buds connected); the emulator could not connect headphones. **Open on a phone (WI-052's checks, added to BACKLOG):** hearing the change, and plugging headphones in and out. iOS: N/A (ADR-009).
- AC3 ✔ — `B-S50-Equalizer.png` (artboard values: Warm, on, Studio Buds, the designed seven bands) compared with `previews/studio-5-tools.png` and `project/B-S50-Equalizer.dc.html`; `B-S50-Equalizer-5band.png` and `B-S50-Equalizer-emulator.png` show a 5-band device. Differences:
  1. Bass boost and Wider stereo switches hidden — intentional (ADR-008).
  2. Band fills `text-2` instead of the accent — intentional (`design-direction.md` §2.2; as WI-040's preview).
  3. On a device, the device's own bands and frequencies (5 on the emulator: 60, 230, 910, 3.6k, 14k), with empty slots at 400 Hz and 6 kHz; on a 10-band device a slot can hold two bands ("31–63", "4k–8k") — intentional (ADR-006).
  4. Touch targets 48 instead of 44 (top-bar switch, chips, "Saved for …", band targets at least 48 wide, "Reset to flat") — intentional (owner decision 2026-11-30); the layout keeps the artboard's positions.
  5. "Saved for …" shows a speaker icon for the phone speaker — intentional (the artboard's headphones icon is for Studio Buds).
  6. The summary for a curve that only cuts ("Custom: cuts up to −3 dB") and the name "Custom" — not on the artboard, added (§7).
  7. iOS "Not available on iPhone" state — N/A (ADR-009).

**Verification** (emulator closed): `dart format --set-exit-if-changed .` exit 0 (566 files); `flutter analyze` No issues found; `flutter test` 2463 passed, 1 failed: only the known load-sensitive search benchmark (BUG-007), passed alone ("s" 31.6 ms). 53 new tests (2464 in total). iOS steps: N/A (ADR-009).
