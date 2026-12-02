import 'package:flutter/material.dart';

import '../../tokens/motion.dart';
import '../../tokens/typography.dart';
import '../controls/control_colors.dart';
import '../controls/fit_text.dart';
import '../controls/pressable.dart';
import 'artwork.dart';
import '../../theme/sleeve_shape.dart';

/// Shelf card (`kit.js` `K.card`): a [size] sleeve with a title (body at
/// weight 600) and an optional sub-line (label at weight 400, `text-2`)
/// under it, 8 apart. With [round] it is an artist: a circle with the name
/// centred under it.
///
/// Opens the album, playlist or artist. Pressed, the artwork darkens or
/// lightens by the pressed overlay (12 % of `text-1`).
class OffbeatCard extends StatelessWidget {
  const OffbeatCard({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.artwork,
    this.size = defaultSize,
    this.round = false,
    this.focusNode,
  });

  final String title;
  final VoidCallback? onTap;
  final String? subtitle;
  final ImageProvider? artwork;

  /// Width of the card and edge of its artwork.
  final double size;

  /// An artist: round artwork, centred text.
  final bool round;

  final FocusNode? focusNode;

  /// The design's card size (`kit.js`: 148).
  static const double defaultSize = 148;

  /// Gap between the artwork and the text.
  static const double gap = 8;

  /// Gap between the title and the sub-line.
  static const double lineGap = 1;

  /// An artist's name may take two lines (`text-wrap: balance`); album and
  /// playlist titles take one, two with large text.
  static const int roundTitleLines = 2;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final shape = round
        ? OffbeatArtworkShape.circle
        : OffbeatArtworkShape.sleeve;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final align = round ? TextAlign.center : TextAlign.start;
    final titleStyle = OffbeatType.body.copyWith(
      fontWeight: FontWeight.w600,
      color: t.text1,
    );
    return OffbeatPressable(
      onPressed: onTap,
      isLink: true,
      focusNode: focusNode,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        return SizedBox(
          width: size,
          child: Column(
            crossAxisAlignment: round
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FocusRing(
                visible: states.contains(WidgetState.focused),
                radius: OffbeatArtwork.borderRadiusFor(
                  size,
                  shape,
                  scale: OffbeatSleeveShape.scaleOf(context),
                ).topLeft.x,
                child: Stack(
                  children: [
                    OffbeatArtwork(image: artwork, size: size, shape: shape),
                    Positioned.fill(
                      child: AnimatedOpacity(
                        duration: OffbeatMotion.micro,
                        opacity: pressed ? 1 : 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: t.text1.withValues(
                              alpha: ControlColors.pressedOverlayOpacity,
                            ),
                            borderRadius: OffbeatArtwork.borderRadiusFor(
                              size,
                              shape,
                              scale: OffbeatSleeveShape.scaleOf(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: gap),
              if (round || large)
                Text(
                  title,
                  textAlign: align,
                  maxLines: roundTitleLines,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                )
              else
                // One line: narrows a little before it ellipsises, so a
                // title is never cut by a sliver (WI-031 AC3, BUG-001).
                OffbeatFitText(title, textAlign: align, style: titleStyle),
              if (subtitle != null) ...[
                const SizedBox(height: lineGap),
                Text(
                  subtitle!,
                  textAlign: align,
                  maxLines: large ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: t.text2,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
