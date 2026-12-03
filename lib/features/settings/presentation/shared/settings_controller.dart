import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/data/source/library_scanner.dart';
import '../../../library/data/source/scan_providers.dart';
import '../../../player/data/spectrum_providers.dart';
import '../../../player/data/waveform_providers.dart';
import '../../../player/domain/sleep_timer_state.dart';
import '../../../player/presentation/shared/equalizer_controller.dart';
import '../../../player/presentation/shared/sleep_timer_controller.dart';
import '../../domain/eq_settings.dart';

part 'settings_controller.g.dart';

// What Settings (S-60; WI-039) shows beyond the stored settings, once for
// both modes: "Scan for new music" and the values beside rows. The
// settings themselves are WI-021's providers (`settings_providers.dart`).

/// The clock "Today" and "Yesterday" are read against; tests override it.
@riverpod
DateTime Function() settingsNow(Ref ref) => DateTime.now;

/// Where "Scan for new music" stands.
enum SettingsScanStep {
  /// Nothing running: the row shows when the library was last scanned.
  idle,

  /// A scan started here runs.
  scanning,

  /// The last scan started here could not read the music (access was
  /// taken away): the row says so; the Library's empty state asks again.
  noAccess,
}

/// "Scan for new music": reads the files changed since the last scan (an
/// incremental scan; the Library follows as it writes). A scan already
/// running (start-up's) is not an error: its time is stored all the same.
/// Kept while the app runs, so leaving Settings does not stop the scan.
@Riverpod(keepAlive: true)
class SettingsScan extends _$SettingsScan {
  @override
  SettingsScanStep build() => SettingsScanStep.idle;

  /// Scans; [full] reads every file again (after "Clear cache", to make
  /// the artwork thumbnails again).
  Future<void> scan({bool full = false}) async {
    if (state == SettingsScanStep.scanning) return;
    state = SettingsScanStep.scanning;
    var step = SettingsScanStep.idle;
    try {
      final scanner = await ref.read(libraryScannerProvider.future);
      await for (final event in scanner.scan(full: full)) {
        if (event is ScanFinished && !event.result.access.canRead) {
          step = SettingsScanStep.noAccess;
        }
      }
    } on StateError {
      // Another scan runs: it stores its time when it finishes.
    } catch (error) {
      // A source failure: the row comes back to try again.
      debugPrint('Settings scan failed: $error');
    }
    if (ref.mounted) state = step;
  }
}

/// "Music folders"' value: "All folders" while none is chosen or left out
/// (the library shows every folder), how many are chosen, else how many
/// are left out (WI-045: "2 left out").
String settingsFoldersText(
  Set<String> included,
  AppLocalizations l10n, {
  Set<String> excluded = const {},
}) => included.isNotEmpty
    ? l10n.settingsFolderCount(included.length)
    : excluded.isEmpty
    ? l10n.settingsAllFolders
    : l10n.settingsFoldersLeftOut(excluded.length);

/// "Scan for new music"' value: "Scanning…", "No access to music", or when
/// the last scan finished: "Today, 6:40 pm", "Yesterday, 9:05 am", "2 Dec,
/// 6:40 pm" (with the year when it is not this one), "Never" before the
/// first scan. [at] is UTC; shown in the phone's time zone.
String settingsScanText(
  SettingsScanStep step,
  DateTime? at,
  DateTime now,
  AppLocalizations l10n,
) {
  switch (step) {
    case SettingsScanStep.scanning:
      return l10n.settingsScanning;
    case SettingsScanStep.noAccess:
      return l10n.settingsScanNoAccess;
    case SettingsScanStep.idle:
      break;
  }
  if (at == null) return l10n.settingsScanNever;
  final local = at.toLocal();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final time = DateFormat(
    'h:mm a',
    l10n.localeName,
  ).format(local).toLowerCase();
  final daysAgo = today.difference(day).inHours ~/ 24;
  if (daysAgo == 0) return l10n.settingsScanToday(time);
  if (daysAgo == 1) return l10n.settingsScanYesterday(time);
  final date = DateFormat(
    local.year == now.year ? 'd MMM' : 'd MMM y',
    l10n.localeName,
  ).format(local);
  return l10n.settingsScanOn(date, time);
}

/// What the caches take, in bytes: the album artwork thumbnails (WI-022),
/// the waveforms (WI-036) and the visualizer's spectra (WI-059). Studio's
/// Storage (ADR-008: it replaces "Downloads and storage"). Not retried on
/// failure: reading local folders again would fail the same way.
@Riverpod(retry: _noRetry)
Future<int> settingsCacheBytes(Ref ref) async {
  final artwork = await ref.watch(artworkCacheProvider.future);
  final waveforms = await ref.watch(waveformCacheProvider.future);
  final spectra = await ref.watch(spectrumCacheProvider.future);
  final sizes = await Future.wait([
    artwork.sizeBytes(),
    waveforms.sizeBytes(),
    spectra.sizeBytes(),
  ]);
  return sizes.fold<int>(0, (total, size) => total + size);
}

/// "Clear cache": empties the three caches, then scans every file again so
/// the artwork comes back (waveforms are made again when a song is opened,
/// spectra when the visualizer needs them). Completes when the caches are
/// empty; the scan goes on.
Future<void> clearSettingsCaches(Ref ref) async {
  final artwork = await ref.read(artworkCacheProvider.future);
  final waveforms = await ref.read(waveformCacheProvider.future);
  final spectra = await ref.read(spectrumCacheProvider.future);
  await Future.wait([artwork.clear(), waveforms.clear(), spectra.clear()]);
  ref.invalidate(settingsCacheBytesProvider);
  unawaited(ref.read(settingsScanProvider.notifier).scan(full: true));
}

/// [clearSettingsCaches] for a widget. Kept alive: the work goes on after
/// the sheet that asked for it closes.
@Riverpod(keepAlive: true)
Future<void> Function() settingsClearCache(Ref ref) =>
    () => clearSettingsCaches(ref);

/// A size as Storage shows it, in decimal units as Android does: "4.2 GB",
/// "820 MB", "12 KB".
String settingsSizeText(int bytes, AppLocalizations l10n) {
  if (bytes >= 1000 * 1000 * 1000) {
    final gb = bytes / (1000 * 1000 * 1000);
    return l10n.settingsSizeGb(
      gb >= 100 ? gb.round().toString() : gb.toStringAsFixed(1),
    );
  }
  if (bytes >= 1000 * 1000) {
    return l10n.settingsSizeMb((bytes / (1000 * 1000)).round().toString());
  }
  return l10n.settingsSizeKb((bytes / 1000).round().toString());
}

/// Studio's "Sleep timer" value: "Off", the time left ("24 min") or "Track
/// end", as Now Playing's Timer tool reads it.
String settingsSleepTimerText(
  SleepTimerState state,
  Duration? left,
  AppLocalizations l10n,
) => state is SleepTimerOff
    ? l10n.settingsOff
    : sleepTimerToolLabel(state, left, l10n);

/// Studio's "Equalizer" value (WI-041): the current output's preset name
/// ("Warm"; "Custom" for a curve set by hand), or "Off".
String settingsEqualizerText(EqSettings eq, AppLocalizations l10n) =>
    eq.enabled ? eqName(eq, l10n) : l10n.settingsOff;

Duration? _noRetry(int retryCount, Object error) => null;
