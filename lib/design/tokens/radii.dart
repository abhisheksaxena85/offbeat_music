import 'package:flutter/painting.dart';

/// Shape by role (`design-direction.md` §4): square is music, round is control.
abstract final class OffbeatRadii {
  /// Sleeve or artwork up to [sleeveSmallMaxSize] pixels.
  static const double sleeveSmall = 6;

  /// Sleeve or artwork larger than [sleeveSmallMaxSize] pixels.
  static const double sleeveLarge = 10;

  /// Largest sleeve edge that still takes [sleeveSmall].
  static const double sleeveSmallMaxSize = 64;

  /// Tiles and cards.
  static const double card = 14;

  /// Inputs.
  static const double input = 16;

  /// Top corners of sheets.
  static const double sheet = 28;

  /// Dock, buttons, chips, sliders: a full pill.
  static const ShapeBorder pill = StadiumBorder();

  /// Artist photos.
  static const ShapeBorder circle = CircleBorder();

  /// Corner radius for a sleeve whose edge is [size] pixels.
  static double sleeveFor(double size) =>
      size <= sleeveSmallMaxSize ? sleeveSmall : sleeveLarge;
}
