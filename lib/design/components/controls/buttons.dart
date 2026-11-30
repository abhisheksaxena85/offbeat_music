import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../icons/filled_glyphs.dart';
import '../../icons/offbeat_icon.dart';
import '../../tokens/motion.dart';
import '../../tokens/typography.dart';
import 'control_colors.dart';
import 'pressable.dart';

/// What a pill button looks like (`kit.js` `K.pill`).
enum OffbeatPillVariant {
  /// The one main action: the accent with on-accent ink (dark), an Ink fill
  /// with a Bone label (light).
  primary,

  /// Any other action, on `surface-2`.
  secondary,

  /// A secondary action on a surface that is already `surface-2` (sheets):
  /// `surface-3`.
  secondaryOnSheet,
}

/// Heights of a pill button. The design uses 52 (default), 48 and 44.
enum OffbeatPillSize {
  large(52),
  medium(48),
  small(44);

  const OffbeatPillSize(this.height);

  final double height;
}

/// Pill button (`kit.js` `K.pill`): a full-pill label in body-l at weight
/// 600, with an optional 20 px icon before it.
///
/// Grows taller when the text is scaled up, and wraps a long label instead
/// of cutting it. Stretch it with a parent (`Expanded`, `SizedBox`). The
/// 44 px size is drawn 44 tall in a 48 px target.
class OffbeatPillButton extends StatelessWidget {
  const OffbeatPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = OffbeatPillVariant.secondary,
    this.size = OffbeatPillSize.large,
    this.icon,
    this.iconFilled = false,
    this.isLink = false,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onPressed;
  final OffbeatPillVariant variant;
  final OffbeatPillSize size;
  final IconData? icon;

  /// Draw [icon] filled (`design-direction.md` §5: play, pause, skip, liked).
  final bool iconFilled;

  /// It opens a place (the design's `<a>`) rather than acting.
  final bool isLink;

  final FocusNode? focusNode;

  /// Icon edge, gap to the label, and side padding (`kit.js`).
  static const double iconSize = 20;
  static const double gap = 8;
  static const EdgeInsets paddingWithIcon = EdgeInsets.fromLTRB(20, 0, 24, 0);
  static const EdgeInsets paddingTextOnly = EdgeInsets.symmetric(
    horizontal: 26,
  );

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final (Color fill, Color content) = switch (variant) {
      OffbeatPillVariant.primary => (colors.primaryFill, colors.onPrimaryFill),
      OffbeatPillVariant.secondary => (t.surface2, t.text1),
      OffbeatPillVariant.secondaryOnSheet => (t.surface3, t.text1),
    };
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: isLink,
      focusNode: focusNode,
      minSize: Size(
        OffbeatPressable.minTarget,
        math.max(OffbeatPressable.minTarget, size.height),
      ),
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final background = !pressed
            ? fill
            : variant == OffbeatPillVariant.secondary
            ? colors.pressedSurface
            : ControlColors.pressedFill(fill, content);
        return FocusRing(
          visible: states.contains(WidgetState.focused),
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            constraints: BoxConstraints(minHeight: size.height),
            // A pill drawn smaller than the target sits centred in it.
            margin: EdgeInsets.symmetric(vertical: _targetMargin(size.height)),
            padding: icon == null ? paddingTextOnly : paddingWithIcon,
            decoration: ShapeDecoration(
              color: background,
              shape: const StadiumBorder(),
            ),
            // A Wrap, not a Row: one line when the width is open (a pill in
            // a Row), and the label wraps instead of overflowing when the
            // width is limited and the text is large. It also centres the
            // content vertically and, in a stretched pill, horizontally.
            child: Wrap(
              alignment: WrapAlignment.center,
              runAlignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: gap,
              children: [
                if (icon != null)
                  OffbeatIcon(
                    icon!,
                    size: iconSize,
                    color: content,
                    filled: iconFilled,
                  ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: OffbeatType.bodyL.copyWith(
                    fontWeight: FontWeight.w600,
                    color: content,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Round icon-only button (`kit.js` `K.iconBtn`): a [size] circle (44 by
/// default) with a [iconSize] icon, transparent unless [background] is set.
/// The circle sits centred in a target of at least 48 × 48.
///
/// [semanticLabel] is required: it is the button's only name.
///
/// With [selected] set it is an on/off button: on shows the filled shape
/// (§5) when the icon has one, otherwise a `surface-3` circle.
class OffbeatIconButton extends StatelessWidget {
  const OffbeatIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.size = defaultSize,
    this.iconSize = 24,
    this.color,
    this.background,
    this.filled = false,
    this.selected,
    this.selectedColor,
    this.isLink = false,
    this.focusNode,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;

  /// Edge of the visible circle. The hit area is never smaller than 48.
  final double size;

  /// The design's icon button circle (`kit.js`: 44).
  static const double defaultSize = 44;
  final double iconSize;

  /// Icon colour; `text-1` by default.
  final Color? color;

  /// Circle fill; none by default.
  final Color? background;

  /// Always draw the filled shape (a play button on a fill).
  final bool filled;

  /// On / off state of a toggle (like). Null for a plain button.
  final bool? selected;

  /// Icon colour while [selected]; [color] by default.
  final Color? selectedColor;

  final bool isLink;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final on = selected ?? false;
    final iconColor =
        (on ? selectedColor : null) ?? color ?? colors.tokens.text1;
    final drawFilled = filled || (on && FilledGlyphs.has(icon));
    final fill =
        background ??
        (on && !FilledGlyphs.has(icon) ? colors.tokens.surface3 : null);
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      selected: selected,
      isLink: isLink,
      excludeChildSemantics: true,
      focusNode: focusNode,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final shown = !pressed
            ? fill
            : fill == null
            ? colors.pressedSurface
            : ControlColors.pressedFill(fill, iconColor);
        // Centred, so a circle smaller than 48 keeps a 48 px target.
        return Center(
          widthFactor: 1,
          heightFactor: 1,
          child: FocusRing(
            visible: states.contains(WidgetState.focused),
            child: AnimatedContainer(
              duration: OffbeatMotion.micro,
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: shown ?? Colors.transparent,
                shape: const CircleBorder(),
              ),
              child: OffbeatIcon(
                icon,
                size: iconSize,
                color: iconColor,
                filled: drawFilled,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Text link button: label type in `text-2`, its pressed pill 44 px tall in
/// a 48 px target (the "See all" link of a section header, "Skip" and
/// "Clear" in a top bar).
class OffbeatLinkButton extends StatelessWidget {
  const OffbeatLinkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.horizontalPadding = 12,
    this.semanticLabel,
    this.isLink = false,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onPressed;

  /// 12 in a top bar, 8 in a section header (`kit.js`).
  final double horizontalPadding;

  /// Replaces [label] for screen readers when the label alone is unclear
  /// ("See all" → "See all daily mixes").
  final String? semanticLabel;

  final bool isLink;
  final FocusNode? focusNode;

  /// Height of the pressed pill (`kit.js`: 44).
  static const double visualHeight = 44;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      excludeChildSemantics: semanticLabel != null,
      isLink: isLink,
      focusNode: focusNode,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        return FocusRing(
          visible: states.contains(WidgetState.focused),
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            constraints: const BoxConstraints(minHeight: visualHeight),
            margin: EdgeInsets.symmetric(vertical: _targetMargin(visualHeight)),
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            decoration: ShapeDecoration(
              color: pressed ? colors.pressedSurface : Colors.transparent,
              shape: const StadiumBorder(),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: OffbeatType.label.copyWith(
                  color: pressed ? colors.tokens.text1 : colors.tokens.text2,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Space above and below a part drawn [height] tall, so its box reaches the
/// 48 px target.
double _targetMargin(double height) =>
    math.max(0, (OffbeatPressable.minTarget - height) / 2);
