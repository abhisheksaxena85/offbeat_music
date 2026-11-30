import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show Brightness;

/// Elevation and translucency (`design-direction.md` §4).
///
/// On dark, depth comes from surface steps, a hairline and background blur;
/// there are no drop shadows. On light, only the dock and sheets get
/// [lightFloatingShadow].
abstract final class OffbeatElevation {
  /// Background blur behind the dock and sheet headers (CSS `blur(24px)`,
  /// a Gaussian standard deviation of 24).
  static const double floatingBlurSigma = 24;

  /// Opacity of `surface-2` on the dock and sheet headers. With "reduce
  /// transparency" on they are solid instead.
  static const double floatingSurfaceOpacity = 0.78;

  /// `0 8 24, Ink at 12 %` (0x1F = 31/255), for the dock and sheets in the
  /// light theme.
  static const List<BoxShadow> lightFloatingShadow = [
    BoxShadow(color: Color(0x1F171411), offset: Offset(0, 8), blurRadius: 24),
  ];

  /// Shadow for the dock and sheets: none on dark, [lightFloatingShadow] on
  /// light.
  static List<BoxShadow> floatingShadow(Brightness brightness) =>
      brightness == Brightness.light ? lightFloatingShadow : const [];
}
