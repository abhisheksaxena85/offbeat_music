import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/studio/studio_home_page.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/media_id.dart';
import '../../../library/presentation/shared/display_names.dart';
import '../../domain/listening_stats.dart';
import '../studio/listening_stats_view.dart';
import '../studio/stats_charts.dart';
import 'listening_stats_controller.dart';

// Listening stats' wiring (S-62, Studio only; WI-048): the period chosen,
// the column picked, and the words for what `listeningStatsProvider` adds
// up. `studio/listening_stats_view.dart` draws it.

/// Listening stats (S-62), opened below the You tab (its week card and
/// row) and Studio Home's stats teaser. Week / Month / Year pick the
/// period that holds today; a picked column shows its own time until it is
/// tapped again or the period changes.
class ListeningStatsPage extends ConsumerStatefulWidget {
  const ListeningStatsPage({super.key});

  @override
  ConsumerState<ListeningStatsPage> createState() => _ListeningStatsPageState();
}

class _ListeningStatsPageState extends ConsumerState<ListeningStatsPage> {
  StatsPeriod _period = StatsPeriod.week;
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(listeningStatsProvider(_period));
    final covers = ref.watch(albumArtworkImagesProvider);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final value = stats.value;
    // A pick from before the period changed, or past a shorter month.
    final picked =
        value != null && _picked != null && _picked! < value.columns.length
        ? _picked
        : null;
    return ListeningStatsView(
      values: value == null
          ? null
          : listeningStatsValues(
              value,
              l10n,
              locale,
              picked: picked,
              artworkOf: (albumId) => covers == null ? null : covers(albumId),
            ),
      failed: stats.hasError,
      actions: ListeningStatsActions(
        onBack: () => context.pop(),
        onPeriod: (period) => setState(() {
          _period = period;
          _picked = null;
        }),
        onPick: (index) => setState(() => _picked = index),
        onRetry: () => ref.invalidate(listeningStatsProvider(_period)),
      ),
    );
  }
}

/// [stats] in words for S-62, with [picked] (a column) shown in the total.
ListeningStatsValues listeningStatsValues(
  ListeningStats stats,
  AppLocalizations l10n,
  String locale, {
  int? picked,
  ImageProvider? Function(MediaId albumId)? artworkOf,
}) {
  final range = stats.range;
  final period = range.period;
  String time(Duration value) => StudioHomeView.listenedText(l10n, value);

  final columns = [
    for (var i = 0; i < range.columnCount; i++)
      _column(range, i, stats.columns[i], time(stats.columns[i]), locale),
  ];
  final longest = stats.longestColumn;
  final chartLabel = longest == null
      ? l10n.statsChartNone(period.name)
      : l10n.statsChart(
          period.name,
          _columnName(range, longest, locale),
          time(stats.columns[longest]),
        );

  final change = stats.change;
  final changeLine =
      stats.listened == Duration.zero && stats.previousListened == Duration.zero
      ? l10n.statsNothingYet
      : change.inMinutes == 0
      ? l10n.statsSameAsLast(period.name)
      : change.isNegative
      ? l10n.statsLessThanLast(time(-change), period.name)
      : l10n.statsMoreThanLast(time(change), period.name);

  final artistShares = statsShares([
    for (final a in stats.topArtists) a.listened,
  ]);
  // Songs rank by plays: the bar is a share of the most played.
  final mostPlays = stats.topTracks.isEmpty ? 0 : stats.topTracks.first.plays;
  final songShares = [
    for (final s in stats.topTracks) mostPlays == 0 ? 0.0 : s.plays / mostPlays,
  ];
  final partShares = statsShares(stats.dayParts);
  final percents = statsPercentages(stats.dayParts);
  final partNames = [
    l10n.statsMorning,
    l10n.statsAfternoon,
    l10n.statsEvening,
    l10n.statsNight,
  ];

  return ListeningStatsValues(
    period: period,
    heroLabel: picked == null
        ? l10n.statsThisPeriod(period.name)
        : _columnName(range, picked, locale, long: false),
    heroValue: time(picked == null ? stats.listened : stats.columns[picked]),
    changeLine: changeLine,
    chartLabel: chartLabel,
    columns: columns,
    axis: StatsAxis.holding(
      longest == null ? Duration.zero : stats.columns[longest],
    ),
    picked: picked,
    topArtists: [
      for (var i = 0; i < stats.topArtists.length; i++)
        StatsRow(
          label: displayArtist(stats.topArtists[i].name, l10n),
          valueText: time(stats.topArtists[i].listened),
          share: artistShares[i],
        ),
    ],
    topSongs: [
      for (var i = 0; i < stats.topTracks.length; i++)
        StatsRow(
          label: stats.topTracks[i].track.title,
          valueText: l10n.statsPlays(stats.topTracks[i].plays),
          semanticValue:
              '${displayArtist(stats.topTracks[i].track.artist, l10n)}, '
              '${l10n.statsPlays(stats.topTracks[i].plays)}',
          share: songShares[i],
          artwork: artworkOf?.call(stats.topTracks[i].track.albumId),
        ),
    ],
    songsPlayed: l10n.statsSongsPlayed(stats.trackCount),
    dayParts: [
      for (final part in DayPart.values)
        StatsRow(
          label: partNames[part.index],
          valueText: l10n.statsPercent(percents[part.index]),
          share: partShares[part.index],
        ),
    ],
    played: stats.plays > 0,
  );
}

/// The first date of column [index] as a local date.
DateTime _dateOf(StatsRange range, int index) {
  final start = range.columnStart(index);
  return DateTime(start.year, start.month, start.day);
}

/// A column's name: "Saturday", "Saturday 12 September" (a month's day;
/// "12 September" in the total), "September".
String _columnName(
  StatsRange range,
  int index,
  String locale, {
  bool long = true,
}) {
  final date = _dateOf(range, index);
  return switch (range.period) {
    StatsPeriod.week => DateFormat('EEEE', locale).format(date),
    StatsPeriod.month => DateFormat(
      long ? 'EEEE d MMMM' : 'd MMMM',
      locale,
    ).format(date),
    StatsPeriod.year => DateFormat('MMMM', locale).format(date),
  };
}

/// Column [index]: a week's short weekday ("Sat"; "S" where it does not
/// fit), a month's day number on
/// the 1st, 8th, 15th, 22nd and 29th (any day's when picked), a year's
/// narrow month ("S").
StatsColumn _column(
  StatsRange range,
  int index,
  Duration value,
  String valueText,
  String locale,
) {
  final date = _dateOf(range, index);
  final (label, selected, narrow) = switch (range.period) {
    StatsPeriod.week => (
      DateFormat('EEE', locale).format(date),
      DateFormat('EEE', locale).format(date),
      DateFormat('EEEEE', locale).format(date),
    ),
    StatsPeriod.month => (
      index % 7 == 0 ? '${date.day}' : '',
      '${date.day}',
      index % 7 == 0 ? '${date.day}' : '',
    ),
    StatsPeriod.year => (
      DateFormat('MMMMM', locale).format(date),
      DateFormat('MMMMM', locale).format(date),
      DateFormat('MMMMM', locale).format(date),
    ),
  };
  return StatsColumn(
    value: value,
    valueText: valueText,
    label: label,
    selectedLabel: selected,
    narrowLabel: narrow,
    semanticLabel: _columnName(range, index, locale),
  );
}
