import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import '../../tokens/spacing.dart';
import 'control_colors.dart';

/// Builds a control's look from its current [WidgetState]s.
typedef ControlStateBuilder = Widget Function(
  BuildContext context,
  Set<WidgetState> states,
);

/// The interaction shell every control in the kit shares: a hit area of at
/// least [minSize], tap and keyboard activation (Enter / Space), semantics,
/// and the states the look is built from:
///
/// - [WidgetState.pressed] while a finger or pointer is down on it;
/// - [WidgetState.focused] while it has keyboard focus and the platform
///   shows focus highlights (the design's `:focus-visible`);
/// - [WidgetState.selected] when [selected], [toggled] or [checked] is true;
/// - [WidgetState.disabled] when [onPressed] is null. A disabled control is
///   drawn at [ControlColors.disabledOpacity], cannot take focus and reports
///   itself as disabled.
///
/// The hit area is the box [builder] returns, made at least [minSize]: it
/// receives the parent's constraints with that minimum, so it fills a tight
/// parent (`Expanded`). A control whose visible part is smaller than its
/// target centres it itself (a 36 px chip in a 48 px target).
///
/// The visible sizes are the artboards'; only the hit area is 48 (owner
/// decision 2026-11-30, `design-direction.md` §4). Flutter hit-tests inside
/// a widget's layout box only, so the box is the target and the drawn part
/// sits centred in it.
class OffbeatPressable extends StatefulWidget {
  const OffbeatPressable({
    super.key,
    required this.onPressed,
    required this.builder,
    this.semanticLabel,
    this.semanticHint,
    this.selected,
    this.toggled,
    this.checked,
    this.inMutuallyExclusiveGroup = false,
    this.isLink = false,
    this.excludeChildSemantics = false,
    this.minSize = const Size.square(minTarget),
    this.focusNode,
    this.autofocus = false,
  });

  /// Smallest hit area, both sides, in logical pixels
  /// (`OffbeatSpacing.minTouchTarget`; the artboards draw 44 px targets,
  /// raised to 48 by the owner's decision of 2026-11-30).
  static const double minTarget = OffbeatSpacing.minTouchTarget;

  /// Called on tap and on keyboard activation. Null disables the control.
  final VoidCallback? onPressed;

  final ControlStateBuilder builder;

  /// Accessible name. Required for icon-only controls; for controls with a
  /// text label, the label is read from the child unless this replaces it.
  final String? semanticLabel;

  final String? semanticHint;

  /// A choice that is on or off (chips). Null when the control is not one.
  final bool? selected;

  /// A switch. Null when the control is not one.
  final bool? toggled;

  /// One option of a single-choice group (segmented control); use with
  /// [inMutuallyExclusiveGroup].
  final bool? checked;

  final bool inMutuallyExclusiveGroup;

  /// The control opens another place rather than acting (the design's `<a>`).
  final bool isLink;

  /// Hide the child's own semantics, so only [semanticLabel] is read.
  final bool excludeChildSemantics;

  /// Smallest size of the hit area.
  final Size minSize;

  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<OffbeatPressable> createState() => _OffbeatPressableState();
}

class _OffbeatPressableState extends State<OffbeatPressable> {
  bool _pressed = false;
  bool _focused = false;
  bool _focusHighlight = false;

  bool get _enabled => widget.onPressed != null;

  @override
  void didUpdateWidget(OffbeatPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _pressed) _pressed = false;
  }

  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  void _activate() {
    if (!_enabled) return;
    widget.onPressed!();
  }

  Set<WidgetState> get _states => {
    if (!_enabled) WidgetState.disabled,
    if (_enabled && _pressed) WidgetState.pressed,
    if (_enabled && _focused && _focusHighlight) WidgetState.focused,
    if (widget.selected == true ||
        widget.toggled == true ||
        widget.checked == true)
      WidgetState.selected,
  };

  @override
  Widget build(BuildContext context) {
    Widget visual = widget.builder(context, _states);
    if (!_enabled) {
      visual = Opacity(opacity: ControlColors.disabledOpacity, child: visual);
    }
    if (widget.excludeChildSemantics) {
      visual = ExcludeSemantics(child: visual);
    }

    return Semantics(
      container: true,
      button: !widget.isLink,
      link: widget.isLink,
      enabled: _enabled,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      selected: widget.selected,
      toggled: widget.toggled,
      checked: widget.checked,
      inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup ? true : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        onFocusChange: (value) => setState(() => _focused = value),
        onShowFocusHighlight: (value) =>
            setState(() => _focusHighlight = value),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: !_enabled,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled ? () => _setPressed(false) : null,
          onTap: _enabled ? _activate : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: widget.minSize.width,
              minHeight: widget.minSize.height,
            ),
            child: visual,
          ),
        ),
      ),
    );
  }
}

/// The keyboard focus ring (`kit.js`: `:focus-visible { outline: 2px solid;
/// outline-offset: 2px }`), drawn around [child] when [visible].
///
/// The ring is `text-1`, not the control's own content colour as in the
/// design's CSS: on a primary pill that colour is on-accent ink, which
/// disappears against the dark background.
class FocusRing extends StatelessWidget {
  const FocusRing({
    super.key,
    required this.visible,
    required this.child,
    this.radius,
    this.offset = 2,
  });

  final bool visible;
  final Widget child;

  /// Corner radius of [child]; null for a full pill or circle.
  final double? radius;

  /// Gap between [child] and the ring. Negative draws the ring inside, for
  /// rows whose group clips its edges.
  final double offset;

  /// Stroke width of the ring.
  static const double width = 2;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    return CustomPaint(
      foregroundPainter: _FocusRingPainter(
        color: Theme.of(context).extension<OffbeatColors>()!.text1,
        radius: radius,
        offset: offset,
      ),
      child: child,
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  _FocusRingPainter({
    required this.color,
    required this.radius,
    required this.offset,
  });

  final Color color;
  final double? radius;
  final double offset;

  @override
  void paint(Canvas canvas, Size size) {
    // The stroke is centred on the path: move it out by half its width so
    // the gap to the child is exactly [offset].
    final grow = offset >= 0
        ? offset + FocusRing.width / 2
        : offset - FocusRing.width / 2;
    final r = (radius ?? size.shortestSide / 2) + grow;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).inflate(grow),
        Radius.circular(r < 0 ? 0 : r),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = FocusRing.width,
    );
  }

  @override
  bool shouldRepaint(_FocusRingPainter old) =>
      old.color != color || old.radius != radius || old.offset != offset;
}
