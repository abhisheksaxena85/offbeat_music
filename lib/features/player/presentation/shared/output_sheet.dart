import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/music/sheet.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/output_volume_providers.dart';
import '../../domain/audio_output.dart';
import '../studio/studio_output_view.dart';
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
/// media volume, live, and "Choose another device" (Android's output
/// switcher; the sheet stays open under it).
class OutputSheet extends ConsumerWidget {
  const OutputSheet({super.key});

  /// The most the sheet takes of the screen's height.
  static const double maxHeightShare = 0.9;

  /// Space under the volume line (`K.sheet` `pb: 30`).
  static const double bottomPadding = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final rows =
        ref.watch(outputRowsProvider).value ??
        const [OutputRow(AudioOutput.speaker, current: true)];
    final volume = ref.watch(outputVolumeProvider).value;
    final actions = ref.watch(outputActionsProvider);
    final screen = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screen * maxHeightShare),
      child: OffbeatSheet(
        semanticLabel: l10n.outputSheetLabel,
        bottomPadding: math.max(
          bottomPadding,
          MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: StudioOutputView(
          rows: rows,
          volume: volume,
          onVolume: (step) => unawaited(actions.setVolume(step)),
          onChooseAnother: () => unawaited(actions.chooseAnotherDevice()),
          onClose: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}
