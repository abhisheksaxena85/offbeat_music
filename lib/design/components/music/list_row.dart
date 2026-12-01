import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../icons/offbeat_icon.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/motion.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import '../controls/buttons.dart';
import '../controls/control_colors.dart';
import '../controls/pressable.dart';
import 'artwork.dart';
import 'eq_bars.dart';
import 'track_time.dart';

/// List density by mode (`design-direction.md` §4): Simple rows are 60 tall
/// with 48 px sleeves, Studio rows 52 with 40 px sleeves (`kit.js`: `h`
/// and `trackRow` `size` by variant).
enum OffbeatRowDensity {
  simple(OffbeatSpacing.rowHeightSimple, 48),
  studio(OffbeatSpacing.rowHeightStudio, 40);

  const OffbeatRowDensity(this.rowHeight, this.sleeveSize);

  /// Smallest row height.
  final double rowHeight;

  /// Sleeve edge of a track row.
  final double sleeveSize;
}

/// One list row (`kit.js` `K.row`): an optional [lead], a title in body-l
/// with an optional sub-line, and an optional [trailing] action. At least
/// [OffbeatRowDensity.rowHeight] tall (or [minHeight], never under the
/// 48 px target); grows with large text.
///
/// [current] marks the item that is playing: the title turns to the accent
/// (`design-direction.md` §2.2, "the current track in a list") and the row
/// is read as selected, followed by "Now playing".
///
/// The whole row is one target ([onTap]); a [trailing] button stays its own
/// target. Pressed, it turns `surface-3`.
///
/// [subtitleHighlights] marks parts of the sub-line (a search's matched
/// words in a lyric line, S-12): `text-1` at weight 600. The design draws
/// them in the accent, which `design-direction.md` §2.2 does not allow
/// there (WI-032).
class OffbeatListRow extends StatelessWidget {
  const OffbeatListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleHighlights = const [],
    this.lead,
    this.trailing,
    this.onTap,
    this.current = false,
    this.density = OffbeatRowDensity.simple,
    this.horizontalPadding = OffbeatSpacing.screenMargin,
    this.focusNode,
    this.minHeight,
  }) : assert(
         minHeight == null || minHeight >= OffbeatPressable.minTarget,
         'a row is at least the 48 px target',
       );

  final String title;
  final String? subtitle;

  /// Ranges of [subtitle] (UTF-16 offsets) to highlight, in order and not
  /// overlapping; ranges outside it are ignored.
  final List<TextRange> subtitleHighlights;

  final Widget? lead;

  /// A 48 px action (an `OffbeatIconButton` with a 44 px circle), or text
  /// that ends with [trailingTextEnd] of space.
  final Widget? trailing;

  final VoidCallback? onTap;
  final bool current;
  final OffbeatRowDensity density;

  /// Left padding, and right padding without [trailing] (`kit.js` `pad`).
  final double horizontalPadding;

  final FocusNode? focusNode;

  /// Replaces [density]'s row height where an artboard draws another one
  /// (Studio's Album tracklist: 46, so 48 by the target rule; WI-034).
  /// At least [OffbeatPressable.minTarget].
  final double? minHeight;

  /// The row's least height: [minHeight], else [density]'s.
  double get rowHeight => minHeight ?? density.rowHeight;

  /// Gap between [lead] and the text.
  static const double leadGap = OffbeatSpacing.s12;

  /// Gap between the title and the sub-line (`gap: 1px`).
  static const double lineGap = 1;

  /// How far a 48 px target reaches beyond the design's 44 px button on
  /// each side. The design pads the row `pad - 8` at the right and leaves
  /// 4 before the button; both shrink by this much, so the circle sits
  /// where the design draws it.
  static const double targetInset =
      (OffbeatPressable.minTarget - OffbeatIconButton.defaultSize) / 2;

  /// Space after trailing text that is not a button (`kit.js`: 8 px), with
  /// [targetInset] added back.
  static const double trailingTextEnd = 8 + targetInset;

  /// Text scale above which titles may take two lines before the ellipsis
  /// (`kit.js` cuts them at one; large text must not cut copy short).
  static const double twoLineTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final lines = MediaQuery.textScalerOf(context).scale(1) > twoLineTextScale
        ? 2
        : 1;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: OffbeatType.bodyL.copyWith(
            color: current ? colors.accent : t.text1,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: lineGap),
          Text.rich(
            _subtitleSpan(
              subtitle!,
              subtitleHighlights,
              highlight: OffbeatType.label.copyWith(color: t.text1),
            ),
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: OffbeatType.label.copyWith(
              fontWeight: FontWeight.w400,
              color: t.text2,
            ),
          ),
        ],
        if (current)
          Semantics(
            label: AppLocalizations.of(context).trackNowPlaying,
            child: const SizedBox.shrink(),
          ),
      ],
    );
    final padding = EdgeInsets.only(
      left: horizontalPadding,
      right: trailing == null
          ? horizontalPadding
          : horizontalPadding - 8 - targetInset,
    );
    // Only the pressed colour animates; size and padding follow the row at
    // once.
    Widget content(bool pressed) => AnimatedContainer(
      duration: OffbeatMotion.micro,
      color: pressed ? colors.pressedSurface : Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: rowHeight),
        child: Padding(
          padding: padding,
          child: Row(
            children: [
              if (lead != null) ...[lead!, const SizedBox(width: leadGap)],
              Expanded(child: text),
              if (trailing != null) ...[
                const SizedBox(width: 4 - targetInset),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
    final onTap = this.onTap;
    if (onTap == null) {
      return MergeSemantics(child: content(false));
    }
    return OffbeatPressable(
      onPressed: onTap,
      selected: current ? true : null,
      focusNode: focusNode,
      minSize: Size(OffbeatPressable.minTarget, rowHeight),
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        offset: -FocusRing.width,
        child: content(states.contains(WidgetState.pressed)),
      ),
    );
  }
}

/// [text] with each of [ranges] in [highlight]; the rest in the
/// inherited style.
TextSpan _subtitleSpan(
  String text,
  List<TextRange> ranges, {
  required TextStyle highlight,
}) {
  if (ranges.isEmpty) return TextSpan(text: text);
  final spans = <TextSpan>[];
  var at = 0;
  for (final range in ranges) {
    final start = range.start.clamp(at, text.length);
    final end = range.end.clamp(start, text.length);
    if (start > at) spans.add(TextSpan(text: text.substring(at, start)));
    if (end > start) {
      spans.add(TextSpan(text: text.substring(start, end), style: highlight));
    }
    at = end;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return TextSpan(children: spans);
}

/// What a track row shows before the title.
enum OffbeatTrackLead {
  /// The track's sleeve (album lists, search results, Home).
  artwork,

  /// The track number; the equalizer bars when it is the current track
  /// (album tracklists).
  number,
}

/// What a track row shows at the end (`kit.js` `trackRow` `trail`).
enum OffbeatTrackTrailing {
  /// The "more" button (track options).
  more,

  /// The length of the track.
  duration,

  /// The length, then the "more" button.
  both,

  /// A drag handle (Up Next).
  drag,

  /// Nothing.
  none,
}

/// Track row (`kit.js` `K.trackRow`): a [OffbeatListRow] with the track's
/// sleeve or number, its title and artist, and a length and / or "more"
/// button at the end.
///
/// The current track's title is in the accent; with an [OffbeatTrackLead.number]
/// lead its number becomes the animated equalizer bars, which stop when
/// [playing] is false.
class OffbeatTrackRow extends StatelessWidget {
  const OffbeatTrackRow({
    super.key,
    required this.title,
    this.subtitle,
    this.artwork,
    this.lead = OffbeatTrackLead.artwork,
    this.index,
    this.duration,
    this.trailing = OffbeatTrackTrailing.more,
    this.current = false,
    this.playing = true,
    this.density = OffbeatRowDensity.simple,
    this.onTap,
    this.onMore,
    this.minHeight,
  }) : assert(
         lead != OffbeatTrackLead.number || index != null,
         'an index lead needs the track number',
       ),
       assert(
         (trailing != OffbeatTrackTrailing.duration &&
                 trailing != OffbeatTrackTrailing.both) ||
             duration != null,
         'a duration trailing needs the duration',
       );

  final String title;

  /// Usually the artist.
  final String? subtitle;

  /// Sleeve for an [OffbeatTrackLead.artwork] lead; null shows the
  /// placeholder.
  final ImageProvider? artwork;

  final OffbeatTrackLead lead;

  /// Track number for an [OffbeatTrackLead.number] lead.
  final int? index;

  final Duration? duration;
  final OffbeatTrackTrailing trailing;
  final bool current;

  /// Whether the current track is playing (the bars move) or paused.
  final bool playing;

  final OffbeatRowDensity density;

  /// Tapping the row: plays the track (the design links it to the player).
  final VoidCallback? onTap;

  /// The "more" button. Null disables it.
  final VoidCallback? onMore;

  /// Replaces [density]'s row height ([OffbeatListRow.minHeight]).
  final double? minHeight;

  /// Width of the number column (`kit.js`: 24).
  static const double indexWidth = 24;

  /// Edge of the drag handle's box and icon.
  static const double dragIconSize = 20;

  /// Icon of the "more" button (`kit.js`: 20 px in `text-2`).
  static const double moreIconSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;

    final Widget leadWidget = switch (lead) {
      OffbeatTrackLead.artwork => OffbeatArtwork(
        image: artwork,
        size: density.sleeveSize,
      ),
      OffbeatTrackLead.number => SizedBox(
        width: indexWidth,
        child: Center(
          child: current
              ? OffbeatEqBars(playing: playing)
              : Text(
                  '$index',
                  style: OffbeatType.body
                      .copyWith(color: t.text3)
                      .withTabularFigures(),
                ),
        ),
      ),
    };

    Widget time({required double end}) => Padding(
      padding: EdgeInsets.only(left: 4, right: end),
      child: Text(
        formatTrackTime(duration!),
        style: OffbeatType.label
            .copyWith(fontWeight: FontWeight.w400, color: t.text3)
            .withTabularFigures(),
      ),
    );
    final more = OffbeatIconButton(
      icon: OffbeatIcons.ellipsis,
      semanticLabel: l10n.trackMoreOptions(title),
      iconSize: moreIconSize,
      color: t.text2,
      onPressed: onMore,
    );

    final Widget? trailingWidget = switch (trailing) {
      OffbeatTrackTrailing.more => more,
      // The design's 4 px padding, then 8 of space.
      OffbeatTrackTrailing.duration => time(
        end: 4 + OffbeatListRow.trailingTextEnd,
      ),
      // 4 px padding less what the button's target takes beyond its circle.
      OffbeatTrackTrailing.both => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          time(end: 4 - OffbeatListRow.targetInset),
          more,
        ],
      ),
      OffbeatTrackTrailing.drag => ExcludeSemantics(
        child: SizedBox.square(
          dimension: OffbeatPressable.minTarget,
          child: Center(
            child: OffbeatIcon(
              OffbeatIcons.gripVertical,
              size: dragIconSize,
              color: t.text3,
            ),
          ),
        ),
      ),
      OffbeatTrackTrailing.none => null,
    };

    return OffbeatListRow(
      title: title,
      subtitle: subtitle,
      lead: leadWidget,
      trailing: trailingWidget,
      current: current,
      density: density,
      minHeight: minHeight,
      onTap: onTap,
    );
  }
}
