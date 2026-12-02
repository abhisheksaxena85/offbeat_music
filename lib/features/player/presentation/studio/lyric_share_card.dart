import 'package:flutter/material.dart';

import '../../../../design/components/music/artwork.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../shared/lyric_share_controller.dart';

/// The lyric share card (S-38 `B-S38-LyricShare`, WI-049), drawn at its
/// [format]'s logical size: what is shared is this widget rendered at 3×
/// ([LyricShare.render]).
///
/// From the artboard: 28 24 20 padding; the lines in display-l, 6 apart,
/// filling the space above the footer (28 below them); the footer holds the
/// 40 px sleeve, the title (label) and artist (micro at 80 %), and the
/// "Offbeat" wordmark (title type). Every word is in [colors]'
/// foreground on its background.
///
/// - Lines that do not fit the space are drawn smaller, all at one scale,
///   never cut.
/// - The card is an image of a fixed size: the text scale of the phone does
///   not apply to it.
/// - Its own [DefaultTextStyle], so nothing around it changes the image.
/// - Square corners: the preview rounds them ([LyricShare] shares the
///   card itself, so no transparent corners reach other apps).
class LyricShareCard extends StatelessWidget {
  const LyricShareCard({
    super.key,
    required this.lines,
    required this.title,
    required this.artist,
    required this.image,
    required this.colors,
    required this.wordmark,
    this.format = LyricCardFormat.portrait,
  });

  final List<String> lines;
  final String title;
  final String artist;

  /// The sleeve; null draws the placeholder.
  final ImageProvider? image;
  final LyricCardColors colors;

  /// "Offbeat".
  final String wordmark;
  final LyricCardFormat format;

  static const EdgeInsets padding = EdgeInsets.fromLTRB(24, 28, 24, 20);

  /// Between the lines (`gap: 6px`).
  static const double lineGap = 6;

  /// Between the lines and the footer (`gap: 28px`).
  static const double footerGap = 28;

  static const double sleeveSize = 40;

  /// Between the sleeve, the names and the wordmark (`gap: 10px`).
  static const double footerItemGap = 10;

  /// The artist's opacity (`opacity: .8`).
  static const double artistOpacity = 0.8;

  @override
  Widget build(BuildContext context) {
    final fg = colors.foreground;
    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: format.size,
        child: ColoredBox(
          color: colors.background,
          // Its own text style: the image never takes one from where the
          // card is shown (no underline, no inherited colour).
          child: DefaultTextStyle(
            style: OffbeatType.body.copyWith(color: fg),
            child: Padding(
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _FittedLines(
                      lines: lines,
                      style: OffbeatType.displayL.copyWith(color: fg),
                    ),
                  ),
                  const SizedBox(height: footerGap),
                  Row(
                    children: [
                      OffbeatArtwork(image: image, size: sleeveSize),
                      const SizedBox(width: footerItemGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OffbeatType.label.copyWith(color: fg),
                            ),
                            if (artist.isNotEmpty)
                              Text(
                                artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: OffbeatType.micro.copyWith(
                                  color: fg.withValues(alpha: artistOpacity),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: footerItemGap),
                      Text(
                        wordmark,
                        style: OffbeatType.title.copyWith(color: fg),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [lines] at the top of the space, wrapped at its width, scaled down
/// together when they are taller than it.
class _FittedLines extends StatelessWidget {
  const _FittedLines({required this.lines, required this.style});

  final List<String> lines;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) const SizedBox(height: LyricShareCard.lineGap),
                Text(lines[i], style: style),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Space the card keeps from the screen's sides in the preview
/// (`margin: 16px 40px 0`).
abstract final class LyricShareCardPreview {
  static const double sideMargin = OffbeatSpacing.s40;
  static const double topMargin = OffbeatSpacing.s16;
}
