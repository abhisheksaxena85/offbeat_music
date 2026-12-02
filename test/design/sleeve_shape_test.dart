// WI-039: the Appearance settings in the themes — "True black background"
// (dark bg #000000, other surfaces unchanged, design-direction.md §2.1) and
// "Sleeve corners" (`OffbeatSleeveShape`: 0, 1 or 2 times the §4 sleeve
// radii), read by `OffbeatArtwork`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/artwork.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/theme/sleeve_shape.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

void main() {
  OffbeatColors colorsOf(ThemeData theme) => theme.extension<OffbeatColors>()!;

  test('the defaults are the plain themes, with soft sleeves', () {
    expect(OffbeatTheme.darkWith(), same(OffbeatTheme.dark));
    expect(OffbeatTheme.lightWith(), same(OffbeatTheme.light));
    expect(OffbeatTheme.dark.extension<OffbeatSleeveShape>()?.scale, 1);
  });

  test('true black: bg #000000 and the scheme surface; nothing else moves', () {
    final black = OffbeatTheme.darkWith(trueBlack: true);
    final c = colorsOf(black);
    expect(c.bg, const Color(0xFF000000));
    expect(black.scaffoldBackgroundColor, const Color(0xFF000000));
    expect(black.colorScheme.surface, const Color(0xFF000000));
    const dark = OffbeatColors.dark;
    expect(
      (c.surface1, c.surface2, c.surface3, c.text1, c.text2, c.line),
      (
        dark.surface1,
        dark.surface2,
        dark.surface3,
        dark.text1,
        dark.text2,
        dark.line,
      ),
    );
  });

  test('sleeve corners scale the §4 radii; lerp for cross-fades', () {
    for (final scale in [0.0, 2.0]) {
      expect(
        OffbeatTheme.darkWith(sleeveScale: scale)
            .extension<OffbeatSleeveShape>()
            ?.scale,
        scale,
      );
      expect(
        OffbeatTheme.lightWith(sleeveScale: scale)
            .extension<OffbeatSleeveShape>()
            ?.scale,
        scale,
      );
    }
    expect(
      const OffbeatSleeveShape(scale: 0)
          .lerp(const OffbeatSleeveShape(scale: 2), 0.25)
          .scale,
      0.5,
    );
  });

  for (final (scale, small, large) in [
    (0.0, 0.0, 0.0),
    (1.0, 6.0, 10.0),
    (2.0, 12.0, 20.0),
  ]) {
    testWidgets('a sleeve at scale $scale: $small px at 48, $large px at 200; '
        'an artist stays a circle', (tester) async {
      Future<double> radiusOf(double size, OffbeatArtworkShape shape) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: OffbeatTheme.darkWith(sleeveScale: scale),
            home: Center(
              child: OffbeatArtwork(image: null, size: size, shape: shape),
            ),
          ),
        );
        final clip = tester.widget<ClipRRect>(find.byType(ClipRRect).first);
        return (clip.borderRadius as BorderRadius).topLeft.x;
      }

      expect(await radiusOf(48, OffbeatArtworkShape.sleeve), small);
      expect(await radiusOf(200, OffbeatArtworkShape.sleeve), large);
      expect(await radiusOf(48, OffbeatArtworkShape.circle), 24);
    });
  }
}
