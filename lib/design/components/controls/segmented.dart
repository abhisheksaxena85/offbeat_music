import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../tokens/motion.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import 'control_colors.dart';
import 'pressable.dart';

/// One option of an [OffbeatSegmentedControl].
@immutable
class OffbeatSegment<T> {
  const OffbeatSegment(this.value, this.label);

  final T value;
  final String label;
}

/// Segmented control (`kit.js` `K.segment`): one choice out of a few
/// ("System / Dark / Light"). A `surface-3` track with 4 px padding; the
/// chosen option is a `surface-2` pill in `text-1`, the others `text-2`.
/// Options share the width equally and are drawn 44 tall; each one's target
/// is 48 tall, reaching 2 px into the track's padding, so the track stays
/// 52.
///
/// Read out as a group of radio buttons: each option is "checked" or not.
class OffbeatSegmentedControl<T> extends StatelessWidget {
  const OffbeatSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
  });

  final List<OffbeatSegment<T>> segments;
  final T selected;

  /// Called with the option tapped, if it is not the selected one. Null
  /// disables the control.
  final ValueChanged<T>? onChanged;

  /// Name of the group ("Theme").
  final String? semanticLabel;

  static const double padding = OffbeatSpacing.s4;
  static const double gap = OffbeatSpacing.s4;

  /// Height of an option's pill.
  static const double optionHeight = 44;

  /// Track padding above and below the options' targets: the design's 4,
  /// less the 2 px each 48 px target reaches beyond its 44 px pill.
  static const double _verticalPadding =
      padding - (OffbeatPressable.minTarget - optionHeight) / 2;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: t.surface3,
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: padding,
            vertical: _verticalPadding,
          ),
          // Equal heights when one label wraps at a large text size.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < segments.length; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(child: _segment(colors, segments[i])),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _segment(ControlColors colors, OffbeatSegment<T> segment) {
    final t = colors.tokens;
    final on = segment.value == selected;
    final onChanged = this.onChanged;
    return OffbeatPressable(
      checked: on,
      inMutuallyExclusiveGroup: true,
      onPressed: onChanged == null
          ? null
          : () {
              if (!on) onChanged(segment.value);
            },
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final fill = on
            ? t.surface2
            : pressed
            ? ControlColors.pressedFill(t.surface3, t.text1)
            : Colors.transparent;
        return FocusRing(
          visible: states.contains(WidgetState.focused),
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            constraints: const BoxConstraints(minHeight: optionHeight),
            margin: const EdgeInsets.symmetric(
              vertical: (OffbeatPressable.minTarget - optionHeight) / 2,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s8),
            decoration: ShapeDecoration(
              color: fill,
              shape: const StadiumBorder(),
            ),
            child: Text(
              segment.label,
              textAlign: TextAlign.center,
              style: OffbeatType.label.copyWith(color: on ? t.text1 : t.text2),
            ),
          ),
        );
      },
    );
  }
}

/// The compact switch between the two modes at the top of Settings
/// (`kit.js` `K.modeSwitch`, FEAT-003): "Mode" and a two-option track. The
/// mode that is on is a pressed button; the other one switches to it and is
/// read as "Switch to Studio mode".
///
/// Same look as [OffbeatSegmentedControl] one size down, so it fits the
/// 48 px top bar: a 44 px track with 36 px pills, each option a 48 px
/// target (the track is drawn 2 px inside the targets).
class OffbeatModeSwitch extends StatelessWidget {
  const OffbeatModeSwitch({
    super.key,
    required this.isStudio,
    required this.onChanged,
  });

  /// True when the app is in Studio mode.
  final bool isStudio;

  /// Called with `true` to switch to Studio, `false` for Simple. Null
  /// disables the switch.
  final ValueChanged<bool>? onChanged;

  /// Space after the control, so with the top bar's side padding it ends
  /// 20 px from the edge (`kit.js`: 12 after the bar's 8).
  static const double trailing = 14;

  /// Height of the drawn track (`kit.js`: 44).
  static const double trackHeight = 44;
  static const double labelGap = 10;
  static const double pillHeight = 36;
  static const double pillPadding = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return Padding(
      padding: const EdgeInsets.only(right: trailing),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: l10n.modeSwitchLabel,
        // Wraps rather than overflows at large text sizes: "Mode" moves
        // above the track first, then the two options stack.
        child: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: labelGap,
          children: [
            ExcludeSemantics(
              child: Text(
                l10n.modeSwitchLabel,
                style: OffbeatType.label.copyWith(color: t.text2),
              ),
            ),
            // The track is drawn 44 tall behind 48 px targets.
            Stack(
              children: [
                Positioned.fill(
                  top: (OffbeatPressable.minTarget - trackHeight) / 2,
                  bottom: (OffbeatPressable.minTarget - trackHeight) / 2,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: t.surface3,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OffbeatSpacing.s4,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      _option(context, l10n.modeSimple, on: !isStudio),
                      _option(context, l10n.modeStudio, on: isStudio),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(BuildContext context, String label, {required bool on}) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final onChanged = this.onChanged;
    return OffbeatPressable(
      // The mode that is on is a pressed button with nothing to do.
      selected: on ? true : null,
      semanticLabel: on ? label : l10n.modeSwitchTo(label),
      excludeChildSemantics: true,
      onPressed: onChanged == null
          ? null
          : on
          ? () {}
          : () => onChanged(!isStudio),
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        final fill = on
            ? t.surface2
            : pressed
            ? ControlColors.pressedFill(t.surface3, t.text1)
            : Colors.transparent;
        return Center(
          widthFactor: 1,
          heightFactor: 1,
          child: FocusRing(
            visible: states.contains(WidgetState.focused),
            child: AnimatedContainer(
              duration: OffbeatMotion.micro,
              constraints: const BoxConstraints(minHeight: pillHeight),
              padding: const EdgeInsets.symmetric(horizontal: pillPadding),
              decoration: ShapeDecoration(
                color: fill,
                shape: const StadiumBorder(),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: OffbeatType.label.copyWith(
                    color: on ? t.text1 : t.text2,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
