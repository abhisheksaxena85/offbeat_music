import 'package:flutter/material.dart';

import '../../tokens/motion.dart';
import '../../tokens/radii.dart';
import '../../tokens/typography.dart';
import '../controls/control_colors.dart';
import '../controls/pressable.dart';
import 'artwork.dart';

/// Compact tile for "Jump back in" (`kit.js` `K.tile`): a 44 px sleeve and
/// a label of up to two lines on `surface-1` with card corners (14), padded
/// 6, at least 56 tall. Opens the album or playlist; pressed it turns
/// `surface-3`.
///
/// Fills the width it is given (two per row on Home).
class OffbeatTile extends StatelessWidget {
  const OffbeatTile({
    super.key,
    required this.label,
    required this.onTap,
    this.artwork,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onTap;
  final ImageProvider? artwork;
  final FocusNode? focusNode;

  static const double sleeveSize = 44;
  static const double padding = 6;
  static const double gap = 10;
  static const double minHeight = 56;

  /// The design shows at most two lines of the label (`max-height: 32px`).
  static const int maxLines = 2;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return OffbeatPressable(
      onPressed: onTap,
      isLink: true,
      focusNode: focusNode,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatRadii.card,
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.all(padding),
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? colors.pressedSurface
                : t.surface1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(OffbeatRadii.card),
            ),
          ),
          child: Row(
            children: [
              OffbeatArtwork(image: artwork, size: sleeveSize),
              const SizedBox(width: gap),
              Expanded(
                child: Text(
                  label,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(color: t.text1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
