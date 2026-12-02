import 'package:flutter/material.dart';

import '../../../../design/accent/accent_palette.dart';
import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/chips.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/lyric_share_controller.dart';
import 'lyric_share_card.dart';

/// What the Lyric share card shows ([LyricSharePage] reads it).
final class LyricShareValues {
  const LyricShareValues({
    required this.lines,
    required this.title,
    required this.artist,
    required this.image,
    required this.palette,
    required this.style,
    required this.format,
    this.error,
  });

  /// The words on the card; empty when the song has no lyrics.
  final List<String> lines;
  final String title;
  final String artist;
  final ImageProvider? image;

  /// The song's accent (WI-016): the Sleeve and Reversed styles' colours.
  final AccentPalette palette;
  final LyricCardStyle style;
  final LyricCardFormat format;

  /// "Couldn't share the card. Try again." after a failed share.
  final String? error;
}

/// What the Lyric share card's controls do.
final class LyricShareActions {
  const LyricShareActions({
    required this.onClose,
    required this.onShare,
    required this.onStyle,
    required this.onFormat,
  });

  final VoidCallback onClose;

  /// Null while sharing and when there is nothing to share.
  final VoidCallback? onShare;
  final ValueChanged<LyricCardStyle> onStyle;
  final ValueChanged<LyricCardFormat> onFormat;
}

/// Studio's Lyric share card (S-38 `B-S38-LyricShare`), WI-049: a 48 px
/// bar with Close, "Share lines" and the primary Share pill; the card's
/// preview 16 below, 40 from the sides; the four style swatches (a radio
/// group, the picked one ringed in `text-1`); the three format chips (the
/// picked one is the selected chip's accent fill, §2.2).
///
/// The preview scales the card ([LyricShareCard] at its format's size)
/// to the room it has and rounds its corners (20, `panel`); [cardKey]
/// marks the card's `RepaintBoundary`, which is rendered to the image.
class StudioLyricShareView extends StatelessWidget {
  const StudioLyricShareView({
    super.key,
    required this.values,
    required this.actions,
    required this.cardKey,
  });

  final LyricShareValues values;
  final LyricShareActions actions;
  final GlobalKey cardKey;

  /// The bar's padding (`padding: 0 12px 0 8px`), less the 2 px a 48 px
  /// target adds around the drawn 44 px Close circle.
  static const EdgeInsets barPadding = EdgeInsets.fromLTRB(6, 0, 12, 0);

  /// Above the swatches (`padding-top: 22px`) and the chips (`10px`), less
  /// the 2 px the chips' 48 px targets add around their drawn 44.
  static const double swatchesTop = 22;
  static const double chipsTop = 8;

  /// Between swatches (`gap: 10px`).
  static const double swatchGap = 10;

  /// Between format chips (`gap: 8px`).
  static const double chipGap = 8;

  /// Key of [style]'s swatch.
  static Key swatchKey(LyricCardStyle style) =>
      ValueKey('StudioLyricShareView.swatch.${style.name}');

  static String styleName(AppLocalizations l10n, LyricCardStyle style) =>
      switch (style) {
        LyricCardStyle.sleeve => l10n.lyricShareStyleSleeve,
        LyricCardStyle.reversed => l10n.lyricShareStyleReversed,
        LyricCardStyle.night => l10n.lyricShareStyleNight,
        LyricCardStyle.paper => l10n.lyricShareStylePaper,
      };

  static String formatName(AppLocalizations l10n, LyricCardFormat format) =>
      switch (format) {
        LyricCardFormat.portrait => l10n.lyricShareFormatPortrait,
        LyricCardFormat.square => l10n.lyricShareFormatSquare,
        LyricCardFormat.wide => l10n.lyricShareFormatWide,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final card = LyricShareCard(
      lines: values.lines,
      title: values.title,
      artist: values.artist,
      image: values.image,
      colors: LyricCardColors.of(values.style, values.palette),
      wordmark: l10n.appTitle,
      format: values.format,
    );
    // A Material of its own: the route gives the page none, and text
    // without one falls back to the framework's error style.
    return Material(
      color: t.bg,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: OffbeatPressable.minTarget,
              ),
              child: Padding(
                padding: barPadding,
                child: Row(
                  children: [
                    OffbeatIconButton(
                      icon: OffbeatIcons.x,
                      semanticLabel: l10n.lyricShareClose,
                      onPressed: actions.onClose,
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.lyricShareTitle,
                          textAlign: TextAlign.center,
                          style: OffbeatType.label.copyWith(color: t.text1),
                        ),
                      ),
                    ),
                    OffbeatPillButton(
                      label: l10n.lyricShareShare,
                      icon: OffbeatIcons.share2,
                      variant: OffbeatPillVariant.primary,
                      size: OffbeatPillSize.small,
                      onPressed: actions.onShare,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom:
                      MediaQuery.paddingOf(context).bottom + OffbeatSpacing.s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        LyricShareCardPreview.sideMargin,
                        LyricShareCardPreview.topMargin,
                        LyricShareCardPreview.sideMargin,
                        0,
                      ),
                      child: values.lines.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: OffbeatSpacing.s24,
                              ),
                              child: Text(
                                l10n.nowPlayingNoLyrics,
                                textAlign: TextAlign.center,
                                style: OffbeatType.bodyL.copyWith(
                                  color: t.text2,
                                ),
                              ),
                            )
                          : _Preview(cardKey: cardKey, card: card),
                    ),
                    const SizedBox(height: swatchesTop),
                    _Swatches(
                      selected: values.style,
                      palette: values.palette,
                      onStyle: actions.onStyle,
                    ),
                    const SizedBox(height: chipsTop),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: chipGap,
                      children: [
                        for (final format in LyricCardFormat.values)
                          OffbeatChip(
                            label: formatName(l10n, format),
                            selected: format == values.format,
                            onPressed: () => actions.onFormat(format),
                          ),
                      ],
                    ),
                    if (values.error case final error?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          OffbeatSpacing.screenMargin,
                          OffbeatSpacing.s12,
                          OffbeatSpacing.screenMargin,
                          0,
                        ),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            textAlign: TextAlign.center,
                            style: OffbeatType.label.copyWith(color: t.danger),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The card scaled to the width it has, corners rounded; the card inside
/// its `RepaintBoundary` keeps its own size, so the image does not depend
/// on the screen.
class _Preview extends StatelessWidget {
  const _Preview({required this.cardKey, required this.card});

  final GlobalKey cardKey;
  final LyricShareCard card;

  @override
  Widget build(BuildContext context) {
    final size = card.format.size;
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).lyricShareCardPreview,
      child: AspectRatio(
        aspectRatio: size.width / size.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(OffbeatRadii.panel),
          child: FittedBox(
            child: RepaintBoundary(key: cardKey, child: card),
          ),
        ),
      ),
    );
  }
}

/// The four styles as 48 px swatches: a 34 px circle split corner to corner
/// into the style's background and text colours, the picked one ringed.
class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.selected,
    required this.palette,
    required this.onStyle,
  });

  final LyricCardStyle selected;
  final AccentPalette palette;
  final ValueChanged<LyricCardStyle> onStyle;

  static const double size = 48;
  static const double inner = 34;
  static const double ring = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    return Semantics(
      container: true,
      label: l10n.lyricShareStyleGroup,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: StudioLyricShareView.swatchGap,
        children: [
          for (final style in LyricCardStyle.values)
            OffbeatPressable(
              key: StudioLyricShareView.swatchKey(style),
              onPressed: () => onStyle(style),
              checked: style == selected,
              inMutuallyExclusiveGroup: true,
              semanticLabel: StudioLyricShareView.styleName(l10n, style),
              excludeChildSemantics: true,
              builder: (context, states) {
                final colors = LyricCardColors.of(style, palette);
                return FocusRing(
                  visible: states.contains(WidgetState.focused),
                  child: Container(
                    width: size,
                    height: size,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: ring,
                        color: style == selected ? t.text1 : Colors.transparent,
                      ),
                    ),
                    child: Container(
                      width: inner,
                      height: inner,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: t.line),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          stops: const [0.5, 0.5],
                          colors: [colors.background, colors.foreground],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
