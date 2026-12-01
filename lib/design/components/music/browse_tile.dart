import 'package:flutter/material.dart';

import '../../tokens/motion.dart';
import '../../tokens/radii.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import '../controls/control_colors.dart';
import '../controls/pressable.dart';
import 'artwork.dart';

/// Search's browse tile (S-11, `s_shared.js` `tile`; WI-032): a 48 px sleeve
/// and a label in body-l at weight 600 on `surface-1` with card corners
/// (14), padded 8 with a 12 gap, at least 64 tall. Pressed it turns
/// `surface-3`. Opens a genre.
///
/// Fills the width it is given (two per row, [OffbeatBrowseTileGrid]).
class OffbeatBrowseTile extends StatelessWidget {
  const OffbeatBrowseTile({
    super.key,
    required this.label,
    required this.onTap,
    this.artwork,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onTap;

  /// The sleeve; null shows the placeholder.
  final ImageProvider? artwork;
  final FocusNode? focusNode;

  static const double sleeveSize = 48;
  static const double padding = OffbeatSpacing.s8;
  static const double gap = OffbeatSpacing.s12;
  static const double minHeight = 64;

  /// Long names wrap to a second line rather than being cut at once.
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
                  style: OffbeatType.bodyL.copyWith(
                    fontWeight: FontWeight.w600,
                    color: t.text1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [tiles] in two columns 8 apart at the screen margin (S-11's browse
/// grid). Rows are as tall as their taller tile, so a two-line label never
/// clips.
class OffbeatBrowseTileGrid extends StatelessWidget {
  const OffbeatBrowseTileGrid({super.key, required this.tiles});

  final List<Widget> tiles;

  static const int columns = 2;
  static const double gap = OffbeatSpacing.s8;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i += columns) ...[
            if (i > 0) const SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + columns; j++) ...[
                    if (j > i) const SizedBox(width: gap),
                    Expanded(
                      child: j < tiles.length
                          ? tiles[j]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
