// The accessibility audit (WI-051): every route of both modes, dark and
// light, against Flutter's guidelines (`androidTapTargetGuideline`,
// `textContrastGuideline`, `labeledTapTargetGuideline`; Android only,
// ADR-009, so `iOSTapTargetGuideline` is N/A), plus the status-bar icons the
// screen gets (dark icons on Bone, light on Ink: WI-028 / WI-029).
//
// The app runs on fakes with WI-023's seeded library (fictional data) and a
// queue: at text scale 1.0 on a 390 × 844 phone, and at 2.0 on a 360 ×
// 640 one (overflow and build errors count as failures; contrast is not
// asserted at 2.0, see [_largeTextChecks]). Text is drawn in flutter_test's
// Ahem (solid blocks), which the contrast guideline needs: it reads the
// colours from pixels, and antialiased real glyphs give it noise (tried in
// WI-051 session 3: the open "Home" tab, brass on the dock, read below
// 1:1). Failures still open are listed in [knownFailures]: such a
// check must still fail (remove it from the list when it is fixed); checks
// that are exempt are in [_notAsserted], with why; every other check must
// pass. The
// results go to `docs/features/FEAT-002-flutter-app/accessibility-audit.md`;
// run with `--dart-define=A11Y_AUDIT_OUT=<file>` to write them as JSON lines.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../features/player/presentation/now_playing_app.dart';
import '../routes/support.dart';
import '../startup/fake_startup.dart';
import 'routes.dart';

/// The guidelines checked on every screen.
const Map<String, AccessibilityGuideline> guidelines = {
  'tap': androidTapTargetGuideline,
  'contrast': textContrastGuideline,
  'label': labeledTapTargetGuideline,
};

/// Checks the audit found failing, by `<mode>/<theme> <route> <check>`
/// (check: a key of [guidelines], `exception` or `statusBar`), still open.
/// Each must keep failing until it is fixed and removed from here. None
/// left: A1 and A5 fixed in session 2, A2 in session 3; A3 and A4 are in
/// [_notAsserted] (see there).
const Set<String> knownFailures = {};

/// Checks not asserted, with why. Each has an asserted twin that shows
/// the screen passes once the reason is gone.
const Map<String, String> _notAsserted = {
  // WI-051 audit A3: the Equalizer's bands while it is off are inactive
  // controls (drawn at `opacity: .45`, sliders disabled), which WCAG 1.4.3
  // exempts from contrast. Twin: the same screen switched on (`#on`).
  'studio/dark /x/home/equalizer contrast': 'inactive (off)',
  'studio/light /x/home/equalizer contrast': 'inactive (off)',
  // WI-051 audit A4: the "Recently played" header and its "History" link
  // sit under the frosted dock at the bottom edge; the guideline reads the
  // dock's pixels, not the text. Twin: Home scrolled up (`#scrolled`).
  'studio/dark /x/home contrast': 'under the dock',
  'studio/light /x/home contrast': 'under the dock',
};

/// The checks asserted at text scale 2.0: all but contrast. The contrast
/// guideline judges text by its unscaled size (13 px: 4.5:1) while it is
/// drawn twice as large (26 px, large text: 3:1), and colours do not change
/// with the text scale, so the 1.0 run covers contrast. Recorded anyway.
const Set<String> _largeTextChecks = {'tap', 'label', 'exception', 'statusBar'};

/// Routes drawn on Ink in both themes, so light status-bar icons are right
/// there: S-01 Launch (`launch_page.dart` wraps itself in the dark theme).
const Set<String> _alwaysInk = {AppRoutes.start};

const String _auditOut = String.fromEnvironment('A11Y_AUDIT_OUT');

/// The screen the audit runs at: 390 × 844 logical px (the artboards).
const Size _phone = Size(1170, 2532);
const double _ratio = 3;

/// The smallest phone the app is laid out for: 360 × 640 logical px.
const Size _smallPhone = Size(1080, 1920);

void main() {
  final out = _auditOut.isEmpty ? null : File(_auditOut);

  Future<Map<String, Object?>> audit(
    WidgetTester tester, {
    required String mode,
    required ThemeMode theme,
    required String route,
  }) async {
    final exception = tester.takeException();
    final results = <String, Object?>{
      'mode': mode,
      'theme': theme.name,
      'route': route,
      'exception': exception == null ? null : '$exception'.split('\n').first,
    };
    for (final MapEntry(:key, :value) in guidelines.entries) {
      final handle = tester.ensureSemantics();
      final evaluation = await value.evaluate(tester);
      handle.dispose();
      results[key] = evaluation.passed ? null : evaluation.reason;
    }
    results['statusBar'] = _statusBarProblem(
      tester,
      _alwaysInk.contains(route) ? ThemeMode.dark : theme,
    );
    out?.writeAsStringSync('${jsonEncode(results)}\n', mode: FileMode.append);
    return results;
  }

  void expectAudit(Map<String, Object?> results) {
    final prefix = '${results['mode']}/${results['theme']} ${results['route']}';
    final large = '${results['mode']}'.endsWith('@2x');
    for (final check in [...guidelines.keys, 'exception', 'statusBar']) {
      if (large && !_largeTextChecks.contains(check)) continue;
      final key = '$prefix $check';
      if (_notAsserted.containsKey(key)) continue;
      final failed = results[check] != null;
      expect(
        failed,
        knownFailures.contains(key),
        reason: failed
            ? '$key: ${results[check]}'
            : '$key passes now: remove it from knownFailures',
      );
    }
  }

  void phone(WidgetTester tester, {bool large = false}) {
    tester.view.physicalSize = large ? _smallPhone : _phone;
    tester.view.devicePixelRatio = _ratio;
    addTearDown(tester.view.reset);
    if (large) {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
  }

  // At text scale 1.0 on the artboards' 390 × 844, and at 2.0 on the
  // smallest phone (360 × 640; recorded as `<mode>@2x`).
  for (final large in [false, true]) {
    for (final mode in AppMode.values) {
      for (final theme in [ThemeMode.dark, ThemeMode.light]) {
        final name = large ? '${mode.name}@2x' : mode.name;
        testWidgets('$name, ${theme.name}: every route meets the '
            'guidelines', (tester) async {
          phone(tester, large: large);
          final s = await NowPlayingApp.launch(tester, mode, theme: theme);
          await seedSmartRule(tester, s.app.database);
          final failures = <Map<String, Object?>>[];
          Future<void> check(String route) async {
            final results = await audit(
              tester,
              mode: name,
              theme: theme,
              route: route,
            );
            try {
              expectAudit(results);
            } on TestFailure {
              failures.add(results);
            }
          }

          for (final route in routesOf(mode)) {
            s.router.go(route);
            await s.settleAll();
            await check(route);
            // Home: again scrolled up, so the rows under the dock come into
            // view (`<route>#scrolled`).
            if (route == AppRoutes.home(mode)) {
              await tester.drag(
                find.byType(Scrollable).first,
                const Offset(0, -300),
              );
              await s.settleAll();
              await check('$route#scrolled');
            }
            // The Equalizer opens off, its bands drawn inactive; audit it on
            // as well (`<route>#on`).
            if (route.endsWith('/${ShellScreens.equalizer.path}')) {
              await tester.tap(find.bySemanticsLabel('Equalizer on'));
              await s.settleAll();
              await check('$route#on');
            }
          }
          expect(
            failures,
            isEmpty,
            reason: const JsonEncoder.withIndent('  ').convert(failures),
          );
        });
      }
    }
  }

  for (final theme in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('first run, ${theme.name}: every route meets the '
        'guidelines', (tester) async {
      phone(tester);
      final failures = <Map<String, Object?>>[];
      Future<void> check(String route) async {
        final results = await audit(
          tester,
          mode: 'first-run',
          theme: theme,
          route: route,
        );
        try {
          expectAudit(results);
        } on TestFailure {
          failures.add(results);
        }
      }

      final gate = Completer<void>();
      final startup = FakeStartup(
        storedSettings: {'settings.themeMode': theme.name},
      )..gate = gate;
      final GoRouter router;
      (:router, container: _) = await launchApp(tester, startup: startup);
      await tester.pump();
      await check(AppRoutes.start);
      gate.complete();
      await tester.pumpAndSettle();
      for (final route in firstRunRoutes.skip(1)) {
        router.go(route);
        await tester.pumpAndSettle();
        await check(route);
      }
      expect(
        failures,
        isEmpty,
        reason: const JsonEncoder.withIndent('  ').convert(failures),
      );
    });
  }
}

/// What is wrong with the status-bar icons at the top of the screen, or
/// null: dark icons on light, light icons on dark (the style the platform
/// gets is the [AnnotatedRegion] under the top centre, as [RenderView] picks
/// it).
String? _statusBarProblem(WidgetTester tester, ThemeMode theme) {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer;
  final style = layer?.find<SystemUiOverlayStyle>(
    Offset(view.paintBounds.center.dx, 1),
  );
  final wanted = theme == ThemeMode.light ? Brightness.dark : Brightness.light;
  if (style == null) return 'no SystemUiOverlayStyle at the top';
  if (style.statusBarIconBrightness != wanted) {
    return 'status-bar icons ${style.statusBarIconBrightness?.name}, '
        'want ${wanted.name}';
  }
  return null;
}
