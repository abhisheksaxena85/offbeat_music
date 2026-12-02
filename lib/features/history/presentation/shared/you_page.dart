import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/routes/route_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/shared/home_sections_controller.dart';
import '../../../home/presentation/studio/studio_home_page.dart';
import '../../../settings/data/settings_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../../settings/presentation/shared/settings_parts.dart';
import '../studio/you_view.dart';
import 'you_controller.dart';

// You's wiring (S-15, Studio only; WI-040): this week's listening and the
// theme, and where each link goes. The screens it opens are registered
// below the tab (`/x/you/…`).

/// The You tab (S-15): [YouView] with this week's listening ([youWeekProvider];
/// an empty week until it is read) and the stored theme.
///
/// The week card and Listening stats → S-62; History → S-26; Appearance →
/// S-61; Settings → S-60.
class YouPage extends ConsumerWidget {
  const YouPage({super.key});

  /// Where the tab is; the screens it opens go below it.
  static final String location = AppRoutes.tab(AppMode.studio, ShellTab.you);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final week =
        ref.watch(youWeekProvider).value ??
        YouWeek(
          startOfWeek(ref.watch(homeDayProvider)),
          List.filled(DateTime.daysPerWeek, Duration.zero),
        );
    void push(ShellScreen screen) =>
        unawaited(context.push(screen.locationUnder(location)));

    return YouView(
      values: YouValues(
        listened: StudioHomeView.listenedText(l10n, week.listened),
        days: week.days,
        dayLetters: youDayLetters(week, locale),
        chartLabel: youWeekChartLabel(week, l10n, locale),
        theme: settingsThemeText(ref.watch(themeModeSettingProvider), l10n),
      ),
      actions: YouActions(
        onListeningStats: () => push(ShellScreens.listeningStats),
        onHistory: () => push(ShellScreens.history),
        onAppearance: () => push(ShellScreens.appearance),
        onSettings: () => push(ShellScreens.settings),
      ),
    );
  }
}

/// The days of [week] as the bars label them: the narrow weekday ("M", "T").
List<String> youDayLetters(YouWeek week, String locale) {
  final format = DateFormat('EEEEE', locale);
  return [
    for (var i = 0; i < week.days.length; i++) format.format(_dayOf(week, i)),
  ];
}

/// What the bars say: the longest day and its time, or that nothing was
/// played yet.
String youWeekChartLabel(YouWeek week, AppLocalizations l10n, String locale) {
  final longest = week.longestDay;
  if (longest == null) return l10n.youWeekChartNone;
  return l10n.youWeekChart(
    DateFormat('EEEE', locale).format(_dayOf(week, longest)),
    StudioHomeView.listenedText(l10n, week.days[longest]),
  );
}

DateTime _dayOf(YouWeek week, int index) =>
    DateTime(week.start.year, week.start.month, week.start.day + index);
