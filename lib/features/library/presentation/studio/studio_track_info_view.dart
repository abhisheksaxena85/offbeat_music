import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/track_info_controller.dart';

/// What Track info's taps do (`TrackInfoPage` wires them).
final class TrackInfoActions {
  const TrackInfoActions({
    required this.onBack,
    required this.onRetry,
    this.onEditTags,
  });

  final VoidCallback onBack;

  /// The top bar's tag button: the tag editor (S-53) for this song; null
  /// hides it (the song is not in the library).
  final VoidCallback? onEditTags;

  /// "Try again" after the song failed to load.
  final VoidCallback onRetry;
}

/// Studio's Track info (S-54 `B-S54-TrackInfo`), WI-046: Back and the tag
/// button (Edit tags) in the top bar; the 64 px sleeve beside the title in
/// display-m and "Artist, Album"; then three groups of name / value lines
/// (body type: names in `text-2`, values in `text-1` with tabular figures,
/// right-aligned, wrapping): the file (Format, Bitrate, Length, Size,
/// Location, ReplayGain), "Credits" (what the tags say) and "Your
/// listening" (Plays, Last played, Added). Shown above the shell, so no
/// dock: the page scrolls to the bottom inset.
class StudioTrackInfoView extends StatelessWidget {
  const StudioTrackInfoView({
    super.key,
    required this.info,
    required this.artwork,
    required this.actions,
  });

  /// The song's details; null when it is not in the library (any more).
  final AsyncValue<TrackInfoViewData?> info;

  /// The song's album artwork; null shows the placeholder.
  final ImageProvider? artwork;
  final TrackInfoActions actions;

  /// The header (`padding: 4px 20px 16px`, 14 between sleeve and text).
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    4,
    OffbeatSpacing.screenMargin,
    16,
  );
  static const double sleeveSize = 64;
  static const double headerGap = 14;

  /// Space below the last group, above the bottom inset.
  static const double bottomSpace = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final data = info.value;
    final padding = MediaQuery.paddingOf(context);
    // A Material of its own (BUG-014): without one, text falls back to
    // MaterialApp's error style (a yellow double underline).
    return Material(
      color: t.bg,
      child: ListView(
        padding: EdgeInsets.only(
          top: padding.top,
          bottom: padding.bottom + bottomSpace,
        ),
        children: [
          OffbeatTopBar(
            onBack: actions.onBack,
            trailing: data == null || actions.onEditTags == null
                ? null
                : OffbeatIconButton(
                    icon: OffbeatIcons.tag,
                    iconSize: 22,
                    semanticLabel: l10n.trackInfoEditTags,
                    onPressed: actions.onEditTags,
                  ),
          ),
          if (data != null) ...[
            _Header(data: data, artwork: artwork),
            if (data.file.isNotEmpty) TrackInfoGroup(entries: data.file),
            if (data.credits.isNotEmpty) ...[
              OffbeatCaption(l10n.trackInfoCredits),
              TrackInfoGroup(entries: data.credits),
            ],
            if (data.listening.isNotEmpty) ...[
              OffbeatCaption(l10n.trackInfoListening),
              TrackInfoGroup(entries: data.listening),
            ],
          ] else if (info.hasError)
            OffbeatEmptyState.error(
              title: l10n.errorStateTitle,
              body: l10n.errorStateBody,
              actions: [
                OffbeatPillButton(
                  label: l10n.errorStateRetry,
                  onPressed: actions.onRetry,
                ),
              ],
            )
          else if (info.hasValue)
            OffbeatEmptyState(
              title: l10n.trackInfoGoneTitle,
              body: l10n.trackInfoGoneBody,
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.data, required this.artwork});

  final TrackInfoViewData data;
  final ImageProvider? artwork;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return Padding(
      padding: StudioTrackInfoView.headerPadding,
      child: Row(
        children: [
          OffbeatArtwork(
            image: artwork,
            size: StudioTrackInfoView.sleeveSize,
            // The album is in the line beside it.
          ),
          const SizedBox(width: StudioTrackInfoView.headerGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    data.title,
                    style: OffbeatType.displayM.copyWith(color: t.text1),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.subtitle,
                  style: OffbeatType.body.copyWith(color: t.text2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A group of name / value lines (`kv` in `s_studio.js`): at least 44
/// tall, padded 4 / 16, the name at its own width (never more than half
/// the line) and the value in the rest, right-aligned and wrapping (a
/// long file location; a word longer than the line breaks anywhere), 16
/// apart. Read as one: "Format, FLAC,
/// 24-bit / 96 kHz".
class TrackInfoGroup extends StatelessWidget {
  const TrackInfoGroup({super.key, required this.entries});

  final List<TrackInfoEntry> entries;

  static const double minHeight = 44;
  static const EdgeInsets rowPadding = EdgeInsets.symmetric(
    horizontal: OffbeatSpacing.s16,
    vertical: OffbeatSpacing.s4,
  );
  static const double gap = OffbeatSpacing.s16;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    final name = OffbeatType.body.copyWith(color: t.text2);
    final value = OffbeatType.body
        .copyWith(color: t.text1)
        .withTabularFigures();
    return OffbeatGroup(
      children: [
        for (final entry in entries)
          MergeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: rowPadding,
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: (constraints.maxWidth - gap) / 2,
                        ),
                        child: Text(entry.label, style: name),
                      ),
                      const SizedBox(width: gap),
                      Expanded(
                        child: Text(
                          entry.value,
                          textAlign: TextAlign.right,
                          style: value,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
