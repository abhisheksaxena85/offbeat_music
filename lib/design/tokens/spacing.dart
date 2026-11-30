/// Spacing tokens (`design-direction.md` §4): a 4-point grid.
abstract final class OffbeatSpacing {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s56 = 56;

  /// Every step of the grid, smallest first.
  static const List<double> steps = [s4, s8, s12, s16, s20, s24, s32, s40, s56];

  /// Left and right margin of a screen.
  static const double screenMargin = 20;

  /// List row height in Simple mode (Variant A "Acoustic").
  static const double rowHeightSimple = 60;

  /// List row height in Studio mode (Variant B "Studio").
  static const double rowHeightStudio = 52;

  /// Smallest touch target, both sides.
  static const double minTouchTarget = 48;
}
