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

## Crossfade (WI-043, ADR-006)

Two players behind the one engine the handler drives (WI-043). Played
from the settings by `playbackSettingsSyncProvider` (Studio: the S-51
slider's length; Simple: the S-60 switch with the default 6 s); off by
default (ADR-006). Device check: `test/features/player/device/crossfade_harness.dart`.

| File | Holds |
|---|---|
| `domain/crossfade.dart` | `Crossfade`: equal-power curves (`fadeIn` = sin, `fadeOut` = cos of t·π/2), lengths 1–12 s, `plan` (start = length + 100 ms before the end, in real time at the current speed; a short song fades over half its length; past the start, at once over what is left); `CrossfadePlan`; `playsGapless` + `AlbumPlace` (with gapless on, the next track of the same album and disc does not fade) |
| `data/crossfade_engine.dart` | `CrossfadePlayer` (an engine with its own equalizer and loudness enhancer); `CrossfadeEngine` (a `PlaybackEngine`): off by default (the second player holds nothing, one gapless playlist); on, the standby holds a copy of the queue, play order and modes and waits at the next item; the fade starts the standby at volume 0 and hands over at once (snapshots, position, play order, auto advances follow the incoming player), ramps every 50 ms, then pauses the outgoing player and preloads it with the item after. Equalizer changes go to both players, speed too; volume and loudness boost go to the active player (the incoming one starts from the outgoing one's values). During a fade: `seek` / `setSources` / `stop` / off cut it (`cutRamp` 150 ms down for the outgoing song, up for the incoming one); `pause` holds it on both, `play` goes on; edits reach both players and keep it, except removing or moving the incoming item, which cancels it (`canRevertFade`: the outgoing player is active again, the other one is reloaded once silent). `gaplessBetween` (from the handler) skips the fade into consecutive album tracks |
| `data/offbeat_audio_handler.dart` | `secondPlayer:` builds the `CrossfadeEngine`; `hasCrossfade`, `crossfade`, `setCrossfade(Duration?)`; `removeQueueItemAt` accepts the current (incoming) item while a fade can be cancelled; the same-album rule (`_playsGapless`, asked again on `setGapless`) |
| `data/media_items.dart` | `albumId`, `discNumber`, `trackNumber` extras; `OffbeatMediaItems.albumPlaceOf` |
| `data/audio_startup.dart` | A second just_audio player with its own `AndroidDeviceEqualizer` and `AndroidDeviceLoudness` |

## Output — S-37 (WI-044)

Studio only: a sheet at `…/output` below Now Playing (output chip and
tool), the Studio tab and the Equalizer's "Saved for …". Android lets no
app send its music to another output; the sheet shows where it goes, and
"Choose another device" opens the system's output switcher, which changes
it (session 2). Cast devices on the Wi-Fi are listed under the phone's
outputs since WI-063 (see below).

| File | Holds |
|---|---|
| `domain/output_volume.dart` | `OutputVolume` (step of max, `fraction`, `percent`), `OutputVolumeControl` (port: `watch`, `set`) |
| `data/channel_output_volume.dart` | `ChannelOutputVolume`: the Kotlin `OutputPlugin` (channel `offbeat/output`, events `offbeat/output_volume`; protocol in its doc comment); `watch` asks `volume()` first, then follows the events |
| `domain/output_switcher.dart` | `OutputSwitcher` (port: `show`), `OutputSwitcherPath` (`mediaRouter` API 34+, `systemUi` API 31+, `settingsPanel` API 30, `bluetoothSettings` last fallback) |
| `data/channel_output_switcher.dart` | `ChannelOutputSwitcher`: `showSwitcher` on the same `offbeat/output` channel; answers the path it opened (protocol in its doc comment) |
| `data/output_volume_providers.dart` (+ `.g.dart`) | `outputVolumeControlProvider`, `outputVolumeProvider` (the phone's media volume, live; not retried), `outputSwitcherProvider` |
| `presentation/shared/output_controller.dart` (+ `.g.dart`) | `OutputRow`, `outputRowsOf` (the speaker first, each connected output once, the one in use by `AudioOutput.choose`), `outputRowsProvider`, `outputName` / `outputKindText` / `outputIcon`, `OutputActions.setVolume`, `OutputActions.chooseAnotherDevice` (null when the phone has no switcher) |
| `presentation/shared/output_sheet.dart` | `OutputSheetPage` (modal sheet route), `OutputSheet` (the wiring; the current track's accent through `UpNextAccent`) |
| `presentation/studio/studio_output_view.dart` | `B-S37-OutputDevice`: `StudioOutputView`, `StudioOutputHeader`, `OutputDeviceRow` (in use: check and `text-1` icon, not the accent, §2.2), `OutputChooseAnotherRow` ("Choose another device", drawn as an output row with a plus; not on the artboard), `OutputVolumeRow`, `OutputVolumeSlider` (live while dragging, 48 px target, screen-reader steps), `OutputVolumePainter` |

Kotlin: `android/.../player/OutputPlugin.kt` (`AudioManager` `STREAM_MUSIC`;
a `Settings.System` content observer sends changes; `showSwitcher` tries
MediaRouter2's `showSystemOutputSwitcher()` on API 34+, System UI's media
output dialog broadcast on 31+, Settings' media output panel on 30, then
Bluetooth settings, and logs the path under tag `OffbeatOutput`), added by
`MainActivity`.

## Lyric share card — S-38 (WI-049)

Studio only: a page above the shell at `…/now-playing/lyrics/share`, from
the Lyrics tab's "Share lines". Lines are picked in the Lyrics tab (a long
press picks a line; while one is picked, taps pick and unpick; plain lines
by tap; at most 6); with none picked the card takes three lines from the
line sung now. Share renders the card through its `RepaintBoundary` at 3×
and hands the PNG to the system share sheet.

| File | Holds |
|---|---|
| `presentation/shared/lyrics_controller.dart` (+ `.g.dart`) | also `lyricsSelectionProvider` (`LyricsSelection`: picked indexes, `toggle`, `clear`, `maxLines` 6; empty again when the lyrics change) |
| `presentation/shared/lyric_share_controller.dart` (+ `.g.dart`) | `LyricCardStyle`, `LyricCardFormat` (logical size, `pixelRatio` 3, `pixels`), `LyricCardColors.of` (Sleeve: glow + accent; Reversed: accent + on-accent; Night; Paper), `LyricShare` (`linesFor`, `render`, `fileName`), `imageSharerProvider` (share_plus) |
| `presentation/shared/lyric_share_page.dart` | `LyricSharePage`: style / format state, the lines fixed when it opens, Share (render + share sheet), the inline error |
| `presentation/studio/lyric_share_card.dart` | `LyricShareCard` (`B-S38` card at its format's size; own text style, no text scaling, lines scaled to fit), `LyricShareCardPreview` margins |
| `presentation/studio/studio_lyric_share_view.dart` | `B-S38-LyricShare`: `StudioLyricShareView` (`LyricShareValues`, `LyricShareActions`; on its own `Material`), the scaled rounded preview, the style swatches (radio group), the format chips |

## Car mode — S-40 (WI-044)

Studio only: a page above the shell at `…/car-mode` (from the Studio tab
and Settings), on Now Playing's frame (accent, glow) and controller. The
screen stays on while it is open (`ScreenAwake`, Kotlin `ScreenPlugin`).
Its Up next tile opens Up Next over it (`…/car-mode/up-next`, without the
Sleep timer and Share lines links). No voice search (ADR-008).

| File | Holds |
|---|---|
| `domain/screen_awake.dart` | `ScreenAwake` (port: `keepOn`) |
| `data/channel_screen_awake.dart` | `ChannelScreenAwake`: channel `offbeat/screen`, `keepOn({on})` (protocol in its doc comment) |
| `data/screen_awake_providers.dart` (+ `.g.dart`) | `screenAwakeProvider` |
| `presentation/shared/car_mode_page.dart` | `CarModePage(base)`: keeps the screen on from `initState` to `dispose` (a refusal is ignored), Leave (pop, else `base`), the Now Playing providers and actions, Up next |
| `presentation/studio/studio_car_mode_view.dart` | `B-S40-CarMode`: `StudioCarModeView` (`CarModeValues`, `CarModeActions`; scrolls with large text), `CarModeMetrics`, `CarModeHeader`, `CarModeTitle`, `CarModeProgress` (accent played part; read as "1:24 of 3:42"), `CarModeTransport` (96 / 136 / 96, shrinking together on narrow phones), `CarModeSkipButton`, `CarModeTiles`, `CarModeTile`; "Nothing playing" when nothing is queued |

Kotlin: `android/.../player/ScreenPlugin.kt` (`FLAG_KEEP_SCREEN_ON` on the
activity's window), added by `MainActivity`.

Tag edits (WI-046 session 2): `OffbeatAudioHandler.updateMediaItem` replaces
every queued item with the same id (the current one too, so Now Playing and
the media notification show the new tags; playback is not touched);
`QueueControls.refresh(track)` builds the item and sends it when the song is
queued; `CurrentTrack.updateShouldNotify` counts every new item (`MediaItem
==` compares ids only); `nowPlayingLibraryTrackProvider` reads again when the
item changes.

## WI-052 — songs that cannot be played

| File | Holds |
|---|---|
| `data/playback_notices.dart` (+ `.g.dart`) | `PlaybackNotice` (titles, stopped), `groupPlaybackFailures` (the handler's `failures` grouped: reports less than 400 ms apart make one notice), `playbackNoticesProvider` (keep-alive) |
| `presentation/shared/playback_notice_slot.dart` | `PlaybackNoticeSlot`: the notice above the dock (`DockedShellFrame`) for 6 s, a newer one replacing it; `messageOf` picks one skipped / several skipped / nothing playable |

## WI-058 — Bass boost, Wider stereo, Mono (ADR-011; session 1: services)

| File | Holds |
|---|---|
| `domain/sound_effects.dart` | `SoundEffect` (`bassBoost` 600 / `widerStereo` 700 of 1000, owner decision), `DeviceEffects` (port: `available`, `apply(on)`), `SystemMono` (port: `isOn`, `openSettings`) |
| `data/channel_device_effects.dart` | `ChannelDeviceEffects`: one per player, follows its `androidAudioSessionIdStream` (effects sent to each new session, the replaced one released), calls one at a time, only changes sent; channel `offbeat/effects` (`available`, `apply`, `release`, `state` debug readback; protocol in its doc comment) |
| `data/channel_system_mono.dart` | `ChannelSystemMono`: same channel, `monoAudio`, `openAccessibilitySettings` |
| `data/effects_providers.dart` (+ `.g.dart`) | `availableEffectsProvider` (none when the phone cannot be asked), `currentEffectsProvider` (the current output's `effectSettingProvider`), `effectsSyncProvider` (started by `equalizerSyncProvider` at start-up; plays the current output's effects on both players), `systemMonoProvider`, `monoAudioProvider` (invalidate to read again) |

`audio_startup.dart` gives each of the two players its own `ChannelDeviceEffects`; `CrossfadePlayer.effects`, `CrossfadeEngine.effects` (both players as one), `OffbeatAudioHandler(effects:)`, `availableEffects`, `applyEffects(on)` (only effects the phone has).

Kotlin: `android/.../player/EffectsPlugin.kt` (`BassBoost` and `Virtualizer` per audio session, availability probed on a generated session; `Settings.System` `master_mono`; Accessibility settings), added by `MainActivity`.

Screens (session 2): S-50 (`studio_equalizer_view.dart`) shows `EqualizerValues.effects` — Bass boost, Wider stereo ("For headphones") — as an `OffbeatGroup` of switch rows between the summary and "Reset to flat", only for the effects the phone has (none: no group); `EqualizerPage` reads `availableEffectsProvider` / `currentEffectsProvider` and stores each switch for the current output. They play whether the equalizer is on or off. The Studio tab card and Settings' Equalizer row are unchanged (no room on `B-S14-Studio` / `B-S60-Settings`, WI-058 log).

## WI-059 — Visualizer data: spectrum frames from the file (ADR-011)

No screen yet (the visualizer is WI-060). The spectrum is made from the file, not captured live (Android's `Visualizer` needs the microphone permission).

- Kotlin: `android/.../player/Spectrum.kt` (plain Kotlin, JVM-tested in `android/app/src/test/.../player/SpectrumTest.kt`): Hann FFT (2048 samples up to 48 kHz, doubling with the rate), 20 frames a second, 24 log-spaced bands 40 Hz–16 kHz, scaled to the track's loudest band over 60 dB (silence 0); file format v1 (`"OBSP"`, version, bands, fps, frame count, then 24 bytes a frame). `WaveformPlugin.kt` decodes the whole track (the same extractor / MediaCodec loops as the waveform; MP3 frames packed per codec buffer) on a second worker: `spectrum(uri, path)`, `cancelSpectrum()`.
- Dart: `domain/spectrum.dart` (`Spectrum.decode` refuses other versions; `sample(position, out)` interpolates between frame middles, for a 60 fps animation), `data/channel_spectrum_source.dart`, `data/spectrum_cache.dart` (`<app support>/spectra/<track>_<modified ms>`), `data/spectrum_scheduler.dart` (the playing song first, then the next; a skipped one cancelled; each made once per file version), `data/spectrum_providers.dart` (`trackSpectrumProvider(trackId)`; spectra are made only while `spectrumSchedulingProvider` or `trackSpectrumProvider` is watched).
- Clear cache (Settings → Storage) also empties `spectra/`.
- Timings on the API 37 emulator (5-minute files, owner's limit 15 s): MP3 10.6–11.7 s, FLAC 16/44.1 3.0–3.6 s, FLAC 24/96 7.1–8.4 s; UI thread free. Device harness: `test/features/player/device/spectrum_harness.dart`.

## WI-060 — Visualizer screen (S-39, ADR-011)

Session 1 (bars and sync; the screen, route and entry points follow in session 2):

| File | What it holds |
|---|---|
| `presentation/shared/visualizer_motion.dart` | `VisualizerInput`, `VisualizerMotion` (pure Dart): each screen frame samples the spectrum (`Spectrum.sample`, raised to the power 1.5 for contrast) and eases the 24 bars (40 ms rise, 140 ms fall, 260 ms settle when paused); before the spectrum is ready, the waveform envelope at the position as a low arch (≤ 0.32, slow ripple), then a 600 ms cross-fade to the spectrum; paused: down to the resting line (`settled`); reduce motion: at most one change per 250 ms, each faded in over 200 ms (`previous`, `fade`). `waveformAt` interpolates the 280 waveform levels. |
| `presentation/shared/visualizer_controller.dart` (+ `.g.dart`) | `VisualizerFeed` (spectrum, waveform, the player's last position event, `positionAt(now)`), `visualizerSpectrumProvider` (watching it keeps WI-059's scheduler making the playing and the next song's spectra; closing stops it), `visualizerFeedProvider`. |
| `presentation/shared/visualizer_bars.dart` | `VisualizerBars(feed, now)`: 24 bars 8 px wide, 6 apart, radius 4, centred, up to 300 px, in the accent at 45–100 % opacity by level; a dot (8 px) at rest; a `Ticker` samples each frame, stops once paused bars settle, and is muted by Flutter while hidden. Hidden from screen readers. |

Session 2 (screen, entries, close):

| File | What it holds |
|---|---|
| `presentation/shared/visualizer_page.dart` | `VisualizerPage(base)`: Now Playing's frame (accent, glow), keeps the screen on from `initState` to `dispose` (as Car mode), Close pops (else `base`), play / pause through `NowPlayingActions`, the bars on `visualizerFeedProvider` and the playback clock. Routes: `ShellScreens.visualizer` below each Studio tab (the Studio tab's tile) and below Now Playing (its fifth tool). |
| `presentation/studio/studio_visualizer_view.dart` | `StudioVisualizerView` (`B-S39`): `VisualizerValues`, `VisualizerActions`, `VisualizerMetrics`; close (44 px in a 48 target, 8 from the right), the bars filling the middle, the track line (display-m title, body artist, one line each) and the 60 px `OffbeatPlayPauseButton` (primary fill: accent in dark, Ink with a Bone glyph in light). |

Device check: `test/features/player/device/push_visualizer_audio.py` (3-minute tone stepping band every 2 s) and `visualizer_harness.dart` (the real app with frame timings logged).

## WI-062 — Cast engine (ADR-013)

Session 1 (package, options, discovery and session; the file server and the hand-over follow in sessions 2 and 3). Android only; nothing runs until something watches the providers (WI-063's picker, the hand-over).

| File | What it holds |
|---|---|
| `domain/cast.dart` | `CastDevice` (id, name, model), `CastConnection` (`off`, `connecting`, `connected`, `disconnecting`), `CastSessionState`, `CastService` (port: `start`, `devices()`, `session`, `sessionChanges`, `connect`, `disconnect`) |
| `data/chrome_cast_service.dart` | `ChromeCastService` over `flutter_chrome_cast` 2.0.0 (its platform interfaces injectable for tests): `start` once (Default Media Receiver `CC1AD845`, casting stops when the app is closed; false without Play services, never retried); discovery with an active scan only while `devices()` is listened, shared by listeners; `connect` shows `connecting` at once and ignores an older "no session" the SDK replays meanwhile; `disconnect` stops the receiver's playback too |
| `data/cast_providers.dart` (+ `.g.dart`) | `castServiceProvider` (keep-alive), `castSessionProvider` (now, then every change), `castDevicesProvider` (auto-dispose: the search runs while watched) |

- Kotlin: `android/.../player/CastOptionsProvider.kt`, named in the manifest: Default Media Receiver, no Cast notification and no Cast media session (audio_service's notification will show the remote state), no session resumed after a restart, the receiver app stopped with the session. Needs `play-services-cast-framework:21.5.0` in `android/app/build.gradle.kts` (owner approval 2026-12-04).
- Tests: `test/features/player/data/chrome_cast_service_test.dart` (plugin faked), `cast_providers_test.dart`; `test/features/player/support/fake_cast_service.dart` (`FakeCastService`) for the hand-over and WI-063.

Sessions 2 and 3 (the phone's file server; hand-over and remote control).

| File | What it holds |
|---|---|
| `domain/cast_media_server.dart` | `CastMediaServer` (port: `start`, `serve(entries)`, `stop`), `CastMediaEntry` (key, source, kind audio / image), `CastServedMedia` (content type, castable, URL), `CastServerUnavailable` (`noWifi`, `localNetworkDenied`, …) |
| `data/channel_cast_media_server.dart` | `ChannelCastMediaServer` over channel `offbeat/cast_server` (Kotlin `CastServerPlugin`) |
| `domain/remote_player.dart` | `RemotePlayer` (port: load / append items, play, pause, seek, rate, stop, statuses, positions), `RemoteItem`, `RemoteStatus` |
| `data/chrome_cast_remote_player.dart` | `ChromeCastRemotePlayer` over the plugin's remote media client (append before item 0; positions in whole seconds) |
| `data/cast_engine.dart` | `CastEngine implements PlaybackEngine`: queue, play order, shuffle and repeat in Dart; the receiver holds the current song and, 15 s before its end, the next castable one; songs it cannot play passed over and reported once (`PlaybackFailureCause.notCastable`) |
| `data/cast_handover.dart` | `CastHandover`: connected → server start → `OffbeatAudioHandler.castTo`; otherwise `endCast` → server stop; `problems` (no Wi-Fi, permission refused) for WI-063 |
| `data/cast_providers.dart` | adds `castMediaServerProvider`, `castRemotePlayerProvider`, `castHandoverProvider` (started by watching `castDevicesProvider`) |

- `OffbeatAudioHandler`: `castTo(engine)` pauses the phone and hands over queue, index, position, order, repeat, shuffle and speed; `endCast()` takes them back paused; audio focus, unplugged headphones and the pause between songs are ignored while casting.
- Kotlin: `CastFileServer.kt` (token, ranges, GET / HEAD, Wi-Fi address only; JVM-tested), `CastFormats.kt` (what the Default Media Receiver plays; MP4 by codec, ALAC refused), `CastServerPlugin.kt` (asks `ACCESS_LOCAL_NETWORK` on Android 17 before starting).
- Tests: `cast_engine_test.dart`, `cast_handover_test.dart`, `offbeat_audio_handler_cast_test.dart`, `chrome_cast_remote_player_test.dart`, `channel_cast_media_server_test.dart`; fakes `fake_cast_media_server.dart`, `fake_remote_player.dart`; JVM `android/app/src/test/.../player/CastFileServerTest.kt`, `CastFormatsTest.kt`; device check `test/features/player/device/cast_harness.dart`.

## WI-063 — Cast UI (ADR-013)

S-37 Output lists the Cast devices on the Wi-Fi (searched for only while the sheet is open, on a phone that can cast) and says what is going on; while casting, Now Playing's output chip, the Studio tab's Output tile, Car mode's label and the Studio mini-player name the device.

| File | Holds |
|---|---|
| `domain/cast.dart` | adds the receiver's `volume` / `volumeChanges` / `setVolume` to `CastService`; `CastProblem` (`CastNoWifi`, `CastAccessRefused`, `CastConnectFailed`, `CastConnectionLost`) |
| `data/chrome_cast_service.dart` | the receiver's volume from each session event (the SDK sends none of its own), `setVolume` through `setDeviceVolume` |
| `data/cast_handover.dart` | `connect(device)`: the server first (Android asks Nearby devices there; Wi-Fi checked), then the session (owner decision 2026-12-04); problems typed and told once per attempt; a connected session ending without `disconnecting` is a lost connection |
| `data/cast_providers.dart` | adds `castTargetProvider` (the device while connecting or connected), `castVolumeProvider`, `castAvailableProvider`, `castProblemsProvider` (keep-alive: the latest problem until a new connect, or until the sheet that told it closes) |
| `presentation/shared/cast_picker_controller.dart` (+ `.g.dart`) | `CastPickerController` (tap: connect / stop; `playOnPhone`; `setVolume` in 20 steps; `openSettings`), the 8 s search window and the 300 ms before the Nearby devices reason shows; `castRowsOf`, `castNoticeOf`, `castDeviceIsSpeaker`, `castDeviceIcon`, the rows' and line's words |
| `presentation/studio/studio_output_view.dart` | `CastDeviceRow`, `CastNoticeLine` (a live region; "Open settings" after a refusal), `OutputRowFrame` (shared by the phone's rows, which become buttons back to the phone while casting); the slider's label names the Cast device |
| `presentation/shared/output_sheet.dart` | wires them; the slider sets the Cast device's volume while connected |
| `presentation/shared/now_playing_controller.dart` | `nowPlayingCastTargetProvider` for the chip, the Studio tab and Car mode |

- Tests: `test/features/player/presentation/studio/studio_output_cast_test.dart` (every state in the app on fakes, TalkBack labels, sizes × text 2.0), `shared/cast_picker_controller_test.dart`, `cast_output_screenshots_test.dart` (`docs/features/FEAT-004-studio-extras/screenshots/WI-063/`), WI-063 groups in `cast_handover_test.dart` and `chrome_cast_service_test.dart`; the mini-player in `test/app/shell/studio/studio_dock_test.dart`.
