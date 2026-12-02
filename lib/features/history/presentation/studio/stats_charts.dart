import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';

// Listening stats' charts (S-62, `B-S62-ListeningStats`; WI-048): the day
// columns over a light grid and the ranked bars ("Top artists", "When you
// listen"). Marks are in the data tone, one per screen
// (`design-direction.md` §2.5); numbers and labels are in the text tokens.
// Each chart also reads as a table to a screen reader: one node per column
// or row, with its name and its value, so nothing depends on colour or
// shape alone.

/// The column chart's scale: the time at its top line and the half line
/// under it ("2 h", "1 h", "0" in `B-S62`).
final class StatsAxis {
  const StatsAxis._(this.top);

  /// The smallest step that holds [longest]: 10, 20, 30 minutes or 1 hour;
  /// then even hours (2, 4, 6, 8, 10, 12, 16, 20, 24, 30, 40, 50, 60, 80,
  /// ×10, …), so the half line is a whole number of minutes or hours.
  factory StatsAxis.holding(Duration longest) {
    for (final minutes in const [10, 20, 30, 60]) {
      final top = Duration(minutes: minutes);
      if (longest <= top) return StatsAxis._(top);
    }
    const steps = [2, 4, 6, 8, 10, 12, 16, 20, 24, 30, 40, 50, 60, 80];
    for (var scale = 1; ; scale *= 10) {
      for (final hours in steps) {
        final top = Duration(hours: hours * scale);
        if (longest <= top) return StatsAxis._(top);
      }
    }
  }

  /// The time at the top line.
  final Duration top;

  /// The time at the half line.
  Duration get half => top ~/ 2;

  /// A grid line's label: "2 h", "30 min", "0".
  static String label(Duration value, AppLocalizations l10n) {
    if (value <= Duration.zero) return l10n.statsAxisZero;
    if (value.inMinutes < 60) return l10n.statsAxisMinutes(value.inMinutes);
    return l10n.statsAxisHours(value.inHours);
  }

  /// How tall a column of [value] is when the top is [height] tall: its
  /// share of [top], whole pixels, at least 1 for any listening.
  double heightOf(Duration value, double height) {
    if (value <= Duration.zero) return 0;
    final share = value.inMilliseconds / top.inMilliseconds;
    return (share * height).roundToDouble().clamp(1, height);
  }

  @override
  bool operator ==(Object other) => other is StatsAxis && other.top == top;

  @override
  int get hashCode => top.hashCode;

  @override
  String toString() => 'StatsAxis($top)';
}

/// One column of [StatsColumnChart].
final class StatsColumn {
  const StatsColumn({
    required this.value,
    required this.valueText,
    required this.label,
    required this.semanticLabel,
    String? selectedLabel,
    String? narrowLabel,
  }) : selectedLabel = selectedLabel ?? label,
       narrowLabel = narrowLabel ?? label;

  final Duration value;

  /// The value as text, over the column when it is picked ("1 hr 36 min").
  final String valueText;

  /// Under the column ("M", "8", "J"); empty to leave it out (a month's
  /// days between the marked ones).
  final String label;

  /// Under the column while it is picked ("12" for a month's day).
  final String selectedLabel;

  /// [label] when the labels do not fit their columns ("M" for "Mon").
  final String narrowLabel;

  /// Its name for a screen reader ("Saturday").
  final String semanticLabel;
}

/// The day columns of `B-S62` (one per day of a week or month, one per
/// month of a year): the grid (top, half and zero lines, labelled in micro
/// `text-3`, right-aligned in their own column), a 20 px column with 4 px
/// top corners in [color] (the data tone; narrower when the columns are),
/// the label under it (micro, `text-2`; `text-1` bold when picked) and the
/// picked column's time over it (micro, `text-1`, tabular figures). With
/// nothing picked, the longest column shows its time.
///
/// Tapping or dragging over the chart picks the column under the finger
/// (the whole chart is the target, as a month's columns are narrower than
/// 48); tapping the picked column again lets it go ([onPick] with null).
/// To a screen reader the chart is [semanticLabel] followed by one node
/// per column, read as a table: "Saturday, 1 hr 36 min", selected when
/// picked. The nodes have no tap action (a month's columns are narrower
/// than a 48 px target, and each already says its time).
class StatsColumnChart extends StatelessWidget {
  const StatsColumnChart({
    super.key,
    required this.columns,
    required this.axis,
    required this.color,
    required this.semanticLabel,
    required this.onPick,
    this.picked,
  });

  final List<StatsColumn> columns;
  final StatsAxis axis;

  /// The data tone.
  final Color color;

  /// What the chart is ("Listening per day this week. …").
  final String semanticLabel;

  /// The column picked, or null.
  final int? picked;
  final ValueChanged<int?> onPick;

  /// The grid's height (`B-S62`: 120 px for the axis).
  static const double gridHeight = 120;

  /// Room above the grid's top line for the time over a full column.
  static const double headroom = 20;

  /// The label row under the columns.
  static const double labelRowHeight = 28;

  /// The widest a column is drawn, and its share of a narrow column.
  static const double columnWidth = 20;
  static const double narrowShare = 0.6;
  static const double columnRadius = 4;

  /// The space between the time and the column under it.
  static const double valueGap = 4;

  /// The axis labels' least width (`width: 22px`) and the gap to the line.
  static const double axisLabelWidth = 22;
  static const double axisGap = 8;

  /// Where the columns start: the labels and 6 more (`left: 28px`).
  static const double axisColumnsGap = 6;

  /// The column with the most listening (the first of equal ones), or null
  /// before anything was played.
  int? get longest {
    int? found;
    for (var i = 0; i < columns.length; i++) {
      if (columns[i].value > Duration.zero &&
          (found == null || columns[i].value > columns[found].value)) {
        found = i;
      }
    }
    return found;
  }

  /// The column whose time shows: the picked one, else the longest.
  int? get shown => picked ?? longest;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final micro = OffbeatType.micro.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final lineHeight = scaler.scale(
      (micro.fontSize ?? 11) * (micro.height ?? 14 / 11),
    );
    final top = math.max(headroom, lineHeight + valueGap);
    final labelRow = math.max(labelRowHeight, lineHeight + 8);
    final gridLabels = [
      (axis.top, StatsAxis.label(axis.top, l10n)),
      (axis.half, StatsAxis.label(axis.half, l10n)),
      (Duration.zero, StatsAxis.label(Duration.zero, l10n)),
    ];
    final labelWidth = math.max(
      axisLabelWidth,
      [for (final (_, text) in gridLabels) statsTextWidth(text, micro, scaler)]
          .reduce(math.max),
    );
    final columnsStart = labelWidth + axisColumnsGap;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: SizedBox(
        height: top + gridHeight + labelRow,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final count = columns.length;
            final slot = count == 0 ? 0.0 : (width - columnsStart) / count;
            final barWidth = math.min(columnWidth, slot * narrowShare);
            final shown = this.shown;
            // "Mon" under each day unless one does not fit its column
            // (narrow screens, large text): then "M".
            final narrow = columns.any(
              (column) =>
                  column.narrowLabel != column.label &&
                  statsTextWidth(
                        column.label,
                        micro.copyWith(fontWeight: FontWeight.w700),
                        scaler,
                      ) >
                      slot - 2,
            );
            String labelOf(int i) => i == picked
                ? (narrow ? columns[i].narrowLabel : columns[i].selectedLabel)
                : narrow
                ? columns[i].narrowLabel
                : columns[i].label;

            int? columnAt(double x) {
              if (count == 0 || slot <= 0) return null;
              return ((x - columnsStart) / slot).floor().clamp(0, count - 1);
            }

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // The grid.
                for (final (value, text) in gridLabels)
                  Positioned(
                    left: 0,
                    right: 0,
                    top:
                        top +
                        gridHeight -
                        axis.heightOf(value, gridHeight) -
                        lineHeight / 2,
                    height: lineHeight,
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          SizedBox(
                            width: labelWidth,
                            child: Text(
                              text,
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              softWrap: false,
                              style: micro.copyWith(color: c.text3),
                            ),
                          ),
                          const SizedBox(width: axisGap),
                          Expanded(
                            child: Container(
                              height: 1,
                              color: value == Duration.zero
                                  ? c.surface3
                                  : c.line,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // The columns and their labels.
                for (var i = 0; i < count; i++) ...[
                  Positioned(
                    key: ValueKey('stats-column-$i'),
                    left: columnsStart + slot * i + (slot - barWidth) / 2,
                    width: barWidth,
                    top:
                        top +
                        gridHeight -
                        axis.heightOf(columns[i].value, gridHeight),
                    height: axis.heightOf(columns[i].value, gridHeight),
                    child: ExcludeSemantics(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(columnRadius),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: columnsStart + slot * i - slot,
                    width: slot * 3,
                    top: top + gridHeight,
                    height: labelRow,
                    child: ExcludeSemantics(
                      child: Center(
                        child: Text(
                          labelOf(i),
                          key: ValueKey('stats-column-label-$i'),
                          maxLines: 1,
                          softWrap: false,
                          style: micro.copyWith(
                            color: i == picked ? c.text1 : c.text2,
                            fontWeight: i == picked
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                // The time over the column shown, kept inside the chart.
                if (shown != null)
                  _valueLabel(
                    columns[shown].valueText,
                    micro.copyWith(color: c.text1),
                    scaler,
                    centre: columnsStart + slot * (shown + 0.5),
                    bottom:
                        top +
                        gridHeight -
                        axis.heightOf(columns[shown].value, gridHeight) -
                        valueGap,
                    width: width,
                    lineHeight: lineHeight,
                  ),
                // Taps and drags anywhere over the columns.
                Positioned(
                  left: columnsStart,
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: ExcludeSemantics(
                    child: GestureDetector(
                      key: const ValueKey('stats-columns-touch'),
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        final i = columnAt(
                          details.localPosition.dx + columnsStart,
                        );
                        if (i != null) onPick(i == picked ? null : i);
                      },
                      onHorizontalDragStart: (details) {
                        final i = columnAt(
                          details.localPosition.dx + columnsStart,
                        );
                        if (i != null && i != picked) onPick(i);
                      },
                      onHorizontalDragUpdate: (details) {
                        final i = columnAt(
                          details.localPosition.dx + columnsStart,
                        );
                        if (i != null && i != picked) onPick(i);
                      },
                      dragStartBehavior: DragStartBehavior.down,
                    ),
                  ),
                ),
                // A screen reader's table: a cell per column, its name and
                // time (selected when picked). Not a button: a month's
                // columns are narrower than a 48 px target, and the time
                // a pick would show is already in the cell.
                for (var i = 0; i < count; i++)
                  Positioned(
                    left: columnsStart + slot * i,
                    width: slot,
                    top: 0,
                    bottom: 0,
                    child: Semantics(
                      key: ValueKey('stats-column-node-$i'),
                      selected: i == picked,
                      label:
                          '${columns[i].semanticLabel}, ${columns[i].valueText}',
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _valueLabel(
    String text,
    TextStyle style,
    TextScaler scaler, {
    required double centre,
    required double bottom,
    required double width,
    required double lineHeight,
  }) {
    final textWidth = statsTextWidth(text, style, scaler);
    final left = (centre - textWidth / 2)
        .clamp(0.0, math.max(0.0, width - textWidth))
        .toDouble();
    return Positioned(
      key: const ValueKey('stats-column-value'),
      left: left,
      width: textWidth,
      top: bottom - lineHeight,
      height: lineHeight,
      child: ExcludeSemantics(
        child: Text(text, maxLines: 1, softWrap: false, style: style),
      ),
    );
  }
}

/// One ranked bar (`B-S62` `hbar`): an optional [leading] (36 px), then the
/// name (body, `text-1`, one line with an ellipsis) and the value (body,
/// `text-2`, tabular figures) over a 6 px bar in [color] as wide as
/// [share] of the row, its end rounded 3 px. At least 44 tall (the rows
/// are not tappable). One node to a screen reader: "Mira Solanke, 2 hr
/// 5 min".
class StatsRankedBar extends StatelessWidget {
  const StatsRankedBar({
    super.key,
    required this.label,
    required this.valueText,
    required this.share,
    required this.color,
    this.leading,
    this.semanticValue,
  }) : assert(share >= 0 && share <= 1);

  final String label;
  final String valueText;

  /// The bar's width as a share of the row, 0 to 1.
  final double share;

  /// The data tone.
  final Color color;
  final Widget? leading;

  /// What a screen reader hears for the value, when it differs from
  /// [valueText].
  final String? semanticValue;

  static const double minHeight = 44;
  static const double leadingGap = 12;
  static const double barHeight = 6;
  static const double barRadius = 3;
  static const double textGap = 6;
  static const double valueGap = 8;

  /// The least room the name keeps beside the time; with less, the time
  /// goes under it.
  static const double minNameWidth = 96;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return MergeSemantics(
      child: Semantics(
        label: '$label, ${semanticValue ?? valueText}',
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: leadingGap),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final name = Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OffbeatType.body.copyWith(color: c.text1),
                        );
                        final valueStyle = OffbeatType.body.copyWith(
                          color: c.text2,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        );
                        final value = Text(valueText, style: valueStyle);
                        final valueWidth = statsTextWidth(
                          valueText,
                          valueStyle,
                          MediaQuery.textScalerOf(context),
                        );
                        // Large text: the time goes under the name rather
                        // than squeeze it out (or be cut).
                        if (valueWidth + valueGap + minNameWidth >
                            constraints.maxWidth) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [name, value],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: name),
                            const SizedBox(width: valueGap),
                            value,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: textGap),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: share,
                        child: Container(
                          key: const ValueKey('stats-ranked-bar'),
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius:
                                const BorderRadiusDirectional.horizontal(
                                  end: Radius.circular(barRadius),
                                ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How wide [text] is drawn in [style] at [scaler], whole pixels.
double statsTextWidth(String text, TextStyle style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width.ceilToDouble();
}

/// The share of the longest of [values] each one is (the first ranked bar
/// is full; all 0 when nothing was played).
List<double> statsShares(List<Duration> values) {
  final longest = values.fold(
    Duration.zero,
    (max, value) => value > max ? value : max,
  );
  if (longest <= Duration.zero) return [for (final _ in values) 0];
  return [
    for (final value in values)
      (value.inMilliseconds / longest.inMilliseconds)
          .clamp(0.0, 1.0)
          .toDouble(),
  ];
}

/// Whole percentages of [values]' sum that add up to 100 (largest
/// remainders get the leftover points; "12%", "23%", …); all 0 when the
/// sum is 0.
List<int> statsPercentages(List<Duration> values) {
  final total = values.fold(0, (sum, value) => sum + value.inMilliseconds);
  if (total <= 0) return [for (final _ in values) 0];
  final exact = [for (final v in values) v.inMilliseconds * 100 / total];
  final whole = [for (final e in exact) e.floor()];
  var left = 100 - whole.fold(0, (sum, w) => sum + w);
  final order = [for (var i = 0; i < values.length; i++) i]
    ..sort((a, b) {
      final byRest = (exact[b] - whole[b]).compareTo(exact[a] - whole[a]);
      return byRest != 0 ? byRest : a.compareTo(b);
    });
  for (final i in order) {
    if (left <= 0) break;
    whole[i]++;
    left--;
  }
  return whole;
}
