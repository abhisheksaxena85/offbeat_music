// WI-018: artwork (`kit.js` `sleeve`, `face`): radius by size, circle for
// artists, placeholder, thumbnails decoded at display size and cached.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../controls/harness.dart';
import 'support.dart';

void main() {
  BorderRadius radiusOf(WidgetTester tester) =>
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius
          as BorderRadius;

  testWidgets('a sleeve is 6 px round up to 64 px and 10 px above', (
    tester,
  ) async {
    for (final (size, radius) in const [
      (40.0, 6.0),
      (64.0, 6.0),
      (65.0, 10.0),
      (96.0, 10.0),
      (300.0, 10.0),
    ]) {
      await pumpControl(
        tester,
        Center(child: OffbeatArtwork(image: null, size: size)),
        theme: OffbeatTheme.dark,
      );
      expect(radiusOf(tester), BorderRadius.circular(radius), reason: '$size');
      expect(
        tester.getSize(find.byType(OffbeatArtwork)),
        Size.square(size),
        reason: '$size',
      );
    }
  });

  testWidgets('an artist is a circle', (tester) async {
    await pumpControl(
      tester,
      const Center(child: OffbeatArtwork.artist(image: null, size: 72)),
      theme: OffbeatTheme.dark,
    );
    expect(radiusOf(tester), BorderRadius.circular(36));
  });

  for (final MapEntry(key: name, value: theme) in themes.entries) {
    testWidgets('placeholder without an image ($name): surface-3, text-3', (
      tester,
    ) async {
      await pumpControl(
        tester,
        const Column(
          children: [
            OffbeatArtwork(image: null, size: 48),
            OffbeatArtwork.artist(image: null, size: 48),
          ],
        ),
        theme: theme,
      );
      final c = theme.extension<OffbeatColors>()!;
      final icons = tester.widgetList<OffbeatIcon>(find.byType(OffbeatIcon));
      expect(icons.map((i) => i.icon), [OffbeatIcons.disc3, OffbeatIcons.user]);
      expect(icons.every((i) => i.color == c.text3), isTrue);
      expect(icons.first.size, 48 * OffbeatArtwork.placeholderIconShare);
      expect(
        tester
            .widgetList<ColoredBox>(
              find.descendant(
                of: find.byType(OffbeatArtwork),
                matching: find.byType(ColoredBox),
              ),
            )
            .map((b) => b.color),
        everyElement(c.surface3),
      );
    });
  }

  testWidgets('shows the placeholder while loading and when loading fails', (
    tester,
  ) async {
    for (final image in const <ImageProvider>[PendingImage(), BrokenImage()]) {
      await pumpControl(
        tester,
        Center(child: OffbeatArtwork(image: image, size: 56)),
        theme: OffbeatTheme.dark,
      );
      await tester.pump();
      expect(find.byIcon(OffbeatIcons.disc3), findsOneWidget, reason: '$image');
    }
  });

  testWidgets('decodes a thumbnail at the size shown, and drops the '
      'placeholder once loaded', (tester) async {
    const image = TestImage(Color(0xFF0F4C5C), pixels: 512);
    await pumpControl(
      tester,
      const Center(child: OffbeatArtwork(image: image, size: 48)),
      theme: OffbeatTheme.dark,
    );
    await tester.pump();
    final shown = tester.widget<Image>(find.byType(Image)).image;
    expect(shown, isA<ResizeImage>());
    final resize = shown as ResizeImage;
    expect(resize.imageProvider, image);
    expect(resize.width, (48 * tester.view.devicePixelRatio).round());
    expect(resize.height, isNull);
    expect(find.byIcon(OffbeatIcons.disc3), findsNothing);
  });

  testWidgets('rows showing the same album share one cached thumbnail', (
    tester,
  ) async {
    final cache = PaintingBinding.instance.imageCache..clear();
    const image = TestImage(Color(0xFFE4572E), pixels: 512);
    await pumpControl(
      tester,
      const Column(
        children: [
          OffbeatArtwork(image: image, size: 48),
          OffbeatArtwork(image: image, size: 48),
          OffbeatArtwork(image: image, size: 48),
        ],
      ),
      theme: OffbeatTheme.dark,
    );
    await tester.pump();
    expect(cache.currentSize, 1);
    final key = await OffbeatArtwork.thumbnailOf(
      image,
      size: 48,
      devicePixelRatio: tester.view.devicePixelRatio,
    ).obtainKey(ImageConfiguration.empty);
    expect(cache.containsKey(key), isTrue);
  });

  testWidgets('decorative unless labelled', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpControl(
      tester,
      const Column(
        children: [
          OffbeatArtwork(image: null, size: 48),
          OffbeatArtwork(
            image: null,
            size: 96,
            semanticLabel: 'Album cover: Low Tide Radio',
          ),
        ],
      ),
      theme: OffbeatTheme.dark,
    );
    expect(
      tester.getSemantics(find.byType(OffbeatArtwork).last),
      isSemantics(label: 'Album cover: Low Tide Radio', isImage: true),
    );
    expect(
      find.bySemanticsLabel(RegExp('.')),
      findsOneWidget,
      reason: 'only the labelled artwork is announced',
    );
    handle.dispose();
  });

  test('thumbnailOf never upscales past the source', () {
    final p = OffbeatArtwork.thumbnailOf(
      const TestImage(Color(0xFF000000)),
      size: 40,
      devicePixelRatio: 2,
    );
    expect(p, isA<ResizeImage>());
    expect((p as ResizeImage).allowUpscaling, isFalse);
    expect(p.width, 80);
  });
}
