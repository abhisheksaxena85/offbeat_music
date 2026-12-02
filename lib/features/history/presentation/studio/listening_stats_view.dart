import 'package:flutter/material.dart';

import '../../../../design/accent/accent_palette.dart';
import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/controls/segmented.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/listening_stats.dart';
import 'stats_charts.dart';

/// One ranked row of S-62: its name, its value and its bar's share.
final class StatsRow {
  const StatsRow({
    required this.label,
    required this.valueText,
    required this.share,
    this.semanticValue,
    this.artwork,
  });

  final String label;
  final String valueText;
  final double share;

  /// Spoken in place of [valueText] ("Juno Varela, 12 plays").
  final String? semanticValue;

  /// A song's sleeve (null: the placeholder).
  final ImageProvider? artwork;
}

/// What Listening stats shows, in words.
final class ListeningStatsValues {
  const ListeningStatsValues({
    required this.period,
    required this.heroLabel,
    required this.heroValue,
    required this.changeLine,
    required this.chartLabel,
    required this.columns,
    required this.axis,
    required this.picked,
    required this.topArtists,
    required this.topSongs,
    required this.songsPlayed,
    required this.dayParts,
    required this.played,
  });

  final StatsPeriod period;

  /// "This week", or the picked day ("Saturday").
  final String heroLabel;

  /// "6 hr 12 min".
  final String heroValue;

  /// "48 min more than last week".
  final String changeLine;
  final String chartLabel;
  final List<StatsColumn> columns;
  final StatsAxis axis;
  final int? picked;
  final List<StatsRow> topArtists;
  final List<StatsRow> topSongs;

  /// "38 songs played".
  final String songsPlayed;
  final List<StatsRow> dayParts;

  /// Whether anything was played in the period (else the lists give way to
  /// a line saying where they will show).
  final bool played;
}

/// What S-62's controls do.
final class ListeningStatsActions {
  const ListeningStatsActions({
    required this.onBack,
    required this.onPeriod,
    required this.onPick,
    required this.onRetry,
  });

  final VoidCallback onBack;
  final ValueChanged<StatsPeriod> onPeriod;
  final ValueChanged<int?> onPick;
  final VoidCallback onRetry;
}

/// Listening stats (S-62, `B-S62-ListeningStats`; WI-048), Studio only:
/// Back; "Listening stats" (display-m); Week / Month / Year; the total
/// (label `text-2` over display-xl with tabular figures) and the change
/// against the period before (body `text-2`); the day columns
/// ([StatsColumnChart], months for a year); "Top artists" (a 36 px circle
/// each), "Top songs" (a 36 px sleeve each, with how many songs were
/// played) and "When you listen" (the four parts of the day as
/// percentages) as ranked bars ([StatsRankedBar]). All marks in the data
/// tone (`design-direction.md` §2.5); no accent, no glow. The artboard's
/// fictional people are the library's artists and songs.
class ListeningStatsView extends StatelessWidget {
  const ListeningStatsView({
    super.key,
    required this.values,
    required this.actions,
    this.failed = false,
  });

  /// Null while the plays are read.
  final ListeningStatsValues? values;
  final ListeningStatsActions actions;

  /// The plays could not be read.
  final bool failed;

  /// Space for the dock (`padding-bottom: 172px` less its 22 px margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// The title block (`padding: 0 20px 14px`).
  static const double titleBottom = 14;

  /// The total's block (`padding: 20px 20px 0; gap: 2px`).
  static const double heroTop = 20;
  static const double heroGap = 2;

  /// The chart (`margin: 10px 20px 0`).
  static const double chartTop = 10;

  /// The sections' headings (`B-S62` `K.head`: 14 / 8, then 22 / 8).
  static const double firstHeadTop = 14;
  static const double headTop = 22;
  static const double headBottom = 8;

  /// Between ranked rows: 6 (artists, songs), 2 (parts of the day).
  static const double rowGap = 6;
  static const double partGap = 2;

  /// A face or sleeve before a ranked row.
  static const double leadSize = 36;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final tone =
        Theme.of(context).extension<AccentPalette>()?.dataTone ??
        AccentPalette.fallback.dataTone;
    final values = this.values;

    Widget margin(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
      ),
      child: child,
    );

    Widget rows(
      List<StatsRow> list,
      double gap, {
      Widget Function(StatsRow)? lead,
    }) => margin(
      Column(
        children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            StatsRankedBar(
              label: list[i].label,
              valueText: list[i].valueText,
              semanticValue: list[i].semanticValue,
              share: list[i].share,
              color: tone,
              leading: lead?.call(list[i]),
            ),
          ],
        ],
      ),
    );

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          OffbeatSpacing.screenMargin,
          0,
          OffbeatSpacing.screenMargin,
          titleBottom,
        ),
        child: Semantics(
          header: true,
          child: Text(
            l10n.statsTitle,
            style: OffbeatType.displayM.copyWith(color: t.text1),
          ),
        ),
      ),
      margin(
        OffbeatSegmentedControl<StatsPeriod>(
          semanticLabel: l10n.statsPeriods,
          segments: [
            OffbeatSegment(StatsPeriod.week, l10n.statsPeriodWeek),
            OffbeatSegment(StatsPeriod.month, l10n.statsPeriodMonth),
            OffbeatSegment(StatsPeriod.year, l10n.statsPeriodYear),
          ],
          selected: values?.period ?? StatsPeriod.week,
          onChanged: values == null ? null : actions.onPeriod,
        ),
      ),
    ];

    if (failed && values == null) {
      children.add(
        OffbeatEmptyState.error(
          title: l10n.errorStateTitle,
          body: l10n.errorStateBody,
          actions: [
            OffbeatPillButton(
              label: l10n.errorStateRetry,
              onPressed: actions.onRetry,
            ),
          ],
        ),
      );
    } else if (values != null) {
      children.addAll([
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            heroTop,
            OffbeatSpacing.screenMargin,
            0,
          ),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  values.heroLabel,
                  key: const ValueKey('stats-hero-label'),
                  style: OffbeatType.label.copyWith(color: t.text2),
                ),
                const SizedBox(height: heroGap),
                Text(
                  values.heroValue,
                  key: const ValueKey('stats-hero-value'),
                  style: OffbeatType.displayXl.copyWith(
                    color: t.text1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: heroGap),
                Text(
                  values.changeLine,
                  style: OffbeatType.body.copyWith(color: t.text2),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: chartTop),
        margin(
          StatsColumnChart(
            columns: values.columns,
            axis: values.axis,
            color: tone,
            semanticLabel: values.chartLabel,
            picked: values.picked,
            onPick: actions.onPick,
          ),
        ),
      ]);
      if (!values.played) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              headTop,
              OffbeatSpacing.screenMargin,
              0,
            ),
            child: Text(
              l10n.statsEmptyBody,
              style: OffbeatType.body.copyWith(color: t.text2),
            ),
          ),
        );
      } else {
        if (values.topArtists.isNotEmpty) {
          children.addAll([
            OffbeatSectionHeader(
              title: l10n.statsTopArtists,
              top: firstHeadTop,
              bottom: headBottom,
            ),
            rows(
              values.topArtists,
              rowGap,
              lead: (_) =>
                  const OffbeatArtwork.artist(image: null, size: leadSize),
            ),
          ]);
        }
        if (values.topSongs.isNotEmpty) {
          children.addAll([
            _SongsHead(
              title: l10n.statsTopSongs,
              count: values.songsPlayed,
              top: values.topArtists.isEmpty ? firstHeadTop : headTop,
            ),
            rows(
              values.topSongs,
              rowGap,
              lead: (row) => OffbeatArtwork(image: row.artwork, size: leadSize),
            ),
          ]);
        }
        children.addAll([
          OffbeatSectionHeader(
            title: l10n.statsWhenYouListen,
            top: headTop,
            bottom: headBottom,
          ),
          rows(values.dayParts, partGap),
        ]);
      }
    }

    return ColoredBox(
      color: t.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            sliver: SliverToBoxAdapter(
              child: OffbeatTopBar(onBack: actions.onBack),
            ),
          ),
          SliverList.list(children: children),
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

/// "Top songs" with how many songs were played at its end (label,
/// `text-2`), on the heading's line (`K.head`: baseline-aligned, space
/// between); under it when there is no room.
class _SongsHead extends StatelessWidget {
  const _SongsHead({
    required this.title,
    required this.count,
    required this.top,
  });

  final String title;
  final String count;
  final double top;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        top,
        OffbeatSpacing.screenMargin,
        ListeningStatsView.headBottom,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: OffbeatSectionHeader.gap,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: OffbeatType.title.copyWith(color: t.text1),
            ),
          ),
          Text(
            count,
            key: const ValueKey('stats-songs-played'),
            style: OffbeatType.label.copyWith(color: t.text2),
          ),
        ],
      ),
    );
  }
}
