import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/database/database_provider.dart';
import '../../features/library/data/source/library_scanner.dart';
import '../../features/library/data/source/music_source.dart';
import '../../features/library/data/source/scan_providers.dart';
import '../../features/settings/data/settings_providers.dart';
import '../startup/app_startup.dart';

part 'music_access_controller.g.dart';

/// Where S-03 Music access is (WI-026).
enum MusicAccessStep {
  /// The reason, "Allow access" and "Not now".
  asking,

  /// The system dialog is up.
  requesting,

  /// Access was refused: what happened, "Open settings" and "Not now".
  denied,

  /// The first scan runs: progress and "Continue".
  scanning,

  /// The scan is done ("Continue" still leads Home).
  scanned,

  /// The scan failed: what happened and "Try again".
  failed,
}

/// What S-03 shows.
@immutable
final class MusicAccessState {
  const MusicAccessState(this.step, {this.progress, this.result});

  static const MusicAccessState initial = MusicAccessState(
    MusicAccessStep.asking,
  );

  final MusicAccessStep step;

  /// The scan's latest progress, while [MusicAccessStep.scanning].
  final ScanProgress? progress;

  /// The finished scan, at [MusicAccessStep.scanned].
  final ScanResult? result;

  @override
  bool operator ==(Object other) =>
      other is MusicAccessState &&
      other.step == step &&
      other.progress?.read == progress?.read &&
      other.progress?.written == progress?.written &&
      other.progress?.total == progress?.total &&
      identical(other.result, result);

  @override
  int get hashCode =>
      Object.hash(step, progress?.read, progress?.written, progress?.total);

  @override
  String toString() => 'MusicAccessState($step)';
}

/// How many songs and albums the library holds, watched: S-03's line under
/// the progress ("1,248 songs in 96 albums so far"). Albums are counted from
/// the tracks' album ids, because the scanner rebuilds the albums table only
/// when a scan ends while it writes tracks batch by batch. (Local to first
/// run; the Library screens get their counts with WI-033.)
@riverpod
Stream<({int songs, int albums})> libraryCounts(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  return db
      .customSelect(
        'SELECT COUNT(*) AS songs, COUNT(DISTINCT album_id) AS albums '
        'FROM tracks',
        readsFrom: {db.tracks},
      )
      .watchSingle()
      .map(
        (row) =>
            (songs: row.read<int>('songs'), albums: row.read<int>('albums')),
      );
}

/// S-03's logic: asks for access, runs the first scan with progress, and
/// finishes first run. Kept alive for the whole first run, so going back to
/// the mode question during a scan and answering again shows the same scan
/// (the scanner runs one scan at a time).
///
/// Start-up never asks for access; this is the only place that does.
@Riverpod(keepAlive: true)
class MusicAccessController extends _$MusicAccessController {
  @override
  MusicAccessState build() => MusicAccessState.initial;

  /// "Allow access": shows the system dialog (or answers at once when the
  /// system no longer asks), then scans or shows the denied state.
  Future<void> allow() async {
    if (state.step != MusicAccessStep.asking &&
        state.step != MusicAccessStep.denied) {
      return;
    }
    state = const MusicAccessState(MusicAccessStep.requesting);
    final scanner = await ref.read(libraryScannerProvider.future);
    final access = await scanner.requestAccess();
    if (!ref.mounted) return;
    if (access.canRead) {
      await _scan(scanner);
    } else {
      state = const MusicAccessState(MusicAccessStep.denied);
    }
  }

  /// "Open settings" in the denied state. The answer arrives through
  /// [recheck] when the app comes back.
  Future<void> openSettings() async {
    try {
      await ref.read(musicSourceProvider).openSettings();
    } on MusicSourceException catch (error) {
      debugPrint('Offbeat: the settings did not open: $error');
    }
  }

  /// Called when the app comes back to the front: if access was given in
  /// the settings meanwhile, the scan starts.
  Future<void> recheck() async {
    if (state.step != MusicAccessStep.denied) return;
    final scanner = await ref.read(libraryScannerProvider.future);
    final access = await scanner.checkAccess();
    if (!ref.mounted || state.step != MusicAccessStep.denied) return;
    if (access.canRead) await _scan(scanner);
  }

  /// "Try again" after a failed scan.
  Future<void> retry() async {
    if (state.step != MusicAccessStep.failed) return;
    await _scan(await ref.read(libraryScannerProvider.future));
  }

  /// "Not now" or "Continue": first run is finished; from now on the app
  /// opens on the chosen mode's Home. A scan still running goes on.
  Future<void> finish() =>
      ref.read(firstRunCompleteSettingProvider.notifier).set(true);

  Future<void> _scan(LibraryScanner scanner) async {
    state = const MusicAccessState(MusicAccessStep.scanning);
    // One scan at a time: let a start-up rescan (access already granted
    // before first run) end first.
    try {
      await ref.read(startupRescanProvider.future);
    } catch (_) {
      // Its failure is logged there; this scan tries again.
    }
    try {
      await for (final event in scanner.scan()) {
        if (!ref.mounted) return;
        state = switch (event) {
          ScanProgress() => MusicAccessState(
            MusicAccessStep.scanning,
            progress: event,
          ),
          ScanFinished(:final result) => MusicAccessState(
            MusicAccessStep.scanned,
            result: result,
          ),
        };
      }
    } catch (error) {
      debugPrint('Offbeat: the first library scan failed: $error');
      if (ref.mounted) state = const MusicAccessState(MusicAccessStep.failed);
    }
  }
}
