// WI-018: sheet scaffold (`kit.js` `K.sheet`), frosted surface, empty and
// error block (S-72), glow (`K.phone` glow) and fade (`K.fade`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/elevation.dart';

import '../controls/harness.dart';
import 'support.dart';

Widget _sheet({int rows = 3, double? maxHeight}) => Align(
  alignment: Alignment.bottomCenter,
  child: ConstrainedBox(
    constraints: BoxConstraints(maxHeight: maxHeight ?? double.infinity),
    child: OffbeatSheet.slivers(
      semanticLabel: 'Track options',
      header: const Padding(
        padding: EdgeInsets.all(12),
        child: Text('Harbour Lights, Off'),
      ),
      slivers: [
        SliverList.list(
          children: [
            for (var i = 0; i < rows; i++)
              OffbeatListRow(title: 'Option $i', onTap: () {}),
          ],
        ),
      ],
    ),
  ),
);

void main() {
  group('OffbeatSheet', () {
    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('surface-2, 28 px top corners, 36 × 4 surface-3 handle 10 '
          'from the top ($name); shadow only in light', (tester) async {
        await pumpControl(tester, _sheet(), theme: theme);
        final c = theme.extension<OffbeatColors>()!;
        final deco =
            tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: find.byType(OffbeatSheet),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as ShapeDecoration;
        expect(deco.color, c.surface2);
        expect(
          (deco.shape as RoundedRectangleBorder).borderRadius,
          const BorderRadius.vertical(top: Radius.circular(28)),
        );
        expect(
          deco.shadows ?? const [],
          name == 'light' ? OffbeatElevation.lightFloatingShadow : isEmpty,
        );
        final handle = find.byWidgetPredicate(
          (w) => w is SizedBox && w.width == 36 && w.height == 4,
        );
        expect(handle, findsOneWidget);
        expect(
          tester.getTopLeft(handle).dy -
              tester.getTopLeft(find.byType(OffbeatSheet)).dy,
          10,
        );
        expect(tester.getCenter(handle).dx, 195);
        // The header follows the handle, 8 under it.
        expect(
          tester.getTopLeft(find.text('Harbour Lights, Off')).dy -
              tester.getBottomLeft(handle).dy,
          8 + 12,
        );
      });
    }

    testWidgets('as tall as its content; the bottom padding is the system '
        'inset, at least 16', (tester) async {
      await pumpControl(tester, _sheet(rows: 2), theme: OffbeatTheme.dark);
      final small = tester.getSize(find.byType(OffbeatSheet)).height;
      expect(small, lessThan(300));
      final lastRow = tester.getBottomLeft(find.byType(OffbeatListRow).last);
      expect(
        tester.getBottomLeft(find.byType(OffbeatSheet)).dy - lastRow.dy,
        OffbeatSheet.minBottomPadding,
      );
    });

    testWidgets('the header is frosted (78 % surface-2 over a blur) and '
        'stays pinned while the content scrolls under it', (tester) async {
      await pumpControl(
        tester,
        _sheet(rows: 20, maxHeight: 400),
        theme: OffbeatTheme.dark,
      );
      final frost = find.descendant(
        of: find.byType(OffbeatFrostedSurface),
        matching: find.byType(BackdropFilter),
      );
      expect(frost, findsOneWidget);
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byType(OffbeatFrostedSurface),
                matching: find.byType(ColoredBox),
              ),
            )
            .color,
        OffbeatColors.dark.surface2.withValues(alpha: 0.78),
      );
      final headerTop = tester.getTopLeft(find.text('Harbour Lights, Off')).dy;
      final firstRow = tester.getTopLeft(find.text('Option 0')).dy;
      await tester.drag(find.text('Option 5'), const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Harbour Lights, Off')).dy, headerTop);
      expect(
        tester.getTopLeft(find.text('Option 2')).dy,
        lessThan(firstRow),
        reason: 'the rows moved up under the header',
      );
    });

    testWidgets('solid when transparency is reduced (high contrast)', (
      tester,
    ) async {
      await pumpControl(
        tester,
        MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: _sheet(),
        ),
        theme: OffbeatTheme.dark,
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byType(OffbeatFrostedSurface),
                matching: find.byType(ColoredBox),
              ),
            )
            .color,
        OffbeatColors.dark.surface2,
      );
    });

    testWidgets('names its route for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(tester, _sheet(), theme: OffbeatTheme.dark);
      final data = tester
          .getSemantics(find.byType(OffbeatSheet))
          .getSemanticsData();
      expect(data.label, 'Track options');
      expect(data.flagsCollection.scopesRoute, isTrue);
      expect(data.flagsCollection.namesRoute, isTrue);
      handle.dispose();
    });
  });

  group('OffbeatEmptyState', () {
    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('S-72 ($name): ghost sleeves, heading in display-m, body in '
          'body-l 400 text-2, full-width actions 10 apart', (tester) async {
        var finds = 0;
        await pumpControl(
          tester,
          SingleChildScrollView(
            child: OffbeatEmptyState(
              title: 'Nothing here yet',
              body: 'Songs you save, or copy onto this phone, show up here.',
              actions: [
                OffbeatPillButton(
                  label: 'Find something to play',
                  variant: OffbeatPillVariant.primary,
                  onPressed: () => finds++,
                ),
                OffbeatPillButton(
                  label: 'Scan this phone',
                  icon: OffbeatIcons.folderOpen,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          theme: theme,
        );
        final c = theme.extension<OffbeatColors>()!;
        final art = find.byType(OffbeatGhostSleeves);
        expect(tester.getSize(art), const Size(220, 120));
        expect(tester.getTopLeft(art), const Offset(20, 56));
        final heading = find.text('Nothing here yet');
        expect(tester.widget<Text>(heading).style!.fontSize, 26);
        expect(tester.widget<Text>(heading).style!.color, c.text1);
        // 12 gap + 12 margin under the art.
        expect(tester.getTopLeft(heading).dy, 56 + 120 + 24);
        final body = tester.widget<Text>(
          find.text('Songs you save, or copy onto this phone, show up here.'),
        );
        expect(body.style!.fontSize, 16);
        expect(body.style!.fontWeight, FontWeight.w400);
        expect(body.style!.color, c.text2);
        final pills = find.byType(OffbeatPillButton);
        expect(tester.getSize(pills.first).width, 390 - 40);
        expect(
          tester.getTopLeft(pills.last).dy -
              tester.getBottomLeft(pills.first).dy,
          10,
        );
        await tester.tap(find.text('Find something to play'));
        expect(finds, 1);
        // The dashed outlines are text-1 at 24 % on bg.
        final paints = tester.widgetList<CustomPaint>(
          find.descendant(of: art, matching: find.byType(CustomPaint)),
        );
        expect(paints, hasLength(3));
      });
    }

    testWidgets('error: an icon, an announced heading and a retry action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var retries = 0;
      await pumpControl(
        tester,
        OffbeatEmptyState.error(
          title: 'Something went wrong',
          body: 'Offbeat couldn’t load this.',
          actions: [
            OffbeatPillButton(label: 'Try again', onPressed: () => retries++),
          ],
        ),
        theme: OffbeatTheme.dark,
      );
      expect(find.byType(OffbeatGhostSleeves), findsNothing);
      expect(find.byIcon(OffbeatIcons.info), findsOneWidget);
      final data = tester
          .getSemantics(find.text('Something went wrong'))
          .getSemanticsData();
      expect(data.flagsCollection.isHeader, isTrue);
      expect(data.flagsCollection.isLiveRegion, isTrue);
      await tester.tap(find.text('Try again'));
      expect(retries, 1);
      handle.dispose();
    });
  });

  group('OffbeatGlow', () {
    test('the wash is at most 60 % opaque', () {
      expect(OffbeatGlow.washOf(const Color(0xFF0E2A30)).a, closeTo(0.6, 1e-9));
      // The light theme's glow (55 %) is already under the limit.
      expect(
        OffbeatGlow.washOf(OffbeatColors.light.glow).a,
        OffbeatColors.light.glow.a,
      );
    });

    for (final dark in [true, false]) {
      testWidgets('paints bg and the theme glow (${dark ? 'dark' : 'light'})', (
        tester,
      ) async {
        final theme = accentTheme(dark: dark);
        await pumpControl(
          tester,
          const SizedBox(height: 300, child: OffbeatGlow()),
          theme: theme,
        );
        final c = theme.extension<OffbeatColors>()!;
        final paints = tester.widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(OffbeatGlow),
            matching: find.byType(CustomPaint),
          ),
        );
        expect(painterField<Color>(paints, 'bg'), c.bg);
        final wash = painterField<Color>(paints, 'wash');
        expect(wash, OffbeatGlow.washOf(c.glow));
        expect(wash.a, lessThanOrEqualTo(0.6));
        if (dark) {
          // The playing album's glow (WI-016 palette), not Brass's.
          expect(wash.withValues(alpha: 1), lowTide.glow);
        }
      });
    }
  });

  group('OffbeatFade', () {
    testWidgets('bg over the bottom 22 %, fading up; ignores touches', (
      tester,
    ) async {
      var taps = 0;
      await pumpControl(
        tester,
        Stack(
          children: [
            Positioned.fill(child: GestureDetector(onTap: () => taps++)),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: OffbeatFade(height: OffbeatFade.studioHeight),
            ),
          ],
        ),
        theme: OffbeatTheme.light,
      );
      final fade = find.byType(OffbeatFade);
      expect(tester.getSize(fade), const Size(390, 210));
      final gradient =
          (tester
                          .widget<DecoratedBox>(
                            find.descendant(
                              of: fade,
                              matching: find.byType(DecoratedBox),
                            ),
                          )
                          .decoration
                      as BoxDecoration)
                  .gradient!
              as LinearGradient;
      final bg = OffbeatColors.light.bg;
      expect(gradient.colors, [bg, bg, bg.withValues(alpha: 0)]);
      expect(gradient.stops, [0, 0.22, 1]);
      expect(gradient.begin, Alignment.bottomCenter);
      await tester.tapAt(tester.getCenter(fade));
      expect(taps, 1);
      expect(OffbeatFade.simpleHeight, 150);
    });
  });
}
