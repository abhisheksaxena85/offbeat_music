import 'package:flutter/material.dart';

import '../../../../design/accent/accent_palette.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';

/// What You shows.
final class YouValues {
  const YouValues({
    required this.listened,
    required this.days,
    required this.dayLetters,
    required this.chartLabel,
    required this.theme,
  }) : assert(days.length == dayLetters.length);

  /// This week's time listened ("6 hr 12 min").
  final String listened;

  /// The time listened each day, Monday first; drawn relative to the
  /// longest.
  final List<Duration> days;

  /// The days' letters under the bars ("M", "T", …).
  final List<String> dayLetters;

  /// What the bars say to a screen reader.
  final String chartLabel;

  /// The theme, as the Appearance row shows it ("Dark").
  final String theme;
}

/// Where You's links go.
final class YouActions {
  const YouActions({
    required this.onListeningStats,
    required this.onHistory,
    required this.onAppearance,
    required this.onSettings,
  });

  /// The week card and the Listening stats row.
  final VoidCallback onListeningStats;
  final VoidCallback onHistory;
  final VoidCallback onAppearance;
  final VoidCallback onSettings;
}

/// You (S-15, `B-S15-You`; WI-040): the header (a 56 px avatar circle,
/// "You", "Listening on this phone"), the "This week" card (the time
/// listened, a chevron, a bar per day in the data tone) and "More": Listening
/// stats, History, Appearance (with the theme), Settings. The artboard's
/// "Sign in" is hidden (ADR-008: no accounts in v1).
class YouView extends StatelessWidget {
  const YouView({super.key, required this.values, required this.actions});

  final YouValues values;
  final YouActions actions;

  /// Around the header (`padding: 4px 20px 14px; gap: 14px`).
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s4,
    OffbeatSpacing.screenMargin,
    14,
  );
  static const double headerGap = 14;
  static const double avatarSize = 56;
  static const double avatarIconSize = 26;

  /// Space between the end of the content and the bottom of the screen
  /// (`padding-bottom: 172px`, 22 of it the dock's margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;

    final header = Padding(
      padding: headerPadding,
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                color: c.surface2,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: OffbeatIcon(
                OffbeatIcons.user,
                size: avatarIconSize,
                color: c.text2,
              ),
            ),
          ),
          const SizedBox(width: headerGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.youTitle,
                    style: OffbeatType.displayM.copyWith(color: c.text1),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  l10n.youSubtitle,
                  style: OffbeatType.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: c.text2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return ColoredBox(
      color: c.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top,
              bottom: OffbeatDockGeometry.bottomOf(context) + dockClearance,
            ),
            sliver: SliverList.list(
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OffbeatSpacing.screenMargin,
                  ),
                  child: YouWeekCard(
                    caption: l10n.youThisWeek,
                    listened: values.listened,
                    days: values.days,
                    dayLetters: values.dayLetters,
                    chartLabel: values.chartLabel,
                    onPressed: actions.onListeningStats,
                  ),
                ),
                OffbeatCaption(l10n.youMore),
                OffbeatGroup(
                  children: [
                    OffbeatNavRow(
                      icon: OffbeatIcons.chartNoAxesColumn,
                      label: l10n.youListeningStats,
                      onTap: actions.onListeningStats,
                    ),
                    OffbeatNavRow(
                      icon: OffbeatIcons.clock,
                      label: l10n.youHistory,
                      onTap: actions.onHistory,
                    ),
                    OffbeatNavRow(
                      icon: OffbeatIcons.palette,
                      label: l10n.youAppearance,
                      value: values.theme,
                      onTap: actions.onAppearance,
                    ),
                    OffbeatNavRow(
                      icon: OffbeatIcons.settings,
                      label: l10n.youSettings,
                      onTap: actions.onSettings,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "This week" (`B-S15-You`): a `surface-1` card, 14 px corners, padded 16,
/// gap 14: the caption (label, `text-2`) over the time (display-l, tabular
/// figures) with a chevron, then [YouDayBars]. One link (Listening stats).
class YouWeekCard extends StatelessWidget {
  const YouWeekCard({
    super.key,
    required this.caption,
    required this.listened,
    required this.days,
    required this.dayLetters,
    required this.chartLabel,
    required this.onPressed,
  });

  final String caption;
  final String listened;
  final List<Duration> days;
  final List<String> dayLetters;
  final String chartLabel;
  final VoidCallback onPressed;

  static const double padding = OffbeatSpacing.s16;
  static const double gap = 14;
  static const double chevronSize = 20;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final tone =
        Theme.of(context).extension<AccentPalette>()?.dataTone ??
        AccentPalette.fallback.dataTone;
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: true,
      semanticLabel: '$caption. $listened. $chartLabel',
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatRadii.card,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: states.contains(WidgetState.pressed)
                ? c.surface2
                : c.surface1,
            borderRadius: BorderRadius.circular(OffbeatRadii.card),
          ),
          child: Padding(
            padding: const EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            caption,
                            style: OffbeatType.label.copyWith(color: c.text2),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            listened,
                            style: OffbeatType.displayL.copyWith(
                              color: c.text1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    OffbeatIcon(
                      OffbeatIcons.chevronRight,
                      size: chevronSize,
                      color: c.text3,
                    ),
                  ],
                ),
                const SizedBox(height: gap),
                YouDayBars(
                  days: days,
                  letters: dayLetters,
                  color: tone,
                  letterColor: c.text2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A bar per day, 4 apart (`B-S15-You`): a 14 px bar with 3 px top corners
/// in the data tone (`design-direction.md` §2.5), as tall as the day's
/// listening against the longest day's 56 px; under it the day's letter
/// (micro, `text-2`), 6 below. A day with no listening has no bar.
class YouDayBars extends StatelessWidget {
  const YouDayBars({
    super.key,
    required this.days,
    required this.letters,
    required this.color,
    required this.letterColor,
  });

  final List<Duration> days;
  final List<String> letters;
  final Color color;
  final Color letterColor;

  static const double maxBarHeight = 56;
  static const double barWidth = 14;
  static const double barRadius = 3;
  static const double gap = 4;
  static const double letterGap = 6;

  /// The height of a day's bar: its share of [longest] of [maxBarHeight],
  /// rounded to whole pixels, at least 1 when it has any listening.
  static double heightOf(Duration day, Duration longest) {
    if (day <= Duration.zero || longest <= Duration.zero) return 0;
    final share = day.inMilliseconds / longest.inMilliseconds;
    return (share * maxBarHeight).roundToDouble().clamp(1, maxBarHeight);
  }

  @override
  Widget build(BuildContext context) {
    final longest = days.fold(
      Duration.zero,
      (max, day) => day > max ? day : max,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < days.length; i++) ...[
          if (i > 0) const SizedBox(width: gap),
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: maxBarHeight,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      key: ValueKey('you-day-bar-$i'),
                      width: barWidth,
                      height: heightOf(days[i], longest),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(barRadius),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: letterGap),
                Text(
                  letters[i],
                  style: OffbeatType.micro.copyWith(color: letterColor),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
