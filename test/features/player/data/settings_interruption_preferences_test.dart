import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/settings_interruption_preferences.dart';

import '../../settings/support.dart';

void main() {
  test('reads both settings from the store, as they are now', () async {
    final store = await freshStore();
    final preferences = SettingsInterruptionPreferences(store);

    expect(preferences.resumeAfterCall, isTrue, reason: 'default on');
    expect(preferences.pauseOnHeadphonesDisconnect, isTrue);

    await store.setResumeAfterCall(false);
    await store.setPauseOnHeadphonesDisconnect(false);

    expect(preferences.resumeAfterCall, isFalse);
    expect(preferences.pauseOnHeadphonesDisconnect, isFalse);
  });
}
