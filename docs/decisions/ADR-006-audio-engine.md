# ADR-006 — Audio engine: just_audio, audio_service, audio_session

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-024, WI-041…WI-044 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

> **Amended by ADR-009 (2026-11-30): Offbeat is Android only.** Where this record mentions iOS, iPhone or the iOS simulator, ADR-009 takes precedence.

## Context

Both modes need background playback, a gapless queue, shuffle and repeat, the media notification and lock-screen controls (S-70), headset buttons, and correct behaviour on calls and other apps' audio. Studio adds an equalizer, speed, normalise volume, crossfade and output selection.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. `just_audio` + `audio_service` + `audio_session` | The standard Flutter stack; gapless playlists; background, notification, lock screen, Android Auto/CarPlay hooks; Android equalizer and loudness enhancer | Some effects are Android-only; no crossfade built in |
| B. `just_audio` + `just_audio_background` | Less code | Its own docs recommend `audio_service` directly for complex apps |
| C. A native engine per platform | Full control of effects | Two engines to build and maintain |

## Decision

**Option A.** At planning time just_audio was at 0.10.x. The `AudioHandler` owns one or two `AudioPlayer`s and is the only place that talks to them.

What the platforms allow, and therefore what v1 does:

| Design element | v1 behaviour |
|---|---|
| Equalizer (S-50, 7 bands) | Android: `AndroidEqualizer`. The device decides how many bands exist (often 5); the screen shows the design's layout with the device's bands and frequencies. Presets are applied by mapping the design's 7-band curves onto the device bands. iOS: the equalizer screen shows an "Not available on iPhone" state; the Studio tab hides the equalizer preview |
| Normalise volume | ReplayGain tags when present (volume per track); Android also `AndroidLoudnessEnhancer` |
| Speed | `setSpeed` (0.5–2.0) |
| Gapless | just_audio concatenated playlist |
| Crossfade | Second player with volume ramps, owned by the handler (WI-043). Off by default; gapless stays exact when off |
| Output device (S-37) | Show the current route; open the system output picker (iOS route picker, Android output switcher). No in-app list of devices, no cast |
| Bass boost, Wider stereo, mono, audio-reactive visualizer | Deferred (ADR-008) |
| Lock screen (S-70) | System media controls with title, artist, artwork, seek, transport. Their look is the system's, not the artboard's |

## Consequences

- Android manifest: foreground service for media playback, wake lock; iOS: `UIBackgroundModes` = `audio`.
- Handler logic is unit-tested with a fake player.
