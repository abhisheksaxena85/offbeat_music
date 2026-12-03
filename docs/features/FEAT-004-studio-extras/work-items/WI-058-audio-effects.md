# WI-058 — Audio effects: Bass boost, Wider stereo, Mono

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-057 |
| Prompt | `../prompts/WI-058.prompt.md` |
| Related ADR | ADR-011 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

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

- [ ] AC1 — Tests with a fake effects channel: switches stored per output, restored at start-up, applied to both crossfade players, hidden when unsupported.
- [ ] AC2 — Emulator: each switch creates and enables its effect on the player's session (logcat or a debug readback); Mono row opens Accessibility and shows the new state on return.
- [ ] AC3 — Screens match `B-S50-Equalizer` and `B-S51-PlaybackSettings` with the switches shown (comparison renders).
- [ ] AC4 — Phone check added to the open device checks: audible bass boost and stereo widening on headphones.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [ ] BACKLOG status = Done

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (3 sessions). |

## 8. After (filled when closing)

_Not closed._
