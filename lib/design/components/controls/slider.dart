import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../tokens/typography.dart';
import 'control_colors.dart';
import 'pressable.dart';

/// A settings slider row (`gen/s_studio.js` `slider`, S-51's Crossfade,
/// WI-043): the [label] and the value text ([valueText] of the value
/// shown) in `body-l` (the value in `text-2`, weight 400, tabular figures),
/// then a slider drawn as the seek bar is (a 6 px pill track in `surface-3`,
/// the part up to the value in the accent, a 16 px `text-1` thumb), then
/// [minLabel] and [maxLabel] at its ends in micro type, `text-3`. Padding
/// 12 / 16 / 14, as a row of an `OffbeatGroup`.
///
/// Whole steps from [min] to [max]. Dragging or tapping moves the thumb
/// and the value text; [onChanged] is called once, when the finger lifts
/// (so a setting is stored once per gesture). Read out as a slider ("[label],
/// [valueText]"); screen-reader swipes and the left / right arrow keys move
/// it one step, each calling [onChanged].
///
/// Hit area: the design's slider is 44 tall with an 8 px negative margin
/// under it; here it is 48 tall ([OffbeatPressable.minTarget]) on the same
/// track centre, 2 px into the gap above and 6 px into the end labels, so
/// the row keeps the design's 106 px.
class OffbeatSliderRow extends StatefulWidget {
  const OffbeatSliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueText,
    required this.minLabel,
    required this.maxLabel,
    required this.onChanged,
    this.semanticValueText,
  });

  final String label;
  final int value;
  final int min;
  final int max;

  /// The value as the row shows it ("6 s", "Off").
  final String Function(int value) valueText;

  /// The value as a screen reader says it ("6 seconds"); [valueText] when
  /// null.
  final String Function(int value)? semanticValueText;
  final String minLabel;
  final String maxLabel;

  /// Called with the new value; null disables the row.
  final ValueChanged<int>? onChanged;

  /// The design's 12 / 16 / 14, less at the bottom the [overlapBelow] the
  /// end labels are drawn higher than they are laid out (so they keep 14
  /// under them and the row its 106).
  static const EdgeInsets padding = EdgeInsets.fromLTRB(
    16,
    12,
    16,
    14 - overlapBelow,
  );

  /// The design's gap between the label line and the slider (4), less the
  /// 2 px the 48 px target reaches above the design's 44.
  static const double gapAbove = 2;

  /// How far the target reaches into the end labels' line: the design's
  /// -8 margin plus 4 gap, less the 2 px the target reaches below the 44.
  static const double overlapBelow = 6;

  static const double trackHeight = 6;
  static const double thumbSize = 16;

  @override
  State<OffbeatSliderRow> createState() => _OffbeatSliderRowState();
}

class _OffbeatSliderRowState extends State<OffbeatSliderRow> {
  /// The value under the finger while dragging; null otherwise.
  int? _dragValue;
  bool _focusHighlight = false;

  int get _shown => _dragValue ?? _clamp(widget.value);
  bool get _enabled => widget.onChanged != null && widget.max > widget.min;

  int _clamp(int value) => value.clamp(widget.min, widget.max);

  int _valueAt(double dx, double width) {
    if (width <= 0) return _shown;
    final fraction = (dx / width).clamp(0.0, 1.0);
    return widget.min + (fraction * (widget.max - widget.min)).round();
  }

  void _drag(int value) => setState(() => _dragValue = value);

  void _commit(int value) {
    setState(() => _dragValue = null);
    if (value != _clamp(widget.value)) widget.onChanged?.call(value);
  }

  void _step(int direction) {
    if (!_enabled) return;
    final next = _clamp(_shown + direction);
    if (next != _shown) widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final shown = _shown;
    final span = widget.max - widget.min;
    final fraction = span <= 0 ? 0.0 : (shown - widget.min) / span;
    final say = widget.semanticValueText ?? widget.valueText;

    final slider = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: _enabled
              ? (d) => _drag(_valueAt(d.localPosition.dx, width))
              : null,
          onHorizontalDragUpdate: _enabled
              ? (d) => _drag(_valueAt(d.localPosition.dx, width))
              : null,
          onHorizontalDragEnd: _enabled ? (_) => _commit(_shown) : null,
          onHorizontalDragCancel: _enabled
              ? () => setState(() => _dragValue = null)
              : null,
          onTapUp: _enabled
              ? (d) => _commit(_valueAt(d.localPosition.dx, width))
              : null,
          child: SizedBox(
            height: OffbeatPressable.minTarget,
            child: FocusRing(
              visible: _focusHighlight,
              radius: OffbeatSliderRow.trackHeight / 2,
              child: CustomPaint(
                painter: _SliderPainter(
                  fraction: fraction,
                  track: t.surface3,
                  filled: colors.accent,
                  thumb: t.text1,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
      },
    );

    final valueStyle = OffbeatType.bodyL.copyWith(
      color: t.text2,
      fontWeight: FontWeight.w400,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final endStyle = OffbeatType.micro.copyWith(color: t.text3);

    return Semantics(
      slider: true,
      enabled: _enabled,
      label: widget.label,
      value: say(shown),
      increasedValue: shown < widget.max ? say(shown + 1) : null,
      decreasedValue: shown > widget.min ? say(shown - 1) : null,
      onIncrease: _enabled && shown < widget.max ? () => _step(1) : null,
      onDecrease: _enabled && shown > widget.min ? () => _step(-1) : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        onShowFocusHighlight: (on) => setState(() => _focusHighlight = on),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowUp): _StepIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _StepIntent(-1),
        },
        actions: {
          _StepIntent: CallbackAction<_StepIntent>(
            onInvoke: (intent) {
              _step(intent.direction);
              return null;
            },
          ),
        },
        child: ExcludeSemantics(
          child: Padding(
            padding: OffbeatSliderRow.padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        widget.label,
                        style: OffbeatType.bodyL.copyWith(color: t.text1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(widget.valueText(shown), style: valueStyle),
                  ],
                ),
                const SizedBox(height: OffbeatSliderRow.gapAbove),
                slider,
                Transform.translate(
                  offset: const Offset(0, -OffbeatSliderRow.overlapBelow),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(child: Text(widget.minLabel, style: endStyle)),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          widget.maxLabel,
                          textAlign: TextAlign.end,
                          style: endStyle,
                        ),
                      ),
                    ],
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

class _StepIntent extends Intent {
  const _StepIntent(this.direction);

  final int direction;
}

class _SliderPainter extends CustomPainter {
  _SliderPainter({
    required this.fraction,
    required this.track,
    required this.filled,
    required this.thumb,
  });

  final double fraction;
  final Color track;
  final Color filled;
  final Color thumb;

  @override
  void paint(Canvas canvas, Size size) {
    final centreY = size.height / 2;
    const h = OffbeatSliderRow.trackHeight;
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, centreY - h / 2, size.width, h),
      const Radius.circular(h / 2),
    );
    final x = size.width * fraction.clamp(0.0, 1.0);
    canvas
      ..save()
      ..clipRRect(bar)
      ..drawRect(bar.outerRect, Paint()..color = track)
      ..drawRect(
        Rect.fromLTWH(0, centreY - h / 2, x, h),
        Paint()..color = filled,
      )
      ..restore()
      ..drawCircle(
        Offset(x, centreY),
        OffbeatSliderRow.thumbSize / 2,
        Paint()..color = thumb,
      );
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.fraction != fraction ||
      old.track != track ||
      old.filled != filled ||
      old.thumb != thumb;
}
