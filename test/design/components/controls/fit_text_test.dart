// WI-031 AC3 (BUG-001 regression): a one-line title is never cut by a
// sliver. "Rain on the window" is 132.5 px in card type, half a pixel too
// wide for a 132 px Studio card; it now narrows a hair along the font's
// width axis and shows in full. Text that is really too long still
// ellipsises. Measured with the bundled Bricolage Grotesque.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/fit_text.dart';
import 'package:offbeat_music/design/components/music/card.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

import 'harness.dart';

final TextStyle cardTitle = OffbeatType.body.copyWith(
  fontWeight: FontWeight.w600,
);

double widthOf(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.maxIntrinsicWidth;
  painter.dispose();
  return width;
}

double? widthAxisOf(TextStyle style) => style.fontVariations
    ?.where((v) => v.axis == OffbeatFitText.widthAxis)
    .firstOrNull
    ?.value;

/// The paragraph that draws [text].
RenderParagraph paragraphOf(WidgetTester tester, String text) =>
    tester.renderObjectList<RenderParagraph>(find.text(text)).single;

void main() {
  setUpAll(() async {
    await (FontLoader(OffbeatType.fontFamily)..addFont(
          rootBundle.load('assets/fonts/BricolageGrotesque-Variable.ttf'),
        ))
        .load();
  });

  test('the BUG-001 case: half a pixel too wide at the full width', () {
    expect(widthOf('Rain on the window', cardTitle), greaterThan(132));
    expect(widthOf('Rain on the window', cardTitle), lessThan(133));
  });

  test('narrows just enough, at most 3 %, to fit', () {
    final style = OffbeatFitText.fittedStyle(
      'Rain on the window',
      cardTitle,
      132,
    );

    expect(widthOf('Rain on the window', style), lessThanOrEqualTo(132));
    final axis = widthAxisOf(style)!;
    expect(axis, lessThan(100));
    expect(axis, greaterThanOrEqualTo(97));
    // Only the width axis changes.
    expect(style.copyWith(fontVariations: cardTitle.fontVariations), cardTitle);
  });

  test('text that fits keeps its style; text far too long keeps it too', () {
    expect(
      identical(
        OffbeatFitText.fittedStyle('Monday, gently', cardTitle, 132),
        cardTitle,
      ),
      isTrue,
    );
    expect(
      identical(
        OffbeatFitText.fittedStyle('Night Bus to Nowhere', cardTitle, 132),
        cardTitle,
      ),
      isTrue,
    );
  });

  test('a style without a width axis is never narrowed', () {
    final plain = cardTitle.copyWith(fontVariations: const []);

    expect(
      identical(
        OffbeatFitText.fittedStyle('Rain on the window', plain, 100),
        plain,
      ),
      isTrue,
    );
  });

  testWidgets('a 132 px card shows "Rain on the window" in full', (
    tester,
  ) async {
    for (final theme in [OffbeatTheme.dark, OffbeatTheme.light]) {
      await tester.pumpWidget(
        host(
          Center(
            child: OffbeatCard(
              title: 'Rain on the window',
              subtitle: 'Made for you',
              size: 132,
              onTap: () {},
            ),
          ),
          theme: theme,
        ),
      );

      final title = paragraphOf(tester, 'Rain on the window');
      expect(title.didExceedMaxLines, isFalse, reason: 'cut to "windo…"');
      expect(title.size.width, lessThanOrEqualTo(132));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a long title still ellipsises, at the full width', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Center(
          child: OffbeatCard(
            title: 'Night Bus to Nowhere',
            size: 132,
            onTap: () {},
          ),
        ),
        theme: OffbeatTheme.dark,
      ),
    );

    final title = paragraphOf(tester, 'Night Bus to Nowhere');
    expect(title.didExceedMaxLines, isTrue);
    expect(widthAxisOf(title.text.style!), 100);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits with the text scale it is shown at', (tester) async {
    // At 1.1× the title is 145.75 px: half a pixel too wide for 145.
    await tester.pumpWidget(
      host(
        Center(
          child: SizedBox(
            width: 145,
            child: OffbeatFitText('Rain on the window', style: cardTitle),
          ),
        ),
        theme: OffbeatTheme.dark,
        textScale: 1.1,
      ),
    );
    final title = paragraphOf(tester, 'Rain on the window');
    expect(title.didExceedMaxLines, isFalse);
    expect(widthAxisOf(title.text.style!), lessThan(100));
  });
}
