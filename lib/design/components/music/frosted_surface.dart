import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import '../../tokens/elevation.dart';

/// `surface-2` at 78 % over a 24 px background blur: the dock and sheet
/// headers (`design-direction.md` §4, "Translucency"). Solid `surface-2`
/// when transparency should be reduced ([reduceTransparencyOf]).
class OffbeatFrostedSurface extends StatelessWidget {
  const OffbeatFrostedSurface({super.key, required this.child});

  final Widget child;

  /// Whether floating surfaces should be solid.
  ///
  /// Flutter (3.47) does not pass the platform's "Reduce transparency"
  /// setting to apps, so this follows the closest setting it does pass:
  /// "Increase contrast" on iOS, "High-contrast text" on Android
  /// (`MediaQuery.highContrast`). Logged in WI-018 for a native reading.
  static bool reduceTransparencyOf(BuildContext context) =>
      MediaQuery.maybeHighContrastOf(context) ?? false;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    if (reduceTransparencyOf(context)) {
      return ColoredBox(color: c.surface2, child: child);
    }
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: OffbeatElevation.floatingBlurSigma,
          sigmaY: OffbeatElevation.floatingBlurSigma,
        ),
        child: ColoredBox(
          color: c.surface2.withValues(
            alpha: OffbeatElevation.floatingSurfaceOpacity,
          ),
          child: child,
        ),
      ),
    );
  }
}
