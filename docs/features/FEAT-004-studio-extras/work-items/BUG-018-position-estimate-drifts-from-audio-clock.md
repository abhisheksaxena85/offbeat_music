# BUG-018 — The shown position runs ahead of the audio between player events when the audio clock is slower than the wall clock

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 (found there; the code is FEAT-002's, WI-025) |
| Status | Deferred (owner rule 2026-12-01, moved 2026-12-03: fixed in the bug-fix phase after FEAT-004 and FEAT-005, i.e. after WI-068) |
| Depends on | WI-068 (bug-fix phase starts after it) |
| Related | WI-025 (`PlaybackProgress.estimate`, `playbackPositionProvider`), WI-036 (seek bar), WI-037 (lyrics), WI-060 (visualizer; found there) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

What the app shows of the playback position (the visualizer's bars, the seek bar, the synced lyrics) stays within a frame or two of the audio for a whole song, also when the device's audio clock runs slightly slower or faster than the wall clock.

## 2. Steps to reproduce

1. Pixel_8 API 37 emulator (host audio), profile build. `python3 test/features/player/device/push_visualizer_audio.py` (a 3-minute tone stepping to the next spectrum band every 2 s).
2. Studio → play "Visualizer sweep" from 0, open the Visualizer, `adb shell screenrecord --time-limit 180`.
3. Find, in each frame, the tallest bar; compare each band switch with the position the player reports.

Expected: each switch within a frame or two of position 2k s. Seen: the bars run ahead of the player's position by a growing amount (≈ 0.85 % of the time since the last player event), up to 0.75 s after 77 s without an event, then snap back to ≈ 0 at the next player event.

## 3. Evidence (WI-060 session 2, 2026-12-03)

- Media session: play event at uptime 238 480 ms, position 0.010 s; a later event at uptime 398 845 ms, position 159.022 s → the player advanced 159.01 s in 160.37 s of wall time (the emulator's audio clock is ≈ 0.84 % slow).
- Band switches against that clock (`docs/features/FEAT-004-studio-extras/screenshots/WI-060/sync-analysis.txt`): −0.02 s at 2 s, growing to −0.42 s at 50 s, back to −0.14 s at 52 s (an event), growing to −0.75 s at 129 s, back to −0.30 s at 130 s, … −0.13 s at 174 s. A sawtooth, so no cumulative drift: every player event re-anchors the estimate. 88 of 89 switches show the expected band.
- The visualizer samples `VisualizerFeed.positionAt(now)`, the same `PlaybackProgress.estimate` (last event's position + wall time since × speed) as the seek bar and the lyrics, so they share this.

## 4. Suspected cause and options

- Cause: between `PlaybackState` events (sparse while playing steadily) the position is extrapolated with the wall clock; the audio (ExoPlayer's clock, following the audio sink) advances at its own rate. On a phone the two usually agree to well under 0.1 %, so the gap may stay small there; the emulator's host audio makes it visible.
- Options: (A) while something shows the position (seek bar, lyrics, visualizer), re-anchor from the engine's own position (`just_audio` `AudioPlayer.position`) every ~1 s (a small `PlayerControls`/handler read, no extra events to audio_service); (B) have the handler publish a fresh `PlaybackState` every few seconds while playing (also updates the notification; more traffic); (C) leave it (if the phone check shows the gap stays under ~50 ms over 3 minutes). Recommended: A, after the phone check.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — A unit test: an engine whose position advances 1 % slower than the clock → the shown position stays within 50 ms of the engine's over 3 minutes.
- [ ] AC2 — The emulator sweep in §2: every band switch within ±0.1 s of the player's position over 3 minutes.

## 6. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Logged in WI-060 session 2 (Deferred, owner rule 2026-12-01). Not treated as blocking WI-060's AC3: the bars follow the player's position with no cumulative drift; the gap between events comes from the shared position estimate (WI-025) and the emulator's slow audio clock; a real-phone check is listed under WI-060 in BACKLOG "Open device checks". |

## 8. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
