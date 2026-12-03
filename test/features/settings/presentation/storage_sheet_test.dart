// WI-039 session 2: Studio's Storage (ADR-008, in place of "Downloads and
// storage"): the sizes it shows, and "Clear cache" emptying the artwork and
// waveform caches, then scanning every file again so the artwork returns.
// WI-059: the visualizer's spectra count and are cleared too (AC3).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/player/data/spectrum_cache.dart';
import 'package:offbeat_music/features/player/data/spectrum_providers.dart';
import 'package:offbeat_music/features/player/data/waveform_cache.dart';
import 'package:offbeat_music/features/player/data/waveform_providers.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_controller.dart';
import 'package:offbeat_music/features/settings/presentation/shared/storage_sheet.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

/// Records the scans asked for instead of scanning.
class _RecordingScan extends SettingsScan {
  final List<bool> fullScans = [];

  @override
  Future<void> scan({bool full = false}) async => fullScans.add(full);
}

void main() {
  late Directory temp;
  late ArtworkCache artwork;
  late WaveformCache waveforms;
  late SpectrumCache spectra;
  late _RecordingScan scan;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('offbeat_storage');
    artwork = ArtworkCache(Directory('${temp.path}/artwork'));
    waveforms = WaveformCache(Directory('${temp.path}/waveforms'));
    spectra = SpectrumCache(Directory('${temp.path}/spectra'));
    File('${temp.path}/artwork/small/ms_1')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(300000, 1));
    File('${temp.path}/waveforms/ms_9_0')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(200000, 1));
    File('${temp.path}/spectra/ms_9_0')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(100000, 1));
    scan = _RecordingScan();
  });
  tearDown(() => temp.deleteSync(recursive: true));

  List<Override> overrides() => [
    librarySizeBytesProvider.overrideWith((ref) => Stream.value(4200000000)),
    artworkCacheProvider.overrideWith((ref) async => artwork),
    waveformCacheProvider.overrideWith((ref) async => waveforms),
    spectrumCacheProvider.overrideWith((ref) async => spectra),
    settingsScanProvider.overrideWith(() => scan),
  ];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MaterialApp(
          theme: OffbeatTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: StorageSheet(),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('shows the music on the phone and the caches (decimal units)', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('Storage'), findsOneWidget);
    expect(find.text('4.2 GB'), findsOneWidget);
    expect(find.text('600 KB'), findsOneWidget);
  });

  testWidgets('Clear cache empties the caches and scans every file again', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.widgetWithText(OffbeatPillButton, 'Clear cache'));
    await settle(tester);

    expect(Directory('${temp.path}/artwork').existsSync(), isFalse);
    expect(Directory('${temp.path}/waveforms').existsSync(), isFalse);
    expect(Directory('${temp.path}/spectra').existsSync(), isFalse);
    expect(scan.fullScans, [true]);
    expect(find.text('0 KB'), findsOneWidget);
    // Nothing left to clear.
    expect(
      tester
          .widget<OffbeatPillButton>(
            find.widgetWithText(OffbeatPillButton, 'Clear cache'),
          )
          .onPressed,
      isNull,
    );
  });

  test('sizes: GB with one decimal under 100, MB and KB whole', () {
    final l10n = AppLocalizationsEn();
    expect(settingsSizeText(4200000000, l10n), '4.2 GB');
    expect(settingsSizeText(128400000000, l10n), '128 GB');
    expect(settingsSizeText(820400000, l10n), '820 MB');
    expect(settingsSizeText(12345, l10n), '12 KB');
    expect(settingsSizeText(0, l10n), '0 KB');
  });
}
