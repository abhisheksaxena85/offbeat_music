# ADR-011 — Audio effects and the visualizer on Android

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-12-03 |
| Related | FEAT-004; WI-058, WI-059, WI-060; amends ADR-006 and ADR-008 |
| Approved by user | Yes (2026-12-03, owner: "Accept all the ADR from 11 to 14, where I have updated 14 with macos only.") |

## Context

ADR-008 hid the Bass boost and Wider stereo switches (S-50), Mono (S-51) and the Visualizer (S-39) because the audio engine (ADR-006, just_audio) offers none of them. The owner now wants them built (FEAT-004). Facts checked on 2026-12-03:

- Android's `android.media.audiofx.BassBoost` and `Virtualizer` attach to an audio session id; just_audio exposes the player's session id on Android. `Virtualizer` is deprecated since API 35 in favour of `Spatializer`, which only spatializes multichannel content and is not a stereo widener.
- Android's live `android.media.audiofx.Visualizer` requires the `RECORD_AUDIO` permission, which would make a music player ask for the microphone to draw bars.
- WI-036 already decodes files in a small Kotlin plugin to draw the waveform seek bar.
- Android has no per-app mono effect; the system offers "Mono audio" in Accessibility settings.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| Effects: `BassBoost` + `Virtualizer` on the player's session, switches shown only when supported | Real effects, no new package, per-output memory fits WI-041 | Effects vary by phone; Virtualizer deprecated (may vanish on some devices) |
| Effects: own DSP in a forked audio engine | Same sound everywhere | Forking just_audio's Android side; large and risky |
| Mono: own downmix | Per-app | Needs the forked engine above |
| Mono: open the system setting, show its state | Small, honest, works everywhere | Changes all sounds on the phone, not only Offbeat |
| Visualizer: live `Visualizer` API | True real-time | Microphone permission for a music player; privacy prompt |
| Visualizer: precomputed spectrum from the file (extend WI-036's decoder), played back in sync | No permission, works offline, cacheable, cheap at play time | Not reactive to EQ or effects; needs decoding time before the bars appear (waveform fallback meanwhile) |

## Decision

- **Bass boost and Wider stereo** use Android `BassBoost` and `Virtualizer` attached to every player session the app uses (both crossfade players), on/off switches with fixed strengths, remembered per output with the equalizer. A switch is shown only when the effect can be created on that phone.
- **Mono** is the system's Mono audio: the row shows its state and opens Accessibility settings.
- **Visualizer** plays back a spectrum precomputed from the file (24 bands, 20 frames per second, cached per track), drawn in the artwork's colours; the waveform envelope stands in until it is ready. No microphone permission.

## Consequences

- ADR-006: the engine gains an effects plugin beside the equalizer. ADR-008: the S-39, S-50 and S-51 rows become built (once WI-058 to WI-060 are Done).
- New Kotlin code in the app's plugin folder; a new cache kind (spectrum) cleared by Clear cache.
- Risk: phones without these effects show fewer switches; listed in the phone checks.
