import 'package:flutter/material.dart';

/// The small animated bars that mark the track that is playing (`kit.js`
/// `K.eqBars`): three 3 px bars, 2 apart, [size] tall, in the accent.
///
/// Each bar scales between 35 % and 100 % of its height and back over
/// [period], ease-in-out, the second and third bars 0.3 s and 0.15 s
/// behind the first (the design's `@keyframes eq`).
///
/// - [playing] false: the bars stop where they are.
/// - Reduce motion: no animation; the bars stand at full height, as the
///   design's `prefers-reduced-motion` rule leaves them.
///
/// Hidden from screen readers: the row that shows them says "Now playing".
class OffbeatEqBars extends StatefulWidget {
  const OffbeatEqBars({
    super.key,
    this.playing = true,
    this.size = 16,
    this.color,
  });

  final bool playing;

  /// Height of the bars (`kit.js`: 16).
  final double size;

  /// Bar colour; the accent (`colorScheme.primary`) by default.
  final Color? color;

  static const double barWidth = 3;
  static const double gap = 2;
  static const double barRadius = 2;
  static const Duration period = Duration(milliseconds: 900);

  /// Start delay of each bar, in seconds.
  static const List<double> delays = [0, 0.3, 0.15];

  /// Smallest scale of a bar.
  static const double minScale = 0.35;

  /// Width of the three bars together.
  static const double width = barWidth * 3 + gap * 2;

  /// Scale (0.35–1) of [bar] at [seconds] into the animation.
  static double scaleAt(double seconds, int bar) {
    final periodSeconds =
        period.inMicroseconds / Duration.microsecondsPerSecond;
    var phase = ((seconds - delays[bar]) / periodSeconds) % 1;
    if (phase < 0) phase += 1;
    // Keyframes 0 % → 50 % → 100 %: 0.35 → 1 → 0.35, ease-in-out each half.
    final half = phase < 0.5 ? phase / 0.5 : (phase - 0.5) / 0.5;
    final eased = Curves.easeInOut.transform(half);
    return phase < 0.5
        ? minScale + (1 - minScale) * eased
        : 1 - (1 - minScale) * eased;
  }

  @override
  State<OffbeatEqBars> createState() => _OffbeatEqBarsState();
}

class _OffbeatEqBarsState extends State<OffbeatEqBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: OffbeatEqBars.period,
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sync();
  }

  @override
  void didUpdateWidget(OffbeatEqBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final animate = widget.playing && !_reduceMotion;
    if (animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(OffbeatEqBars.width, widget.size),
          painter: _EqBarsPainter(
            animation: _controller,
            still: _reduceMotion,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _EqBarsPainter extends CustomPainter {
  _EqBarsPainter({
    required this.animation,
    required this.still,
    required this.color,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool still;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final seconds =
        animation.value *
        OffbeatEqBars.period.inMicroseconds /
        Duration.microsecondsPerSecond;
    final paint = Paint()..color = color;
    for (var i = 0; i < 3; i++) {
      final scale = still ? 1.0 : OffbeatEqBars.scaleAt(seconds, i);
      final h = size.height * scale;
      final left = i * (OffbeatEqBars.barWidth + OffbeatEqBars.gap);
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          size.height - h,
          left + OffbeatEqBars.barWidth,
          size.height,
          const Radius.circular(OffbeatEqBars.barRadius),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_EqBarsPainter old) =>
      old.animation != animation || old.still != still || old.color != color;
}
