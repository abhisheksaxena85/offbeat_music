import 'package:flutter/material.dart';

import '../../tokens/spacing.dart';
import '../controls/sections.dart';

/// A shelf: a section header with an optional "See all" link (`kit.js`
/// `K.head`) over a horizontal row of cards or tiles (`K.shelf`): 14 apart,
/// the screen margin at both ends, scrolling sideways.
///
/// The row lays out all its [children] at once; shelves on Home hold a
/// handful of items. Long lists belong in a vertical list.
class OffbeatShelf extends StatelessWidget {
  const OffbeatShelf({
    super.key,
    required this.children,
    this.title,
    this.linkLabel,
    this.onLink,
    this.linkSemanticLabel,
    this.headerTop = 28,
    this.headerBottom = 12,
    this.gap = defaultGap,
  });

  final List<Widget> children;

  /// Header title; null leaves the header out.
  final String? title;

  final String? linkLabel;
  final VoidCallback? onLink;

  /// Spoken instead of [linkLabel] ("See all daily mixes").
  final String? linkSemanticLabel;

  /// Space above and below the header (`kit.js` `K.head`: 28 and 12).
  final double headerTop;
  final double headerBottom;

  final double gap;

  /// Space between cards (`kit.js`: 14).
  static const double defaultGap = 14;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null)
          OffbeatSectionHeader(
            title: title,
            linkLabel: linkLabel,
            onLink: onLink,
            linkSemanticLabel: linkSemanticLabel,
            top: headerTop,
            bottom: headerBottom,
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
