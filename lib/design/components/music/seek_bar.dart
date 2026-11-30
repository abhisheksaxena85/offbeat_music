import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../tokens/motion.dart';
import '../../tokens/typography.dart';
import '../controls/control_colors.dart';
import '../controls/pressable.dart';
import 'track_time.dart';

/// Seek bar (`kit.js` `K.seek`): a 6 px pill track in `surface-3` with the
/// played part in the accent and a 16 px `text-1` thumb; the time played and
/// the track's length in micro type under it.
///
/// Under the finger the track thickens to [activeTrackHeight] and the thumb
/// grows to [activeThumbSize] (`design-direction.md` §6, move 4); while
/// dragging, the time at the thumb shows above it. With reduce motion the
/// change is immediate.
///
/// Reports [onChangeStart] when a drag or tap begins, [onChanged] as the
/// position moves (also once at the start), and [onChangeEnd] when it ends;
/// a tap reports all three. Seek the player in [onChangeEnd]. Read out as a
/// slider ("Position in track, 1:24 of 3:42"); screen-reader swipes and the
/// left / right arrow keys move it by [step].
///
/// Hit area: the design's slider is 44 tall with -12 margins, so it takes 20
/// px of layout. Here the target is 48 tall, so the widget starts
/// [hitOverhang] (14) above where the design's bar begins; take that from
/// the space above it. The track's centre is [hitOverhang] + 10 from the
/// top. The time labels under it belong to the target too.
class OffbeatSeekBar extends StatefulWidget {
  const OffbeatSeekBar({
    super.key,
    required this.position,
    required this.duration,
    this.onChangeStart,
    this.onChanged,
    this.onChangeEnd,
    this.focusNode,
  });

  /// Time played.
  final Duration position;

  /// Length of the track.
  final Duration duration;

  final ValueChanged<Duration>? onChangeStart;
  final ValueChanged<Duration>? onChanged;
  final ValueChanged<Duration>? onChangeEnd;
  final FocusNode? focusNode;

  static const double trackHeight = 6;
  static const double activeTrackHeight = 10;
  static const double thumbSize = 16;
  static const double activeThumbSize = 20;

  /// Layout height of the design's slider (44 with -12 margins).
  static const double band = 20;

  /// How far the 48 px target reaches above [band].
  static const double hitOverhang = (OffbeatPressable.minTarget - band) / 2;

  /// Space between the bar and the time labels (`kit.js`: 8).
  static const double timesGap = 8;

  /// Space between the thumb and the time label above it while dragging.
  static const double labelGap = 6;

  /// One screen-reader swipe or arrow key.
  static const Duration step = Duration(seconds: 10);

  /// Key of the time label shown above the thumb while dragging.
  static const Key dragLabelKey = ValueKey('OffbeatSeekBar.dragLabel');

  @override
  State<OffbeatSeekBar> createState() => _OffbeatSeekBarState();
}

class _SeekStepIntent extends Intent {
  const _SeekStepIntent(this.direction);

  final int direction;
}

class _OffbeatSeekBarState extends State<OffbeatSeekBar> {
  /// Position under the finger while dragging, 0–1; null otherwise.
  double? _dragFraction;
  bool _pointerDown = false;
  bool _focusHighlight = false;

  bool get _enabled =>
      widget.onChanged != null ||
      widget.onChangeEnd != null ||
      widget.onChangeStart != null;

  double get _positionFraction {
    final total = widget.duration.inMicroseconds;
    if (total <= 0) return 0;
    return (widget.position.inMicroseconds / total).clamp(0.0, 1.0);
  }

  Duration _at(double fraction) => Duration(
    microseconds: (widget.duration.inMicroseconds * fraction).round(),
  );

  double _fractionAt(double dx, double width) =>
      width <= 0 ? 0 : (dx / width).clamp(0.0, 1.0);

  void _start(double fraction) {
    setState(() => _dragFraction = fraction);
    widget.onChangeStart?.call(_at(fraction));
    widget.onChanged?.call(_at(fraction));
  }

  void _update(double fraction) {
    if (_dragFraction == null) return;
    setState(() => _dragFraction = fraction);
    widget.onChanged?.call(_at(fraction));
  }

  void _end() {
    final fraction = _dragFraction;
    if (fraction == null) return;
    setState(() => _dragFraction = null);
    widget.onChangeEnd?.call(_at(fraction));
  }

  void _jump(double fraction) {
    final at = _at(fraction);
    widget.onChangeStart?.call(at);
    widget.onChanged?.call(at);
    widget.onChangeEnd?.call(at);
  }

  void _step(int direction) {
    final total = widget.duration;
    var next = widget.position + OffbeatSeekBar.step * direction;
    if (next < Duration.zero) next = Duration.zero;
    if (next > total) next = total;
    widget.onChangeStart?.call(next);
    widget.onChanged?.call(next);
    widget.onChangeEnd?.call(next);
  }

  String _clamped(Duration d) {
    if (d < Duration.zero) return formatTrackTime(Duration.zero);
    if (d > widget.duration) return formatTrackTime(widget.duration);
    return formatTrackTime(d);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final dragging = _dragFraction != null;
    final fraction = _dragFraction ?? _positionFraction;
    final shown = _dragFraction == null ? widget.position : _at(fraction);
    final total = formatTrackTime(widget.duration);
    final timeStyle = OffbeatType.micro.copyWith(color: t.text2);

    final bar = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: _pointerDown || dragging ? 1 : 0),
          duration: reduceMotion ? Duration.zero : OffbeatMotion.micro,
          curve: OffbeatMotion.curve,
          builder: (context, active, _) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: _enabled
                ? (d) => _start(_fractionAt(d.localPosition.dx, width))
                : null,
            onHorizontalDragUpdate: _enabled
                ? (d) => _update(_fractionAt(d.localPosition.dx, width))
                : null,
            onHorizontalDragEnd: _enabled ? (_) => _end() : null,
            onHorizontalDragCancel: _enabled ? _end : null,
            onTapUp: _enabled
                ? (d) => _jump(_fractionAt(d.localPosition.dx, width))
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: OffbeatSeekBar.hitOverhang + OffbeatSeekBar.band,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: OffbeatSeekBar.hitOverhang,
                        height: OffbeatSeekBar.band,
                        child: FocusRing(
                          visible: _focusHighlight,
                          radius: OffbeatSeekBar.band / 2,
                          child: const SizedBox.expand(),
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _SeekBarPainter(
                            fraction: fraction,
                            active: active,
                            centreY:
                                OffbeatSeekBar.hitOverhang +
                                OffbeatSeekBar.band / 2,
                            track: t.surface3,
                            played: colors.accent,
                            thumb: t.text1,
                          ),
                        ),
                      ),
                      if (dragging)
                        Positioned.fill(
                          child: CustomSingleChildLayout(
                            delegate: _LabelLayout(
                              x: fraction * width,
                              bottom:
                                  OffbeatSeekBar.hitOverhang +
                                  OffbeatSeekBar.band / 2 -
                                  OffbeatSeekBar.activeThumbSize / 2 -
                                  OffbeatSeekBar.labelGap,
                            ),
                            child: _DragLabel(text: formatTrackTime(shown)),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: OffbeatSeekBar.timesGap),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formatTrackTime(shown), style: timeStyle),
                    Text(total, style: timeStyle),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    return Semantics(
      slider: true,
      enabled: _enabled,
      label: l10n.seekLabel,
      value: l10n.seekValue(formatTrackTime(widget.position), total),
      increasedValue: l10n.seekValue(
        _clamped(widget.position + OffbeatSeekBar.step),
        total,
      ),
      decreasedValue: l10n.seekValue(
        _clamped(widget.position - OffbeatSeekBar.step),
        total,
      ),
      onIncrease: _enabled ? () => _step(1) : null,
      onDecrease: _enabled ? () => _step(-1) : null,
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          enabled: _enabled,
          focusNode: widget.focusNode,
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowRight): _SeekStepIntent(1),
            SingleActivator(LogicalKeyboardKey.arrowLeft): _SeekStepIntent(-1),
          },
          actions: {
            _SeekStepIntent: CallbackAction<_SeekStepIntent>(
              onInvoke: (intent) => _step(intent.direction),
            ),
          },
          onShowFocusHighlight: (value) =>
              setState(() => _focusHighlight = value),
          child: Listener(
            onPointerDown: _enabled
                ? (_) => setState(() => _pointerDown = true)
                : null,
            onPointerUp: (_) => setState(() => _pointerDown = false),
            onPointerCancel: (_) => setState(() => _pointerDown = false),
            child: bar,
          ),
        ),
      ),
    );
  }
}

/// The time above the thumb: label type with tabular figures, `bg` on a
/// `text-1` pill, like a tooltip (the design names the behaviour, not the
/// look).
class _DragLabel extends StatelessWidget {
  const _DragLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return TweenAnimationBuilder<double>(
      key: OffbeatSeekBar.dragLabelKey,
      tween: Tween(begin: 0, end: 1),
      duration: OffbeatMotion.micro,
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: t.text1,
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            text,
            style: OffbeatType.label.copyWith(color: t.bg).withTabularFigures(),
          ),
        ),
      ),
    );
  }
}

/// Centres the label on [x], kept inside the bar's width, with its bottom
/// edge at [bottom].
class _LabelLayout extends SingleChildLayoutDelegate {
  _LabelLayout({required this.x, required this.bottom});

  final double x;
  final double bottom;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().copyWith(maxHeight: double.infinity);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxLeft = (size.width - childSize.width).clamp(0.0, double.infinity);
    final left = (x - childSize.width / 2).clamp(0.0, maxLeft);
    return Offset(left, bottom - childSize.height);
  }

  @override
  bool shouldRelayout(_LabelLayout old) => old.x != x || old.bottom != bottom;
}

class _SeekBarPainter extends CustomPainter {
  _SeekBarPainter({
    required this.fraction,
    required this.active,
    required this.centreY,
    required this.track,
    required this.played,
    required this.thumb,
  });

  final double fraction;

  /// 0 at rest, 1 under the finger.
  final double active;

  final double centreY;
  final Color track;
  final Color played;
  final Color thumb;

  @override
  void paint(Canvas canvas, Size size) {
    final h =
        OffbeatSeekBar.trackHeight +
        (OffbeatSeekBar.activeTrackHeight - OffbeatSeekBar.trackHeight) *
            active;
    final thumbSize =
        OffbeatSeekBar.thumbSize +
        (OffbeatSeekBar.activeThumbSize - OffbeatSeekBar.thumbSize) * active;
    final trackRRect = RRect.fromLTRBR(
      0,
      centreY - h / 2,
      size.width,
      centreY + h / 2,
      Radius.circular(h / 2),
    );
    canvas.drawRRect(trackRRect, Paint()..color = track);
    final x = size.width * fraction;
    canvas
      ..save()
      ..clipRRect(trackRRect)
      ..drawRect(
        Rect.fromLTRB(0, centreY - h / 2, x, centreY + h / 2),
        Paint()..color = played,
      )
      ..restore();
    canvas.drawCircle(
      Offset(x, centreY),
      thumbSize / 2,
      Paint()..color = thumb,
    );
  }

  @override
  bool shouldRepaint(_SeekBarPainter old) =>
      old.fraction != fraction ||
      old.active != active ||
      old.centreY != centreY ||
      old.track != track ||
      old.played != played ||
      old.thumb != thumb;
}
