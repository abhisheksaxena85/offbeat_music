import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../tokens/colors.dart';

/// The glow: a soft radial wash of the playing track's glow colour behind
/// the top of the player and detail headers, fading into `bg`
/// (`design-direction.md` §2.2 step 4; `kit.js` `K.phone`, `glow: true`).
///
/// Paints `bg` and, over it, an ellipse 130 % of the width by 62 % of the
/// height centred at 15 % from the left on the top edge (the design's
/// `radial-gradient(130% 62% at 15% 0%, …)`). The wash is at most
/// [maxOpacity] (60 %) at its centre. The colour is
/// [OffbeatColors.glow], which `themeWithAccent` (WI-016) sets from the
/// artwork.
class OffbeatGlow extends StatelessWidget {
  const OffbeatGlow({super.key, this.child});

  final Widget? child;

  /// Highest opacity of the wash (§2.2: "at most 60 % opacity").
  static const double maxOpacity = 0.6;

  /// Centre of the ellipse, as a share of the width and height.
  static const Offset centre = Offset(0.15, 0);

  /// Radii of the ellipse, as a share of the width and height.
  static const Size radii = Size(1.3, 0.62);

  /// [glow] with its opacity limited to [maxOpacity].
  static Color washOf(Color glow) =>
      glow.withValues(alpha: math.min(glow.a, maxOpacity));

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return CustomPaint(
      painter: _GlowPainter(bg: c.bg, wash: washOf(c.glow)),
      child: child,
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.bg, required this.wash});

  final Color bg;
  final Color wash;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = bg);
    final rx = size.width * OffbeatGlow.radii.width;
    final ry = size.height * OffbeatGlow.radii.height;
    if (rx <= 0 || ry <= 0) return;
    final cx = size.width * OffbeatGlow.centre.dx;
    final cy = size.height * OffbeatGlow.centre.dy;
    // A circle of radius rx, squashed to ry vertically around the centre.
    canvas
      ..save()
      ..clipRect(rect)
      ..translate(cx, cy)
      ..scale(1, ry / rx)
      ..drawCircle(
        Offset.zero,
        rx,
        Paint()
          ..shader = RadialGradient(colors: [wash, wash.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: Offset.zero, radius: rx)),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.bg != bg || old.wash != wash;
}
