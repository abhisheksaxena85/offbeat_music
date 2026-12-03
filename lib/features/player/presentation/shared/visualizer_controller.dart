import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/playback_providers.dart';
import '../../data/spectrum_providers.dart';
import '../../domain/playback_progress.dart';
import '../../domain/spectrum.dart';
import 'now_playing_controller.dart';

part 'visualizer_controller.g.dart';

// The Studio visualizer's data (WI-060, S-39, ADR-011). While the
// visualizer watches [visualizerFeedProvider], WI-059's scheduler makes the
// spectra of the playing song and then the next one (cancelling a skipped
// one); when it closes, the scheduler stops. Each screen frame the bars
// read the position from the feed's anchor and the playback clock, so they
// move at the screen's rate, not at the seek bar's 5 ticks a second.

/// What the visualizer draws from: the playing track's spectrum and
/// waveform (each null until made) and where playback was at the last
/// player event, to estimate the position at any moment.
final class VisualizerFeed {
  const VisualizerFeed({
    required this.updatePosition,
    required this.updateTime,
    required this.playing,
    this.advancing = false,
    this.speed = 1,
    this.duration,
    this.spectrum,
    this.waveform,
  });

  /// Nothing plays.
  static final none = VisualizerFeed(
    updatePosition: Duration.zero,
    updateTime: DateTime.utc(2000),
    playing: false,
  );

  final Spectrum? spectrum;
  final List<double>? waveform;

  /// The position at [updateTime] (the player's last event).
  final Duration updatePosition;
  final DateTime updateTime;

  /// The transport says playing (also while loading or buffering): the bars
  /// move; false: they settle to the resting line.
  final bool playing;

  /// Playing and ready: the position moves on with time.
  final bool advancing;
  final double speed;
  final Duration? duration;

  /// The position at [now] (the playback clock's time).
  Duration positionAt(DateTime now) => PlaybackProgress.estimate(
    updatePosition: updatePosition,
    updateTime: updateTime,
    now: now,
    advancing: advancing,
    speed: speed,
    duration: duration,
  );

  @override
  bool operator ==(Object other) =>
      other is VisualizerFeed &&
      other.spectrum == spectrum &&
      other.waveform == waveform &&
      other.updatePosition == updatePosition &&
      other.updateTime == updateTime &&
      other.playing == playing &&
      other.advancing == advancing &&
      other.speed == speed &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(
    spectrum,
    waveform,
    updatePosition,
    updateTime,
    playing,
    advancing,
    speed,
    duration,
  );
}

/// The playing track's spectrum while the visualizer is open; null until
/// made, when it cannot be, or when nothing plays. Watching it keeps the
/// scheduler going for the playing and the next song (WI-059).
@riverpod
Spectrum? visualizerSpectrum(Ref ref) {
  ref.listen(spectrumSchedulingProvider, (_, _) {});
  final id = ref.watch(nowPlayingTrackProvider.select((t) => t?.trackId));
  if (id == null) return null;
  return ref.watch(trackSpectrumProvider(id)).value;
}

/// The visualizer's feed for the playing track ([VisualizerFeed.none] when
/// nothing plays).
@riverpod
VisualizerFeed visualizerFeed(Ref ref) {
  final spectrum = ref.watch(visualizerSpectrumProvider);
  final waveform = ref.watch(nowPlayingWaveformProvider);
  final playing = ref.watch(nowPlayingPlayingProvider);
  final duration = ref.watch(currentTrackProvider.select((i) => i?.duration));
  final state = ref.watch(handlerPlaybackStateProvider);
  return VisualizerFeed(
    spectrum: spectrum,
    waveform: waveform,
    updatePosition: state.updatePosition,
    updateTime: state.updateTime,
    playing: playing,
    advancing:
        state.playing && state.processingState == AudioProcessingState.ready,
    speed: state.speed,
    duration: duration,
  );
}
