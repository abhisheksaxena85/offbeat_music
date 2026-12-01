import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import '../../tokens/typography.dart';

/// A small outlined label (`gen/s_shared.js` `albumBody`'s quality badge,
/// "FLAC 24-bit", `B-S20-Album`; WI-034): micro type in `text-2` in a
/// 22 px full pill with a 1 px `line` border and 8 px at the sides. Not
/// tappable; read as its text. Grows with large text.
class OffbeatBadge extends StatelessWidget {
  const OffbeatBadge(this.label, {super.key});

  final String label;

  /// Drawn height (`height: 22px`).
  static const double height = 22;

  /// Space at each side (`padding: 0 8px`).
  static const double sidePadding = 8;

  static const double borderWidth = 1;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Container(
      constraints: const BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: sidePadding),
      decoration: ShapeDecoration(
        shape: StadiumBorder(
          side: BorderSide(color: c.line, width: borderWidth),
        ),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(label, style: OffbeatType.micro.copyWith(color: c.text2)),
      ),
    );
  }
}
