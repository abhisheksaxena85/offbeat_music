// WI-039: Settings' row values (Music folders, Scan for new music) and the
// version it shows.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:offbeat_music/features/settings/domain/app_version.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_controller.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();
  // The app gets the date names through Flutter's localisations.
  setUpAll(() => initializeDateFormatting('en'));

  group('Scan for new music', () {
    final now = DateTime(2026, 12, 2, 20, 15);
    String text(
      DateTime? at, [
      SettingsScanStep step = SettingsScanStep.idle,
    ]) => settingsScanText(step, at?.toUtc(), now, l10n);

    test('never scanned', () => expect(text(null), 'Never'));

    test('today and yesterday by the local day, with a lower-case time', () {
      expect(text(DateTime(2026, 12, 2, 18, 40)), 'Today, 6:40 pm');
      expect(text(DateTime(2026, 12, 2, 0, 5)), 'Today, 12:05 am');
      expect(text(DateTime(2026, 12, 1, 23, 59)), 'Yesterday, 11:59 pm');
      expect(text(DateTime(2026, 12, 1, 9, 5)), 'Yesterday, 9:05 am');
    });

    test('earlier: day and month, with the year when it is not this one', () {
      expect(text(DateTime(2026, 11, 30, 18, 40)), '30 Nov, 6:40 pm');
      expect(text(DateTime(2025, 12, 31, 7, 0)), '31 Dec 2025, 7:00 am');
    });

    test('while scanning, and when the music could not be read', () {
      expect(
        text(DateTime(2026, 12, 2, 18, 40), SettingsScanStep.scanning),
        'Scanning…',
      );
      expect(text(null, SettingsScanStep.noAccess), 'No access to music');
    });
  });

  test('Music folders: all, how many are chosen, or how many left out', () {
    expect(settingsFoldersText({}, l10n), 'All folders');
    expect(settingsFoldersText({'a'}, l10n), '1 folder');
    expect(settingsFoldersText({'a', 'b'}, l10n), '2 folders');
    // WI-045: folders left out.
    expect(settingsFoldersText({}, l10n, excluded: {'a'}), '1 left out');
    expect(settingsFoldersText({}, l10n, excluded: {'a', 'b'}), '2 left out');
    expect(settingsFoldersText({'a'}, l10n, excluded: {'b'}), '1 folder');
  });

  test("the version shown is pubspec.yaml's, without the build number", () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([^\s+]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(offbeatVersion, version);
  });
}
