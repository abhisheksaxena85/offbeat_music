import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../home/presentation/shared/home_sections_controller.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/media_id.dart';
import '../../../library/presentation/shared/library_parts.dart';
import '../../../player/data/playback_providers.dart';
import '../studio/history_view.dart';
import 'history_controller.dart';

// History's wiring (S-26, Studio only; WI-045): what it reads, where taps
// go. `studio/history_view.dart` draws it.

/// History (S-26), opened below Studio's Home or the You tab. A row plays
/// History from that play; "Clear" asks, then removes every play and says
/// so.
class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyControllerProvider);
    final today = ref.watch(homeDayProvider);
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final l10n = AppLocalizations.of(context);

    Future<void> clear() async {
      final confirmed = await showHistoryClearSheet(context);
      if (!confirmed || !context.mounted) return;
      await ref.read(historyControllerProvider.notifier).clear();
      if (!context.mounted) return;
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          l10n.historyCleared,
          Directionality.of(context),
        ),
      );
    }

    return HistoryView(
      history: history,
      today: today,
      artworkOf: (albumId) => files == null ? null : FileImage(files(albumId)),
      currentTrackId: current == null ? null : MediaId.tryParse(current),
      actions: HistoryActions(
        onBack: () => context.pop(),
        onClear: () => unawaited(clear()),
        onPlay: (play) => unawaited(
          ref.read(historyControllerProvider.notifier).playFrom(play),
        ),
        onRetry: () => ref
          ..invalidate(playHistoryProvider)
          ..invalidate(historyControllerProvider),
      ),
    );
  }
}

/// Asks before History is cleared ([HistoryClearSheet] above the shell);
/// true when the person chose "Clear history".
Future<bool> showHistoryClearSheet(BuildContext context) async {
  var confirmed = false;
  await showLibrarySheet(
    context,
    (sheet) => HistoryClearSheet(
      onConfirm: () {
        confirmed = true;
        Navigator.of(sheet).pop();
      },
      onCancel: () => Navigator.of(sheet).pop(),
    ),
  );
  return confirmed;
}
