// AC4: dark and light themes switch at run time through the theme provider;
// default is dark. Also the ColorScheme mapping and the font licence.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/design/theme/font_licences.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/theme/theme_mode.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

void main() {
  group('theme mode provider', () {
    test('defaults to dark', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(themeModeControllerProvider), ThemeMode.dark);
    });

    test('set() changes the mode', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(themeModeControllerProvider.notifier);
      for (final mode in [ThemeMode.light, ThemeMode.system, ThemeMode.dark]) {
        notifier.set(mode);
        expect(container.read(themeModeControllerProvider), mode);
      }
    });
  });

  group('the app', () {
    late ProviderContainer container;

    Future<void> pumpApp(WidgetTester tester) async {
      container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const OffbeatApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    ThemeData themeOf(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(Scaffold)));

    Future<void> setMode(WidgetTester tester, ThemeMode mode) async {
      container.read(themeModeControllerProvider.notifier).set(mode);
      await tester.pumpAndSettle();
    }

    testWidgets('starts dark, even when the system is light', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester);

      final theme = themeOf(tester);
      expect(theme.brightness, Brightness.dark);
      expect(theme.extension<OffbeatColors>(), same(OffbeatColors.dark));
      expect(theme.scaffoldBackgroundColor, OffbeatColors.dark.bg);
    });

    testWidgets('switches to light and back at run time', (tester) async {
      await pumpApp(tester);

      await setMode(tester, ThemeMode.light);
      expect(themeOf(tester).brightness, Brightness.light);
      expect(
        themeOf(tester).extension<OffbeatColors>(),
        same(OffbeatColors.light),
      );

      await setMode(tester, ThemeMode.dark);
      expect(themeOf(tester).brightness, Brightness.dark);
      expect(
        themeOf(tester).extension<OffbeatColors>(),
        same(OffbeatColors.dark),
      );
    });

    testWidgets('system follows the platform brightness', (tester) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester);
      await setMode(tester, ThemeMode.system);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(themeOf(tester).brightness, Brightness.light);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(themeOf(tester).brightness, Brightness.dark);
    });

    testWidgets('registers the font licence once', (tester) async {
      await pumpApp(tester);
      registerFontLicences();

      final entries = await tester.runAsync(
        () => LicenseRegistry.licenses.toList(),
      );
      final ours = entries!
          .where((e) => e.packages.contains(bricolageLicencePackage))
          .toList();
      expect(ours, hasLength(1));
      final text = ours.single.paragraphs.map((p) => p.text).join('\n');
      expect(text, contains('The Bricolage Grotesque Project Authors'));
      expect(text, contains('SIL Open Font License, Version 1.1'));
    });
  });

  group('ColorScheme and ThemeData', () {
    for (final (name, theme, c) in [
      ('dark', OffbeatTheme.dark, OffbeatColors.dark),
      ('light', OffbeatTheme.light, OffbeatColors.light),
    ]) {
      test('$name maps the tokens', () {
        final s = theme.colorScheme;
        expect(s.primary, c.brass);
        expect(s.secondary, c.accentFill);
        expect(s.onSecondary, c.onAccent);
        expect(s.error, c.danger);
        expect(s.onError, c.bg);
        expect(s.surface, c.bg);
        expect(s.onSurface, c.text1);
        expect(s.onSurfaceVariant, c.text2);
        expect(s.surfaceContainerLow, c.surface1);
        expect(s.surfaceContainerHigh, c.surface2);
        expect(s.surfaceContainerHighest, c.surface3);
        expect(s.outline, c.line);
        expect(s.scrim, c.scrim);
        expect(s.inverseSurface, c.text1);
        expect(s.onInverseSurface, c.bg);
        expect(s.surfaceTint.a, 0);
        expect(theme.scaffoldBackgroundColor, c.bg);
        expect(theme.dividerColor, c.line);
        expect(theme.extension<OffbeatColors>(), same(c));
        // Slots outside the eight roles still use the bundled family.
        expect(
          theme.textTheme.headlineSmall!.fontFamily,
          OffbeatType.fontFamily,
        );
      });
    }

    test('onPrimary: on-accent ink in dark, Bone on Brass deep in light', () {
      expect(
        OffbeatTheme.dark.colorScheme.onPrimary,
        OffbeatColors.dark.onAccent,
      );
      expect(OffbeatTheme.light.colorScheme.onPrimary, OffbeatColors.light.bg);
    });
  });
}
