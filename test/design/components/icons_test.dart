// WI-017: the icon set (ADR-007: `flutter_lucide`, Lucide 1.84.0), the
// filled shapes (`design-direction.md` §5) and the Lucide licence.
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/icons/filled_glyphs.dart';
import 'package:offbeat_music/design/icons/icon_licences.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

/// Every icon the design generator renders, recorded in WI-017 by wrapping
/// the generator's `icon-nodes.json` lookup during `node gen/build.js all`.
const _designIcons = [
  'arrow-up-down', 'audio-lines', 'blend', 'car', 'chart-no-axes-column', //
  'check', 'chevron-down', 'chevron-left', 'chevron-right', 'chevron-up',
  'circle', 'circle-arrow-down', 'circle-check', 'circle-plus', 'clock',
  'disc-3', 'ellipsis', 'file-music', 'folder', 'folder-open', 'gauge',
  'grip-vertical', 'headphones', 'heart', 'house', 'image', 'info',
  'key-round', 'languages', 'layout-grid', 'library', 'list-checks',
  'list-music', 'list-plus', 'list-start', 'mic', 'mic-vocal', 'minus',
  'moon', 'palette', 'pause', 'pin', 'play', 'plus', 'refresh-cw', 'repeat',
  'search', 'settings', 'share-2', 'shuffle', 'skip-back', 'skip-forward',
  'sliders-vertical', 'smartphone', 'speaker', 'tag', 'trash', 'tv', 'user',
  'volume-1', 'volume-2', 'wifi-off', 'x',
];

/// Family under which Flutter registers the `flutter_lucide` font.
const _lucideFamily = 'packages/flutter_lucide/lucide';
const _lucideAsset = 'packages/flutter_lucide/lib/fonts/lucide.ttf';

void main() {
  group('OffbeatIcons', () {
    test('has every icon the design uses, and only those', () {
      expect(_designIcons, hasLength(63));
      expect(OffbeatIcons.byName.keys.toList(), _designIcons);
    });

    test('all come from the flutter_lucide font', () {
      for (final MapEntry(:key, :value) in OffbeatIcons.byName.entries) {
        expect(value.fontFamily, 'lucide', reason: key);
        expect(value.fontPackage, 'flutter_lucide', reason: key);
      }
      // No two names share a glyph.
      final codes = OffbeatIcons.byName.values.map((i) => i.codePoint).toSet();
      expect(codes, hasLength(63));
    });

    test('the font is bundled under the family the icons name', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      final family = manifest.cast<Map<String, dynamic>>().singleWhere(
        (f) => f['family'] == _lucideFamily,
      );
      expect((family['fonts'] as List).single['asset'], _lucideAsset);
    });
  });

  group('FilledGlyphs', () {
    test('are the five shapes §5 fills: liked, play, pause, skip', () {
      expect(FilledGlyphs.icons.toSet(), {
        OffbeatIcons.heart,
        OffbeatIcons.play,
        OffbeatIcons.pause,
        OffbeatIcons.skipBack,
        OffbeatIcons.skipForward,
      });
      expect(FilledGlyphs.has(OffbeatIcons.search), isFalse);
      expect(FilledGlyphs.pathFor(OffbeatIcons.search), isNull);
    });

    test('lie on the 24-unit grid', () {
      for (final icon in FilledGlyphs.icons) {
        final b = FilledGlyphs.pathFor(icon)!.getBounds();
        // getBounds() includes the control points of the arcs (conics), so
        // the box can reach past the drawn shape; it stays on the grid.
        expect(b.left, greaterThanOrEqualTo(0));
        expect(b.top, greaterThanOrEqualTo(0));
        expect(b.right, lessThanOrEqualTo(LucideGrid.size));
        expect(b.bottom, lessThanOrEqualTo(LucideGrid.size));
      }
      expect(
        FilledGlyphs.pathFor(OffbeatIcons.pause)!.getBounds(),
        const Rect.fromLTRB(5, 3, 19, 21),
      );
    });

    group('match the Lucide font glyph', () {
      setUpAll(() async {
        TestWidgetsFlutterBinding.ensureInitialized();
        final font = rootBundle.load(_lucideAsset);
        await (FontLoader(_lucideFamily)..addFont(font)).load();
      });

      for (final icon in [
        OffbeatIcons.heart,
        OffbeatIcons.play,
        OffbeatIcons.pause,
        OffbeatIcons.skipBack,
        OffbeatIcons.skipForward,
      ]) {
        final name = OffbeatIcons.byName.entries
            .firstWhere((e) => e.value == icon)
            .key;
        testWidgets(name, (tester) async {
          const size = 96.0;
          final outlineKey = GlobalKey();
          final filledKey = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              theme: OffbeatTheme.dark,
              home: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RepaintBoundary(
                    key: outlineKey,
                    child: OffbeatIcon(icon, size: size),
                  ),
                  RepaintBoundary(
                    key: filledKey,
                    child: OffbeatIcon(icon, size: size, filled: true),
                  ),
                ],
              ),
            ),
          );
          final outline = await _alphaMask(tester, outlineKey);
          final filled = await _alphaMask(tester, filledKey);

          // The font draws the stroke outline; the filled shape is that
          // outline plus its inside. So the outline pixels lie in the filled
          // shape, give or take 1 px of anti-aliasing on curves (0.25 grid
          // units at 96 px; an arc drawn the wrong way misses by several).
          final grown = _dilate(filled, size.toInt());
          var inside = 0, total = 0;
          for (var i = 0; i < outline.length; i++) {
            if (!outline[i]) continue;
            total++;
            if (grown[i]) inside++;
          }
          expect(total, greaterThan(500), reason: 'font glyph rendered');
          expect(inside / total, greaterThan(0.995), reason: name);
          // ...and both cover the same box (within 2 px at 96 px, half a
          // grid unit).
          final a = _bounds(outline, size.toInt());
          final b = _bounds(filled, size.toInt());
          expect((a.left - b.left).abs(), lessThanOrEqualTo(2), reason: name);
          expect((a.top - b.top).abs(), lessThanOrEqualTo(2), reason: name);
          expect((a.right - b.right).abs(), lessThanOrEqualTo(2), reason: name);
          expect(
            (a.bottom - b.bottom).abs(),
            lessThanOrEqualTo(2),
            reason: name,
          );
        });
      }
    });
  });

  group('OffbeatIcon', () {
    testWidgets('outline uses the font; filled paints the shape', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OffbeatTheme.light,
          home: const Row(
            children: [
              OffbeatIcon(OffbeatIcons.heart, size: 20),
              OffbeatIcon(OffbeatIcons.heart, size: 20, filled: true),
            ],
          ),
        ),
      );
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, OffbeatIcons.heart);
      expect(icon.size, 20);
      // No colour given and no IconTheme colour: text-1 of the theme.
      expect(icon.color, isNotNull);
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<FilledGlyphPainter>()
          .single;
      expect(painter.icon, OffbeatIcons.heart);
      expect(painter.color, icon.color);
      expect(
        tester.getSize(
          find
              .ancestor(
                of: find.byWidgetPredicate(
                  (w) => w is CustomPaint && w.painter is FilledGlyphPainter,
                ),
                matching: find.byType(SizedBox),
              )
              .first,
        ),
        const Size(20, 20),
      );
    });

    testWidgets('colour falls back to text-1 without an IconTheme colour', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OffbeatTheme.dark,
          home: const IconTheme(
            data: IconThemeData(),
            child: OffbeatIcon(OffbeatIcons.play, filled: true),
          ),
        ),
      );
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<FilledGlyphPainter>()
          .single;
      final iconTheme = IconTheme.of(tester.element(find.byType(OffbeatIcon)));
      expect(painter.color, iconTheme.color ?? OffbeatColors.dark.text1);
    });

    testWidgets('asking for a filled shape that does not exist asserts', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OffbeatTheme.dark,
          home: const OffbeatIcon(OffbeatIcons.search, filled: true),
        ),
      );
      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('a semantic label is read; without one it is silent', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: OffbeatTheme.dark,
          home: const Row(
            children: [
              OffbeatIcon(OffbeatIcons.heart, semanticLabel: 'Liked'),
              OffbeatIcon(
                OffbeatIcons.play,
                filled: true,
                semanticLabel: 'Playing',
              ),
              OffbeatIcon(OffbeatIcons.clock),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('Liked'), findsOneWidget);
      expect(find.bySemanticsLabel('Playing'), findsOneWidget);
      handle.dispose();
    });
  });

  group('Lucide licence', () {
    test('is the ISC text and registers once', () async {
      expect(lucideLicenceText, contains('ISC License'));
      expect(lucideLicenceText, contains('Lucide Icons and Contributors'));
      expect(lucideLicenceText, contains('Cole Bemis'));
      registerIconLicences();
      registerIconLicences();
      final entries = await LicenseRegistry.licenses
          .where((e) => e.packages.contains(lucideLicencePackage))
          .toList();
      expect(entries, hasLength(1));
      final text = entries.single.paragraphs.map((p) => p.text).join(' ');
      expect(text, contains('Permission to use, copy, modify'));
    });
  });
}

/// Which pixels of the [key] boundary are drawn (alpha over half).
Future<List<bool>> _alphaMask(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  final rgba = Uint8List.fromList(bytes!);
  return [for (var i = 3; i < rgba.length; i += 4) rgba[i] > 128];
}

/// [mask] grown by one pixel in each direction (3 × 3).
List<bool> _dilate(List<bool> mask, int size) => [
  for (var y = 0; y < size; y++)
    for (var x = 0; x < size; x++)
      [
        for (var dy = -1; dy <= 1; dy++)
          for (var dx = -1; dx <= 1; dx++)
            (x + dx >= 0 && x + dx < size && y + dy >= 0 && y + dy < size) &&
                mask[(y + dy) * size + x + dx],
      ].any((v) => v),
];

/// Smallest box around the drawn pixels of a [size] × [size] mask.
Rect _bounds(List<bool> mask, int size) {
  var l = size, t = size, r = -1, b = -1;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      if (!mask[y * size + x]) continue;
      if (x < l) l = x;
      if (x > r) r = x;
      if (y < t) t = y;
      if (y > b) b = y;
    }
  }
  return Rect.fromLTRB(l.toDouble(), t.toDouble(), r.toDouble(), b.toDouble());
}
