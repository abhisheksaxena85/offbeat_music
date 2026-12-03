import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'visualizer_controller.dart';
import 'visualizer_motion.dart';

/// The Studio visualizer's bars (WI-060, `B-S39-Visualizer`): 24 bars 8 px
/// wide, 6 apart, rounded, centred both ways, in the accent, each more
/// opaque as it rises (45 % at rest to 100 %).
///
/// Each screen frame (a [Ticker]) the bars sample [feed] at the playback
/// position ([VisualizerFeed.positionAt] with [now]) and move as
/// [VisualizerMotion] says. The ticker stops once paused bars have settled,
/// and Flutter mutes it while the screen is hidden (another route on top,
/// the app in the background), so nothing is sampled then.
///
/// Hidden from screen readers (the design's `aria-hidden`).
class VisualizerBars extends StatefulWidget {
  const VisualizerBars({
    super.key,
    required this.feed,
    required this.now,
    this.color,
  });

  final VisualizerFeed feed;

  /// The playback clock's time (`playbackClockProvider`).
  final DateTime Function() now;

  /// Bar colour; the accent (`colorScheme.primary`) by default.
  final Color? color;

  static const double barWidth = 8;
  static const double gap = 6;
  static const double radius = 4;

  /// The tallest bar (the design's bars reach 300 px).
  static const double maxBarHeight = 300;

  /// A bar at rest: a dot as tall as it is wide, so paused bars form a low
  /// line.
  static const double restHeight = barWidth;

  /// Opacity of a bar at rest; full at the top.
  static const double minOpacity = 0.45;

  /// Width of the 24 bars together.
  static const double width =
      VisualizerMotion.bands * barWidth + (VisualizerMotion.bands - 1) * gap;

  /// Least space beside the bars; a phone narrower than [width] plus twice
  /// this narrows the bars and gaps together.
  static const double sideMargin = 20;

  /// How much the row is narrowed in a box [available] wide (1: not).
  static double widthScaleOf(double available) {
    final room = available - 2 * sideMargin;
    if (room >= width) return 1;
    return room <= 0 ? 0 : room / width;
  }

  /// Height of a bar at [level] (0–1) in a box [available] tall.
  static double heightOf(double level, double available) {
    final top = available < maxBarHeight ? available : maxBarHeight;
    if (top <= restHeight) return top;
    return restHeight + (top - restHeight) * level.clamp(0.0, 1.0);
  }

  /// Opacity of a bar at [level].
  static double opacityOf(double level) =>
      minOpacity + (1 - minOpacity) * level.clamp(0.0, 1.0);

  @override
  State<VisualizerBars> createState() => VisualizerBarsState();
}

/// Public for tests: [motion] shows where the bars are.
class VisualizerBarsState extends State<VisualizerBars>
    with SingleTickerProviderStateMixin {
  final VisualizerMotion motion = VisualizerMotion();
  final _repaint = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  bool _reduceMotion = false;

  /// Whether frames are being sampled (for tests).
  bool get sampling => _ticker.isActive && !_ticker.muted;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sync();
  }

  @override
  void didUpdateWidget(VisualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Runs the ticker while there is anything to move.
  void _sync() {
    if (widget.feed.playing || !motion.settled) {
      if (!_ticker.isActive) {
        _last = Duration.zero;
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    final dt = elapsed - _last;
    _last = elapsed;
    final feed = widget.feed;
    motion.advance(
      dt,
      VisualizerInput(
        spectrum: feed.spectrum,
        waveform: feed.waveform,
        position: feed.positionAt(widget.now()),
        duration: feed.duration,
        playing: feed.playing,
      ),
      reduceMotion: _reduceMotion,
    );
    _repaint.value++;
    if (!feed.playing && motion.settled) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.expand(
          child: CustomPaint(
            painter: _BarsPainter(
              motion: motion,
              color: color,
              repaint: _repaint,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.motion,
    required this.color,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final VisualizerMotion motion;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = motion.fade;
    if (fade < 1) _bars(canvas, size, motion.previous, 1 - fade);
    _bars(canvas, size, motion.levels, fade);
  }

  void _bars(Canvas canvas, Size size, List<double> levels, double alpha) {
    if (alpha <= 0) return;
    final scale = VisualizerBars.widthScaleOf(size.width);
    final barWidth = VisualizerBars.barWidth * scale;
    final step = (VisualizerBars.barWidth + VisualizerBars.gap) * scale;
    final left = (size.width - VisualizerBars.width * scale) / 2;
    final middle = size.height / 2;
    final radius = Radius.circular(barWidth / 2);
    final paint = Paint();
    for (var b = 0; b < levels.length; b++) {
      final level = levels[b];
      final h = VisualizerBars.heightOf(level, size.height);
      final x = left + b * step;
      paint.color = color.withValues(
        alpha: color.a * VisualizerBars.opacityOf(level) * alpha,
      );
      canvas.drawRRect(
        RRect.fromLTRBR(
          x,
          middle - h / 2,
          x + barWidth,
          middle + h / 2,
          radius,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.motion != motion || old.color != color;
}
