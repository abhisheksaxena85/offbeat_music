// WI-039 session 3: Studio's Appearance (S-61 `B-S61-Appearance`) on the
// app's fakes: the copy, and every control changing the look at once,
// without a restart (AC1): theme, accent source and the fixed colour (the
// app's accent palette), true black (the dark theme's bg), reduce motion
// (the app's MediaQuery), sleeve corners (the theme's sleeve shape and a
// drawn sleeve); all stored. Simple has no Appearance screen. Layouts at two
// phone sizes and two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/design/components/controls/segmented.dart';
import 'package:offbeat_music/design/components/music/artwork.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/theme/sleeve_shape.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/player/data/accent_providers.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/fixed_accent.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/appearance_page.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_page.dart';
import 'package:offbeat_music/features/settings/presentation/studio/studio_appearance_view.dart';

import 'settings_app.dart';

String get _appearance =>
    ShellScreens.appearance.locationUnder(AppRoutes.home(AppMode.studio));

Future<LibraryApp> _open(WidgetTester tester) async {
  final s = await openSettings(tester, AppMode.studio);
  await tester.tap(find.widgetWithText(OffbeatNavRow, 'Appearance'));
  await s.settleData();
  expect(s.location(), _appearance);
  expect(find.byType(AppearancePage), findsOneWidget);
  return s;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

BuildContext _page(WidgetTester tester) =>
    tester.element(find.byType(StudioAppearanceView));

Finder _switch(String label) => find.widgetWithText(OffbeatSwitchRow, label);
Finder _radio(String label) => find.widgetWithText(AppearanceRadioRow, label);

void main() {
  testWidgets("the artboard's copy, in order", (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _open(tester);
    for (final text in [
      'Appearance',
      'Theme',
      'System',
      'Dark',
      'Light',
      'Accent colour',
      'From the artwork',
      'The colour follows whatever is playing',
      'One fixed colour',
      'Display',
      'True black background',
      'Saves power on OLED screens',
      'Reduce motion',
      'Stops the turning sleeve and shape changes',
      'Sleeve corners',
      'Square',
      'Soft',
      'Round',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Theme'), lessThan(top('Accent colour')));
    expect(top('Accent colour'), lessThan(top('Display')));
    expect(top('Display'), lessThan(top('Sleeve corners')));
    // Defaults as drawn: artwork, true black off, reduce motion off, Soft.
    expect(
      tester.widget<AppearanceRadioRow>(_radio('From the artwork')).checked,
      isTrue,
    );
    expect(
      tester.widget<OffbeatSwitchRow>(_switch('True black background')).value,
      isFalse,
    );
    expect(
      tester
          .widget<OffbeatSegmentedControl<SleeveCorners>>(
            find.byType(OffbeatSegmentedControl<SleeveCorners>),
          )
          .selected,
      SleeveCorners.soft,
    );
    // No colour picker while the accent follows the artwork.
    expect(find.byType(AppearanceColourRow), findsNothing);
    expect(tester.getSize(_radio('One fixed colour')).height, 60);
  });

  testWidgets('theme applies at once and Settings shows it', (tester) async {
    final s = await _open(tester);
    await tester.tap(find.text('Light'));
    await s.settleData();
    expect(Theme.of(_page(tester)).brightness, Brightness.light);
    s.router.pop();
    await s.settleData();
    expect(
      tester
          .widget<OffbeatNavRow>(
            find.widgetWithText(OffbeatNavRow, 'Appearance'),
          )
          .value,
      'Light',
    );
  });

  testWidgets('One fixed colour: the accent is the chosen swatch at once; '
      'the Colour row picks another; From the artwork brings it back', (
    tester,
  ) async {
    final s = await _open(tester);
    Future<AccentPalette> palette() async {
      await s.settleData();
      return (await tester.runAsync(
        () => s.container.read(accentPaletteProvider.future),
      ))!;
    }

    await _tap(tester, _radio('One fixed colour'));
    await s.settleData();
    expect(s.container.read(accentSourceSettingProvider), AccentSource.fixed);
    expect(await palette(), FixedAccent.brass.palette);
    expect(find.byType(AppearanceColourRow), findsOneWidget);

    await _tap(tester, find.bySemanticsLabel('Mint'));
    await s.settleData();
    expect(s.container.read(fixedAccentSettingProvider), FixedAccent.mint);
    expect(await palette(), FixedAccent.mint.palette);
    expect(
      s.container.read(settingsRepositoryProvider).fixedAccent,
      FixedAccent.mint,
    );

    await _tap(tester, _radio('From the artwork'));
    await s.settleData();
    expect(await palette(), AccentPalette.fallback, reason: 'nothing plays');
    expect(find.byType(AppearanceColourRow), findsNothing);
    // The chosen colour is kept for next time.
    expect(s.container.read(fixedAccentSettingProvider), FixedAccent.mint);
  });

  testWidgets('True black turns the dark theme\'s background black at once; '
      'the light theme is unchanged', (tester) async {
    final s = await _open(tester);
    Color bg() => Theme.of(_page(tester)).extension<OffbeatColors>()!.bg;
    expect(bg(), OffbeatColors.dark.bg);

    await _tap(tester, _switch('True black background'));
    await s.settleData();
    expect(bg(), OffbeatTheme.trueBlackBg);
    expect(s.container.read(settingsRepositoryProvider).trueBlack, isTrue);

    await s.container
        .read(themeModeSettingProvider.notifier)
        .set(ThemeMode.light);
    await s.settleData();
    expect(bg(), OffbeatColors.light.bg);
  });

  testWidgets('Reduce motion turns the app\'s animations off at once', (
    tester,
  ) async {
    final s = await _open(tester);
    expect(MediaQuery.disableAnimationsOf(_page(tester)), isFalse);
    await _tap(tester, _switch('Reduce motion'));
    await s.settleData();
    expect(MediaQuery.disableAnimationsOf(_page(tester)), isTrue);
    expect(s.container.read(settingsRepositoryProvider).reduceMotion, isTrue);
    await _tap(tester, _switch('Reduce motion'));
    await s.settleData();
    expect(MediaQuery.disableAnimationsOf(_page(tester)), isFalse);
  });

  testWidgets('Sleeve corners: Square and Round change every sleeve at once', (
    tester,
  ) async {
    final s = await _open(tester);
    expect(OffbeatSleeveShape.scaleOf(_page(tester)), 1);

    await _tap(tester, find.text('Square'));
    await s.settleData();
    expect(OffbeatSleeveShape.scaleOf(_page(tester)), 0);
    await _tap(tester, find.text('Round'));
    await s.settleData();
    expect(OffbeatSleeveShape.scaleOf(_page(tester)), 2);
    expect(
      s.container.read(settingsRepositoryProvider).sleeveCorners,
      SleeveCorners.round,
    );

    // A sleeve elsewhere: the Library's album rows.
    s.router.go(
      ShellScreens.album.locationUnder(s.library, {'albumId': 'ms:101'}),
    );
    await s.settleData();
    final clip = tester.widget<ClipRRect>(
      find
          .descendant(
            of: find.byType(OffbeatArtwork).first,
            matching: find.byType(ClipRRect),
          )
          .first,
    );
    final size = tester
        .widget<OffbeatArtwork>(find.byType(OffbeatArtwork).first)
        .size;
    expect(
      (clip.borderRadius as BorderRadius).topLeft.x,
      OffbeatArtwork.borderRadiusFor(
            size,
            OffbeatArtworkShape.sleeve,
          ).topLeft.x *
          2,
    );
  });

  testWidgets('Back returns to Settings', (tester) async {
    final s = await _open(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await s.settleData();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets(
    'Simple has no Appearance: Studio\'s location opens Simple Settings',
    (tester) async {
      final s = await LibraryApp.launch(tester, AppMode.simple);
      s.router.go('/x/home/appearance');
      await s.settleData();
      expect(s.location(), settingsLocation(AppMode.simple));
      expect(find.byType(AppearancePage), findsNothing);
    },
  );

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at $size, text ×$scale, with the colour row', (
        tester,
      ) async {
        setScreen(tester, size, scale);
        final s = await _open(tester);
        await _tap(tester, _radio('One fixed colour'));
        await s.settleData();
        expect(tester.takeException(), isNull);
        final last = find.text('Round');
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(last.hitTestable(), findsOneWidget);
        expect(find.bySemanticsLabel('Coral'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
