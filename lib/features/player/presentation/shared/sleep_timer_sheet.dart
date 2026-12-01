import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/data/settings_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/sleep_timer_providers.dart';
import '../../domain/sleep_timer_state.dart';
import 'sleep_timer_controller.dart';

// Sleep timer (S-36; WI-038), one sheet for both modes: `A-S36` and
// `B-S36` draw the same sheet, Studio adds Custom and Fade out. Opened as
// `…/sleep-timer` below a tab or below Now Playing.

/// The page that shows [SleepTimerSheet] as a modal sheet above
/// everything, on the theme's scrim; dragged down or the scrim tapped, it
/// goes back. No slide with reduce motion.
class SleepTimerSheetPage extends Page<void> {
  const SleepTimerSheetPage({super.key, required this.mode});

  final AppMode mode;

  @override
  Route<void> createRoute(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ModalBottomSheetRoute<void>(
      settings: this,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: c.scrim,
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => SleepTimerSheet(mode: mode),
    );
  }
}

/// The sheet (`A-S36-SleepTimer`, `B-S36-SleepTimer`): "Stop playing in"
/// and Close; six presets, three a row; "When this track ends"; Studio's
/// Custom stepper and Fade out switch; the summary and "Turn timer off".
/// The running choice is filled (primary fill and its label colour, as the
/// artboard's `K.fill`); the sheet stays open so the summary confirms it.
class SleepTimerSheet extends ConsumerWidget {
  const SleepTimerSheet({super.key, required this.mode});

  final AppMode mode;

  static const double choiceHeight = 56;

  /// The most the sheet takes of the screen's height.
  static const double maxHeightShare = 0.9;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final state =
        ref.watch(sleepTimerStateProvider).value ?? const SleepTimerOff();
    final left = ref.watch(sleepTimerRemainingProvider).value;
    final actions = ref.watch(sleepTimerActionsProvider);
    final studio = mode == AppMode.studio;

    void tap(VoidCallback action) {
      unawaited(HapticFeedback.lightImpact());
      action();
    }

    final summary = sleepTimerSummary(state, left, l10n);

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s4 - 2,
        OffbeatSpacing.s12 - 2,
        14 - 2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.sleepTimerTitle,
                style: OffbeatType.title.copyWith(color: c.text1),
              ),
            ),
          ),
          OffbeatIconButton(
            icon: OffbeatIcons.x,
            semanticLabel: l10n.libraryClose,
            iconSize: 20,
            color: c.text2,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );

    final presets = <Widget>[
      for (final length in sleepTimerPresets)
        SleepTimerChoice(
          label: sleepTimerLengthLabel(length, l10n),
          selected: state is SleepTimerCountdown && state.length == length,
          onPressed: () => tap(() => actions.pick(length, mode)),
        ),
    ];

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.screenMargin,
          ),
          child: Column(
            children: [
              for (var row = 0; row < presets.length; row += 3) ...[
                if (row > 0) const SizedBox(height: OffbeatSpacing.s8),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = row; i < row + 3; i++) ...[
                        if (i > row) const SizedBox(width: OffbeatSpacing.s8),
                        Expanded(child: presets[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s8,
            OffbeatSpacing.screenMargin,
            0,
          ),
          child: SleepTimerChoice(
            label: l10n.sleepTimerEndOfTrack,
            selected: state is SleepTimerEndOfTrack,
            onPressed: () => tap(actions.endOfTrack),
          ),
        ),
        if (studio) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.screenMargin,
              14,
              OffbeatSpacing.screenMargin,
              0,
            ),
            child: SleepTimerCustomRow(
              minutes: ref.watch(sleepTimerCustomMinutesSettingProvider),
              onStep: (steps) =>
                  tap(() => unawaited(actions.stepCustom(steps))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OffbeatSpacing.s4,
              OffbeatSpacing.s8,
              OffbeatSpacing.s4,
              0,
            ),
            child: OffbeatSwitchRow(
              label: l10n.sleepTimerFadeOut,
              subtitle: l10n.sleepTimerFadeOutBody,
              value: ref.watch(sleepTimerFadeOutSettingProvider),
              onChanged: (on) => unawaited(actions.setFadeOut(on)),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s16,
            OffbeatSpacing.screenMargin,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  summary,
                  textAlign: TextAlign.center,
                  style: OffbeatType.body.copyWith(
                    color: c.text2,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OffbeatPressable(
                onPressed: () => tap(() => unawaited(actions.turnOff())),
                semanticLabel: l10n.sleepTimerTurnOff,
                excludeChildSemantics: true,
                builder: (context, states) => AnimatedContainer(
                  duration: OffbeatMotion.micro,
                  constraints: const BoxConstraints(
                    minHeight: OffbeatSpacing.minTouchTarget,
                  ),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: states.contains(WidgetState.pressed)
                        ? ControlColors.of(context).pressedSurface
                        : Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    l10n.sleepTimerTurnOff,
                    textAlign: TextAlign.center,
                    style: OffbeatType.label.copyWith(color: c.text1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final screen = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screen * maxHeightShare),
      child: OffbeatSheet(
        semanticLabel: l10n.upNextSleepTimer,
        bottomPadding: math.max(30, MediaQuery.viewPaddingOf(context).bottom),
        header: header,
        child: body,
      ),
    );
  }
}

/// A choice of the sheet (`height: 56px; border-radius: 14px`, body-l
/// 600, tabular figures): `surface-3` with `text-1`, or, while it runs,
/// the primary fill with its label colour. Grows with large text.
class SleepTimerChoice extends StatelessWidget {
  const SleepTimerChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return OffbeatPressable(
      onPressed: onPressed,
      selected: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (context, states) => AnimatedContainer(
        duration: OffbeatMotion.micro,
        constraints: const BoxConstraints(
          minHeight: SleepTimerSheet.choiceHeight,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: OffbeatSpacing.s4,
          vertical: OffbeatSpacing.s8,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? colors.primaryFill
              : states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : t.surface3,
          borderRadius: BorderRadius.circular(OffbeatRadii.card),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: OffbeatType.bodyL.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? colors.onPrimaryFill : t.text1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Studio's Custom row: "Custom" (body-l), then a `surface-3` pill with
/// minus, the length ("25 min", at least 64 wide) and plus; a step starts
/// a countdown of the new length.
class SleepTimerCustomRow extends StatelessWidget {
  const SleepTimerCustomRow({
    super.key,
    required this.minutes,
    required this.onStep,
  });

  final int minutes;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.sleepTimerCustom,
            style: OffbeatType.bodyL.copyWith(color: t.text1),
          ),
        ),
        const SizedBox(width: OffbeatSpacing.s12),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: t.surface3,
            shape: const StadiumBorder(),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OffbeatIconButton(
                  icon: OffbeatIcons.minus,
                  semanticLabel: l10n.sleepTimerLess,
                  iconSize: 18,
                  color: t.text1,
                  onPressed: () => onStep(-1),
                ),
                const SizedBox(width: OffbeatSpacing.s4),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 64),
                  child: Text(
                    l10n.sleepTimerMinutes(minutes),
                    textAlign: TextAlign.center,
                    style: OffbeatType.bodyL.copyWith(
                      color: t.text1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: OffbeatSpacing.s4),
                OffbeatIconButton(
                  icon: OffbeatIcons.plus,
                  semanticLabel: l10n.sleepTimerMore,
                  iconSize: 18,
                  color: t.text1,
                  onPressed: () => onStep(1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// While a sleep timer runs, Simple's Now Playing says so under the
/// transport ("Music stops in 24 min", with the moon; label type,
/// `text-2`); a tap opens the sleep timer. Nothing while it is off.
class SleepTimerNote extends ConsumerWidget {
  const SleepTimerNote({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state =
        ref.watch(sleepTimerStateProvider).value ?? const SleepTimerOff();
    if (state is SleepTimerOff) return const SizedBox.shrink();
    final left = ref.watch(sleepTimerRemainingProvider).value;
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final text = sleepTimerSummary(state, left, l10n);
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: text,
      excludeChildSemantics: true,
      builder: (context, states) => AnimatedContainer(
        duration: OffbeatMotion.micro,
        constraints: const BoxConstraints(
          minHeight: OffbeatSpacing.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: OffbeatSpacing.s12),
        decoration: ShapeDecoration(
          color: states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : Colors.transparent,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OffbeatIcon(OffbeatIcons.moon, size: 16, color: t.text2),
            const SizedBox(width: OffbeatSpacing.s8),
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: OffbeatType.label.copyWith(
                  color: t.text2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
