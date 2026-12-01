// WI-026 session 2: S-06 Choose your mode in the app, started on fakes.
// AC2: nothing is pre-selected; each whole card is one button with the
// mode's name as label and its sentence as hint. One tap stores the mode
// and opens Music access; back goes Music access → question → Welcome; the
// previews are the real Home layout of each mode, hidden from semantics and
// touch. WI-054: on first run (no music yet) the previews show each Home
// filled with the design's sample content and the mode's dock, and read
// nothing (no provider, so no library, player or clock).
import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/first_run/choose_mode_page.dart';
import 'package:offbeat_music/app/first_run/welcome_page.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/shells/simple/simple_dock.dart';
import 'package:offbeat_music/app/shells/studio/studio_dock.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/home/presentation/simple/simple_home_page.dart';
import 'package:offbeat_music/features/home/presentation/studio/studio_home_page.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../design/components/controls/harness.dart';
import '../startup/fake_startup.dart';
import 'support.dart';

const simpleSentence =
    'Play, search and your library. Nothing else in the way.';
const studioSentence =
    'All of Simple, plus an equalizer, stats and more tools.';

/// Scrolls [finder] into view, then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

void main() {
  late FakeStartup app;
  late ProviderContainer container;

  GoRouter router() => container.read(routerProvider);
  String location() => router().state.uri.path;

  /// Starts the app on fakes and goes Welcome → "Get started" → S-06.
  Future<void> openQuestion(
    WidgetTester tester, {
    Map<String, Object> stored = const {},
    DateTime? homeStart,
  }) async {
    app = FakeStartup(storedSettings: stored)..homeStart = homeStart;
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
    await tester.pumpAndSettle();
    expect(location(), AppRoutes.welcome);
    await scrollAndTap(tester, find.text('Get started'));
    await tester.pumpAndSettle();
    expect(location(), AppRoutes.chooseMode);
  }

  Finder card(AppMode mode) =>
      find.byWidgetPredicate((w) => w is ModeAnswerCard && w.mode == mode);

  void setScreen(WidgetTester tester, Size size, double textScale) {
    tester.view
      ..physicalSize = size * 3
      ..devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets('has the artboard copy and two answers, Simple on the left', (
    tester,
  ) async {
    await openQuestion(tester);

    expect(find.text('Simple or Studio?'), findsOneWidget);
    expect(
      find.text('Choose a mode to start. You can switch any time in Settings.'),
      findsOneWidget,
    );
    expect(find.text(simpleSentence), findsOneWidget);
    expect(find.text(studioSentence), findsOneWidget);
    final simple = tester.getRect(card(AppMode.simple));
    final studio = tester.getRect(card(AppMode.studio));
    expect(simple.left, lessThan(studio.left));
    expect(simple.width, studio.width, reason: 'same size');
    expect(simple.height, studio.height, reason: 'same size');
    expect(simple.top, studio.top);
  });

  group('AC2 semantics', () {
    testWidgets('each whole card is one button: the mode is the label, the '
        'sentence the hint; nothing is selected', (tester) async {
      final handle = tester.ensureSemantics();
      await openQuestion(tester);

      for (final (mode, name, sentence) in [
        (AppMode.simple, 'Simple', simpleSentence),
        (AppMode.studio, 'Studio', studioSentence),
      ]) {
        final node = tester.getSemantics(card(mode));
        expect(node.label, name);
        expect(node.hint, sentence);
        final flags = node.getSemanticsData().flagsCollection;
        expect(flags.isButton, isTrue);
        expect(flags.isSelected, Tristate.none, reason: 'no selected state');
        expect(flags.isToggled, Tristate.none);
        expect(flags.isChecked, CheckedState.none);
        var children = 0;
        node.visitChildren((_) {
          children++;
          return true;
        });
        expect(children, 0, reason: 'picture, pill and sentence are one node');
      }
      // The sentences and pill labels are not read twice.
      expect(find.bySemanticsLabel(simpleSentence), findsNothing);
      handle.dispose();
    });

    testWidgets('a mode stored by an unfinished first run is not '
        'pre-selected either', (tester) async {
      final handle = tester.ensureSemantics();
      await openQuestion(tester, stored: {'settings.appMode': 'studio'});

      for (final mode in AppMode.values) {
        final node = tester.getSemantics(card(mode));
        expect(
          node.getSemanticsData().flagsCollection.isSelected,
          Tristate.none,
        );
      }
      final simple = tester.widget<Container>(
        find
            .descendant(
              of: card(AppMode.simple),
              matching: find.byType(Container),
            )
            .first,
      );
      final studio = tester.widget<Container>(
        find
            .descendant(
              of: card(AppMode.studio),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(simple.decoration, studio.decoration, reason: 'same look');
      handle.dispose();
    });

    testWidgets('the previews are hidden from semantics and touch', (
      tester,
    ) async {
      await openQuestion(tester);

      for (final mode in AppMode.values) {
        final preview = find.descendant(
          of: card(mode),
          matching: find.byType(ModeHomePreview),
        );
        expect(preview, findsOneWidget);
        expect(
          find.descendant(of: preview, matching: find.byType(ExcludeSemantics)),
          findsWidgets,
        );
        expect(
          find.descendant(of: preview, matching: find.byType(IgnorePointer)),
          findsWidgets,
        );
      }
    });
  });

  group('answering', () {
    for (final (mode, name) in [
      (AppMode.simple, 'Simple'),
      (AppMode.studio, 'Studio'),
    ]) {
      testWidgets('tapping $name stores it and opens Music access', (
        tester,
      ) async {
        await openQuestion(tester);
        expect(container.read(appModeSettingProvider), isNull);

        await scrollAndTap(tester, answerLabel(name));
        await tester.pumpAndSettle();

        expect(container.read(appModeSettingProvider), mode);
        expect(
          container.read(settingsRepositoryProvider).appMode,
          mode,
          reason: 'stored, not only in memory',
        );
        expect(container.read(firstRunCompleteSettingProvider), isFalse);
        expect(location(), AppRoutes.musicAccess);
      });
    }

    testWidgets('the picture and the sentence answer too (the whole card)', (
      tester,
    ) async {
      await openQuestion(tester);
      await scrollAndTap(
        tester,
        find.descendant(
          of: card(AppMode.studio),
          matching: find.byType(ModeHomePreview),
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(appModeSettingProvider), AppMode.studio);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text(simpleSentence));
      await tester.pumpAndSettle();
      expect(container.read(appModeSettingProvider), AppMode.simple);
      expect(location(), AppRoutes.musicAccess);
    });

    testWidgets('back: Music access → question → Welcome', (tester) async {
      final handle = tester.ensureSemantics();
      await openQuestion(tester);
      await scrollAndTap(tester, answerLabel('Simple'));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.chooseMode);

      final back = find.descendant(
        of: find.byType(OffbeatTopBar),
        matching: find.byType(OffbeatIconButton),
      );
      expect(tester.getSemantics(back).label, 'Back');
      await scrollAndTap(tester, back);
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.welcome);
      expect(find.byType(WelcomePage), findsOneWidget);
      handle.dispose();
    });

    testWidgets('closing the app before first run is finished asks again', (
      tester,
    ) async {
      // An answer was stored, but the app was closed before Music access
      // finished: the next launch starts at Welcome and asks again.
      await openQuestion(
        tester,
        stored: {
          'settings.appMode': 'simple',
          'settings.firstRunComplete': false,
        },
      );
      expect(find.byType(ChooseModePage), findsOneWidget);
    });
  });

  testWidgets('on first run (no music yet) the previews show each Home '
      'filled with the design\'s samples and the mode\'s dock (WI-054)', (
    tester,
  ) async {
    // A morning: the previews keep the artboard's evening greeting.
    await openQuestion(tester, homeStart: DateTime(2026, 12, 1, 9));
    expect(await app.database.select(app.database.tracks).get(), isEmpty);

    for (final (mode, layout, dock, sections) in [
      (
        AppMode.simple,
        SimpleHomeView,
        SimpleDock,
        [
          'Recently added',
          'Recently played',
          'Long drive',
          'Late shift',
          'Marine Drive, 2 a.m.',
        ],
      ),
      (
        AppMode.studio,
        StudioHomeView,
        StudioDock,
        ['For you', 'Daily mixes', 'New for you', 'Second Summer'],
      ),
    ]) {
      Finder inPreview(Finder finder) => find.descendant(
        of: find.descendant(
          of: card(mode),
          matching: find.byType(ModeHomePreview),
        ),
        matching: finder,
      );
      expect(inPreview(find.byType(layout)), findsOneWidget);
      expect(inPreview(find.byType(dock)), findsOneWidget);
      expect(inPreview(find.text('Good evening')), findsOneWidget);
      for (final title in [
        'Low Tide Radio',
        'Liked songs',
        'Monday, gently',
        'Night Bus to Nowhere',
        ...sections,
      ]) {
        expect(inPreview(find.text(title)), findsWidgets, reason: title);
      }
      expect(inPreview(find.text('Nothing here yet')), findsNothing);
    }
    final preview = tester.getSize(
      find.descendant(
        of: card(AppMode.simple),
        matching: find.byType(ModeHomePreview),
      ),
    );
    expect(
      preview.height / preview.width,
      closeTo(844 / 390, 0.01),
      reason: 'a phone in miniature',
    );
  });

  testWidgets('the previews read no provider: they build without a '
      'ProviderScope, so no library, player or clock (WI-054)', (tester) async {
    for (final mode in AppMode.values) {
      for (final theme in [OffbeatTheme.dark, OffbeatTheme.light]) {
        await pumpControl(
          tester,
          SizedBox(width: 153, child: ModeHomePreview(mode: mode)),
          theme: theme,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Good evening'), findsOneWidget);
      }
    }
  });

  testWidgets('light theme: the pills are Ink with a Bone label', (
    tester,
  ) async {
    await openQuestion(tester, stored: {'settings.themeMode': 'light'});

    final label = tester.widget<Text>(answerLabel('Studio'));
    expect(label.style?.color, OffbeatColors.light.bg);
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets('fits at ${size.width.toInt()} × ${size.height.toInt()}, '
            'text ×$scale, and both answers can be reached', (tester) async {
          setScreen(tester, size, scale);
          await openQuestion(tester);

          expect(tester.takeException(), isNull);
          await scrollAndTap(tester, find.text(studioSentence));
          await tester.pumpAndSettle();
          expect(location(), AppRoutes.musicAccess);
        });
      }
    }

    testWidgets('on the artboard phone the previews are 153 px wide', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      await openQuestion(tester);

      final preview = tester.getSize(
        find.descendant(
          of: card(AppMode.simple),
          matching: find.byType(ModeHomePreview),
        ),
      );
      expect(preview.width, closeTo(153, 0.5));
      expect(preview.height, closeTo(331, 1));
    });
  });
}
