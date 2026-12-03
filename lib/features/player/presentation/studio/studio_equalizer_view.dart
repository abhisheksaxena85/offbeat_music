import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../design/components/controls/chips.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/eq_preset.dart';
import '../../domain/sound_effects.dart';
import '../shared/equalizer_controller.dart';

/// What the Equalizer shows ([EqualizerPage] reads it).
final class EqualizerValues {
  const EqualizerValues({
    required this.enabled,
    required this.presetId,
    required this.slots,
    required this.output,
    required this.outputIsSpeaker,
    required this.summary,
    this.effects = const {},
  });

  final bool enabled;

  /// The picked preset; null for a curve set by hand (no chip selected).
  final String? presetId;

  /// The seven slots; null where the device has no band (ADR-006).
  final List<EqualizerSlot?> slots;

  /// The output the settings are kept for ("Studio Buds").
  final String output;

  /// Shows a speaker, not headphones, before [output].
  final bool outputIsSpeaker;

  /// "Warm: up to +4 dB", "Equalizer is off".
  final String summary;

  /// The effects this phone has, each with its switch (on or off), in
  /// [SoundEffect] order (WI-058); empty hides the effect group.
  final Map<SoundEffect, bool> effects;
}

/// What the Equalizer's controls do; each stores the current output's
/// settings at once and the sound follows.
final class EqualizerActions {
  const EqualizerActions({
    required this.onBack,
    required this.onEnabled,
    required this.onPreset,
    required this.onSlot,
    required this.onReset,
    required this.onOutput,
    this.onEffect,
  });

  final VoidCallback onBack;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<EqPreset> onPreset;

  /// A slot's bands set to a gain in whole decibels.
  final void Function(int slot, int gainDb) onSlot;
  final VoidCallback onReset;
  final VoidCallback onOutput;

  /// An effect switched on or off (WI-058).
  final void Function(SoundEffect effect, bool on)? onEffect;
}

/// Studio's Equalizer (S-50 `B-S50-Equalizer`), WI-041: the top bar with
/// the on / off switch; "Equalizer" (display-m) and "Saved for <output>"
/// (→ Output); the five preset chips; the bands with their ±12 dB scale;
/// the summary line; Bass boost and Wider stereo ("For headphones"), WI-058;
/// "Reset to flat".
///
/// - The bands are the device's own in the seven-slot layout (ADR-006):
///   a slot with no device band stays empty; each band is labelled with
///   the device's frequency.
/// - The band fills are `text-2` (`text-3` while off), not the artboard's
///   accent: `design-direction.md` §2.2 does not list them among the
///   accent's places (as the Studio tab's preview, WI-040). The selected
///   preset chip is the accent fill (§2.2: a selected chip).
/// - The Bass boost and Wider stereo switches (WI-058, ADR-011) show only
///   the effects the phone has ([EqualizerValues.effects]); with none, the
///   group is left out. They play whether the equalizer is on or off (the
///   artboard dims only the bands), so they stay at full strength.
class StudioEqualizerView extends StatelessWidget {
  const StudioEqualizerView({
    super.key,
    required this.values,
    required this.actions,
  });

  final EqualizerValues values;
  final EqualizerActions actions;

  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  /// Opacity of the bands while the equalizer is off (`opacity: .45`).
  static const double offOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    return ColoredBox(
      color: t.bg,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top,
          bottom: OffbeatDockGeometry.bottomOf(context) + dockClearance,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OffbeatTopBar(
              onBack: actions.onBack,
              trailing: OffbeatSwitch(
                value: values.enabled,
                onChanged: actions.onEnabled,
                semanticLabel: l10n.equalizerOnSwitch,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                0,
                OffbeatSpacing.screenMargin,
                6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.equalizerTitle,
                      style: OffbeatType.displayM.copyWith(color: t.text1),
                    ),
                  ),
                  // `gap: 6px`, then the link's 44 px box with `margin: -8px
                  // 0`: 34 px of layout, the box centred 20 below the
                  // heading. The 48 px target sits on the same centre.
                  SizedBox(
                    height: EqualizerOutputLink.footprint,
                    child: OverflowBox(
                      minHeight: OffbeatPressable.minTarget,
                      maxHeight: OffbeatPressable.minTarget,
                      alignment: const Alignment(-1, -3 / 7),
                      child: EqualizerOutputLink(
                        label: l10n.equalizerSavedFor(values.output),
                        speaker: values.outputIsSpeaker,
                        onPressed: actions.onOutput,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            OffbeatChipRow(
              chips: [
                for (final preset in EqPreset.builtIns)
                  OffbeatChip(
                    label: eqPresetName(preset.id, l10n) ?? preset.name,
                    selected: values.presetId == preset.id,
                    onPressed: () => actions.onPreset(preset),
                  ),
              ],
            ),
            const SizedBox(height: 26),
            AnimatedOpacity(
              opacity: values.enabled ? 1 : offOpacity,
              duration: OffbeatMotion.micro,
              child: EqualizerBands(
                slots: values.slots,
                enabled: values.enabled,
                onSlot: actions.onSlot,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                18,
                OffbeatSpacing.screenMargin,
                0,
              ),
              child: Text(
                values.summary,
                style: OffbeatType.body
                    .copyWith(color: t.text2)
                    .withTabularFigures(),
              ),
            ),
            if (values.effects.isEmpty)
              const SizedBox(height: 10 + 6)
            else ...[
              const SizedBox(height: 10),
              OffbeatGroup(
                children: [
                  for (final MapEntry(key: effect, value: on)
                      in values.effects.entries)
                    OffbeatSwitchRow(
                      label: equalizerEffectName(effect, l10n),
                      subtitle: effect == SoundEffect.widerStereo
                          ? l10n.equalizerWiderStereoBody
                          : null,
                      value: on,
                      onChanged: actions.onEffect == null
                          ? null
                          : (next) => actions.onEffect!(effect, next),
                    ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Center(
              child: EqualizerResetButton(
                label: l10n.equalizerReset,
                onPressed: actions.onReset,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [effect]'s switch label on S-50.
String equalizerEffectName(SoundEffect effect, AppLocalizations l10n) =>
    switch (effect) {
      SoundEffect.bassBoost => l10n.equalizerBassBoost,
      SoundEffect.widerStereo => l10n.equalizerWiderStereo,
    };

/// "Saved for <output>" (`B-S50`): a 16 px headphones (or speaker) icon 6
/// before the label (label type, weight 400, `text-2`); a link to Output,
/// 48 tall. A name too long for one line ends in an ellipsis; screen
/// readers get it whole.
class EqualizerOutputLink extends StatelessWidget {
  const EqualizerOutputLink({
    super.key,
    required this.label,
    required this.speaker,
    required this.onPressed,
  });

  final String label;
  final bool speaker;
  final VoidCallback onPressed;

  /// The layout height under the heading (`gap: 6px` + 44 − 2 × 8).
  static const double footprint = 34;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: true,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: OffbeatPressable.minTarget,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OffbeatIcon(
                speaker ? OffbeatIcons.speaker : OffbeatIcons.headphones,
                size: 16,
                color: t.text2,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: OffbeatType.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: t.text2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bands (`B-S50`): the ±12 dB scale (micro, `text-3`) in a 28 px
/// column, then seven equal slots, each a 176 px slider and its frequency
/// (micro, `text-2`) 8 below; padded 20 at the left and 12 at the right.
///
/// A slider: a 4 px `surface-3` track, a 4 px bar from 0 dB to the gain
/// and an 18 px `text-1` knob on it. Dragging or tapping a slider sets its
/// gain in whole decibels. Each slider's touch target is at least 48 wide
/// (wider than its slot on a narrow screen, centred on it) and as tall as
/// the track; screen readers get a slider that steps 1 dB.
class EqualizerBands extends StatelessWidget {
  const EqualizerBands({
    super.key,
    required this.slots,
    required this.enabled,
    required this.onSlot,
  });

  final List<EqualizerSlot?> slots;
  final bool enabled;
  final void Function(int slot, int gainDb) onSlot;

  static const double trackHeight = 176;
  static const double scaleWidth = 28;
  static const EdgeInsets padding = EdgeInsets.only(
    left: OffbeatSpacing.screenMargin,
    right: 12,
  );
  static const double labelGap = 8;

  /// Space kept clear on each side of a frequency, which scales down to
  /// fit its slot rather than running into the next one at a large text
  /// scale (WI-051: "150" and "400" read "150400" at 2.0 on a 360 px phone).
  static const double labelInset = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    const micro = OffbeatType.micro;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: scaleWidth,
              height: trackHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (i, text) in [
                    l10n.equalizerScalePlus,
                    l10n.equalizerScaleZero,
                    l10n.equalizerScaleMinus,
                  ].indexed)
                    Positioned(
                      right: 0,
                      top: i * trackHeight / 2,
                      child: FractionalTranslation(
                        translation: const Offset(0, -0.5),
                        child: Text(
                          text,
                          style: micro.copyWith(color: c.text3),
                          textScaler: TextScaler.noScaling,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slotWidth = constraints.maxWidth / slots.length;
                final targetWidth = math.max(
                  slotWidth,
                  OffbeatPressable.minTarget,
                );
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final slot in slots)
                          Expanded(
                            child: slot == null
                                ? const SizedBox(height: trackHeight)
                                : Column(
                                    children: [
                                      SizedBox(
                                        height: trackHeight,
                                        width: double.infinity,
                                        child: CustomPaint(
                                          painter: EqualizerBandPainter(
                                            gainDb: slot.gainDb,
                                            track: c.surface3,
                                            fill: enabled ? c.text2 : c.text3,
                                            knob: c.text1,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: labelGap),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: labelInset,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            slot.label,
                                            style: micro.copyWith(
                                              color: c.text2,
                                            ),
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            softWrap: false,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                      ],
                    ),
                    for (final (i, slot) in slots.indexed)
                      if (slot != null)
                        Positioned(
                          left: (i + 0.5) * slotWidth - targetWidth / 2,
                          top: 0,
                          width: targetWidth,
                          height: trackHeight,
                          child: EqualizerBandTarget(
                            label: l10n.equalizerBandLabel(slot.label),
                            gainDb: slot.gainDb,
                            onChanged: (gain) => onSlot(i, gain),
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The touch target and screen-reader slider of one band: a tap or a
/// vertical drag sets the gain where the finger is (whole decibels, ±12);
/// increase / decrease step 1 dB.
class EqualizerBandTarget extends StatelessWidget {
  const EqualizerBandTarget({
    super.key,
    required this.label,
    required this.gainDb,
    required this.onChanged,
  });

  final String label;
  final int gainDb;
  final ValueChanged<int> onChanged;

  static int get _max => EqPreset.maxGainDb.toInt();

  /// The gain at [dy] from the top of the 176 px track.
  static int gainAt(double dy) {
    final fraction = (dy / EqualizerBands.trackHeight).clamp(0.0, 1.0);
    return (_max - fraction * 2 * _max).round();
  }

  void _set(int gain) {
    final clamped = gain.clamp(-_max, _max);
    if (clamped != gainDb) onChanged(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String value(int gain) => l10n.equalizerBandValue(eqGainText(gain));
    return Semantics(
      container: true,
      slider: true,
      label: label,
      value: value(gainDb),
      increasedValue: gainDb < _max ? value(gainDb + 1) : null,
      decreasedValue: gainDb > -_max ? value(gainDb - 1) : null,
      onIncrease: gainDb < _max ? () => _set(gainDb + 1) : null,
      onDecrease: gainDb > -_max ? () => _set(gainDb - 1) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _set(gainAt(details.localPosition.dy)),
        onVerticalDragStart: (details) =>
            _set(gainAt(details.localPosition.dy)),
        onVerticalDragUpdate: (details) =>
            _set(gainAt(details.localPosition.dy)),
      ),
    );
  }
}

/// One band's slider, drawn: track, bar from 0 dB and knob.
class EqualizerBandPainter extends CustomPainter {
  EqualizerBandPainter({
    required this.gainDb,
    required this.track,
    required this.fill,
    required this.knob,
  });

  final int gainDb;
  final Color track;
  final Color fill;
  final Color knob;

  static const double barWidth = 4;
  static const double knobSize = 18;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final middle = size.height / 2;
    final y =
        middle -
        gainDb.clamp(-EqPreset.maxGainDb, EqPreset.maxGainDb) *
            middle /
            EqPreset.maxGainDb;
    const radius = Radius.circular(barWidth / 2);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x - barWidth / 2, 0, x + barWidth / 2, size.height),
          radius,
        ),
        Paint()..color = track,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            x - barWidth / 2,
            math.min(y, middle),
            x + barWidth / 2,
            math.max(y, middle),
          ),
          radius,
        ),
        Paint()..color = fill,
      )
      ..drawCircle(Offset(x, y), knobSize / 2, Paint()..color = knob);
  }

  @override
  bool shouldRepaint(EqualizerBandPainter old) =>
      old.gainDb != gainDb ||
      old.track != track ||
      old.fill != fill ||
      old.knob != knob;
}

/// "Reset to flat" (`B-S50`): label type in `text-1`, padded 16, 48 tall.
class EqualizerResetButton extends StatelessWidget {
  const EqualizerResetButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    return OffbeatPressable(
      onPressed: onPressed,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(
            minHeight: OffbeatPressable.minTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s16),
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? colors.pressedSurface
                : Colors.transparent,
            shape: const StadiumBorder(),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: OffbeatType.label.copyWith(color: colors.tokens.text1),
            ),
          ),
        ),
      ),
    );
  }
}
