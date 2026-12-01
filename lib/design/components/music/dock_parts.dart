import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../icons/offbeat_icon.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/colors.dart';
import '../../tokens/elevation.dart';
import '../../tokens/motion.dart';
import '../controls/control_colors.dart';
import '../controls/pressable.dart';
import 'frosted_surface.dart';

/// How the docks move (`design-direction.md` §6): changes take
/// `motion-standard`; with reduce motion nothing moves and changes are
/// 120 ms fades. Shared by both modes' docks (WI-028, WI-029).
abstract final class OffbeatDockMotion {
  /// Whether the person asked for reduced motion.
  static bool reduceMotionOf(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// How long a movement (a shape morph, a growing pill) takes:
  /// [OffbeatMotion.standard], or nothing with reduce motion.
  static Duration moveDurationOf(BuildContext context) =>
      reduceMotionOf(context) ? Duration.zero : OffbeatMotion.standard;

  /// How long a cross-fade or a colour change takes:
  /// [OffbeatMotion.standard], or [OffbeatMotion.micro] with reduce motion.
  static Duration fadeDurationOf(BuildContext context) =>
      reduceMotionOf(context) ? OffbeatMotion.micro : OffbeatMotion.standard;
}

/// Where the floating docks sit (`kit.js` `dockA`, `dockB`): read by the
/// shells that place them (`SimpleDock`, `StudioDock`) and by screens that
/// keep their last row clear of them (Home, Search), so features need no
/// import from the shells (owner decision 2026-12-01, WI-032).
abstract final class OffbeatDockGeometry {
  /// Gap between the bottom of the screen and either dock (`kit.js`: 22).
  static const double bottomMargin = 22;

  /// Height of Simple's dock bar inside its 1 px edge (`kit.js`: 64).
  static const double simpleBarHeight = 64;

  /// Where a dock's bottom edge sits above the bottom of the screen:
  /// [bottomMargin], or the system navigation bar when that is taller (the
  /// shells raise the dock above it).
  static double bottomOf(BuildContext context) =>
      math.max(bottomMargin, MediaQuery.viewPaddingOf(context).bottom);
}

/// The floating dock's surface (`kit.js` `dockShell`): `surface-2` at 78 %
/// over a 24 px blur ([OffbeatFrostedSurface]; solid with reduce
/// transparency), a 1 px `line` edge drawn over it, and in the light theme
/// the soft shadow, painted outside the bar only, as CSS `box-shadow` does
/// (under a translucent bar a full shadow would show through and darken it).
///
/// [shape] is the outline without a side: a stadium for Simple's dock, a
/// 28 px rounded rectangle for Studio's. [child] sits inside the edge.
class OffbeatDockSurface extends StatelessWidget {
  const OffbeatDockSurface({
    super.key,
    required this.shape,
    required this.child,
  });

  final OutlinedBorder shape;
  final Widget child;

  /// Width of the edge.
  static const double edgeWidth = 1;

  /// Opacity of the accent behind the open tab (`kit.js` `soft`).
  static const double softAccentOpacityDark = 0.16;
  static const double softAccentOpacityLight = 0.12;

  /// The open tab's background in either dock: the accent at
  /// [softAccentOpacityDark] or [softAccentOpacityLight].
  static Color softAccentOf(BuildContext context) {
    final colors = ControlColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return colors.accent.withValues(
      alpha: dark ? softAccentOpacityDark : softAccentOpacityLight,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = theme.extension<OffbeatColors>()!;
    final edged = shape.copyWith(
      side: BorderSide(color: t.line, width: edgeWidth),
    );
    return CustomPaint(
      painter: _OutsideShadowPainter(
        shape: shape,
        shadows: OffbeatElevation.floatingShadow(theme.brightness),
      ),
      foregroundPainter: _EdgePainter(edged),
      child: ClipPath.shape(
        shape: edged,
        child: OffbeatFrostedSurface(
          child: Padding(
            padding: const EdgeInsets.all(edgeWidth),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The docks' primary play / pause button (`kit.js`: 44 px, the primary
/// fill, filled 20 px glyph): round while playing, a rounded square (14 px
/// corners) when paused, the shape morphing over `motion-standard` (§6,
/// move 3; the generator's `border-radius .22s`). With reduce motion the
/// shape changes at once and the glyph fades in 120 ms. A press gives a
/// light tap (§6, "Haptics"). Read as "Pause" / "Play". The target is
/// 48 × 48 with the circle centred.
///
/// Now Playing's larger button (WI-036: 76 px, 30 px glyph, 24 px corners
/// when paused) is the same control at [diameter], [glyphSize] and
/// [squaredRadius].
class OffbeatPlayPauseButton extends StatelessWidget {
  const OffbeatPlayPauseButton({
    super.key,
    required this.playing,
    required this.onPressed,
    required this.playLabel,
    required this.pauseLabel,
    this.diameter = size,
    this.glyphSize = iconSize,
    this.squaredRadius = pausedRadius,
  });

  final bool playing;
  final VoidCallback? onPressed;

  /// Accessible names while paused and while playing.
  final String playLabel;
  final String pauseLabel;

  /// Drawn size, icon size and corner radius when paused (`kit.js`: 44, 20,
  /// 14); round while playing.
  static const double size = 44;
  static const double iconSize = 20;
  static const double pausedRadius = 14;

  /// Drawn size of this button ([size] in the docks).
  final double diameter;

  /// Glyph size ([iconSize] in the docks).
  final double glyphSize;

  /// Corner radius when paused ([pausedRadius] in the docks).
  final double squaredRadius;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final radius = playing ? diameter / 2 : squaredRadius;
    final onPressed = this.onPressed;
    return OffbeatPressable(
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              onPressed();
            },
      semanticLabel: playing ? pauseLabel : playLabel,
      excludeChildSemantics: true,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        return Center(
          widthFactor: 1,
          heightFactor: 1,
          child: FocusRing(
            visible: states.contains(WidgetState.focused),
            radius: radius,
            child: AnimatedContainer(
              duration: OffbeatDockMotion.moveDurationOf(context),
              curve: OffbeatMotion.curve,
              width: diameter,
              height: diameter,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: pressed
                    ? ControlColors.pressedFill(
                        colors.primaryFill,
                        colors.onPrimaryFill,
                      )
                    : colors.primaryFill,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
              child: AnimatedSwitcher(
                duration: OffbeatMotion.micro,
                child: OffbeatIcon(
                  playing ? OffbeatIcons.pause : OffbeatIcons.play,
                  key: ValueKey(playing),
                  size: glyphSize,
                  color: colors.onPrimaryFill,
                  filled: true,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Paints [shadows] outside [shape] only.
class _OutsideShadowPainter extends CustomPainter {
  _OutsideShadowPainter({required this.shape, required this.shadows});

  final OutlinedBorder shape;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadows.isEmpty) return;
    final rect = Offset.zero & size;
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(size.longestSide))
      ..addPath(shape.getOuterPath(rect), Offset.zero);
    canvas
      ..save()
      ..clipPath(outside);
    for (final shadow in shadows) {
      canvas.drawPath(
        shape.getOuterPath(
          rect.shift(shadow.offset).inflate(shadow.spreadRadius),
        ),
        shadow.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OutsideShadowPainter old) =>
      old.shape != shape || old.shadows != shadows;
}

/// The dock's edge, drawn over the blurred bar.
class _EdgePainter extends CustomPainter {
  _EdgePainter(this.shape);

  final OutlinedBorder shape;

  @override
  void paint(Canvas canvas, Size size) =>
      shape.paint(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(_EdgePainter old) => old.shape != shape;
}
