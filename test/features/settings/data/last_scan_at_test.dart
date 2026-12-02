// WI-039: the time of the last readable library scan, kept in the settings
// store (`settings.lastScanAt`, ISO 8601 UTC) so Settings' "Scan for new
// music" shows it after a relaunch.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';

import '../support.dart';

void main() {
  test('null on a new install', () async {
    expect((await freshStore()).lastScanAt, isNull);
  });

  test('stored as UTC ISO 8601 text and read back after a restart', () async {
    final store = await freshStore();
    final at = DateTime.utc(2026, 12, 2, 18, 40, 5);
    await store.setLastScanAt(at.toLocal());
    expect(store.lastScanAt, at);
    expect(store.lastScanAt!.isUtc, isTrue);
    final after = await restartApp();
    expect(after.lastScanAt, at);
  });

  test('an unreadable stored value reads as never', () async {
    for (final raw in <Object>['yesterday', 42, true]) {
      final store = await freshStore({SettingsKeys.lastScanAt: raw});
      expect(store.lastScanAt, isNull, reason: '$raw');
    }
  });
}
