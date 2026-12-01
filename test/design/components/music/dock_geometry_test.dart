// WI-032: where the floating docks sit (`OffbeatDockGeometry`), read by the
// shells and by the screens that keep their last row clear of the docks.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';

void main() {
  group('OffbeatDockGeometry', () {
    test('kit.js values: 22 px from the bottom, Simple bar 64 px', () {
      expect(OffbeatDockGeometry.bottomMargin, 22);
      expect(OffbeatDockGeometry.simpleBarHeight, 64);
    });

    Future<double> bottomWith(WidgetTester tester, double navBar) async {
      late double bottom;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(viewPadding: EdgeInsets.only(bottom: navBar)),
          child: Builder(
            builder: (context) {
              bottom = OffbeatDockGeometry.bottomOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return bottom;
    }

    testWidgets('bottomOf: the margin above a gesture bar shorter than it', (
      tester,
    ) async {
      expect(await bottomWith(tester, 0), 22);
      expect(await bottomWith(tester, 16), 22);
    });

    testWidgets('bottomOf: the navigation bar when it is taller', (
      tester,
    ) async {
      expect(await bottomWith(tester, 48), 48);
    });
  });
}
