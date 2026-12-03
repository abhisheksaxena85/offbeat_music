// How the Studio visualizer's bars move (WI-060, S-39, ADR-011): the
// playing track's spectrum (WI-059) sampled at each screen frame and eased;
// the waveform envelope (WI-036) at low height while the spectrum is being
// made, then a cross-fade to it; a low resting line when paused; under
// reduce motion, at most 4 updates a second, each faded in. Pure Dart.

import 'dart:math' as math;

import '../../domain/spectrum.dart';

/// What the bars are drawn from at one moment.
final class VisualizerInput {
  const VisualizerInput({
    required this.position,
    required this.playing,
    this.spectrum,
    this.waveform,
    this.duration,
  });

  /// The playing track's spectrum; null until it is made (or when it
  /// cannot be).
  final Spectrum? spectrum;

  /// The playing track's waveform levels (0–1, start to end); null until
  /// made.
  final List<double>? waveform;

  /// Where playback is now.
  final Duration position;

  /// The track's length; null or zero when unknown.
  final Duration? duration;

  /// False: the bars settle to the resting line.
  final bool playing;
}

/// The bars' levels (0–1 each, low band first) from one screen frame to the
/// next. [advance] moves them on by the time since the last frame; the
/// painter reads [levels] (and, under reduce motion, [previous] faded out
/// by [fade]).
final class VisualizerMotion {
  VisualizerMotion();

  static const int bands = Spectrum.bands;

  /// How fast a bar rises to a louder band and falls back (time constants:
  /// after one, 63 % of the way). Rising fast keeps beats on time; falling
  /// slower keeps the bars from flickering at 20 frames a second.
  static const Duration attack = Duration(milliseconds: 40);
  static const Duration release = Duration(milliseconds: 140);

  /// How fast the bars sink to the resting line when paused.
  static const Duration settle = Duration(milliseconds: 260);

  /// From the waveform to the spectrum once it arrives.
  static const Duration crossFade = Duration(milliseconds: 600);

  /// Reduce motion: the bars change at most once per [reducedStep] (4 a
  /// second) and each change fades in over [reducedFade].
  static const Duration reducedStep = Duration(milliseconds: 250);
  static const Duration reducedFade = Duration(milliseconds: 200);

  /// Highest level of the waveform stand-in: low, so it reads as waiting.
  static const double fallbackHeight = 0.32;

  /// The stand-in's level with no waveform yet (a still, low arch).
  static const double fallbackFlat = 0.4;

  /// Spectrum levels are raised to this power so quiet bands sink and the
  /// loud ones stand out (each track's loudest band is 1, WI-059).
  static const double contrast = 1.5;

  /// Below this every bar counts as resting.
  static const double restEpsilon = 0.002;

  /// The bars as drawn.
  List<double> get levels => _levels;
  final List<double> _levels = List.filled(bands, 0);

  /// Reduce motion: the bars before the last change, drawn fading out as
  /// [fade] goes from 0 to 1. Without reduce motion [fade] stays 1.
  List<double> get previous => _previous;
  final List<double> _previous = List.filled(bands, 0);
  double get fade => _fade;
  double _fade = 1;

  /// How much of the target is the spectrum (0: all waveform, 1: all
  /// spectrum).
  double get spectrumMix => _mix;
  double _mix = 0;

  /// Paused, at the resting line and done fading: nothing moves until the
  /// input changes, so the screen need not draw frames.
  bool get settled => _settled;
  bool _settled = true;

  final List<double> _target = List.filled(bands, 0);
  final List<double> _sample = List.filled(bands, 0);

  /// Time since the last reduce-motion change; null: change at once.
  Duration? _sinceStep;

  /// Moves the bars on by [elapsed] towards what [input] shows.
  void advance(
    Duration elapsed,
    VisualizerInput input, {
    required bool reduceMotion,
  }) {
    final dt = elapsed.isNegative ? Duration.zero : elapsed;
    final spectrum = input.spectrum;
    _mix = spectrum == null
        ? 0
        : math.min(1, _mix + _fraction(dt, crossFade, linear: true));
    _targetOf(input);

    if (reduceMotion) {
      _fade = math.min(1, _fade + _fraction(dt, reducedFade, linear: true));
      final since = _sinceStep == null ? null : _sinceStep! + dt;
      if (since == null || since >= reducedStep) {
        if (!_same(_levels, _target)) {
          _previous.setAll(0, _levels);
          _levels.setAll(0, _target);
          _fade = 0;
        }
        _sinceStep = Duration.zero;
      } else {
        _sinceStep = since;
      }
    } else {
      _sinceStep = null;
      _fade = 1;
      for (var b = 0; b < bands; b++) {
        final target = _target[b];
        final level = _levels[b];
        final tau = !input.playing
            ? settle
            : target > level
            ? attack
            : release;
        _levels[b] = level + (target - level) * _fraction(dt, tau);
      }
    }

    _settled =
        !input.playing &&
        _fade >= 1 &&
        _levels.every((level) => level < restEpsilon);
    // Exactly on the resting line once there.
    if (_settled) _levels.fillRange(0, bands, 0);
  }

  void _targetOf(VisualizerInput input) {
    if (!input.playing) {
      _target.fillRange(0, bands, 0);
      return;
    }
    _fallback(input, _target);
    final spectrum = input.spectrum;
    if (spectrum == null || _mix <= 0) return;
    spectrum.sample(input.position, _sample);
    for (var b = 0; b < bands; b++) {
      final level = math.pow(_sample[b].clamp(0.0, 1.0), contrast).toDouble();
      _target[b] = _target[b] + (level - _target[b]) * _mix;
    }
  }

  /// The waveform stand-in: an arch (tallest in the middle, as the design's
  /// bars) scaled by the loudness at [VisualizerInput.position], with a slow
  /// ripple along it so it breathes with the music, never above
  /// [fallbackHeight].
  static void _fallback(VisualizerInput input, List<double> out) {
    final loudness = waveformAt(input.waveform, input.position, input.duration);
    final seconds = input.position.inMicroseconds / 1e6;
    for (var b = 0; b < bands; b++) {
      final arch = math.sin((b + 0.5) / bands * math.pi);
      final ripple = 0.85 + 0.15 * math.sin(seconds * 2 * math.pi * 0.6 + b);
      out[b] = fallbackHeight * loudness * arch * ripple;
    }
  }

  /// The waveform's loudness (0–1) at [position] of a track [duration]
  /// long, between its two nearest levels; [fallbackFlat] when there is no
  /// waveform or length.
  static double waveformAt(
    List<double>? waveform,
    Duration position,
    Duration? duration,
  ) {
    if (waveform == null ||
        waveform.isEmpty ||
        duration == null ||
        duration <= Duration.zero) {
      return fallbackFlat;
    }
    final at =
        (position.inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0) *
            waveform.length -
        0.5;
    if (at <= 0) return waveform.first.clamp(0.0, 1.0);
    if (at >= waveform.length - 1) return waveform.last.clamp(0.0, 1.0);
    final i = at.floor();
    final t = at - i;
    return (waveform[i] * (1 - t) + waveform[i + 1] * t).clamp(0.0, 1.0);
  }

  /// The share of the way to the target covered in [dt]: exponential with
  /// time constant [tau], or straight ([linear]) over [tau].
  static double _fraction(Duration dt, Duration tau, {bool linear = false}) {
    if (tau <= Duration.zero) return 1;
    final ratio = dt.inMicroseconds / tau.inMicroseconds;
    return linear ? ratio : 1 - math.exp(-ratio);
  }

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > restEpsilon) return false;
    }
    return true;
  }
}
