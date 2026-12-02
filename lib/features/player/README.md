# player

The audio engine and the playback layer (see `lib/features/README.md`):
`domain/` (engine port, transport rules, playback state, sessions, saved
queues, EQ presets) and `data/` (`OffbeatAudioHandler`, just_audio engine,
providers screens read: `playback_providers.dart`, `queue_providers.dart`,
`accent_providers.dart`).

## presentation/ — S-30 Now Playing (WI-036)

One route above the shell, one controller set, two layouts (ADR-001):

| File | Holds |
|---|---|
| `shared/now_playing_controller.dart` (+ `.g.dart`) | `NowPlayingTrack` (a queue item as the screen shows it); providers for the current track, the next one (the peeking sleeve, Simple's "Up next"), the library track (album / artist links, Studio's quality chip), liked, playing, shuffle and repeat, progress, the accent (Brass until known); `NowPlayingActions` (play / pause, previous, next, seek, shuffle, repeat off → all → one, like) |
| `shared/now_playing_parts.dart` | `NowPlayingMetrics` (each mode's spacing; transport at y = 600 on the 390 × 844 artboard), `NowPlayingFrame` (accent cross-fade, glow, status bar), `NowPlayingTopBar`, `NowPlayingSleeveRow` (sleeve Hero + the next sleeve peeking), `NowPlayingTitleBlock` (title, artist link, like), `NowPlayingSeek` (holds the asked place until the player has moved), `NowPlayingTransport`, `NowPlayingSkeleton` |
| `shared/now_playing_page.dart` | `NowPlayingPage(mode, base)`: the links (close, "Playing from" source, artist, More options) and the mode's layout |
| `simple/simple_now_playing_view.dart` | `A-S30-NowPlaying`; `SimpleUpNextLine` (session 2) |
| `studio/studio_now_playing_view.dart` | `B-S30-NowPlaying` (session 3): `StudioNowPlayingChips` (quality → Track info, output → Output), the waveform seek (`OffbeatSeekBar.waveform`, plain bar until the waveform is ready), `StudioLyricLine` (→ Lyrics), `StudioTool` ×4 (Up next, Output, Timer, Equalizer; no Visualizer, ADR-008) |

Data and domain added for the screen (WI-036): `domain/lyric_lines.dart` (`LyricLines`: LRC with offsets and repeated tags, plain; current line, one-line preview), `domain/audio_output.dart` (`AudioOutput`, `AudioOutputKind`, `choose`: Bluetooth > USB > wired > other > speaker), `data/audio_output_providers.dart` (audio_session's output devices → `AudioOutput`; `audioOutputsSourceProvider`, `currentAudioOutputProvider`; the Output screen, WI-044, can read the same). Session 4: `domain/waveform.dart` (`WaveformSource`, `Waveforms`: 280 levels, `normalise`), `data/channel_waveform_source.dart` (the Kotlin `WaveformPlugin`, channel `offbeat/waveform`), `data/waveform_cache.dart` (`<app support>/waveforms/`), `data/waveform_providers.dart` (`trackWaveformProvider`). Device check: `test/features/player/device/waveform_harness.dart` with `push_waveform_audio.py`.

## presentation/ — S-32 Up Next and S-33 Lyrics (WI-037)

One sheet over Now Playing with both as tabs (routes `now-playing/up-next`
and `now-playing/lyrics` open it on either tab):

| File | Holds |
|---|---|
| `shared/up_next_controller.dart` (+ `.g.dart`) | `UpNextEntry`; `upNextEntriesProvider` (the rows to come, play order), `upNextSavedQueuesProvider`; `UpNextActions` (play a row, move, remove, Clear, shuffle, repeat, save / play / delete saved queues; kept alive) |
| `shared/up_next_parts.dart` | `UpNextSheetFrame` (top 118 below the screen's), `UpNextHeader` (tabs, shuffle, repeat, sleep timer), `UpNextTabButton`, `UpNextQueue` (now-playing row, "Next up" rows: grip / long-press drag with `UpNextReorderTicker` ticks, swipe to remove, screen-reader Move up / down / Remove), `UpNextAccent`, `UpNextSheetPage` (the modal sheet route) |
| `shared/up_next_page.dart` | `UpNextSheet(mode, tab, navigation)`: tab state and the mode's layout |
| `simple/simple_up_next_view.dart` | `A-S32-UpNext` |
| `studio/studio_up_next_view.dart` | `B-S32-UpNext`: `StudioUpNextButtons` (Save queue, Clear), `StudioSavedQueues` (tap plays; bin with Undo), `StudioSaveQueueSheet` |

"Playing from" (WI-037, owner decision 2026-12-02): `queueSourceProvider`
(`data/playback_providers.dart`) exposes where the queue was started;
`nowPlayingSourceProvider` (`NowPlayingSource`: playlist, daily mix, Liked
songs, artist, or the track's album — also when the playlist / mix /
artist is gone) names it, and the page links there.

Swipe up (WI-038, owner decision 2026-12-02): `NowPlayingSwipeToClose`
also takes a push up past the bottom of Now Playing's scroll
(`openDistance` 64, or a fling up) and opens the Up Next | Lyrics sheet in
both modes (`NowPlayingSkeleton.onSwipeUp` = `openUpNext`), so Simple
reaches it also when the "Up next" line is hidden. Horizontal drags (seek
bar, sleeve row) never reach the scroll view.

## Sleep timer — S-36 (WI-038)

| File | Holds |
|---|---|
| `domain/sleep_timer_state.dart` | `SleepTimerState`: `SleepTimerOff`, `SleepTimerCountdown` (`endsAt`, `length`, `fadeOut`, `remainingAt`), `SleepTimerEndOfTrack` |
| `data/sleep_timer.dart` | `SleepTimer`, owned by `OffbeatAudioHandler.sleepTimer` (same timer factory and clock as the handler), so it runs on with the app in the background: `start(length, fadeOut:)` (fade-out: volume down over the last `fadeLength` 30 s in `fadeStep`s of 0.5 s, full again after the pause), `stopAtEndOfTrack` (pauses by the track's remaining time, re-timed on every playback state, also with repeat one; at the latest when the player moves on, then back at the new track's start, or when the queue completes), `setFadeOut`, `cancel` (volume back to full). The handler plays at the fade level × the ducked level |
| `data/sleep_timer_providers.dart` (+ `.g.dart`) | `sleepTimerProvider` (the handler's), `sleepTimerStateProvider`, `sleepTimerRemainingProvider` (time left, every second while watched) |
| `presentation/shared/sleep_timer_controller.dart` (+ `.g.dart`) | `sleepTimerPresets` (15, 30, 45 min, 1 hour, 90 min, 2 hours), `sleepTimerLengthLabel`, `sleepTimerTimeLeft` (whole minutes rounded up), `sleepTimerSummary`, `sleepTimerToolLabel`, `SleepTimerActions` (`pick`: Studio fades out when its setting is on, Simple never; `endOfTrack`, `turnOff`, Studio's `stepCustom` (±5 min within the settings limits, stored, starts) and `setFadeOut` (stored, applied to the running countdown)) |
| `presentation/shared/sleep_timer_sheet.dart` | `SleepTimerSheetPage` (the route's modal sheet), `SleepTimerSheet(mode)` (`A-S36` / `B-S36`: one sheet, Studio adds Custom and Fade out; the running choice in the primary fill; stays open, the summary confirms), `SleepTimerChoice`, `SleepTimerCustomRow`, `SleepTimerNote` (Simple's Now Playing: "Music stops in 24 min" under the transport, opens the sheet) |

Time left on Now Playing: Simple shows `SleepTimerNote` under the "Up
next" line (only while a timer runs); Studio's Timer tool reads the time
left ("24 min") or "Track end".

Screens never touch the handler: they read the providers and call the
actions. Shuffle and repeat "on" are not drawn in the accent
(`design-direction.md` §2.2 does not list them).

## Studio tab — S-14 (WI-040)

Studio only: one page, one layout (`presentation/studio/`).

| File | Holds |
|---|---|
| `presentation/shared/studio_hub_page.dart` | `StudioHubPage` (the `/x/studio` tab): live values from the settings (crossfade, speed), the sleep timer and `currentAudioOutputProvider` (Now Playing's output words, `StudioNowPlayingChips.outputLabel`); the equalizer card shows `EqSettings.initial` (Off, flat) until WI-041 exposes the current route's EQ. Links below the tab: Equalizer (S-50), Crossfade and Speed (S-51), Sleep timer (S-36 sheet), Output (S-37), Car mode (S-40). `studioHubEqualizerText`, `studioHubCrossfadeText`, `studioHubSleepTimerText`, `studioHubSpeedText` ("Normal", "1.25×") |
| `presentation/studio/studio_hub_view.dart` | `B-S14-Studio`: `StudioHubValues`, `StudioHubActions`, `StudioHubView` (display-m heading, the card, a two-column grid whose rows share the taller tile's height), `StudioHubEqCard` (one link), `StudioHubEqBands` (seven bands, ±12 dB over 56 px; `text-2` fills, not the accent, §2.2), `StudioHubTile` (92 px minimum, one link reading "Title. Value"). No Visualizer tile (ADR-008) |

## Equalizer — S-50 (WI-041)

Engine and band mapping (session 1):

| File | Holds |
|---|---|
| `domain/eq_band_mapping.dart` | `DeviceEqBand`, `DeviceEqualizerInfo` (the device's bands, low to high, and gain range), `DeviceEqualizer` (port: `info`, `setEnabled`, `setGains`), `EqBandMapping`: where each device band sits in the layout (`slotOfBand`, `bandsInSlot`: up to seven bands get a slot each, nearest in pitch and in order; more than seven go to their nearest slot) and what each band plays (`playedGains`: a preset's curve read at the device's frequencies, `deviceGains` / `presetGains` / `curveAt`, straight lines between 60 Hz … 15 kHz on a log-frequency axis, flat beyond; a curve set by hand slot by slot, `directGains`, and back, `curveFor`), within the device range and ±12 dB; `EqBandMapping.design` (the seven slots themselves, until the device's bands are known) |
| `data/android_device_equalizer.dart` | `AndroidDeviceEqualizer`: just_audio's `AndroidEqualizer` (its `effect` sits in the player's `AudioPipeline`, `audio_startup.dart`) |
| `data/offbeat_audio_handler.dart` | `hasEqualizer`, `equalizerMapping` (once the player first loaded audio; a failure is asked again), `applyEqualizer(EqSettings)`: on → `playedGains` on the device bands, then on; off → off at once; one change at a time, a replaced change dropped, a refused one fails and the next tries again |
| `domain/audio_output.dart` | `AudioOutput.routeId`: the key the equalizer is kept under (`speaker`, `wired`, `bluetooth:<name>`, `usb:<name>`, `other`) |
| `data/equalizer_providers.dart` (+ `.g.dart`) | `equalizerOutputProvider` (where music plays now; the speaker until known), `currentEqProvider` (that output's `eqSettingProvider`), `equalizerMappingProvider`, `equalizerSyncProvider` (read by start-up's `appReady`: plays the current output's settings now and on every change of settings or output; listens through the container so it is never paused) |

Screen (sessions 2–3):

| File | Holds |
|---|---|
| `presentation/shared/equalizer_controller.dart` | `EqualizerSlot`, `eqFrequencyLabel` ("230", "3.6k"), `equalizerSlots` (null for an empty slot; "31–63" for a shared one), `eqWithSlot` / `eqWithPreset` / `eqWithEnabled` / `eqReset`, `eqPresetName`, `eqName` ("Custom"), `equalizerSummary`, `eqGainText` |
| `presentation/shared/equalizer_page.dart` | `EqualizerPage(base)`: the current output's settings on the device's bands; every change stored at once; "Saved for …" opens Output below [base] |
| `presentation/studio/studio_equalizer_view.dart` | `B-S50-Equalizer`: `StudioEqualizerView` (`EqualizerValues`, `EqualizerActions`), `EqualizerOutputLink`, `EqualizerBands` (scale, seven slots, 48 px targets centred on each slot), `EqualizerBandTarget` (tap / drag in whole dB; screen-reader slider, 1 dB steps), `EqualizerBandPainter`, `EqualizerResetButton`; no Bass boost / Wider stereo (ADR-008); fills `text-2` (§2.2) |

The Studio tab's card and Studio Settings' Equalizer row show the current output's curve and name ("Warm, for Studio Buds"; "Warm" / "Off").

## Playback settings — gapless, speed, normalise volume (WI-042)

Engine (session 1):

| File | Holds |
|---|---|
| `domain/loudness.dart` | `NormalisedGain` (player `volume` ≤ 1, loudness-enhancer `boostDb` ≥ 0), `Loudness.of(ReplayGain, preferAlbum:)`: album or track gain (the other when missing), clipping protection at the tag's peak, boost capped at 12 dB, volume at least 0.01; `DeviceLoudness` (port: `setBoost`) |
| `data/android_device_loudness.dart` | `AndroidDeviceLoudness`: just_audio's `AndroidLoudnessEnhancer` (its `effect` sits in the player's `AudioPipeline` after the equalizer, `audio_startup.dart`); 0 dB turns it off |
| `domain/playback_engine.dart`, `data/just_audio_engine.dart` | `setSpeed` (pitch kept), `autoAdvances` (the index the engine moved to because an item ended: just_audio's `autoAdvance` discontinuity) |
| `data/media_items.dart` | `rgTrackGain`, `rgTrackPeak`, `rgAlbumGain`, `rgAlbumPeak` extras; `OffbeatMediaItems.replayGainOf` |
| `data/offbeat_audio_handler.dart` | `setSpeed` (0.5–2.0; `playbackState.speed`), `setNormaliseVolume` (volume = sleep fade × duck × gain; the album gain while a queue started from an album plays unshuffled), `setGapless` (off: a `songGap` of 2 s when an item ends into the next; `playbackState` stays playing at speed 0; play, pause, stop, seek, skip, a new queue, an interruption end it) |
| `data/playback_settings_providers.dart` (+ `.g.dart`) | `playbackSettingsSyncProvider` (read by start-up's `appReady`: the stored speed, normalise and gapless now and on every change) |
