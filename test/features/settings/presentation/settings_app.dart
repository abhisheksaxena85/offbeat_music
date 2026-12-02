// Shared by the Settings screen tests (WI-039): the app on fakes with the
// seeded library (test/features/library/presentation/library_app.dart),
// opened at Settings below the mode's Home, as Home's Settings button
// opens it.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_page.dart';

import '../../library/presentation/library_app.dart';

export '../../library/presentation/library_app.dart' show LibraryApp, setScreen;

/// Settings below [mode]'s Home.
String settingsLocation(AppMode mode) =>
    ShellScreens.settings.locationUnder(AppRoutes.home(mode));

/// Starts the app in [mode] and opens Settings over its Home (so Back
/// returns there). [onPhone]: the phone's music source holds the seeded
/// tracks and grants access (`LibraryApp.launch`).
Future<LibraryApp> openSettings(
  WidgetTester tester,
  AppMode mode, {
  bool onPhone = false,
}) async {
  final s = await LibraryApp.launch(tester, mode, onPhone: onPhone);
  s.router.go(AppRoutes.home(mode));
  await s.settleData();
  unawaited(s.router.push(settingsLocation(mode)));
  await s.settleData();
  expect(find.byType(SettingsPage), findsOneWidget);
  return s;
}
