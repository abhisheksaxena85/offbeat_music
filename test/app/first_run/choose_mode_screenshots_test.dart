// WI-054 comparison screenshot of S-06 Choose your mode against
// `AB-S06-ChooseMode` (`previews/modes-1-question.png`): the app started on
// fakes as on a fresh install (empty library, no access yet), on the
// artboard's 390 × 844 phone (54 / 34 px system bars), Welcome → "Get
// started" → S-06, with the bundled fonts; and each preview at full size
// (the 390 × 844 phone inside it, unscaled), dark and light, to compare
// with `homePhone(v, DARK, {playing: 'Second Summer'})`.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/app/first_run/choose_mode_screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/first_run/choose_mode_page.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/typography.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../design/components/controls/harness.dart';
import '../startup/fake_startup.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-054';

/// The artboard's phone and its system bars.
const Size _phone = Size(390, 844);
const double _statusBar = 54;
const double _homeBar = 34;
const double _ratio = 2;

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

Future<List<int>> _png(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _ratio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('AB-S06-ChooseMode on a fresh install', (tester) async {
    // flutter_test draws shadows without their blur by default; the
    // screenshot shows them as a phone does. Restored before the test
    // ends (the framework checks it).
    debugDisableShadows = false;
    // No debug banner in the comparison picture.
    WidgetsApp.debugAllowBannerOverride = false;
    addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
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

    final app = FakeStartup();
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.dispose();
    });
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: UncontrolledProviderScope(
          container: container,
          child: const OffbeatApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.byType(ChooseModePage), findsOneWidget);
    expect(tester.takeException(), isNull);

    final png = await _png(tester, key);
    debugDisableShadows = true;
    expect(png, isNotEmpty);
    if (_write) {
      Directory(_outDir).createSync(recursive: true);
      File('$_outDir/AB-S06-ChooseMode.png').writeAsBytesSync(png);
    }
  });

  for (final mode in AppMode.values) {
    for (final dark in const [true, false]) {
      final name = 'AB-S06-preview-${mode.name}${dark ? '' : '-light'}';
      testWidgets(name, (tester) async {
        debugDisableShadows = false;
        final key = GlobalKey();
        await pumpControl(
          tester,
          Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: ModeHomePreview.phone.width,
                child: ModeHomePreview(mode: mode),
              ),
            ),
          ),
          theme: dark ? OffbeatTheme.dark : OffbeatTheme.light,
          size: _phone,
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final png = await _png(tester, key);
        debugDisableShadows = true;
        expect(png, isNotEmpty);
        if (_write) {
          Directory(_outDir).createSync(recursive: true);
          File('$_outDir/$name.png').writeAsBytesSync(png);
        }
      });
    }
  }
}
