import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/domain/library_listings.dart';
import '../../../library/domain/media_id.dart';
import '../shared/history_controller.dart';
import '../../../library/presentation/shared/display_names.dart';
import '../../../library/presentation/shared/song_artwork.dart';

/// The sleeve of an album ([MediaId]) as a row draws it; null shows the
/// placeholder.
typedef HistoryArtworkOf = ImageProvider? Function(MediaId albumId);

/// What History's taps do (`HistoryPage` wires them).
final class HistoryActions {
  const HistoryActions({
    required this.onBack,
    required this.onClear,
    required this.onPlay,
    required this.onRetry,
  });

  final VoidCallback onBack;

  /// "Clear": asks first (`showHistoryClearSheet`).
  final VoidCallback onClear;

  /// A row: plays History from that play.
  final void Function(PlayedTrack play) onPlay;

  /// "Try again" after History failed to load.
  final VoidCallback onRetry;
}

/// Studio's History (S-26 `B-S26-History`), WI-045: Back and "Clear" in the
/// top bar, "History" in display-m, then each day's heading (label type,
/// `text-2`: Today, Yesterday, the weekday, the date) over its plays as 52
/// px Studio rows (sleeve, title, artist, the time it started in `text-3`).
/// The playing song's newest play is in the accent. No glow (as drawn).
/// "Clear" is off while there is nothing to clear.
class HistoryView extends StatelessWidget {
  const HistoryView({
    super.key,
    required this.history,
    required this.today,
    required this.artworkOf,
    required this.actions,
    this.currentTrackId,
  });

  /// The plays, newest first.
  final AsyncValue<List<PlayedTrack>> history;

  /// Local midnight today (the day headings).
  final DateTime today;
  final HistoryArtworkOf artworkOf;
  final HistoryActions actions;
  final MediaId? currentTrackId;

  /// Space for the dock (`padding-bottom: 172px` less its 22 px margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// The title block (`padding: 0 20px 14px`).
  static const double titleBottom = 14;

  /// A day heading (`padding: 14px 20px 6px`).
  static const EdgeInsets dayPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    14,
    OffbeatSpacing.screenMargin,
    6,
  );

  /// The time after a row (`padding: 0 12px 0 4px`); the row's own end
  /// padding gives up [OffbeatListRow.targetInset], so it is added back.
  static const EdgeInsets timePadding = EdgeInsets.only(
    left: 4,
    right: 12 + OffbeatListRow.targetInset,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final plays = history.value;
    final days = plays == null ? const <HistoryDay>[] : historyDays(plays);
    // Only the newest play of the playing song is marked.
    final currentPlay = currentTrackId == null || plays == null
        ? null
        : plays.where((p) => p.track.id == currentTrackId).firstOrNull?.playId;
    return ColoredBox(
      color: t.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            sliver: SliverToBoxAdapter(
              child: OffbeatTopBar(
                onBack: actions.onBack,
                trailing: OffbeatLinkButton(
                  label: l10n.historyClear,
                  semanticLabel: l10n.historyClearSemantics,
                  onPressed: plays == null || plays.isEmpty
                      ? null
                      : actions.onClear,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              0,
              OffbeatSpacing.screenMargin,
              titleBottom,
            ),
            sliver: SliverToBoxAdapter(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.historyTitle,
                  style: OffbeatType.displayM.copyWith(color: t.text1),
                ),
              ),
            ),
          ),
          if (plays == null && history.hasError)
            SliverToBoxAdapter(
              child: OffbeatEmptyState.error(
                title: l10n.errorStateTitle,
                body: l10n.errorStateBody,
                actions: [
                  OffbeatPillButton(
                    label: l10n.errorStateRetry,
                    onPressed: actions.onRetry,
                  ),
                ],
              ),
            )
          else if (plays != null && plays.isEmpty)
            SliverToBoxAdapter(
              child: OffbeatEmptyState(
                title: l10n.historyEmptyTitle,
                body: l10n.historyEmptyBody,
              ),
            )
          else
            for (final day in days)
              SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: dayPadding,
                      child: Semantics(
                        header: true,
                        child: Text(
                          historyDayLabel(day.day, today, l10n),
                          style: OffbeatType.label.copyWith(color: t.text2),
                        ),
                      ),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: day.plays.length,
                    itemBuilder: (context, i) => _PlayRow(
                      play: day.plays[i],
                      current: day.plays[i].playId == currentPlay,
                      artworkOf: artworkOf,
                      onTap: actions.onPlay,
                    ),
                  ),
                ],
              ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: OffbeatDockGeometry.bottomOf(context) + dockClearance,
            ),
          ),
        ],
      ),
    );
  }
}

/// One play: the track's row with the time it started.
class _PlayRow extends StatelessWidget {
  const _PlayRow({
    required this.play,
    required this.current,
    required this.artworkOf,
    required this.onTap,
  });

  final PlayedTrack play;
  final bool current;
  final HistoryArtworkOf artworkOf;
  final void Function(PlayedTrack play) onTap;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    const density = OffbeatRowDensity.studio;
    return OffbeatListRow(
      title: play.track.title,
      subtitle: displayArtist(play.track.artist, AppLocalizations.of(context)),
      lead: OffbeatArtwork(
        image: songArtwork(play.track, artworkOf),
        size: density.sleeveSize,
      ),
      trailing: Padding(
        padding: HistoryView.timePadding,
        child: Text(
          historyTimeLabel(play.playedAt, AppLocalizations.of(context)),
          style: OffbeatType.label
              .copyWith(fontWeight: FontWeight.w400, color: t.text3)
              .withTabularFigures(),
        ),
      ),
      current: current,
      density: density,
      onTap: () => onTap(play),
    );
  }
}

/// The confirmation before History is cleared: what it removes, "Clear
/// history" (the one main action) and "Cancel". Resolves to whether the
/// person confirmed.
class HistoryClearSheet extends StatelessWidget {
  const HistoryClearSheet({
    super.key,
    required this.onConfirm,
    required this.onCancel,
  });

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    return OffbeatSheet(
      semanticLabel: l10n.historyClearTitle,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(
          OffbeatSpacing.screenMargin,
          OffbeatSpacing.s8,
          OffbeatSpacing.screenMargin,
          0,
        ),
        child: Semantics(
          header: true,
          child: Text(
            l10n.historyClearTitle,
            style: OffbeatType.title.copyWith(color: t.text1),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OffbeatSpacing.screenMargin,
          OffbeatSpacing.s8,
          OffbeatSpacing.screenMargin,
          0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.historyClearBody,
              style: OffbeatType.body.copyWith(color: t.text2),
            ),
            const SizedBox(height: OffbeatSpacing.s20),
            OffbeatPillButton(
              label: l10n.historyClearConfirm,
              variant: OffbeatPillVariant.primary,
              size: OffbeatPillSize.medium,
              onPressed: onConfirm,
            ),
            const SizedBox(height: OffbeatSpacing.s12),
            OffbeatPillButton(
              label: l10n.historyClearCancel,
              variant: OffbeatPillVariant.secondaryOnSheet,
              size: OffbeatPillSize.medium,
              onPressed: onCancel,
            ),
          ],
        ),
      ),
    );
  }
}
