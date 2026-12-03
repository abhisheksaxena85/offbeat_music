import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/music/sheet.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/cast_providers.dart';
import '../../data/output_volume_providers.dart';
import '../../domain/audio_output.dart';
import '../../domain/cast.dart';
import '../../domain/output_volume.dart';
import '../studio/studio_output_view.dart';
import 'cast_picker_controller.dart';
import 'output_controller.dart';
import 'up_next_parts.dart' show UpNextAccent;

// S-37 Output (WI-044), Studio only: a sheet opened as `…/output` below
// Now Playing (its output chip and tool), the Studio tab and the
// Equalizer's "Saved for …".

/// The page that shows [OutputSheet] as a modal sheet above everything,
/// on the theme's scrim; dragged down or the scrim tapped, it goes back.
/// No slide with reduce motion.
class OutputSheetPage extends Page<void> {
  const OutputSheetPage({super.key});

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
      // The current track's accent (the volume's filled part), as the
      // Up Next sheet's: a route of its own, above Now Playing's frame.
      builder: (context) => const UpNextAccent(child: OutputSheet()),
    );
  }
}

/// The sheet (`B-S37-OutputDevice`): the connected outputs and the phone's
/// media volume, live, the Cast devices on the Wi-Fi (WI-063; searched for
/// only while the sheet is open), and "Choose another device" (Android's
/// output switcher; the sheet stays open under it). While casting, the
/// Cast device in use is checked, the phone's rows bring the music back,
/// and the slider sets the Cast device's own volume (owner decision
/// 2026-12-04).
class OutputSheet extends ConsumerStatefulWidget {
  const OutputSheet({super.key});

  /// The most the sheet takes of the screen's height.
  static const double maxHeightShare = 0.9;

  /// Space under the volume line (`K.sheet` `pb: 30`).
  static const double bottomPadding = 30;

  @override
  ConsumerState<OutputSheet> createState() => _OutputSheetState();
}

class _OutputSheetState extends ConsumerState<OutputSheet> {
  /// Clears the problem the sheet showed, once it closes: it has been told.
  VoidCallback? _forgetProblem;

  @override
  void dispose() {
    final forget = _forgetProblem;
    if (forget != null) scheduleMicrotask(forget);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final phoneRows =
        ref.watch(outputRowsProvider).value ??
        const [OutputRow(AudioOutput.speaker, current: true)];
    final actions = ref.watch(outputActionsProvider);

    final canCast = ref.watch(castAvailableProvider).value ?? false;
    final found = canCast
        ? ref.watch(castDevicesProvider).value ?? const <CastDevice>[]
        : const <CastDevice>[];
    final session =
        ref.watch(castSessionProvider).value ?? CastSessionState.off;
    // The picker (and its search window) only on a phone that can cast.
    final picker = canCast
        ? ref.watch(castPickerControllerProvider)
        : const CastPickerState();
    CastPickerController cast() =>
        ref.read(castPickerControllerProvider.notifier);
    final castRows = castRowsOf(found, session, picker.pending);
    final castingTo = session.isConnected ? session.device : null;
    final castVolume = castingTo == null
        ? null
        : ref.watch(castVolumeProvider).value;

    final OutputVolume? volume;
    final ValueChanged<int> onVolume;
    if (castingTo != null) {
      volume = castVolume == null
          ? null
          : OutputVolume(
              (castVolume * castVolumeSteps).round(),
              castVolumeSteps,
            );
      onVolume = (step) => unawaited(cast().setVolume(step));
    } else {
      volume = ref.watch(outputVolumeProvider).value;
      onVolume = (step) => unawaited(actions.setVolume(step));
    }

    final problem = canCast ? ref.watch(castProblemsProvider) : null;
    if (problem != null) {
      final problems = ref.read(castProblemsProvider.notifier);
      _forgetProblem = () => problems.forget(problem);
    }

    final screen = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: screen * OutputSheet.maxHeightShare,
      ),
      child: OffbeatSheet(
        semanticLabel: l10n.outputSheetLabel,
        bottomPadding: math.max(
          OutputSheet.bottomPadding,
          MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: StudioOutputView(
          rows: castingTo == null
              ? phoneRows
              : [
                  for (final r in phoneRows)
                    OutputRow(r.output, current: false),
                ],
          castRows: castRows,
          castNotice: canCast
              ? castNoticeOf(
                  anyFound: castRows.isNotEmpty,
                  searchTimedOut: picker.searchTimedOut,
                  asking: picker.asking ? picker.pending : null,
                  problem: problem,
                )
              : null,
          onCast: (device) => unawaited(cast().tap(device)),
          onPlayOnPhone: session.isActive
              ? () => unawaited(cast().playOnPhone())
              : null,
          onOpenSettings: () => unawaited(cast().openSettings()),
          volume: volume,
          volumeLabel: castingTo == null
              ? null
              : l10n.outputCastVolume(castingTo.name),
          onVolume: onVolume,
          onChooseAnother: () => unawaited(actions.chooseAnotherDevice()),
          onClose: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}
