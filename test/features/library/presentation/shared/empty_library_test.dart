// WI-033 session 3: the empty Library (S-72 `A-S72-EmptyLibrary`,
// `B-S72-EmptyLibrary`) in the app, on fakes with an empty database and the
// fake music source (`library_app.dart`). AC1, empty states per platform
// (Android; iOS N/A, ADR-009): without access "Allow access", after a
// refusal "Open settings" and a re-check when the app comes back, with
// access "Scan this phone"; the Library fills as the scan writes. Layout at
// 360 × 640 and 430 × 932 with text × 1 and × 2. WI-052: access taken away
// from a Library with songs shows a banner over them, and access given back
// reads only what changed.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/source/fake_music_source.dart';
import '../library_app.dart';

void main() {
  late LibraryApp s;

  List<String> pills(WidgetTester tester) => [
    for (final p in tester.widgetList<OffbeatPillButton>(
      find.byType(OffbeatPillButton),
    ))
      p.label,
  ];

  Future<void> resume(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await LibraryApp.settle(tester);
  }

  for (final mode in AppMode.values) {
    group(mode.name, () {
      testWidgets('no access: "Allow access"; refused: "Open settings"; '
          'allowed there: scanned on return, the Library fills', (
        tester,
      ) async {
        setScreen(tester, const Size(390, 844), 1);
        s = await LibraryApp.launchEmpty(
          tester,
          mode,
          access: MusicAccess.denied,
        );
        expect(find.byType(OffbeatGhostSleeves), findsOneWidget);
        expect(find.text('Nothing here yet'), findsOneWidget);
        expect(pills(tester), ['Allow access']);
        expect(find.text('Find something to play'), findsNothing);
        // The heading and chips stay, as drawn.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text && w.data == 'Library' && w.style?.fontSize != null,
          ),
          findsWidgets,
        );
        expect(find.widgetWithText(OffbeatChip, 'Playlists'), findsOneWidget);

        s.app.source.answerOnRequest = MusicAccess.denied;
        await tester.tap(find.text('Allow access'));
        await s.settleData();
        expect(s.app.source.requestCount, 1);
        expect(find.text('No access to your music'), findsOneWidget);
        expect(pills(tester), ['Open settings']);

        await tester.tap(find.text('Open settings'));
        await s.settleData();
        expect(s.app.source.openSettingsCount, 1);

        s.app.source
          ..access = MusicAccess.granted
          ..put(sourceTrack(1))
          ..put(sourceTrack(2));
        await resume(tester);
        await s.settleData();
        expect(find.text('Nothing here yet'), findsNothing);
        expect(find.text('No access to your music'), findsNothing);
        await s.showChip('Songs');
        expect(find.byType(OffbeatTrackRow), findsNWidgets(2));
      });

      testWidgets('access but nothing found: "Scan this phone" scans and '
          'the Library fills', (tester) async {
        setScreen(tester, const Size(390, 844), 1);
        s = await LibraryApp.launchEmpty(
          tester,
          mode,
          access: MusicAccess.granted,
        );
        expect(find.text('Nothing here yet'), findsOneWidget);
        expect(
          find.text('Songs you save, or copy onto this phone, show up here.'),
          findsOneWidget,
        );
        expect(pills(tester), ['Scan this phone']);

        s.app.source.put(sourceTrack(5));
        await tester.tap(find.text('Scan this phone'));
        await s.settleData();
        expect(find.text('Nothing here yet'), findsNothing);
        await s.showChip('Albums');
        expect(find.byType(OffbeatListRow), findsOneWidget);
      });
    });
  }

  for (final mode in AppMode.values) {
    testWidgets('${mode.name}: access taken away with songs stored: the '
        'banner, the songs stay; allowed again: the banner goes (WI-052)', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launchEmpty(
        tester,
        mode,
        access: MusicAccess.granted,
      );
      s.app.source.put(sourceTrack(5));
      await tester.tap(find.text('Scan this phone'));
      await s.settleData();
      expect(find.byType(OffbeatNoticeBar), findsNothing);

      s.app.source.access = MusicAccess.revoked;
      await resume(tester);
      await s.settleData();
      expect(find.byType(OffbeatNoticeBar), findsOneWidget);
      expect(
        find.textContaining("Offbeat can't read your music any more"),
        findsOneWidget,
      );
      await s.showChip('Songs');
      expect(find.byType(OffbeatTrackRow), findsOneWidget);

      final scans = s.app.source.baselines.length;
      s.app.source.answerOnRequest = MusicAccess.granted;
      await tester.tap(find.text('Allow access'));
      await s.settleData();
      expect(find.byType(OffbeatNoticeBar), findsNothing);
      expect(s.app.source.baselines.length, scans + 1);
      expect(s.app.source.baselines.last.isEmpty, isFalse);
    });
  }

  group('layout', () {
    for (final mode in AppMode.values) {
      for (final size in const [Size(360, 640), Size(430, 932)]) {
        for (final scale in const [1.0, 2.0]) {
          final at =
              '${mode.name}, ${size.width.toInt()} × ${size.height.toInt()}, '
              'text × $scale';
          testWidgets('$at: S-72 lays out without overflow', (tester) async {
            setScreen(tester, size, scale);
            s = await LibraryApp.launchEmpty(
              tester,
              mode,
              access: MusicAccess.denied,
            );
            await s.scrollTo(find.text('Allow access'));
            expect(tester.takeException(), isNull, reason: 'no access');
            s.app.source.answerOnRequest = MusicAccess.denied;
            await tester.tap(find.text('Allow access'));
            await s.settleData();
            await s.scrollTo(find.text('Open settings'));
            expect(tester.takeException(), isNull, reason: 'refused');
          });
        }
      }
    }
  });
}
