import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import 'filled_glyphs.dart';

/// One Lucide icon (`design-direction.md` §5): 2 px stroke on a 24 px grid,
/// round caps and joins, outline by default.
///
/// With [filled] it draws the filled shape §5 uses for the "on" state of a
/// control (liked, play and pause, skip); only the icons in [FilledGlyphs]
/// have one. Asking for another icon filled is a programming error (assert)
/// and draws the outline in release builds.
///
/// The colour defaults to the ambient [IconTheme], then `text-1`.
/// Decorative unless [semanticLabel] is given; icon-only buttons put their
/// label on the button instead.
class OffbeatIcon extends StatelessWidget {
  const OffbeatIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.filled = false,
    this.semanticLabel,
  });

  /// An icon from `OffbeatIcons`.
  final IconData icon;

  /// Edge of the square the icon fills, in logical pixels.
  final double size;

  final Color? color;

  /// Draw the filled shape (only for the icons in [FilledGlyphs]).
  final bool filled;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final color =
        this.color ??
        IconTheme.of(context).color ??
        Theme.of(context).extension<OffbeatColors>()!.text1;
    assert(
      !filled || FilledGlyphs.has(icon),
      'No filled shape for this icon; see FilledGlyphs.icons.',
    );
    if (filled && FilledGlyphs.has(icon)) {
      return Semantics(
        label: semanticLabel,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: FilledGlyphPainter(icon: icon, color: color),
          ),
        ),
      );
    }
    return Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
  }
}

/// Paints the [FilledGlyphs] shape of [icon] filled and stroked in [color],
/// scaled from the 24-unit grid to the paint area.
class FilledGlyphPainter extends CustomPainter {
  FilledGlyphPainter({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = FilledGlyphs.pathFor(icon);
    if (path == null) return;
    canvas.save();
    canvas.scale(size.width / LucideGrid.size, size.height / LucideGrid.size);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = LucideGrid.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(FilledGlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.icon != icon;
}
