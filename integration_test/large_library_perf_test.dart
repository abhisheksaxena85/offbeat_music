// WI-052 profiling: the app on a synthetic library of 10 000 fictional
// tracks (support/synthetic_library.dart), on the same fakes as the widget
// tests (`test/app/startup/fake_startup.dart`: in-memory database, fake
// playback engine), so it measures the screens and the database, not the
// phone's files. Run in profile mode on an Android emulator or phone:
//
//   flutter drive --profile --no-dds \
//     --driver=test_driver/perf_driver.dart \
//     --target=integration_test/large_library_perf_test.dart -d <device>
//
// Reports (performance.md):
// - `scan`: the first scan of the 10 000 tracks (Dart side: mapping,
//   collections, storage, search index) and an unchanged rescan;
// - `library_scroll_<mode>_<list>`: the Library's list scrolled through, as a
//   timeline (the driver writes
//   `build/library_scroll_<mode>_<list>.timeline_summary.json` with frame
//   build and raster percentiles), for the Songs and the Albums lists;
// - `search`: the median search time for a few queries on the device.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/startup/app_startup.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/data/source/scan_providers.dart';
import 'package:offbeat_music/features/search/domain/library_search.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../test/app/startup/fake_startup.dart';
import 'support/synthetic_library.dart';

Future<Duration> _time(Future<void> Function() work) async {
  final clock = Stopwatch()..start();
  await work();
  return clock.elapsed;
}

double _ms(Duration d) => d.inMicroseconds / 1000;

/// Pumps until [finder] shows or [timeout] passes (the scan and the
/// database run on real time on a device).
Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('Timed out waiting for $finder');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The scroll every list gets: steady scrolls at about 4 000 px/s (a brisk
/// swipe), down then part of the way back up, then two flings left to
/// settle.
Future<void> _scroll(
  WidgetTester tester,
  ScrollPosition position,
  Finder list,
) async {
  for (final distance in [16000.0, -8000.0, 12000.0]) {
    final target = (position.pixels + distance).clamp(
      0.0,
      position.maxScrollExtent,
    );
    await position.animateTo(
      target,
      duration: Duration(milliseconds: (distance.abs() / 4).round()),
      curve: Curves.linear,
    );
  }
  for (final dy in [-1200.0, 1200.0]) {
    await tester.fling(list, Offset(0, dy), 4000);
    await tester.pumpAndSettle();
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final report = <String, Object?>{};

  tearDownAll(() => binding.reportData = {...?binding.reportData, ...report});

  // The emulator's floor: the same scroll on a plain list of one-line
  // tiles (no app, no database, no artwork).
  testWidgets('control: a plain ListView of 10 000 tiles', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: ListView.builder(
            itemCount: syntheticLibrarySize,
            itemExtent: 64,
            itemBuilder: (context, i) => ListTile(
              title: Text('Track $i'),
              subtitle: const Text('Artist'),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final list = find.byType(Scrollable);
    final position = tester.state<ScrollableState>(list).position;
    await binding.watchPerformance(
      () => _scroll(tester, position, list),
      reportKey: 'frames_control_plain_list',
    );
  }, semanticsEnabled: false);

  for (final (mode, listName) in [
    for (final mode in AppMode.values)
      for (final list in ['songs', 'albums']) (mode, list),
  ]) {
    testWidgets('10 000 tracks: scan, Library $listName scroll, search '
        '(${mode.name})', (tester) async {
      // A database file opened on a background isolate, as the app's own
      // (AppDatabase.openDefault), so queries leave the UI isolate free.
      final folder = Directory.systemTemp.createTempSync('offbeat_perf');
      final app = FakeStartup(
        database: AppDatabase(
          NativeDatabase.createInBackground(File('${folder.path}/perf.sqlite')),
        ),
        access: MusicAccess.granted,
        storedSettings: {
          'settings.firstRunComplete': true,
          'settings.appMode': mode.name,
          'settings.libraryList.${mode.name}': listName,
        },
      );
      for (final track in syntheticTracks()) {
        app.source.put(track);
      }
      app.source.batchSize = 500;
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(() async {
        container.dispose();
        await app.dispose();
        folder.deleteSync(recursive: true);
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const OffbeatApp(),
        ),
      );
      final router = container.read(routerProvider);
      await _waitFor(
        tester,
        find.byWidgetPredicate(
          (_) => router.state.uri.path == AppRoutes.home(mode),
        ),
      );

      // Start-up's rescan reads the whole library (nothing stored yet).
      final first = await tester.runAsync(
        () => container.read(startupRescanProvider.future),
      );
      expect(first?.added, syntheticLibrarySize);
      final scanner = await container.read(libraryScannerProvider.future);
      ScanResult? rescan;
      await tester.runAsync(() async {
        await for (final event in scanner.scan()) {
          if (event is ScanFinished) rescan = event.result;
        }
      });
      expect(rescan?.changed, isFalse);
      report['scan_${mode.name}_$listName'] = {
        'first_scan_ms': _ms(first!.elapsed),
        'rescan_ms': _ms(rescan!.elapsed),
      };

      router.go(AppRoutes.tab(mode, ShellTab.library));
      // The list: the vertical scrollable that holds the whole library
      // (not the chip row, not a shelf).
      final vertical = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      ScrollPosition? longest;
      Finder? list;
      final end = DateTime.now().add(const Duration(seconds: 60));
      while (longest == null || longest.maxScrollExtent < 20000) {
        if (DateTime.now().isAfter(end)) {
          throw TestFailure('The $listName list did not fill');
        }
        await tester.pump(const Duration(milliseconds: 200));
        for (final element in vertical.evaluate()) {
          final position = (element as StatefulElement).state is ScrollableState
              ? (element.state as ScrollableState).position
              : null;
          if (position != null &&
              position.hasContentDimensions &&
              position.maxScrollExtent > (longest?.maxScrollExtent ?? -1)) {
            longest = position;
            list = find.byElementPredicate((e) => identical(e, element));
          }
        }
      }
      final position = longest;
      final start = position.pixels;

      // Each frame's build and raster time as the engine reports them
      // (FrameTiming: every frame, no timeline buffer to overflow), and the
      // same scroll as a timeline.
      await binding.watchPerformance(
        () => binding.traceAction(
          () => _scroll(tester, position, list!),
          reportKey: 'library_scroll_${mode.name}_$listName',
        ),
        reportKey: 'frames_${mode.name}_$listName',
      );
      debugPrint(
        'PERF ${mode.name} $listName: list extent '
        '${position.maxScrollExtent.round()} px, scrolled from '
        '${start.round()} to ${position.pixels.round()} px',
      );

      final search = LibrarySearch(DriftSearchIndex(app.database));
      final medians = <String, double>{};
      await tester.runAsync(() async {
        for (final query in ['s', 'tide', 'salt harbour', 'cafe']) {
          await search.search(query);
          final runs = <double>[];
          for (var i = 0; i < 5; i++) {
            runs.add(_ms(await _time(() => search.search(query))));
          }
          runs.sort();
          medians[query] = runs[runs.length ~/ 2];
        }
      });
      report['search_${mode.name}_$listName'] = medians;
      debugPrint(
        'PERF ${mode.name}: ${report['scan_${mode.name}_$listName']} $medians',
      );
      // As on a phone without a screen reader: no semantics tree to keep
      // up to date while scrolling (testWidgets turns it on by default).
    }, semanticsEnabled: false);
  }
}
