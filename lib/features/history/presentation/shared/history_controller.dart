import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/library_listings.dart';
import '../../../library/presentation/shared/collection_player.dart';
import '../../data/history_providers.dart';
import '../../domain/play_source.dart';

part 'history_controller.g.dart';

// History (S-26, Studio only; WI-045): the plays recorded on this phone
// (WI-025's rule), newest first, grouped by day, from the library's
// `playHistory` listing, so a new play shows at once. "Clear" removes them
// all after a confirmation.

/// How many plays History lists (the newest).
const int historyLimit = 500;

/// One day of History: its plays, newest first.
final class HistoryDay {
  const HistoryDay(this.day, this.plays);

  /// Local midnight of the day.
  final DateTime day;
  final List<PlayedTrack> plays;
}

/// [plays] (newest first) in days by local date, newest day first.
List<HistoryDay> historyDays(List<PlayedTrack> plays) {
  final days = <HistoryDay>[];
  for (final play in plays) {
    final local = play.playedAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    if (days.isEmpty || days.last.day != day) {
      days.add(HistoryDay(day, []));
    }
    days.last.plays.add(play);
  }
  return days;
}

/// A day's heading: "Today", "Yesterday", the weekday within the week
/// ("Monday"), else the date ("12 November"; with the year when it is not
/// [today]'s).
String historyDayLabel(DateTime day, DateTime today, AppLocalizations l10n) {
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (days == 0) return l10n.historyToday;
  if (days == 1) return l10n.historyYesterday;
  if (days > 1 && days < 7) {
    return DateFormat('EEEE', l10n.localeName).format(day);
  }
  return DateFormat(
    day.year == today.year ? 'd MMMM' : 'd MMMM y',
    l10n.localeName,
  ).format(day);
}

/// When a play started, as the artboard writes it ("9:42 pm"), in local
/// time (as Settings' "Last scan").
String historyTimeLabel(DateTime playedAt, AppLocalizations l10n) => DateFormat(
  'h:mm a',
  l10n.localeName,
).format(playedAt.toLocal()).toLowerCase();

/// The newest [historyLimit] plays, newest first.
@riverpod
class HistoryController extends _$HistoryController {
  @override
  Future<List<PlayedTrack>> build() =>
      ref.watch(playHistoryProvider(limit: historyLimit).future);

  /// Plays History's songs from [play] on (the same song may come again
  /// later in the list), keeping the shuffle setting. The queue has no
  /// collection source.
  Future<void> playFrom(PlayedTrack play) async {
    final plays = state.value ?? const <PlayedTrack>[];
    final index = plays.indexWhere((p) => p.playId == play.playId);
    if (index < 0) return;
    await ref
        .read(collectionPlayerProvider)
        .playAt([for (final p in plays) p.track], index, PlaySource.other);
  }

  /// Removes every recorded play; returns how many there were.
  Future<int> clear() => ref.read(playEventRepositoryProvider).clear();
}
