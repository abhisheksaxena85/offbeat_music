// WI-018: the component gallery shows every control (WI-017) and music
// component (WI-018). Each section, in both themes, lays out without
// overflow at 360 × 640 and 430 × 932 and text scale 1 and 2; every target
// is at least 48 × 48 with a label and a role; sections, theme and taps
// work; the debug route opens it from a location with a query.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/debug/gallery_page.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../../app/startup/fake_startup.dart';

import 'controls/harness.dart';

/// The components each section must show.
const Map<GallerySection, List<Type>> _shows = {
  GallerySection.buttons: [OffbeatPillButton, OffbeatIconButton, OffbeatChip],
  GallerySection.settings: [
    OffbeatTopBar,
    OffbeatModeSwitch,
    OffbeatSegmentedControl<ThemeMode>,
    OffbeatSwitchRow,
    OffbeatNavRow,
    OffbeatGroup,
    OffbeatCaption,
  ],
  GallerySection.fields: [
    OffbeatTextField,
    OffbeatSectionHeader,
    OffbeatChipRow,
    OffbeatLinkButton,
    OffbeatNavRow,
  ],
  GallerySection.rows: [OffbeatArtwork, OffbeatTrackRow, OffbeatEqBars],
  GallerySection.collections: [OffbeatTile, OffbeatCard, OffbeatShelf],
  GallerySection.playback: [
    OffbeatSeekBar,
    OffbeatDisc,
    OffbeatEqBars,
    OffbeatSwitchRow,
  ],
  GallerySection.surfaces: [
    OffbeatGlow,
    OffbeatSheet,
    OffbeatEmptyState,
    OffbeatGhostSleeves,
    OffbeatFade,
    OffbeatFrostedSurface,
  ],
};

Future<void> _pumpGallery(
  WidgetTester tester, {
  GallerySection section = GallerySection.buttons,
  Brightness brightness = Brightness.dark,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await pumpControl(
    tester,
    GalleryPage(initialSection: section, initialBrightness: brightness),
    // The gallery sets its own theme; the host's does not matter.
    theme: ThemeData(),
    size: size,
    textScale: textScale,
  );
  // The disc and bars run forever: pump a fixed time, not to settle.
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final section in GallerySection.values) {
    for (final brightness in Brightness.values) {
      for (final size in screenSizes) {
        for (final scale in textScales) {
          final name =
              '${section.name} ${brightness.name} '
              '${size.width.toInt()}×${size.height.toInt()} text ×$scale';
          testWidgets('no overflow, 48 px targets: $name', (tester) async {
            await _pumpGallery(
              tester,
              section: section,
              brightness: brightness,
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            for (final type in _shows[section]!) {
              expect(find.byType(type), findsWidgets, reason: '$type');
            }
            final hits = find.byType(OffbeatPressable);
            expect(hits, findsWidgets);
            for (final e in hits.evaluate()) {
              final box = e.renderObject! as RenderBox;
              expect(box.size.width, greaterThanOrEqualTo(48), reason: '$e');
              expect(box.size.height, greaterThanOrEqualTo(48), reason: '$e');
            }
          });
        }
      }
    }

    testWidgets('every target in ${section.name} has a label and a role', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpGallery(tester, section: section, size: const Size(430, 932));
      for (final e in find.byType(OffbeatPressable).evaluate()) {
        final data = tester
            .getSemantics(find.byWidget(e.widget))
            .getSemanticsData();
        expect(data.label, isNotEmpty, reason: '$e');
        expect(
          data.flagsCollection.isButton || data.flagsCollection.isLink,
          isTrue,
          reason: '$e',
        );
      }
      handle.dispose();
    });
  }

  testWidgets('the chips switch sections and the segment switches theme', (
    tester,
  ) async {
    await _pumpGallery(tester);
    expect(find.byType(OffbeatTrackRow), findsNothing);
    final chip = find.byKey(const ValueKey('gallery-section-rows'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(OffbeatTrackRow), findsWidgets);

    Color background() =>
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor!;
    expect(background(), OffbeatColors.dark.bg);
    await tester.tap(find.text('Light'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(background(), OffbeatColors.light.bg);
    // The accent follows the theme: tone 40 of the sample palette.
    final current = tester.widget<Text>(find.text('Salt in the Wiring').first);
    expect(current.style!.color, galleryAccent.accentLight);
  });

  testWidgets('rows: tapping a row makes it the current track', (tester) async {
    await _pumpGallery(tester, section: GallerySection.rows);
    Color? titleColour(String t) =>
        tester.widget<Text>(find.text(t).first).style!.color;
    expect(titleColour('Low Tide Radio'), OffbeatColors.dark.text1);
    await tester.tap(find.text('Low Tide Radio').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(titleColour('Low Tide Radio'), galleryAccent.accentDark);
  });

  testWidgets('playback: the "Playing" switch stops the discs and bars; the '
      'seek bar moves on release', (tester) async {
    await _pumpGallery(tester, section: GallerySection.playback);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.ensureVisible(find.text('Playing'));
    await tester.tap(find.text('Playing'));
    // Settles only if the endless spin and bars have stopped.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.ensureVisible(find.byType(OffbeatSeekBar));
    await tester.pump();
    expect(find.text('1:24'), findsOneWidget);
    await tester.tap(find.byType(OffbeatSeekBar));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1:24'), findsNothing);
    expect(find.textContaining('(end)'), findsOneWidget);
  });

  group('GalleryPage.fromUri', () {
    test('reads the section and theme from the query', () {
      final page = GalleryPage.fromUri(
        Uri.parse('/debug/gallery?section=surfaces&theme=light'),
      );
      expect(page.initialSection, GallerySection.surfaces);
      expect(page.initialBrightness, Brightness.light);
    });

    test('falls back to Buttons, dark', () {
      final page = GalleryPage.fromUri(
        Uri.parse('/debug/gallery?section=nope&theme=sepia'),
      );
      expect(page.initialSection, GallerySection.buttons);
      expect(page.initialBrightness, Brightness.dark);
    });
  });

  testWidgets('the debug route opens the gallery (tests run in debug mode)', (
    tester,
  ) async {
    // Started on fakes (WI-026): OffbeatApp starts the app.
    final app = FakeStartup();
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.dispose();
    });
    final GoRouter router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OffbeatApp(),
      ),
    );
    await tester.pumpAndSettle();
    router.go('${GalleryPage.location}?section=collections&theme=light');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final page = tester.widget<GalleryPage>(find.byType(GalleryPage));
    expect(page.initialSection, GallerySection.collections);
    expect(page.initialBrightness, Brightness.light);
    expect(find.byType(OffbeatTile), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
