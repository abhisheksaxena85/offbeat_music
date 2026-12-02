import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../tokens/radii.dart';

/// How round sleeves and artwork are drawn (S-61 "Sleeve corners", WI-039):
/// [scale] times the §4 sleeve radii (`OffbeatRadii.sleeveFor`), carried by
/// the theme so every sleeve follows the setting at once. 0 is square, 1
/// the design's radii (the default; a theme without this extension reads
/// as 1), 2 rounder. Artist pictures stay circles; controls are unchanged
/// ("square is music, round is control").
@immutable
class OffbeatSleeveShape extends ThemeExtension<OffbeatSleeveShape> {
  const OffbeatSleeveShape({this.scale = 1}) : assert(scale >= 0);

  final double scale;

  /// The scale of the theme around [context].
  static double scaleOf(BuildContext context) =>
      Theme.of(context).extension<OffbeatSleeveShape>()?.scale ?? 1;

  /// Corner radius for a sleeve whose edge is [size], in the theme around
  /// [context]: [OffbeatRadii.sleeveFor] × [scale].
  static double radiusOf(BuildContext context, double size) =>
      OffbeatRadii.sleeveFor(size) * scaleOf(context);

  @override
  OffbeatSleeveShape copyWith({double? scale}) =>
      OffbeatSleeveShape(scale: scale ?? this.scale);

  @override
  OffbeatSleeveShape lerp(covariant OffbeatSleeveShape? other, double t) {
    if (other == null) return this;
    return OffbeatSleeveShape(scale: lerpDouble(scale, other.scale, t)!);
  }

  @override
  bool operator ==(Object other) =>
      other is OffbeatSleeveShape && other.scale == scale;

  @override
  int get hashCode => scale.hashCode;
}
