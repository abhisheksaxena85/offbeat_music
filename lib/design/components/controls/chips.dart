import 'package:flutter/material.dart';

import '../../icons/offbeat_icon.dart';
import '../../tokens/motion.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import 'control_colors.dart';
import 'pressable.dart';

/// Chip (`kit.js` `K.chip`): a 36 px pill in label type inside a 48 px
/// target (the artboards draw 44; owner decision 2026-11-30). Unselected it is `surface-1` with a hairline; selected it is the
/// accent fill with on-accent ink, in both themes (owner decision
/// 2026-11-30: `accentFill` is for selected chips only).
///
/// [selected] null makes it a link chip (it opens a place, "Folders",
/// "Focus"); true / false make it a filter that reports its state.
class OffbeatChip extends StatelessWidget {
  const OffbeatChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected,
    this.icon,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool? selected;

  /// Optional 16 px icon before the label.
  final IconData? icon;

  final FocusNode? focusNode;

  /// Visible pill height, icon size, gap and side padding (`kit.js`).
  static const double height = 36;
  static const double iconSize = 16;
  static const double gap = 6;
  static const EdgeInsets paddingTextOnly = EdgeInsets.symmetric(
    horizontal: 16,
  );
  static const EdgeInsets paddingWithIcon = EdgeInsets.fromLTRB(12, 0, 14, 0);

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final on = selected ?? false;
    final fill = on ? colors.selectedChipFill : t.surface1;
    final content = on ? colors.onSelectedChipFill : t.text1;
    return OffbeatPressable(
      onPressed: onPressed,
      selected: selected,
      isLink: selected == null,
      focusNode: focusNode,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final background = !pressed
            ? fill
            : on
            ? ControlColors.pressedFill(fill, content)
            : colors.pressedSurface;
        return Center(
          widthFactor: 1,
          heightFactor: 1,
          child: FocusRing(
            visible: states.contains(WidgetState.focused),
            child: AnimatedContainer(
              duration: OffbeatMotion.micro,
              constraints: const BoxConstraints(minHeight: height),
              padding: icon == null ? paddingTextOnly : paddingWithIcon,
              decoration: ShapeDecoration(
                color: background,
                shape: StadiumBorder(
                  side: BorderSide(color: on ? Colors.transparent : t.line),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    OffbeatIcon(icon!, size: iconSize, color: content),
                    const SizedBox(width: gap),
                  ],
                  Text(
                    label,
                    softWrap: false,
                    style: OffbeatType.label.copyWith(color: content),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A row of chips (`kit.js` `K.chips`): 8 apart, the screen margin at both
/// ends, scrolling sideways when they do not fit.
class OffbeatChipRow extends StatelessWidget {
  const OffbeatChipRow({
    super.key,
    required this.chips,
    this.padding = const EdgeInsets.symmetric(
      horizontal: OffbeatSpacing.screenMargin,
    ),
  });

  final List<Widget> chips;
  final EdgeInsets padding;

  static const double gap = OffbeatSpacing.s8;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            chips[i],
          ],
        ],
      ),
    );
  }
}
