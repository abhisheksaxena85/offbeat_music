import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../icons/offbeat_icon.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/motion.dart';
import '../../tokens/radii.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import '../controls/control_colors.dart';
import '../controls/pressable.dart';
import 'artwork.dart';

/// Search's top result (S-12, `s_shared.js` `results` `top`; WI-032): a
/// 72 px sleeve (a circle for an artist), the name in display-m and what it
/// is ("Album by Mira Solanke") on `surface-1` with card corners (14),
/// padded 12 with a 14 gap, and a 48 px play button in the primary fill
/// (`design-direction.md` §2.2: the play button). The card opens the item;
/// the button plays it and is left out when [onPlay] is null.
///
/// The screen margin is part of it (20 at each side), as in the design.
class OffbeatTopResultCard extends StatelessWidget {
  const OffbeatTopResultCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.playLabel,
    this.onPlay,
    this.artwork,
    this.round = false,
  });

  final String title;

  /// What the result is ("Album by Mira Solanke", "Artist").
  final String subtitle;
  final VoidCallback? onTap;

  /// Plays the result; null leaves the button out.
  final VoidCallback? onPlay;

  /// Accessible name of the play button ("Play Low Tide Radio").
  final String playLabel;

  /// The sleeve; null shows the placeholder.
  final ImageProvider? artwork;

  /// A round picture (an artist).
  final bool round;

  static const double sleeveSize = 72;
  static const double padding = OffbeatSpacing.s12;
  static const double gap = 14;
  static const double textGap = 2;
  static const double playSize = 48;
  static const double playIconSize = 20;

  /// The play glyph sits 2 px right of centre, as drawn (`margin-left: 2px`).
  static const double playIconNudge = 2;

  /// Text scale above which the name may take two lines.
  static const double twoLineTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final lines = MediaQuery.textScalerOf(context).scale(1) > twoLineTextScale
        ? 2
        : 1;
    final onPlay = this.onPlay;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: OffbeatPressable(
        onPressed: onTap,
        isLink: true,
        builder: (context, states) => FocusRing(
          visible: states.contains(WidgetState.focused),
          radius: OffbeatRadii.card,
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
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
                if (round)
                  OffbeatArtwork.artist(image: artwork, size: sleeveSize)
                else
                  OffbeatArtwork(image: artwork, size: sleeveSize),
                const SizedBox(width: gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: lines,
                        overflow: TextOverflow.ellipsis,
                        style: OffbeatType.displayM.copyWith(color: t.text1),
                      ),
                      const SizedBox(height: textGap),
                      Text(
                        subtitle,
                        style: OffbeatType.label.copyWith(
                          fontWeight: FontWeight.w400,
                          color: t.text2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onPlay != null) ...[
                  const SizedBox(width: gap),
                  _PlayButton(label: playLabel, onPressed: onPlay),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return OffbeatPressable(
      onPressed: () {
        HapticFeedback.lightImpact();
        onPressed();
      },
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatTopResultCard.playSize / 2,
        child: Container(
          width: OffbeatTopResultCard.playSize,
          height: OffbeatTopResultCard.playSize,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? ControlColors.pressedFill(
                    colors.primaryFill,
                    colors.onPrimaryFill,
                  )
                : colors.primaryFill,
            shape: const CircleBorder(),
          ),
          child: Padding(
            padding: const EdgeInsets.only(
              left: OffbeatTopResultCard.playIconNudge,
            ),
            child: OffbeatIcon(
              OffbeatIcons.play,
              size: OffbeatTopResultCard.playIconSize,
              color: colors.onPrimaryFill,
              filled: true,
            ),
          ),
        ),
      ),
    );
  }
}
