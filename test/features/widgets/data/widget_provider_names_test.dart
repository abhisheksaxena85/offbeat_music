// OffbeatWidgetProviders (WI-050, renamed in WI-053): the class names the
// app asks home_widget to redraw must be the Kotlin providers of the app's
// own Android id, or the widgets silently stop updating.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/widgets/data/widget_store.dart';

const appId = 'com.invospec.offbeatmusic';

void main() {
  test('the provider names are under the app id set in Gradle', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "$appId"'));
    expect(gradle, contains('namespace = "$appId"'));
    for (final name in OffbeatWidgetProviders.all) {
      expect(name, startsWith('$appId.widgets.'));
    }
  });

  test('each provider name is a class in the Kotlin package', () {
    final source = File(
      'android/app/src/main/kotlin/com/invospec/offbeatmusic/widgets/'
      'OffbeatWidgetProviders.kt',
    ).readAsStringSync();
    expect(source, contains('package $appId.widgets'));
    for (final name in OffbeatWidgetProviders.all) {
      expect(source, contains('class ${name.split('.').last}'));
    }
  });
}
