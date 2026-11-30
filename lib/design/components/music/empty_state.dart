import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../icons/offbeat_icon.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/colors.dart';
import '../../tokens/radii.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';

/// Empty or error block (artboard S-72 "Empty library"): an illustration,
/// a heading in display-m, a line of body text in `text-2`, and the actions
/// stacked full width, left aligned. Empty screens say what to do next;
/// errors say what happened and how to fix it (`design-direction.md` §8).
///
/// Copy comes from the caller, localised (`app_en.arb`: the S-72 strings,
/// `errorState…`).
class OffbeatEmptyState extends StatelessWidget {
  /// An empty place: three outlined sleeves above the copy.
  const OffbeatEmptyState({
    super.key,
    required this.title,
    this.body,
    this.actions = const [],
    this.art = const OffbeatGhostSleeves(),
    this.padding = defaultPadding,
  }) : isError = false,
       icon = null;

  /// Something failed: an icon above the copy, and the heading is announced
  /// when the block appears.
  const OffbeatEmptyState.error({
    super.key,
    required this.title,
    this.body,
    this.actions = const [],
    IconData this.icon = OffbeatIcons.info,
    this.padding = defaultPadding,
  }) : art = const SizedBox.shrink(),
       isError = true;

  final String title;
  final String? body;

  /// Usually pills: the primary action first.
  final List<Widget> actions;

  final Widget art;
  final EdgeInsets padding;
  final bool isError;

  /// The error's icon; null for an empty place.
  final IconData? icon;

  /// `kit.js`: padding 56 at the top, the screen margin at the sides.
  static const EdgeInsets defaultPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s56,
    OffbeatSpacing.screenMargin,
    0,
  );

  /// Gap between the parts (`gap: 12px`).
  static const double gap = OffbeatSpacing.s12;

  /// Extra space above the heading and above the actions (`margin-top`).
  static const double extraGap = OffbeatSpacing.s12;

  /// Gap between stacked actions.
  static const double actionGap = 10;

  /// Size of the error icon.
  static const double errorIconSize = 40;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final heading = Semantics(
      header: true,
      liveRegion: isError,
      child: Text(title, style: OffbeatType.displayM.copyWith(color: c.text1)),
    );
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isError)
            OffbeatIcon(icon!, size: errorIconSize, color: c.text2)
          else
            ExcludeSemantics(child: art),
          const SizedBox(height: gap + extraGap),
          heading,
          if (body != null) ...[
            const SizedBox(height: gap),
            Text(
              body!,
              style: OffbeatType.bodyL.copyWith(
                fontWeight: FontWeight.w400,
                color: c.text2,
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: gap + extraGap),
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(height: actionGap),
              SizedBox(width: double.infinity, child: actions[i]),
            ],
          ],
        ],
      ),
    );
  }
}

/// The empty-library illustration (S-72): three 96 px sleeves outlined with
/// a 2 px dashed line (`text-1` at 24 %) on `bg`, turned −8°, 6° and 0°,
/// in a 220 × 120 box.
class OffbeatGhostSleeves extends StatelessWidget {
  const OffbeatGhostSleeves({super.key});

  static const Size size = Size(220, 120);
  static const double sleeve = 96;
  static const double top = 10;
  static const double lineOpacity = 0.24;
  static const double lineWidth = 2;

  /// Dash and gap of the outline.
  static const double dash = 6;
  static const double dashGap = 4;

  /// Left edge and turn (degrees) of each sleeve, back to front.
  static const List<(double, double)> sleeves = [(0, -8), (110, 6), (55, 0)];

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        children: [
          for (final (left, turn) in sleeves)
            Positioned(
              left: left,
              top: top,
              width: sleeve,
              height: sleeve,
              child: Transform.rotate(
                angle: turn * math.pi / 180,
                child: CustomPaint(
                  painter: _DashedSleevePainter(
                    fill: c.bg,
                    line: c.text1.withValues(alpha: lineOpacity),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashedSleevePainter extends CustomPainter {
  _DashedSleevePainter({required this.fill, required this.line});

  final Color fill;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(OffbeatRadii.sleeveLarge),
    );
    canvas.drawRRect(outer, Paint()..color = fill);
    // The CSS border is inside the box: stroke along a path inset by half
    // the line.
    const half = OffbeatGhostSleeves.lineWidth / 2;
    final path = Path()..addRRect(outer.deflate(half));
    final paint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = OffbeatGhostSleeves.lineWidth;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = math.min(d + OffbeatGhostSleeves.dash, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d = end + OffbeatGhostSleeves.dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedSleevePainter old) =>
      old.fill != fill || old.line != line;
}
