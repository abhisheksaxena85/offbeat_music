import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/cast.dart';
import '../../domain/output_volume.dart';
import '../shared/cast_picker_controller.dart';
import '../shared/output_controller.dart';

// B-S37-OutputDevice (WI-044), Studio only: "Play on" and Close, one row
// per connected output (the one in use checked), the Cast devices on the
// Wi-Fi (WI-063, ADR-013) with one line saying what is going on, "Choose
// another device" (Android's output switcher; not on the artboard), the
// volume slider (the Cast device's own volume while casting). The row in
// use is not drawn in the accent: §2.2 does not list it (the artboard tints
// it); it is marked by its check and `text-1` icon.

/// The sheet's content under its handle: header, rows, volume.
class StudioOutputView extends StatelessWidget {
  const StudioOutputView({
    super.key,
    required this.rows,
    required this.volume,
    required this.onVolume,
    required this.onChooseAnother,
    required this.onClose,
    this.castRows = const [],
    this.castNotice,
    this.onCast,
    this.onPlayOnPhone,
    this.onOpenSettings,
    this.volumeLabel,
  });

  /// The connected outputs; the phone's speaker alone until known. None is
  /// current while casting.
  final List<OutputRow> rows;

  /// The Cast devices on the Wi-Fi (WI-063); none on a phone that cannot
  /// cast.
  final List<CastRow> castRows;

  /// The line under the Cast devices, or null for none.
  final CastNotice? castNotice;

  /// A Cast device's row was tapped (cast to it, or stop when in use).
  final ValueChanged<CastDevice>? onCast;

  /// While casting: a phone output's row was tapped (back to the phone);
  /// null otherwise (the rows are then not buttons).
  final VoidCallback? onPlayOnPhone;

  /// Opens the app's settings page (after Nearby devices was refused).
  final VoidCallback? onOpenSettings;

  /// The slider's name for screen readers; "Volume" when null.
  final String? volumeLabel;

  /// The phone's media volume; null until the phone answers (the slider is
  /// then disabled).
  final OutputVolume? volume;
  final ValueChanged<int> onVolume;

  /// Opens Android's output switcher.
  final VoidCallback onChooseAnother;
  final VoidCallback onClose;

  /// The design's header padding (4 / 12 / 8 / 20), less the 2 px the
  /// 48 px Close target reaches beyond its 44 above, right and below.
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s4 - 2,
    OffbeatSpacing.s12 - 2,
    OffbeatSpacing.s8 - 2,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudioOutputHeader(onClose: onClose),
        for (final row in rows)
          OutputDeviceRow(row: row, onPressed: onPlayOnPhone),
        for (final row in castRows)
          CastDeviceRow(
            row: row,
            onPressed: onCast == null ? null : () => onCast!(row.device),
          ),
        if (castNotice case final notice?)
          CastNoticeLine(notice: notice, onOpenSettings: onOpenSettings),
        OutputChooseAnotherRow(onPressed: onChooseAnother),
        OutputVolumeRow(
          volume: volume,
          onChanged: onVolume,
          label: volumeLabel,
        ),
      ],
    );
  }
}

/// "Play on" (`title`, `text-1`) and Close (20 px x in `text-2`).
class StudioOutputHeader extends StatelessWidget {
  const StudioOutputHeader({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: StudioOutputView.headerPadding,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.outputTitle,
                style: OffbeatType.title.copyWith(color: c.text1),
              ),
            ),
          ),
          OffbeatIconButton(
            icon: OffbeatIcons.x,
            semanticLabel: l10n.libraryClose,
            iconSize: 20,
            color: c.text2,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// One output (`B-S37` `dev`): a 44 px `surface-3` circle with its 22 px
/// icon, the name (`body-l`, `text-1`) over its kind (`label` at 400,
/// `text-2`), and a 22 px check on the one in use. At least 60 tall, 20 px
/// side margins, 14 px gaps; grows with large text. Read out as one item,
/// "selected" when in use. While casting ([onPressed] set) a tap brings the
/// music back to the phone.
class OutputDeviceRow extends StatelessWidget {
  const OutputDeviceRow({super.key, required this.row, this.onPressed});

  final OutputRow row;
  final VoidCallback? onPressed;

  static const double minHeight = 60;
  static const double circle = 44;
  static const double iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutputRowFrame(
      icon: outputIcon(row.output),
      name: outputName(l10n, row.output),
      detail: outputKindText(l10n, row.output),
      current: row.current,
      onPressed: onPressed,
      semanticHint: onPressed == null ? null : l10n.outputPhoneHint,
    );
  }
}

/// A Cast device (WI-063), drawn as an output row (`B-S37`: "Living room",
/// "Wi-Fi speaker"; "Kitchen display", "Cast"): a speaker or a screen icon,
/// its name over what it is, or "Connecting…", "Connected" (checked),
/// "Disconnecting…". A button: casts to it, or stops casting when in use.
class CastDeviceRow extends StatelessWidget {
  const CastDeviceRow({super.key, required this.row, this.onPressed});

  final CastRow row;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutputRowFrame(
      icon: castDeviceIcon(row.device),
      name: row.device.name,
      detail: castRowText(l10n, row),
      current: row.current,
      onPressed: onPressed,
      semanticHint: row.current
          ? l10n.outputCastHintDisconnect
          : l10n.outputCastHintConnect,
    );
  }
}

/// The drawing shared by the sheet's device rows: circle and icon, name
/// over [detail], the check when [current]. A button (pressed in
/// `surface-2`) when [onPressed] is set.
class OutputRowFrame extends StatelessWidget {
  const OutputRowFrame({
    super.key,
    required this.icon,
    required this.name,
    required this.detail,
    required this.current,
    this.onPressed,
    this.semanticHint,
  });

  final IconData icon;
  final String name;
  final String detail;
  final bool current;
  final VoidCallback? onPressed;
  final String? semanticHint;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    Widget body(bool pressed) => Container(
      constraints: const BoxConstraints(minHeight: OutputDeviceRow.minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: OffbeatSpacing.screenMargin,
        vertical: OffbeatSpacing.s4,
      ),
      color: pressed ? c.surface2 : null,
      child: Row(
        children: [
          Container(
            width: OutputDeviceRow.circle,
            height: OutputDeviceRow.circle,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: c.surface3,
              shape: const CircleBorder(),
            ),
            child: OffbeatIcon(
              icon,
              size: OutputDeviceRow.iconSize,
              color: current ? c.text1 : c.text2,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name, style: OffbeatType.bodyL.copyWith(color: c.text1)),
                const SizedBox(height: 1),
                Text(
                  detail,
                  style: OffbeatType.label.copyWith(
                    color: c.text2,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          if (current) ...[
            const SizedBox(width: 14),
            OffbeatIcon(
              OffbeatIcons.check,
              size: OutputDeviceRow.iconSize,
              color: c.text1,
            ),
          ],
        ],
      ),
    );

    final pressable = onPressed;
    if (pressable == null) {
      return MergeSemantics(
        child: Semantics(selected: current, child: body(false)),
      );
    }
    return OffbeatPressable(
      onPressed: pressable,
      selected: current,
      semanticHint: semanticHint,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        child: body(states.contains(WidgetState.pressed)),
      ),
    );
  }
}

/// The line under the Cast devices (WI-063): searching, none found (a hint
/// about the Wi-Fi), the reason Android asks for Nearby devices, or what
/// went wrong (no Wi-Fi, permission refused with "Open settings", the
/// device did not connect, the connection was lost). `label` at 400 in
/// `text-2`, 20 px margins; screen readers hear it when it changes.
class CastNoticeLine extends StatelessWidget {
  const CastNoticeLine({super.key, required this.notice, this.onOpenSettings});

  final CastNotice notice;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final refused = switch (notice) {
      CastProblemNotice(problem: CastAccessRefused()) => true,
      _ => false,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s8,
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              castNoticeText(l10n, notice),
              style: OffbeatType.label.copyWith(
                color: c.text2,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          if (refused && onOpenSettings != null)
            Transform.translate(
              offset: const Offset(-OffbeatSpacing.s12, 0),
              child: OffbeatLinkButton(
                label: l10n.outputCastOpenSettings,
                onPressed: onOpenSettings,
              ),
            ),
        ],
      ),
    );
  }
}

/// "Choose another device": drawn as an output row (44 px `surface-3`
/// circle, here a 22 px plus in `text-2`; the label in `body-l`, `text-1`;
/// no second line), pressed in `surface-2`. Opens Android's output
/// switcher, the only place Android lets the user move this app's sound
/// to another output. A button to screen readers.
class OutputChooseAnotherRow extends StatelessWidget {
  const OutputChooseAnotherRow({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: l10n.outputChooseAnother,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: OutputDeviceRow.minHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
            vertical: OffbeatSpacing.s4,
          ),
          color: states.contains(WidgetState.pressed) ? c.surface2 : null,
          child: Row(
            children: [
              Container(
                width: OutputDeviceRow.circle,
                height: OutputDeviceRow.circle,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: c.surface3,
                  shape: const CircleBorder(),
                ),
                child: OffbeatIcon(
                  OffbeatIcons.plus,
                  size: OutputDeviceRow.iconSize,
                  color: c.text2,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l10n.outputChooseAnother,
                  style: OffbeatType.bodyL.copyWith(color: c.text1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The volume line (`B-S37`): `volume-1`, the slider, `volume-2` (22 px,
/// `text-2`, 12 px gaps), 14 px under the rows, 20 px margins. The slider
/// is drawn as the seek bar and S-51's slider are (6 px `surface-3` track,
/// the part up to the volume in the accent, 16 px `text-1` thumb) on a
/// 48 px target (the design's 44, 2 px more above and below: 12 above
/// instead of 14).
class OutputVolumeRow extends StatelessWidget {
  const OutputVolumeRow({
    super.key,
    required this.volume,
    required this.onChanged,
    this.label,
  });

  final OutputVolume? volume;
  final ValueChanged<int> onChanged;

  /// The slider's name for screen readers; "Volume" when null.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        14 - 2,
        OffbeatSpacing.screenMargin,
        0,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: OffbeatIcon(OffbeatIcons.volume1, size: 22, color: c.text2),
          ),
          const SizedBox(width: OffbeatSpacing.s12),
          Expanded(
            child: OutputVolumeSlider(
              volume: volume,
              onChanged: onChanged,
              label: label,
            ),
          ),
          const SizedBox(width: OffbeatSpacing.s12),
          ExcludeSemantics(
            child: OffbeatIcon(OffbeatIcons.volume2, size: 22, color: c.text2),
          ),
        ],
      ),
    );
  }
}

/// The phone's media volume as a slider in whole steps of Android's music
/// stream (often 0–15). Changes as the finger moves, so the volume is heard
/// while dragging; tap sets it at once. Read out as "Volume, 62%"; screen
/// reader swipes and the arrow keys move it one step. Disabled while
/// [volume] is null.
class OutputVolumeSlider extends StatefulWidget {
  const OutputVolumeSlider({
    super.key,
    required this.volume,
    required this.onChanged,
    this.label,
  });

  final OutputVolume? volume;
  final ValueChanged<int> onChanged;

  /// The name screen readers hear; "Volume" when null ("Volume on Living
  /// room TV" while casting).
  final String? label;

  static const double trackHeight = 6;
  static const double thumbSize = 16;

  @override
  State<OutputVolumeSlider> createState() => _OutputVolumeSliderState();
}

class _OutputVolumeSliderState extends State<OutputVolumeSlider> {
  /// The step under the finger while dragging; null otherwise.
  int? _dragStep;
  bool _focusHighlight = false;

  OutputVolume? get _volume => widget.volume;

  int get _shown => _dragStep ?? _volume?.step ?? 0;

  int _stepAt(double dx, double width) {
    final max = _volume!.maxStep;
    if (width <= 0) return _shown;
    return ((dx / width).clamp(0.0, 1.0) * max).round();
  }

  void _move(int step) {
    if (step == _shown) return;
    setState(() => _dragStep = step);
    widget.onChanged(step);
  }

  void _end() => setState(() => _dragStep = null);

  void _step(int direction) {
    final volume = _volume;
    if (volume == null) return;
    final next = (_shown + direction).clamp(0, volume.maxStep);
    if (next != _shown) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final volume = _volume;
    final enabled = volume != null;
    final max = volume?.maxStep ?? 1;
    final shown = _shown;
    String say(int step) =>
        l10n.outputVolumeValue(OutputVolume(step, max).percent);

    return Semantics(
      slider: true,
      enabled: enabled,
      label: widget.label ?? l10n.outputVolume,
      value: enabled ? say(shown) : null,
      increasedValue: enabled && shown < max ? say(shown + 1) : null,
      decreasedValue: enabled && shown > 0 ? say(shown - 1) : null,
      onIncrease: enabled && shown < max ? () => _step(1) : null,
      onDecrease: enabled && shown > 0 ? () => _step(-1) : null,
      child: FocusableActionDetector(
        enabled: enabled,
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onHorizontalDragStart: enabled
                    ? (d) => _move(_stepAt(d.localPosition.dx, width))
                    : null,
                onHorizontalDragUpdate: enabled
                    ? (d) => _move(_stepAt(d.localPosition.dx, width))
                    : null,
                onHorizontalDragEnd: enabled ? (_) => _end() : null,
                onHorizontalDragCancel: enabled ? _end : null,
                onTapUp: enabled
                    ? (d) {
                        _move(_stepAt(d.localPosition.dx, width));
                        _end();
                      }
                    : null,
                child: SizedBox(
                  height: OffbeatPressable.minTarget,
                  child: FocusRing(
                    visible: _focusHighlight,
                    radius: OutputVolumeSlider.trackHeight / 2,
                    child: CustomPaint(
                      painter: OutputVolumePainter(
                        fraction: enabled ? shown / max : 0,
                        track: t.surface3,
                        filled: colors.accent,
                        thumb: enabled ? t.text1 : null,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              );
            },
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

/// The volume track: a 6 px pill in [track], [filled] up to [fraction],
/// and a 16 px [thumb] there (none while the volume is not known).
class OutputVolumePainter extends CustomPainter {
  OutputVolumePainter({
    required this.fraction,
    required this.track,
    required this.filled,
    required this.thumb,
  });

  final double fraction;
  final Color track;
  final Color filled;
  final Color? thumb;

  @override
  void paint(Canvas canvas, Size size) {
    final centreY = size.height / 2;
    const h = OutputVolumeSlider.trackHeight;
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
      ..restore();
    final thumbColor = thumb;
    if (thumbColor != null) {
      canvas.drawCircle(
        Offset(x, centreY),
        OutputVolumeSlider.thumbSize / 2,
        Paint()..color = thumbColor,
      );
    }
  }

  @override
  bool shouldRepaint(OutputVolumePainter old) =>
      old.fraction != fraction ||
      old.track != track ||
      old.filled != filled ||
      old.thumb != thumb;
}
