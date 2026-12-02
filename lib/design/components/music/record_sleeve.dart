import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import 'artwork.dart';
import '../../theme/sleeve_shape.dart';

/// The Album header's art (`gen/s_shared.js` `albumBody`, S-20; WI-034,
/// owner decision 2026-12-01): the sleeve with a record half out of it to
/// the right, the sleeve casting [sleeveShadow] on the record.
///
/// - The record is [recordSize] across, [recordStart] from the sleeve's
///   leading edge and [recordTop] below its top: black vinyl
///   ([recordColour]) with a 1 px groove ([grooveColour]) every
///   [groovePitch] px from the centre, and a centre label
///   [labelShare] of its size across (the design's
///   `radial-gradient(circle, accent 0 17%, …)`, 17 % of the distance to
///   the box's corner) in [OffbeatColors.accentFill], the accent that
///   carries on-accent ink in both themes (the artboard draws the album's
///   accent in both). The record is decoration: it has no semantics.
/// - The sleeve is an [OffbeatArtwork] of [sleeveSize] (placeholder
///   without [image]), read as [semanticLabel].
///
/// The record and the shadow are art, not surfaces: their colours are the
/// design's literal ones and the same in both themes (`design-direction.md`
/// §4's "no drop shadows on dark" is about surfaces; the owner approved this
/// shadow for the sleeve, 2026-12-01).
///
/// The widget is as tall as the sleeve and as wide as the sleeve and record
/// together; the record never reaches past [recordStart] + [recordSize].
class OffbeatRecordSleeve extends StatelessWidget {
  const OffbeatRecordSleeve({
    super.key,
    required this.image,
    this.sleeveSize = simpleSleeveSize,
    this.recordSize = simpleRecordSize,
    this.recordStart = simpleRecordStart,
    this.recordTop = defaultRecordTop,
    this.semanticLabel,
  }) : assert(recordTop + recordSize <= sleeveSize);

  /// Simple's Album (`A-S20-Album`): a 200 px sleeve, a 184 px record 96 px
  /// in.
  static const double simpleSleeveSize = 200;
  static const double simpleRecordSize = 184;
  static const double simpleRecordStart = 96;

  /// Studio's Album (`B-S20-Album`): a 168 px sleeve, a 152 px record 78 px
  /// in.
  static const double studioSleeveSize = 168;
  static const double studioRecordSize = 152;
  static const double studioRecordStart = 78;

  /// The record's top below the sleeve's (both artboards: 8).
  static const double defaultRecordTop = 8;

  /// The vinyl (`#0E0D0C`).
  static const Color recordColour = Color(0xFF0E0D0C);

  /// The grooves (`#26221F`), 1 px wide.
  static const Color grooveColour = Color(0xFF26221F);
  static const double grooveWidth = 1;

  /// One groove every 5 px from the centre (`repeating-radial-gradient(
  /// circle, #26221f 0 1px, #0e0d0c 1px 5px)`).
  static const double groovePitch = 5;

  /// The label's diameter as a share of the record's: 17 % of the distance
  /// from the centre to the corner of the record's box (√2 × the radius),
  /// on both sides.
  static const double labelShare = 0.17 * math.sqrt2;

  /// `box-shadow: 10px 0 24px rgba(0,0,0,.35)` (0x59 = 89/255).
  static const BoxShadow sleeveShadow = BoxShadow(
    color: Color(0x59000000),
    offset: Offset(10, 0),
    blurRadius: 24,
  );

  final ImageProvider? image;
  final double sleeveSize;
  final double recordSize;
  final double recordStart;
  final double recordTop;
  final String? semanticLabel;

  /// The widget's width: the sleeve and the record together.
  double get width => math.max(sleeveSize, recordStart + recordSize);

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return SizedBox(
      width: width,
      height: sleeveSize,
      child: Stack(
        children: [
          PositionedDirectional(
            start: recordStart,
            top: recordTop,
            child: ExcludeSemantics(
              child: CustomPaint(
                size: Size.square(recordSize),
                painter: RecordPainter(label: c.accentFill),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: OffbeatArtwork.borderRadiusFor(
                  sleeveSize,
                  OffbeatArtworkShape.sleeve,
                  scale: OffbeatSleeveShape.scaleOf(context),
                ),
                boxShadow: const [sleeveShadow],
              ),
              child: OffbeatArtwork(
                image: image,
                size: sleeveSize,
                semanticLabel: semanticLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints [OffbeatRecordSleeve]'s record in its box: the vinyl, the grooves
/// and the label in [label].
class RecordPainter extends CustomPainter {
  const RecordPainter({required this.label});

  final Color label;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(
      centre,
      radius,
      Paint()..color = OffbeatRecordSleeve.recordColour,
    );
    final groove = Paint()
      ..color = OffbeatRecordSleeve.grooveColour
      ..style = PaintingStyle.stroke
      ..strokeWidth = OffbeatRecordSleeve.grooveWidth;
    // Each groove fills the ring [k × pitch, k × pitch + 1]; the first is
    // the centre dot, under the label.
    const half = OffbeatRecordSleeve.grooveWidth / 2;
    for (
      var r = OffbeatRecordSleeve.groovePitch + half;
      r + half <= radius;
      r += OffbeatRecordSleeve.groovePitch
    ) {
      canvas.drawCircle(centre, r, groove);
    }
    canvas.drawCircle(
      centre,
      radius * OffbeatRecordSleeve.labelShare,
      Paint()..color = label,
    );
  }

  @override
  bool shouldRepaint(RecordPainter oldDelegate) => oldDelegate.label != label;
}
