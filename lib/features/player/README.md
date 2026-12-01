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
| `shared/now_playing_page.dart` | `NowPlayingPage(mode, base)`: the links (close, album, artist, More options) and the mode's layout |
| `simple/simple_now_playing_view.dart` | `A-S30-NowPlaying`; `SimpleUpNextLine` (session 2) |
| `studio/studio_now_playing_view.dart` | `B-S30-NowPlaying` (session 3): `StudioNowPlayingChips` (quality → Track info, output → Output), the waveform seek (`OffbeatSeekBar.waveform`, plain bar until the waveform is ready), `StudioLyricLine` (→ Lyrics), `StudioTool` ×4 (Up next, Output, Timer, Equalizer; no Visualizer, ADR-008) |

Data and domain added for the screen (WI-036): `domain/lyric_lines.dart` (`LyricLines`: LRC with offsets and repeated tags, plain; current line, one-line preview), `domain/audio_output.dart` (`AudioOutput`, `AudioOutputKind`, `choose`: Bluetooth > USB > wired > other > speaker), `data/audio_output_providers.dart` (audio_session's output devices → `AudioOutput`; `audioOutputsSourceProvider`, `currentAudioOutputProvider`; the Output screen, WI-044, can read the same). Session 4: `domain/waveform.dart` (`WaveformSource`, `Waveforms`: 280 levels, `normalise`), `data/channel_waveform_source.dart` (the Kotlin `WaveformPlugin`, channel `offbeat/waveform`), `data/waveform_cache.dart` (`<app support>/waveforms/`), `data/waveform_providers.dart` (`trackWaveformProvider`). Device check: `test/features/player/device/waveform_harness.dart` with `push_waveform_audio.py`.

Screens never touch the handler: they read the providers and call the
actions. Shuffle and repeat "on" are not drawn in the accent
(`design-direction.md` §2.2 does not list them).
