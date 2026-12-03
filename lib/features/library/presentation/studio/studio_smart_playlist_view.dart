import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/segmented.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../playlists/domain/smart_playlist_rule.dart';
import '../../domain/track.dart';
import '../shared/library_parts.dart';
import '../shared/playlist_editor.dart';
import '../shared/smart_playlist_form.dart';
import '../shared/song_artwork.dart';
import 'studio_playlist_editor_view.dart';
import '../shared/display_names.dart';

/// What S-52 shows besides the name field; [SmartPlaylistPage] fills it.
final class SmartPlaylistViewData {
  const SmartPlaylistViewData({
    required this.draft,
    required this.canSave,
    required this.matched,
    required this.tracks,
    this.error,
  });

  final SmartDraft draft;
  final bool canSave;

  /// How many songs match (before the limit); null while counting.
  final int? matched;

  /// The playlist's songs (sorted, up to the limit); null while counting.
  final List<Track>? tracks;

  /// What went wrong saving.
  final String? error;
}

/// What S-52's taps do; [SmartPlaylistPage] owns them.
final class SmartPlaylistViewActions {
  const SmartPlaylistViewActions({
    required this.onClose,
    required this.onSave,
    required this.onNameChanged,
    required this.onMatch,
    required this.onField,
    required this.onOperator,
    required this.onValue,
    required this.onRemove,
    required this.onAddRule,
    required this.onLimit,
    required this.onSort,
  });

  final VoidCallback onClose;
  final VoidCallback onSave;
  final VoidCallback onNameChanged;
  final ValueChanged<SmartMatch> onMatch;

  /// A rule's first, second and third part, by the rule's index.
  final ValueChanged<int> onField;
  final ValueChanged<int> onOperator;
  final ValueChanged<int> onValue;
  final ValueChanged<int> onRemove;
  final VoidCallback onAddRule;
  final VoidCallback onLimit;
  final VoidCallback onSort;
}

/// Studio's Smart playlist (S-52 `B-S52-SmartPlaylist`), WI-047: a bar with
/// "Close without saving", the screen's name and Save; the Name field;
/// "Include songs that match" All / Any; the rules, each three menus
/// (field, operator, value) and a remove button; "Add a rule"; the limit
/// and the sort; the live count with "Updates as you listen", then the
/// songs the rules give, with their lengths.
///
/// Draws only. [form] null: [loading], or the playlist is gone.
class StudioSmartPlaylistView extends StatelessWidget {
  const StudioSmartPlaylistView({
    super.key,
    required this.name,
    required this.form,
    required this.actions,
    required this.artworkOf,
    this.loading = false,
  });

  final TextEditingController name;
  final SmartPlaylistViewData? form;
  final SmartPlaylistViewActions actions;
  final LibraryArtworkOf artworkOf;
  final bool loading;

  /// The All / Any switch's width (`width: 150px`).
  static const double matchWidth = 150;

  /// Space below the last song, above the dock's bottom edge (the
  /// Studio Library's).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final form = this.form;
    final padding = MediaQuery.paddingOf(context);
    final tracks = form?.tracks ?? const <Track>[];
    // A Material of its own: the text field needs one.
    return Material(
      color: t.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: padding.top),
            sliver: SliverToBoxAdapter(child: _topBar(context, l10n)),
          ),
          if (form != null) ...[
            SliverList.list(children: _form(context, form, l10n)),
            SliverList.builder(
              itemCount: tracks.length,
              itemBuilder: (context, i) {
                final track = tracks[i];
                return OffbeatTrackRow(
                  title: track.title,
                  subtitle: displayArtist(track.artist, l10n),
                  artwork: songArtwork(track, artworkOf),
                  duration: track.duration,
                  trailing: OffbeatTrackTrailing.duration,
                  density: OffbeatRowDensity.studio,
                );
              },
            ),
          ] else if (!loading)
            SliverToBoxAdapter(
              child: OffbeatEmptyState(
                title: l10n.playlistGoneTitle,
                body: l10n.playlistGoneBody,
              ),
            ),
          // Inside the shell (WI-027's route table): the last song clears
          // the dock, as on the Library and History.
          SliverToBoxAdapter(
            child: SizedBox(
              height: OffbeatDockGeometry.bottomOf(context) + dockClearance,
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, AppLocalizations l10n) {
    final t = ControlColors.of(context).tokens;
    final form = this.form;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: OffbeatSpacing.s8,
          end: OffbeatSpacing.s12,
        ),
        child: Row(
          children: [
            OffbeatIconButton(
              icon: OffbeatIcons.x,
              semanticLabel: l10n.smartClose,
              color: t.text1,
              onPressed: actions.onClose,
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.smartTitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(color: t.text1),
                ),
              ),
            ),
            if (form != null)
              OffbeatPillButton(
                label: l10n.smartSave,
                variant: OffbeatPillVariant.primary,
                size: OffbeatPillSize.small,
                onPressed: form.canSave ? actions.onSave : null,
              )
            else
              const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  List<Widget> _form(
    BuildContext context,
    SmartPlaylistViewData form,
    AppLocalizations l10n,
  ) {
    final t = ControlColors.of(context).tokens;
    final draft = form.draft;
    const margin = OffbeatSpacing.screenMargin;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          margin,
          OffbeatSpacing.s12,
          margin,
          0,
        ),
        child: PlaylistLabelledField(
          label: l10n.smartNameLabel,
          controller: name,
          maxLength: PlaylistEditing.nameMaxLength,
          onChanged: (_) => actions.onNameChanged(),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          margin,
          OffbeatSpacing.s20,
          margin,
          OffbeatSpacing.s8,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: OffbeatSpacing.s12,
          runSpacing: OffbeatSpacing.s8,
          children: [
            Text(
              l10n.smartMatchLabel,
              style: OffbeatType.label.copyWith(color: t.text2),
            ),
            SizedBox(
              width: matchWidth,
              child: OffbeatSegmentedControl<SmartMatch>(
                semanticLabel: l10n.smartMatchLabel,
                segments: [
                  OffbeatSegment(SmartMatch.all, l10n.smartMatchAll),
                  OffbeatSegment(SmartMatch.any, l10n.smartMatchAny),
                ],
                selected: draft.match,
                onChanged: actions.onMatch,
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, condition) in draft.conditions.indexed) ...[
              SmartRuleRow(
                condition: condition,
                onField: () => actions.onField(i),
                onOperator: () => actions.onOperator(i),
                onValue: () => actions.onValue(i),
                onRemove: () => actions.onRemove(i),
              ),
              const SizedBox(height: OffbeatSpacing.s8),
            ],
            SmartAddRuleButton(onPressed: actions.onAddRule),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          margin,
          OffbeatSpacing.s16,
          margin,
          0,
        ),
        child: Row(
          children: [
            Expanded(
              child: SmartPartButton(
                label: smartLimitLabel(draft.limit, l10n),
                semanticLabel: l10n.smartChooseLimit,
                onPressed: actions.onLimit,
                fill: true,
              ),
            ),
            const SizedBox(width: OffbeatSpacing.s8),
            Expanded(
              child: SmartPartButton(
                label: smartSortLabel(draft.sort, l10n),
                semanticLabel: l10n.smartChooseSort,
                onPressed: actions.onSort,
                fill: true,
              ),
            ),
          ],
        ),
      ),
      if (form.error case final error?)
        Padding(
          padding: const EdgeInsets.fromLTRB(margin, 14, margin, 0),
          child: Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: OffbeatType.label.copyWith(color: t.danger),
            ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          margin,
          22,
          margin,
          OffbeatSpacing.s4,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: OffbeatSpacing.s12,
          runSpacing: OffbeatSpacing.s4,
          children: [
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                form.matched == null ? '' : l10n.smartMatchCount(form.matched!),
                style: OffbeatType.title.copyWith(color: t.text1),
              ),
            ),
            Text(
              l10n.smartUpdates,
              style: OffbeatType.label.copyWith(
                fontWeight: FontWeight.w400,
                color: t.text2,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

/// One rule (`padding: 8px 4px 8px 12px; border-radius: 14px` on
/// `surface-1`): its field, operator and value as menus (the value takes
/// the room left; on a narrow phone it goes under them), then "Remove
/// rule: …" (x in `text-3`, 18 px). At large text the menus stack.
class SmartRuleRow extends StatelessWidget {
  const SmartRuleRow({
    super.key,
    required this.condition,
    required this.onField,
    required this.onOperator,
    required this.onValue,
    required this.onRemove,
  });

  final SmartCondition condition;
  final VoidCallback onField;
  final VoidCallback onOperator;
  final VoidCallback onValue;
  final VoidCallback onRemove;

  /// Above this text scale the three menus stack.
  static const double stackScale = 1.3;

  /// The most room the value asks beside the field and operator (a short
  /// value asks its own width); with less, it goes under them.
  static const double valueMinWidth = 96;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final field = smartFieldLabel(smartFieldOf(condition), l10n);
    final operator = smartOperatorLabel(smartOperatorOf(condition), l10n);
    final value = smartValueLabel(condition, l10n);
    final fieldPart = SmartPartButton(
      label: field,
      semanticLabel: '${l10n.smartChooseRule}: $field',
      onPressed: onField,
    );
    final operatorPart = SmartPartButton(
      label: operator,
      semanticLabel: '$field: $operator',
      onPressed: onOperator,
    );
    final valuePart = SmartPartButton(
      label: value,
      semanticLabel: '$field $operator: $value',
      onPressed: onValue,
      fill: true,
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) > stackScale;
    const gap = SizedBox(width: 6, height: 6);
    final parts = LayoutBuilder(
      builder: (context, constraints) {
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [fieldPart, gap, operatorPart, gap, valuePart],
          );
        }
        // The artboard's row: field and operator as wide as their words,
        // the value the rest. A narrow phone puts the value under them.
        double widthOf(String text) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: OffbeatType.label),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width + SmartPartButton.chrome;
        }

        final rowWidth =
            widthOf(field) +
            widthOf(operator) +
            12 +
            math.min(widthOf(value), valueMinWidth);
        if (rowWidth > constraints.maxWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(child: fieldPart),
                  gap,
                  Flexible(child: operatorPart),
                ],
              ),
              gap,
              valuePart,
            ],
          );
        }
        return Row(
          children: [
            fieldPart,
            gap,
            operatorPart,
            gap,
            Expanded(child: valuePart),
          ],
        );
      },
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: t.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OffbeatRadii.card),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          OffbeatSpacing.s12,
          OffbeatSpacing.s8,
          OffbeatSpacing.s4,
          OffbeatSpacing.s8,
        ),
        child: Row(
          children: [
            Expanded(child: parts),
            const SizedBox(width: 6),
            OffbeatIconButton(
              icon: OffbeatIcons.x,
              semanticLabel: l10n.smartRemoveRule(
                smartRuleLabel(condition, l10n),
              ),
              iconSize: 18,
              color: t.text3,
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

/// A menu of a rule, the limit or the sort (`height: 44px; padding: 0
/// 12px` on `surface-3`, label type, a 14 px chevron): its value, cut with
/// an ellipsis when long. 48 tall (owner rule); the card radius (no token
/// for the drawn 12).
class SmartPartButton extends StatelessWidget {
  const SmartPartButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.fill = false,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onPressed;

  /// Takes the width it is given, the chevron at the end (the artboard's
  /// `flex: 1` menus: the value, the limit, the sort).
  final bool fill;

  static const double height = OffbeatSpacing.minTouchTarget;

  /// The width around the label: padding, the gap and the chevron (plus
  /// a pixel for rounding).
  static const double chrome =
      2 * OffbeatSpacing.s12 + OffbeatSpacing.s4 + 14 + 1;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s12),
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? t.surface2
                : t.surface3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(OffbeatRadii.card),
            ),
          ),
          child: Row(
            mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Flexible(
                fit: fill ? FlexFit.tight : FlexFit.loose,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(color: t.text1),
                ),
              ),
              const SizedBox(width: OffbeatSpacing.s4),
              OffbeatIcon(OffbeatIcons.chevronDown, size: 14, color: t.text2),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Add a rule" (`height: 48px; border-radius: 14px; border: 1px dashed
/// surface-3`, a plus and the label, centred).
class SmartAddRuleButton extends StatelessWidget {
  const SmartAddRuleButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: l10n.smartAddRule,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        child: CustomPaint(
          painter: _DashedOutline(color: t.surface3),
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            constraints: const BoxConstraints(
              minHeight: OffbeatSpacing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s12),
            decoration: ShapeDecoration(
              color: states.contains(WidgetState.pressed)
                  ? colors.pressedSurface
                  : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(OffbeatRadii.card),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OffbeatIcon(OffbeatIcons.plus, size: 18, color: t.text1),
                const SizedBox(width: OffbeatSpacing.s8),
                Flexible(
                  child: Text(
                    l10n.smartAddRule,
                    textAlign: TextAlign.center,
                    style: OffbeatType.label.copyWith(color: t.text1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A 1 px dashed rounded outline (the card radius).
class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color});

  final Color color;

  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final rect = (Offset.zero & size).deflate(0.5);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(OffbeatRadii.card)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + _dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) => oldDelegate.color != color;
}
