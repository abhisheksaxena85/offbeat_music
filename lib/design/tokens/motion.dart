import 'package:flutter/animation.dart';

/// Motion tokens (`design-direction.md` §6).
abstract final class OffbeatMotion {
  /// Presses, toggles. Also the fade that replaces motion when the system
  /// asks to reduce motion.
  static const Duration micro = Duration(milliseconds: 120);

  /// Sheets, tab changes. Uses [curve].
  static const Duration standard = Duration(milliseconds: 220);

  /// Dock sleeve expanding into the player. Uses [curve].
  static const Duration emphasis = Duration(milliseconds: 360);

  /// Accent and glow cross-fade on track change.
  static const Duration colour = Duration(milliseconds: 600);

  /// `cubic-bezier(.2, 0, 0, 1)`, for [standard] and [emphasis].
  static const Curve curve = Cubic(0.2, 0, 0, 1);
}
