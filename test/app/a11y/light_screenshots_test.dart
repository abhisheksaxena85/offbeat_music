// WI-051 AC3: every screen in the light theme, both modes, on the seeded
// library (fictional data) with a queue, in the app's own fonts with real
// shadows, on the artboards' 390 × 844 phone (54 / 34 px system bars).
// First run too. One PNG per route at 1× (390 × 844 px: a reference set
// that stays small in the repository; the artboard comparisons
// `A-S76*` / `B-S76*` are emulator screenshots).
//
// Always renders (and fails on layout or build errors). Writes the PNGs
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/app/a11y/light_screenshots_test.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/design/tokens/typography.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../features/player/presentation/now_playing_app.dart';
import '../routes/support.dart';
import '../startup/fake_startup.dart';
import 'routes.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-051';

const Size _phone = Size(390, 844);
const double _statusBar = 54;
const double _homeBar = 34;
const double _ratio = 1;

Future<void> _loadFonts() async {
  await (FontLoader(OffbeatType.fontFamily)..addFont(
        rootBundle.load('assets/fonts/BricolageGrotesque-Variable.ttf'),
      ))
      .load();
  await (FontLoader('packages/flutter_lucide/lucide')..addFont(
        rootBundle.load('packages/flutter_lucide/lib/fonts/lucide.ttf'),
      ))
      .load();
}

/// `light-<mode>-<route>.png`: the route's path with `/` as `-`, its
/// query and encoded characters dropped (`/x/home/album/ms%3A101` →
/// `light-studio-home-album-ms101.png`).
String fileNameFor(String mode, String route) {
  final path = Uri.decodeComponent(route.split('?').first);
  final parts = path
      .split('/')
      .where((p) => p.isNotEmpty)
      .skip(path.startsWith('/start') ? 0 : 1)
      .map((p) => p.replaceAll(RegExp('[^A-Za-z0-9.-]'), ''));
  final query = route.contains('?') ? ['query'] : const <String>[];
  return ['light', mode, ...parts, ...query].join('-');
}

void _phoneView(WidgetTester tester) {
  tester.view
    ..physicalSize = _phone * _ratio
    ..devicePixelRatio = _ratio
    ..padding = const FakeViewPadding(
      top: _statusBar * _ratio,
      bottom: _homeBar * _ratio,
    )
    ..viewPadding = const FakeViewPadding(
      top: _statusBar * _ratio,
      bottom: _homeBar * _ratio,
    );
  addTearDown(tester.view.reset);
  WidgetsApp.debugAllowBannerOverride = false;
  addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
}

/// The whole screen as the platform gets it.
Future<List<int>> _png(WidgetTester tester) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  final bytes = await tester.runAsync(() async {
    final image = await layer.toImage(view.paintBounds);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

Future<void> _save(WidgetTester tester, String name) async {
  // Drawn with real shadows, then restored before the test ends (the
  // framework checks it).
  debugDisableShadows = false;
  await tester.pump();
  final png = await _png(tester);
  debugDisableShadows = true;
  await tester.pump();
  expect(png, isNotEmpty, reason: name);
  if (_write) {
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$name.png').writeAsBytesSync(png);
  }
}

void main() {
  setUpAll(_loadFonts);

  test('file names', () {
    expect(fileNameFor('studio', '/x/home'), 'light-studio-home');
    expect(
      fileNameFor('studio', '/x/home/album/ms%3A101'),
      'light-studio-home-album-ms101',
    );
    expect(
      fileNameFor('simple', '/s/search/results?q=salt'),
      'light-simple-search-results-query',
    );
    expect(
      fileNameFor('first-run', '/start/mode'),
      'light-first-run-start-mode',
    );
  });

  for (final mode in AppMode.values) {
    testWidgets('${mode.name}: every route in light', (tester) async {
      _phoneView(tester);
      final s = await NowPlayingApp.launch(
        tester,
        mode,
        theme: ThemeMode.light,
      );
      await seedSmartRule(tester, s.app.database);
      final names = <String>{};
      for (final route in routesOf(mode)) {
        s.router.go(route);
        await s.settleAll();
        expect(tester.takeException(), isNull, reason: route);
        final name = fileNameFor(mode.name, route);
        expect(names.add(name), isTrue, reason: 'two routes save $name');
        await _save(tester, name);
      }
    });
  }

  testWidgets('first run in light', (tester) async {
    _phoneView(tester);
    final gate = Completer<void>();
    final startup = FakeStartup(
      storedSettings: {'settings.themeMode': ThemeMode.light.name},
    )..gate = gate;
    final GoRouter router;
    (:router, container: _) = await launchApp(tester, startup: startup);
    await tester.pump();
    await _save(tester, fileNameFor('first-run', AppRoutes.start));
    gate.complete();
    await tester.pumpAndSettle();
    for (final route in firstRunRoutes.skip(1)) {
      router.go(route);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: route);
      await _save(tester, fileNameFor('first-run', route));
    }
  });
}
