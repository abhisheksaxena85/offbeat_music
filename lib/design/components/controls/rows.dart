import 'package:flutter/material.dart';

import '../../icons/offbeat_icon.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/motion.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import 'control_colors.dart';
import 'pressable.dart';

/// Shared measures of the list rows in a group (`kit.js` `K.switchRow`,
/// `K.navRow`).
abstract final class OffbeatRowMetrics {
  static const double minHeight = 56;
  static const double gap = OffbeatSpacing.s12;

  /// Gap between a row's label and its sub-line (`gap: 1px`).
  static const double lineGap = 1;

  /// The focus ring sits inside the row, since the group clips its edges.
  static const double focusOffset = -FocusRing.width;
}

/// The switch itself (`kit.js`): a 52 × 32 track with a 24 px thumb. On is
/// the primary fill with its ink thumb at the right; off is `surface-3` with
/// a `text-2` thumb at the left.
///
/// The thumb slides over `motion-micro` (120 ms); with reduce motion on it
/// fades between the two ends instead (`design-direction.md` §6).
class OffbeatSwitchTrack extends StatelessWidget {
  const OffbeatSwitchTrack({super.key, required this.value});

  final bool value;

  static const Size size = Size(52, 32);
  static const double thumb = 24;
  static const double padding = OffbeatSpacing.s4;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final alignment = value ? Alignment.centerRight : Alignment.centerLeft;
    final thumbBox = AnimatedContainer(
      duration: OffbeatMotion.micro,
      width: thumb,
      height: thumb,
      decoration: ShapeDecoration(
        color: value ? colors.onPrimaryFill : colors.tokens.text2,
        shape: const CircleBorder(),
      ),
    );
    return AnimatedContainer(
      duration: OffbeatMotion.micro,
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(padding),
      decoration: ShapeDecoration(
        color: value ? colors.primaryFill : colors.tokens.surface3,
        shape: const StadiumBorder(),
      ),
      child: reduceMotion
          ? AnimatedSwitcher(
              duration: OffbeatMotion.micro,
              layoutBuilder: (current, previous) =>
                  Stack(children: [...previous, ?current]),
              child: Align(
                key: ValueKey(value),
                alignment: alignment,
                child: thumbBox,
              ),
            )
          : AnimatedAlign(
              duration: OffbeatMotion.micro,
              curve: OffbeatMotion.curve,
              alignment: alignment,
              child: thumbBox,
            ),
    );
  }
}

/// A switch on its own, for a top bar ("Equalizer on"): the track in a
/// 60 × 44 target. [semanticLabel] names it.
class OffbeatSwitch extends StatelessWidget {
  const OffbeatSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.focusNode,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final FocusNode? focusNode;

  static const Size target = Size(60, OffbeatPressable.minTarget);

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return OffbeatPressable(
      toggled: value,
      semanticLabel: semanticLabel,
      excludeChildSemantics: true,
      focusNode: focusNode,
      minSize: target,
      onPressed: onChanged == null ? null : () => onChanged(!value),
      builder: (context, states) => Center(
        widthFactor: 1,
        heightFactor: 1,
        child: FocusRing(
          visible: states.contains(WidgetState.focused),
          child: OffbeatSwitchTrack(value: value),
        ),
      ),
    );
  }
}

/// Switch row (`kit.js` `K.switchRow`): label in body-l, optional sub-line,
/// the switch at the right; the whole row toggles. At least 56 tall, padded
/// 6 / 16. Put it in an `OffbeatGroup`.
class OffbeatSwitchRow extends StatelessWidget {
  const OffbeatSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.focusNode,
  });

  final String label;
  final bool value;

  /// Null disables the row.
  final ValueChanged<bool>? onChanged;

  final String? subtitle;
  final FocusNode? focusNode;

  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 6,
  );

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final onChanged = this.onChanged;
    return OffbeatPressable(
      toggled: value,
      focusNode: focusNode,
      onPressed: onChanged == null ? null : () => onChanged(!value),
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        offset: OffbeatRowMetrics.focusOffset,
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(
            minHeight: OffbeatRowMetrics.minHeight,
          ),
          padding: padding,
          color: states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : Colors.transparent,
          child: Row(
            children: [
              Expanded(
                child: _RowText(
                  label: label,
                  labelColor: t.text1,
                  subtitle: subtitle,
                ),
              ),
              const SizedBox(width: OffbeatRowMetrics.gap),
              ExcludeSemantics(child: OffbeatSwitchTrack(value: value)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Navigation row (`kit.js` `K.navRow`): optional 22 px icon, label in
/// body-l (danger colour for destructive rows), optional sub-line, optional
/// value in `text-2`, and a chevron unless [showChevron] is false. At least
/// 56 tall, padded 6 / 12 / 6 / 16. Put it in an `OffbeatGroup`.
///
/// With [onTap] null it is a plain information row ("Version 1.0.0"): not
/// a button, not dimmed. [enabled] false shows a row that can be tapped in
/// other states as disabled.
class OffbeatNavRow extends StatelessWidget {
  const OffbeatNavRow({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.value,
    this.danger = false,
    this.showChevron = true,
    this.enabled = true,
    this.isLink = true,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? subtitle;

  /// Current setting shown before the chevron ("Dark", "2 folders").
  final String? value;

  /// Destructive action: the label is `danger`.
  final bool danger;

  final bool showChevron;
  final bool enabled;

  /// It opens another screen (the default) rather than acting in place.
  final bool isLink;

  final FocusNode? focusNode;

  static const EdgeInsets padding = EdgeInsets.fromLTRB(16, 6, 12, 6);
  static const double iconSize = 22;
  static const double chevronSize = 20;

  /// Most of the row width the value may take before it wraps.
  static const double maxValueShare = 0.45;

  @override
  Widget build(BuildContext context) {
    final onTap = this.onTap;
    if (onTap == null) {
      return MergeSemantics(child: _content(context, pressed: false));
    }
    return OffbeatPressable(
      isLink: isLink,
      focusNode: focusNode,
      onPressed: enabled ? onTap : null,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        offset: OffbeatRowMetrics.focusOffset,
        child: _content(context, pressed: states.contains(WidgetState.pressed)),
      ),
    );
  }

  Widget _content(BuildContext context, {required bool pressed}) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return AnimatedContainer(
      duration: OffbeatMotion.micro,
      constraints: const BoxConstraints(minHeight: OffbeatRowMetrics.minHeight),
      padding: padding,
      color: pressed ? colors.pressedSurface : Colors.transparent,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            if (icon != null) ...[
              OffbeatIcon(icon!, size: iconSize, color: t.text2),
              const SizedBox(width: OffbeatRowMetrics.gap),
            ],
            Expanded(
              child: _RowText(
                label: label,
                labelColor: danger ? t.danger : t.text1,
                subtitle: subtitle,
                ellipsizeSubtitle: true,
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: OffbeatRowMetrics.gap),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * maxValueShare,
                ),
                child: Text(
                  value!,
                  textAlign: TextAlign.end,
                  style: OffbeatType.body.copyWith(color: t.text2),
                ),
              ),
            ],
            if (showChevron && onTap != null) ...[
              const SizedBox(width: OffbeatRowMetrics.gap),
              OffbeatIcon(
                OffbeatIcons.chevronRight,
                size: chevronSize,
                color: t.text3,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Label and optional sub-line of a row.
class _RowText extends StatelessWidget {
  const _RowText({
    required this.label,
    required this.labelColor,
    this.subtitle,
    this.ellipsizeSubtitle = false,
  });

  final String label;
  final Color labelColor;
  final String? subtitle;

  /// `kit.js` cuts a navigation row's sub-line to one line with an
  /// ellipsis; a switch row's sub-line wraps.
  final bool ellipsizeSubtitle;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: OffbeatType.bodyL.copyWith(color: labelColor)),
        if (subtitle != null) ...[
          const SizedBox(height: OffbeatRowMetrics.lineGap),
          Text(
            subtitle!,
            maxLines: ellipsizeSubtitle ? 1 : null,
            overflow: ellipsizeSubtitle ? TextOverflow.ellipsis : null,
            style: OffbeatType.label.copyWith(
              fontWeight: FontWeight.w400,
              color: colors.tokens.text2,
            ),
          ),
        ],
      ],
    );
  }
}
