# WI-058 — Audio effects: Bass boost, Wider stereo, Mono

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Done |
| Depends on | WI-057 |
| Prompt | `../prompts/WI-058.prompt.md` |
| Related ADR | ADR-011 |
| Created | 2026-12-03 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

Studio's Equalizer gets working "Bass boost" and "Wider stereo" switches, and Playback settings gets "Mono", as the artboards draw them; each effect is remembered per output like the equalizer.

## 2. Scope

**In scope**
- A small Kotlin plugin attaches Android `BassBoost` and `Virtualizer` to the player's audio session (`AudioPlayer.androidAudioSessionId`), for both players of a crossfade (WI-043), and re-attaches when a session id changes.
- Availability: show a switch only when the device reports the effect and strength control (`AudioEffect.queryEffects()`, `getStrengthSupported()`); `Virtualizer` is deprecated since API 35 but still works where present (ADR-011): if it fails to create, the switch hides.
- Switches are on/off with fixed strengths (owner decision: Bass boost 600/1000, Wider stereo 700/1000, tunable after the phone listening check).
- Per-output memory with the equalizer's route key (WI-041); restored at start-up before playback.
- Mono (S-51): Android has no per-app mono effect, so the row reads "Mono" with the system state (on/off) and opens the system Accessibility settings, where Mono audio lives (ADR-011); it updates when you come back.
- Studio tab equalizer card (WI-040) and Studio Settings' Equalizer row (WI-041) mention an effect that is on (e.g. "Warm + Bass boost") only if the artboards have room; otherwise unchanged.

**Out of scope**
- A strength slider (not drawn).
- Spatializer / spatial audio (multichannel only).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| android/app/src/main/kotlin/com/invospec/offbeatmusic/** (effects plugin), MainActivity.kt (registration) | New / Modify |
| lib/features/player/** (effects service, handler wiring, settings) | New / Modify |
| lib/features/settings/** (per-output storage) | Modify |
| lib/features/**/presentation/** (Equalizer, Playback settings rows) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-058/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — Tests with a fake effects channel: switches stored per output, restored at start-up, applied to both crossfade players, hidden when unsupported.
- [x] AC2 — Emulator: each switch creates and enables its effect on the player's session (logcat or a debug readback); Mono row opens Accessibility and shows the new state on return.
- [x] AC3 — Screens match `B-S50-Equalizer` and `B-S51-PlaybackSettings` with the switches shown (comparison renders).
- [x] AC4 — Phone check added to the open device checks: audible bass boost and stereo widening on headphones.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic
- [x] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [x] BACKLOG status = Done

---

## 6. Before (filled when starting)

Checked 2026-12-03: no other WI In Progress; WI-057 Done; ADR-011 Accepted. Git clean at `4bff714`.

- **Kotlin** (`android/app/src/main/kotlin/com/invospec/offbeatmusic/`): `MainActivity.kt` adds `MusicLibraryPlugin`, `SourceCheckPlugin`, `WaveformPlugin`, `OutputPlugin`, `ScreenPlugin`; widget providers under `widgets/`. No audio-effect code: the equalizer (`AndroidEqualizer`) and loudness enhancer (`AndroidLoudnessEnhancer`) live in just_audio's audio pipeline.
- **Players** (`lib/features/player/data/audio_startup.dart`): two just_audio players, each with its own equalizer and loudness enhancer; `CrossfadePlayer` (`crossfade_engine.dart`) carries a player's effects, `CrossfadeEngine` sends the equalizer to both players (`_BothEqualizers`) and the loudness boost to the active one. The players' `androidAudioSessionId` is not read anywhere.
- **Handler** (`offbeat_audio_handler.dart`): `applyEqualizer`, `equalizerMapping`, `hasEqualizer`; no effects.
- **Per-output memory** (WI-041): `SettingsRepository.eqFor/setEqFor(routeId)` stored as one JSON map under `settings.eqByRoute`; `eqSettingProvider(routeId)`; `equalizerOutputProvider` / `currentEqProvider`; `equalizerSyncProvider` (read by start-up's `appReady`) plays the current route's settings.
- **Screens**: S-50 (`studio_equalizer_view.dart`) and S-51 (`studio_playback_settings_view.dart`) draw no Bass boost / Wider stereo / Mono (hidden by ADR-008).
- **Tests**: green at WI-057's close (2026-12-03).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (3 sessions). |
| 2026-12-03 | Started (session 1/3). |
| 2026-12-03 | Session 1/3 done: Kotlin `EffectsPlugin` (channel `offbeat/effects`: `BassBoost` / `Virtualizer` per audio session at 600 / 700, availability probed with `queryEffects` + `getStrengthSupported` on a generated session, `state` debug readback, `master_mono` read (null on `SecurityException`), Accessibility settings opener; registered in `MainActivity.kt`; debug APK builds, no Kotlin warnings from it); Dart `SoundEffect` / `DeviceEffects` / `SystemMono` (`domain/sound_effects.dart`), `ChannelDeviceEffects` (one per player, follows `androidAudioSessionIdStream`, releases a replaced session) and `ChannelSystemMono`; `CrossfadePlayer.effects` + `CrossfadeEngine.effects` (both players), `OffbeatAudioHandler(effects:)`, `availableEffects`, `applyEffects` (only what the phone has); per-output storage `EffectSettings` (`settings.effectsByRoute`, `effectSettingProvider`); `effects_providers.dart` (`availableEffectsProvider`, `currentEffectsProvider`, `effectsSyncProvider`, `systemMonoProvider`, `monoAudioProvider`). Design note: start-up (`lib/app/startup/`) is outside the file list, so `equalizerSyncProvider` starts `effectsSyncProvider` (effects are the equalizer's switches; same start-up moment, before playback). Like the equalizer, the speaker's effects may play until the first output reading. Tests: `channel_device_effects_test.dart` (fake channel), `effects_providers_test.dart`, `effect_settings_store_test.dart`; `dart format` clean, `flutter analyze` no issues, `flutter test` 3121 passed (emulator closed). Unfinished by design: no switches or Mono row on screen yet, no emulator readback, no CHANGELOG/ARCHITECTURE update, no commit. Next: session 2 — Switches and Mono row. |
| 2026-12-03 | Session 2/3 done: S-50 Bass boost and Wider stereo ("For headphones") switch rows in a group between the summary and "Reset to flat" (`B-S50-Equalizer`: 10 below the summary, Reset 6 below), only for effects the phone has (none: no group), each stored for the current output; S-51 "Mono audio" as the first card's last row (`B-S51-PlaybackSettings`), drawn as a switch showing the phone's Mono audio, a tap opens Accessibility settings (screen-reader hint "Opens Accessibility settings"), read again on every app resume; strings in `app_en.arb` (`equalizerBassBoost`, `equalizerWiderStereo`, `equalizerWiderStereoBody`, `playbackSettingsMono`, `playbackSettingsMonoHint`). Decisions (owner rule: take the recommended option): (1) the Studio tab's equalizer card and Settings' Equalizer row stay unchanged: `B-S60-Settings` gives the value no room (`flex:none` beside the label), and on `B-S14-Studio` "Warm + Bass boost, for Studio Buds" would wrap with longer output names and reads oddly beside the "Bass boost" preset; (2) the effects play, and their switches stay active, whether the equalizer is on or off (the artboard dims only the bands); "Reset to flat" leaves them; (3) when the phone does not report Mono audio, the row is a navigation row that opens the settings (no false switch state); before the first reading (a few milliseconds) the switch shows off. Tests: placeholders became real, so `studio_equalizer_test.dart` (switches shown, stored, played, hidden when unsupported, 2.0 text) and `playback_settings_test.dart` (Mono row in order, opens settings, re-read on resume, unknown state) were updated; `test/app/startup/fake_startup.dart` gives the app fakes a `FakeDeviceEffects` and `FakeSystemMono`. Comparison renders: `docs/features/FEAT-004-studio-extras/screenshots/WI-058/B-S50-Equalizer.png`, `B-S51-PlaybackSettings.png` (`effects_screenshots_test.dart`), checked against the artboards' HTML (no artboard PNG: `render.js` needs Playwright). `dart format` clean, `flutter analyze` no issues, `flutter test` 3128 passed (emulator closed). Unfinished by design: emulator effect readback and Mono check, phone check in BACKLOG, CHANGELOG/ARCHITECTURE, After section, commit. Next: session 3 — Emulator checks and close. |
| 2026-12-03 | Session 3/3: emulator checks (API 37 Pixel_8; the app was not installed when found, so nothing to back up: installed a debug build, uninstalled after; `master_mono` was unset and was deleted again). AC2 evidence in §8. ARCHITECTURE v1.60 (snapshot ARCH-062), CHANGELOG, phone checks in BACKLOG "Open device checks". Closed. |

## 8. After (filled when closing)

**Files created**
- `android/app/src/main/kotlin/com/invospec/offbeatmusic/player/EffectsPlugin.kt`
- `lib/features/player/domain/sound_effects.dart`, `lib/features/player/data/channel_device_effects.dart`, `channel_system_mono.dart`, `effects_providers.dart` (+ `.g.dart`)
- `lib/features/settings/domain/effect_settings.dart`
- Tests: `test/features/player/data/channel_device_effects_test.dart`, `effects_providers_test.dart`, `test/features/settings/data/effect_settings_store_test.dart`, `test/features/player/presentation/effects_screenshots_test.dart`, `test/features/player/support/fake_device_effects.dart`
- `docs/features/FEAT-004-studio-extras/screenshots/WI-058/` (2 renders, 2 emulator screenshots); `docs/architecture/history/ARCH-062-2026-12-03.md`

**Files modified**
- `MainActivity.kt` (registers `EffectsPlugin`)
- `lib/features/player/data/`: `audio_startup.dart` (a `ChannelDeviceEffects` per player), `crossfade_engine.dart` (`CrossfadePlayer.effects`, `_BothEffects`), `offbeat_audio_handler.dart` (`effects:`, `availableEffects`, `applyEffects`), `equalizer_providers.dart` (+ `.g.dart`; starts `effectsSyncProvider`)
- `lib/features/settings/`: `settings_repository.dart`, `shared_preferences_settings_repository.dart` (`settings.effectsByRoute`), `settings_providers.dart` (+ `.g.dart`, `EffectSetting`)
- Presentation: `studio_equalizer_view.dart`, `equalizer_page.dart`, `studio_playback_settings_view.dart` (`PlaybackMonoRow`), `playback_settings_page.dart` (resume re-read)
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`): 5 strings
- READMEs: `lib/features/player/README.md`, `lib/features/settings/README.md`
- Tests: `studio_equalizer_test.dart`, `playback_settings_test.dart` (hidden placeholders became real), `test/app/startup/fake_startup.dart` (fake effects and Mono)
- Docs: this file, BACKLOG, CHANGELOG, ARCHITECTURE

**Summary:** Bass boost and Wider stereo are Android `BassBoost` / `Virtualizer` effects on every player session (both crossfade players), at fixed strengths 600 / 700, shown only when the phone has them, stored per output beside the equalizer and played from start-up. Mono audio on S-51 shows the system's Mono audio and opens Accessibility settings.

**Evidence per criterion**
- **AC1**: `effects_providers_test.dart`: stored per output (speaker vs. "Studio Buds" headphones), restored after a restart at start-up, applied to both crossfade players, never applied or listed when the phone lacks them, none when the phone cannot be asked, a refused change retried. `channel_device_effects_test.dart` (fake channel): strengths, availability, session arriving late / replaced / released, only changes sent. `studio_equalizer_test.dart`: switches hidden when unsupported.
- **AC2** (API 37 emulator, debug build, 2026-12-03): before any switch, AudioFlinger listed only Equalizer and Loudness Enhancer on the player's session 65. Bass boost on → logcat `OffbeatEffects: session 65: {bassBoost={enabled=true, hasControl=true, strength=600}, …}` and "Dynamic Bass Boost" enabled on session 65; Wider stereo on → `widerStereo={enabled=true, hasControl=true, strength=700}` and "Virtualizer" enabled; Bass boost off → released (`bassBoost=null`, gone from AudioFlinger). Crossfade on → the second player's session 81 also had the Virtualizer. After a force-stop and relaunch, the stored Wider stereo was applied to both new sessions (105, 113) on the first play, without opening any screen. Mono: the row showed off; a tap opened `Settings$AccessibilitySettingsActivity`; Mono audio turned on there (Audio adjustment → Mono audio; `master_mono` = 1); Back to Offbeat → the row showed on (`checked="true"`). Screenshots: `B-S50-Equalizer-emulator.png`, `B-S51-PlaybackSettings-mono-on-emulator.png`.
- **AC3**: renders `B-S50-Equalizer.png` and `B-S51-PlaybackSettings.png` in `screenshots/WI-058/` match the artboards' HTML (S-50: group 10 below the summary, Bass boost, then Wider stereo with "For headphones", Reset 6 below; S-51: Mono audio as the first card's last row, switch off). There is no artboard PNG to compare: `render.js` needs Playwright, which is not installed.
- **AC4**: two phone checks added to BACKLOG → "Open device checks" → WI-058.

**Verification:** `dart format --set-exit-if-changed .` 0 changed; `flutter analyze` no issues; `flutter test` 3128 passed (emulator closed, 2026-12-03 closing run).
