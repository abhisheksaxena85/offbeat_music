import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/motion.dart';
import 'accent_palette.dart';

/// Cross-fades the accent of the surrounding theme to [palette] whenever it
/// changes (`design-direction.md` §2.2 step 6, §6 `motion-colour`): over
/// [OffbeatMotion.colour] (600 ms), or [OffbeatMotion.micro] (120 ms) when
/// the platform asks to reduce motion. The first build shows [palette] at
/// once.
///
/// Below it, [Theme.of] carries the palette as applied by [themeWithAccent].
/// Not wired into the app yet: the playback state that drives it arrives in
/// WI-025.
class AnimatedAccent extends StatelessWidget {
  const AnimatedAccent({super.key, required this.palette, required this.child});

  final AccentPalette palette;
  final Widget child;

  /// 600 ms, or 120 ms with reduce motion.
  static Duration durationOf(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? OffbeatMotion.micro
      : OffbeatMotion.colour;

  @override
  Widget build(BuildContext context) {
    return _AnimatedAccent(
      palette: palette,
      duration: durationOf(context),
      child: child,
    );
  }
}

/// [theme] with [palette] as its accent:
///
/// - `colorScheme.primary` = accent dark (dark theme) or accent light (light
///   theme); `onPrimary` stays as `OffbeatTheme` set it (on-accent ink in
///   dark, Bone in light);
/// - `colorScheme.secondary` and [OffbeatColors.accentFill] = accent dark,
///   the fill that carries on-accent ink in both themes;
/// - [OffbeatColors.glow] = the palette glow in dark; in light, accent dark
///   at the alpha of the light glow token (55 %, as WI-015);
/// - the [AccentPalette] itself as a theme extension (data tone, etc.).
///
/// With [AccentPalette.fallback] the colours equal the WI-015 tokens.
ThemeData themeWithAccent(ThemeData theme, AccentPalette palette) {
  final dark = theme.brightness == Brightness.dark;
  final colors = theme.extension<OffbeatColors>();
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(
      primary: dark ? palette.accentDark : palette.accentLight,
      secondary: palette.accentDark,
      onSecondary: palette.onAccent,
    ),
    extensions: {
      ...theme.extensions,
      palette.type: palette,
      if (colors != null)
        colors.type: colors.copyWith(
          accentFill: palette.accentDark,
          onAccent: palette.onAccent,
          glow: dark
              ? palette.glow
              : palette.accentDark.withValues(
                  alpha: OffbeatColors.light.glow.a,
                ),
        ),
    }.values,
  );
}

class _AnimatedAccent extends ImplicitlyAnimatedWidget {
  const _AnimatedAccent({
    required this.palette,
    required super.duration,
    required this.child,
  });

  final AccentPalette palette;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_AnimatedAccent> createState() =>
      _AnimatedAccentState();
}

class _AnimatedAccentState extends AnimatedWidgetBaseState<_AnimatedAccent> {
  _PaletteTween? _palette;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _palette = visitor(
      _palette,
      widget.palette,
      (value) => _PaletteTween(begin: value as AccentPalette),
    ) as _PaletteTween?;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: themeWithAccent(Theme.of(context), _palette!.evaluate(animation)),
      child: widget.child,
    );
  }
}

class _PaletteTween extends Tween<AccentPalette> {
  _PaletteTween({super.begin});

  @override
  AccentPalette lerp(double t) => begin!.lerp(end, t);
}
