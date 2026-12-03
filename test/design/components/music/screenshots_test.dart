// WI-018 comparison screenshots, rendered with the bundled fonts
// (Bricolage Grotesque, Lucide) and the Low Tide accent of the artboards:
//
// - `Main-components-{dark,light}`: the Foundations artboard's "Buttons"
//   and "Row and seek bar" blocks at the artboard's column width (410.67 px
//   of content, the rows reaching 20 px beyond it on both sides);
// - `gallery-<section>-{dark,light}`: each gallery section, full length, at
//   390 px.
//
// Shadows are drawn with their blur, as on a phone (`debugDisableShadows`
// off while rendering; WI-052 re-rendered the PNGs this way, as WI-028's
// screenshot tests do).
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/design/components/music/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/debug/gallery_page.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

import '../controls/harness.dart';
import 'support.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-018';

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
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

void _save(String name, List<int> png) {
  if (!_write) return;
  Directory(_outDir).createSync(recursive: true);
  File('$_outDir/$name.png').writeAsBytesSync(png);
}

/// The Foundations artboard's "Buttons" and "Row and seek bar" blocks
/// (`gen/s_core.js`), with the same sample copy.
class _FoundationsComponents extends StatelessWidget {
  const _FoundationsComponents();

  @override
  Widget build(BuildContext context) {
    final c = ControlColors.of(context);
    Widget sub(String text, double top) => Padding(
      padding: EdgeInsets.fromLTRB(20, top, 20, 12),
      child: Text(
        text,
        style: OffbeatType.label.copyWith(color: c.tokens.text2),
      ),
    );
    void none() {}
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        sub('Buttons', 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              OffbeatPillButton(
                label: 'Play',
                icon: OffbeatIcons.play,
                iconFilled: true,
                variant: OffbeatPillVariant.primary,
                onPressed: none,
              ),
              const SizedBox(width: 12),
              OffbeatPillButton(
                label: 'Shuffle',
                icon: OffbeatIcons.shuffle,
                onPressed: none,
              ),
              const SizedBox(width: 12),
              OffbeatIconButton(
                icon: OffbeatIcons.heart,
                semanticLabel: 'Like',
                selected: true,
                selectedColor: c.accent,
                onPressed: none,
              ),
              const SizedBox(width: 12),
              OffbeatIconButton(
                icon: OffbeatIcons.ellipsis,
                semanticLabel: 'More',
                color: c.tokens.text2,
                onPressed: none,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        OffbeatChipRow(
          chips: [
            OffbeatChip(label: 'Playlists', selected: true, onPressed: none),
            OffbeatChip(label: 'Albums', selected: false, onPressed: none),
            OffbeatChip(label: 'Artists', selected: false, onPressed: none),
            OffbeatChip(label: 'Songs', selected: false, onPressed: none),
          ],
        ),
        sub('Row and seek bar', 12),
        OffbeatTrackRow(
          title: 'Salt in the Wiring',
          subtitle: 'Mira Solanke',
          artwork: const SampleSleeve('lowtide'),
          duration: const Duration(minutes: 3, seconds: 42),
          trailing: OffbeatTrackTrailing.both,
          current: true,
          onTap: none,
          onMore: none,
        ),
        OffbeatTrackRow(
          title: 'Harbour Lights, Off',
          subtitle: 'Mira Solanke',
          artwork: const SampleSleeve('lowtide'),
          duration: const Duration(minutes: 3, seconds: 18),
          trailing: OffbeatTrackTrailing.both,
          onTap: none,
          onMore: none,
        ),
        // The design leaves 12 between the rows and the bar's 20 px band;
        // the 48 px target reaches 14 above the band, so nothing is added.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: OffbeatSeekBar(
            position: const Duration(seconds: 84),
            duration: const Duration(minutes: 3, seconds: 42),
            onChangeEnd: (_) {},
          ),
        ),
      ],
    );
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  for (final dark in [true, false]) {
    final name = dark ? 'dark' : 'light';

    testWidgets('Main (Foundations) components, $name', (tester) async {
      // flutter_test draws shadows without their blur by default; restored
      // before the test ends (the framework checks it).
      debugDisableShadows = false;
      final key = GlobalKey();
      // 410.67 px of content + 20 px on each side.
      const width = 1232 / 3 + 40;
      tester.view.physicalSize =
          const Size(width, 900) * tester.view.devicePixelRatio;
      addTearDown(tester.view.resetPhysicalSize);
      final theme = accentTheme(dark: dark);
      await tester.pumpWidget(
        host(
          Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: theme.extension<OffbeatColors>()!.bg,
                child: const SizedBox(
                  width: width,
                  child: _FoundationsComponents(),
                ),
              ),
            ),
          ),
          theme: theme,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      final png = await _png(tester, key);
      debugDisableShadows = true;
      _save('Main-components-$name', png);
    });

    for (final section in GallerySection.values) {
      testWidgets('gallery ${section.name}, $name', (tester) async {
        debugDisableShadows = false;
        final key = GlobalKey();
        Future<void> pumpAt(double height) async {
          tester.view.physicalSize =
              Size(390, height) * tester.view.devicePixelRatio;
          await tester.pumpWidget(
            host(
              RepaintBoundary(
                key: key,
                child: GalleryPage(
                  initialSection: section,
                  initialBrightness: dark ? Brightness.dark : Brightness.light,
                ),
              ),
              theme: accentTheme(dark: dark),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
        }

        addTearDown(tester.view.resetPhysicalSize);
        await pumpAt(844);
        // Tall enough to show the whole section.
        final list = find
            .descendant(
              of: find.byKey(PageStorageKey(section)),
              matching: find.byType(Scrollable),
            )
            .first;
        final extent = tester
            .state<ScrollableState>(list)
            .position
            .maxScrollExtent;
        await pumpAt(844 + extent);
        expect(tester.takeException(), isNull);
        final png = await _png(tester, key);
        debugDisableShadows = true;
        _save('gallery-${section.name}-$name', png);
      });
    }
  }
}
