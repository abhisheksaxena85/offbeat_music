import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import '../../tokens/radii.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import 'buttons.dart';
import 'pressable.dart';

/// Section header (`kit.js` `K.head`): a title in `title` type with an
/// optional "See all"-style link at the right end.
///
/// Spacing above and below is part of it ([top], [bottom]; 28 and 12 by
/// default), so a screen stacks headers and content without extra gaps.
class OffbeatSectionHeader extends StatelessWidget {
  const OffbeatSectionHeader({
    super.key,
    required this.title,
    this.linkLabel,
    this.onLink,
    this.linkSemanticLabel,
    this.top = 28,
    this.bottom = 12,
  }) : assert(
         (linkLabel == null) == (onLink == null),
         'linkLabel and onLink come together',
       );

  final String title;
  final String? linkLabel;
  final VoidCallback? onLink;

  /// Spoken instead of [linkLabel] ("See all daily mixes").
  final String? linkSemanticLabel;

  final double top;
  final double bottom;

  /// Space between the title and the link (`kit.js`: `gap: 12px`).
  static const double gap = OffbeatSpacing.s12;

  /// Line height of the title.
  static const double _titleLine = 24;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final heading = Semantics(
      header: true,
      child: Text(title, style: OffbeatType.title.copyWith(color: c.text1)),
    );
    if (linkLabel == null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          OffbeatSpacing.screenMargin,
          top,
          OffbeatSpacing.screenMargin,
          bottom,
        ),
        child: Align(alignment: Alignment.centerLeft, child: heading),
      );
    }
    // The link's target is 48 tall, the title line 24. The design overlaps
    // its 44 px link into the margins (-14 px); here the margins shrink by
    // the difference instead, so the title sits where the design puts it.
    const overhang = (OffbeatPressable.minTarget - _titleLine) / 2;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        (top - overhang).clamp(0, top),
        // The link's own 8 px padding reaches into the margin (`kit.js`:
        // `margin-right: -8px`), so its text lines up with the edge.
        OffbeatSpacing.screenMargin - _linkPadding,
        (bottom - overhang).clamp(0, bottom),
      ),
      child: Row(
        children: [
          Expanded(child: heading),
          const SizedBox(width: gap),
          OffbeatLinkButton(
            label: linkLabel!,
            onPressed: onLink,
            semanticLabel: linkSemanticLabel,
            horizontalPadding: _linkPadding,
            isLink: true,
          ),
        ],
      ),
    );
  }

  static const double _linkPadding = 8;
}

/// Caption above a group (`kit.js` `K.caption`): label type in `text-2`,
/// indented to the rows' text (36 = screen margin 20 + row padding 16).
class OffbeatCaption extends StatelessWidget {
  const OffbeatCaption(this.text, {super.key});

  final String text;

  static const EdgeInsets padding = EdgeInsets.fromLTRB(36, 24, 36, 8);

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: padding,
      child: Semantics(
        header: true,
        child: Text(text, style: OffbeatType.label.copyWith(color: c.text2)),
      ),
    );
  }
}

/// Grouped list (`kit.js` `K.group`): rows on `surface-1` with card corners
/// (14), inset from the screen edges, hairlines between rows inset 16.
class OffbeatGroup extends StatelessWidget {
  const OffbeatGroup({
    super.key,
    required this.children,
    this.margin = const EdgeInsets.symmetric(
      horizontal: OffbeatSpacing.screenMargin,
    ),
  });

  final List<Widget> children;
  final EdgeInsets margin;

  static const double dividerInset = OffbeatSpacing.s16;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(OffbeatRadii.card),
        child: ColoredBox(
          color: c.surface1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: dividerInset,
                    ),
                    child: SizedBox(
                      height: 1,
                      child: ColoredBox(color: c.line),
                    ),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
