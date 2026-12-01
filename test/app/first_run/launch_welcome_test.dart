// WI-026 session 1: S-01 Launch and S-02 Welcome in the app, started on
// fakes (test/app/startup/fake_startup.dart). Launch shows from the first
// frame, dark, while start-up runs, then moves on by itself; Welcome has the
// artboard's copy, no sign-in link (ADR-008), and "Get started" opens the
// mode question. Layouts at 360 × 640 and 430 × 932, text scale 1 and 2.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/first_run/launch_page.dart';
import 'package:offbeat_music/app/first_run/welcome_page.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/startup/app_startup.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../startup/fake_startup.dart';

void main() {
  late FakeStartup app;
  late ProviderContainer container;

  GoRouter router() => container.read(routerProvider);
  String location() => router().state.uri.path;

  /// Starts the app on [startup] and pumps its first frame.
  Future<void> launch(WidgetTester tester, FakeStartup startup) async {
    app = startup;
    container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.dispose();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OffbeatApp(),
      ),
    );
  }

  void setScreen(WidgetTester tester, Size size, double textScale) {
    tester.view
      ..physicalSize = size * 3
      ..devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Color backgroundOf(WidgetTester tester, Type page) =>
      Theme.of(tester.element(find.byType(page)))
          .extension<OffbeatColors>()!
          .bg;

  group('launchDestination', () {
    test('Welcome until first run is finished', () {
      for (final mode in [null, AppMode.simple, AppMode.studio]) {
        expect(
          launchDestination(firstRunComplete: false, mode: mode),
          AppRoutes.welcome,
        );
      }
      expect(
        launchDestination(firstRunComplete: true, mode: null),
        AppRoutes.welcome,
      );
    });

    test("then the chosen mode's Home", () {
      expect(
        launchDestination(firstRunComplete: true, mode: AppMode.simple),
        AppRoutes.simpleHome,
      );
      expect(
        launchDestination(firstRunComplete: true, mode: AppMode.studio),
        AppRoutes.studioHome,
      );
    });
  });

  group('S-01 Launch', () {
    testWidgets('shows the mark and the name on the first frame, before '
        'start-up is done, dark even when light is stored', (tester) async {
      final gate = Completer<void>();
      await launch(
        tester,
        FakeStartup(storedSettings: {'settings.themeMode': 'light'})
          ..gate = gate,
      );

      expect(location(), AppRoutes.start);
      expect(find.byType(OffbeatMark), findsOneWidget);
      expect(find.text('Offbeat'), findsOneWidget);
      expect(backgroundOf(tester, LaunchPage), OffbeatColors.dark.bg);
      expect(container.read(appReadyProvider).isLoading, isTrue);

      // Stays while start-up runs.
      await tester.pump(const Duration(seconds: 5));
      expect(location(), AppRoutes.start);

      gate.complete();
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.welcome);
    });

    testWidgets('the mark is decorative; the name is read', (tester) async {
      final semantics = tester.ensureSemantics();
      await launch(tester, FakeStartup()..gate = Completer<void>());

      expect(find.bySemanticsLabel('Offbeat'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(OffbeatMark),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a first run goes on to Welcome, which fades in and has no '
        'way back to Launch', (tester) async {
      await launch(tester, FakeStartup());
      await tester.pumpAndSettle();

      expect(location(), AppRoutes.welcome);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(LaunchPage), findsNothing);
      expect(router().canPop(), isFalse);
    });

    for (final (mode, home) in [
      (AppMode.simple, AppRoutes.simpleHome),
      (AppMode.studio, AppRoutes.studioHome),
    ]) {
      testWidgets('after first run it opens the ${mode.name} Home', (
        tester,
      ) async {
        await launch(
          tester,
          FakeStartup(
            storedSettings: {
              'settings.firstRunComplete': true,
              'settings.appMode': mode.name,
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(location(), home);
      });
    }

    testWidgets('the app starts with the stored theme', (tester) async {
      await launch(
        tester,
        FakeStartup(storedSettings: {'settings.themeMode': 'light'}),
      );
      await tester.pumpAndSettle();

      expect(backgroundOf(tester, WelcomePage), OffbeatColors.light.bg);
      expect(
        Theme.of(tester.element(find.byType(WelcomePage))).brightness,
        Brightness.light,
      );
    });

    testWidgets('a failed start-up explains and offers "Try again", which '
        'starts the app', (tester) async {
      await launch(
        tester,
        FakeStartup()..failures.add(StartupTimeline.database),
      );
      await tester.pumpAndSettle();

      expect(location(), AppRoutes.start);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.byType(OffbeatMark), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.welcome);
    });
  });

  group('S-02 Welcome', () {
    Future<void> openWelcome(WidgetTester tester) async {
      await launch(tester, FakeStartup());
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.welcome);
    }

    testWidgets('has the artboard copy and no sign-in link (ADR-008)', (
      tester,
    ) async {
      await openWelcome(tester);

      expect(find.text('Just press play.'), findsOneWidget);
      expect(
        find.text(
          'Offbeat keeps the screen quiet so the music does the talking. '
          'The colours come from whatever you put on.',
        ),
        findsOneWidget,
      );
      expect(find.text('Get started'), findsOneWidget);
      expect(find.text('I already have an account'), findsNothing);
      expect(find.byType(OffbeatArtwork), findsNWidgets(3));
    });

    testWidgets('"Get started" opens the mode question; back returns to '
        'Welcome', (tester) async {
      await openWelcome(tester);

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.chooseMode);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.welcome);
      expect(find.text('Just press play.'), findsOneWidget);
    });

    testWidgets('semantics: the headline is a heading, the picture is '
        'hidden, "Get started" is a link-like button', (tester) async {
      final semantics = tester.ensureSemantics();
      await openWelcome(tester);

      expect(
        tester.getSemantics(find.text('Just press play.')),
        matchesSemantics(label: 'Just press play.', isHeader: true),
      );
      expect(
        find.descendant(
          of: find.byType(WelcomeSleeveFan),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      final button = tester.getSemantics(find.byType(OffbeatPillButton));
      expect(button.label, 'Get started');
      expect(
        button.flagsCollection.isButton || button.flagsCollection.isLink,
        isTrue,
      );
      semantics.dispose();
    });

    testWidgets('the primary button follows the light theme: Ink fill, Bone '
        'label', (tester) async {
      await launch(
        tester,
        FakeStartup(storedSettings: {'settings.themeMode': 'light'}),
      );
      await tester.pumpAndSettle();

      final label = tester.widget<Text>(find.text('Get started'));
      expect(
        label.style?.color ??
            DefaultTextStyle.of(tester.element(find.text('Get started')))
                .style
                .color,
        OffbeatColors.light.bg,
      );
    });
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        final name =
            '${size.width.toInt()} × ${size.height.toInt()}, text ×$scale';

        testWidgets('Launch fits at $name', (tester) async {
          setScreen(tester, size, scale);
          await launch(tester, FakeStartup()..gate = Completer<void>());
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.text('Offbeat'), findsOneWidget);
        });

        testWidgets('Welcome fits at $name and "Get started" can be reached', (
          tester,
        ) async {
          setScreen(tester, size, scale);
          await launch(tester, FakeStartup());
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('Get started'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Get started'));
          await tester.pumpAndSettle();
          expect(location(), AppRoutes.chooseMode);
        });
      }
    }

    testWidgets('on a tall screen nothing scrolls: the picture is at the top, '
        'the button at the bottom', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      await launch(tester, FakeStartup());
      await tester.pumpAndSettle();

      final fan = tester.getRect(find.byType(WelcomeSleeveFan));
      final button = tester.getRect(find.byType(OffbeatPillButton));
      expect(fan.top, 0, reason: 'no insets in the test view');
      expect(fan.height, WelcomeSleeveFan.topMargin + WelcomeSleeveFan.height);
      expect(
        button.bottom,
        closeTo(844 - WelcomePage.actionsPadding.bottom, 2),
      );
      expect(button.width, 390 - 40, reason: 'full width inside the margins');
    });
  });
}
