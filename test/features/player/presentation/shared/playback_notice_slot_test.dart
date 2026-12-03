// WI-052: the message above the dock about songs the player skipped or
// could not play: its wording, how long it stays, and that a newer one
// replaces it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/player/data/playback_notices.dart';
import 'package:offbeat_music/features/player/presentation/shared/playback_notice_slot.dart';

import '../../../../design/components/controls/harness.dart';

void main() {
  late StreamController<PlaybackNotice> notices;

  setUp(() => notices = StreamController<PlaybackNotice>());
  tearDown(() => notices.close());

  Future<void> pump(WidgetTester tester) => pumpControl(
    tester,
    ProviderScope(
      overrides: [
        playbackNoticesProvider.overrideWith((ref) => notices.stream),
      ],
      child: const Align(
        alignment: Alignment.bottomCenter,
        child: PlaybackNoticeSlot(),
      ),
    ),
    theme: OffbeatTheme.dark,
  );

  Future<void> send(WidgetTester tester, PlaybackNotice notice) async {
    notices.add(notice);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('nothing until a notice arrives; it stays six seconds', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byType(OffbeatNoticeBar), findsNothing);

    await send(
      tester,
      const PlaybackNotice(titles: ['Salt in the Wiring'], stopped: false),
    );
    expect(
      find.text(
        "Skipped “Salt in the Wiring”: its file is missing or can't be read.",
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(OffbeatNoticeBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(OffbeatNoticeBar), findsNothing);
  });

  testWidgets('several skipped, or nothing playable; a newer notice '
      'replaces the older', (tester) async {
    await pump(tester);
    await send(
      tester,
      const PlaybackNotice(titles: ['A', 'B', 'C'], stopped: false),
    );
    expect(
      find.text("Skipped 3 songs: their files are missing or can't be read."),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 4));
    await send(tester, const PlaybackNotice(titles: ['A'], stopped: true));
    expect(
      find.text("Can't play this song: its file is missing or can't be read."),
      findsOneWidget,
    );
    expect(find.byType(OffbeatNoticeBar), findsOneWidget);
    // The newer notice has its own six seconds.
    await tester.pump(const Duration(seconds: 4));
    expect(find.byType(OffbeatNoticeBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(OffbeatNoticeBar), findsNothing);
  });

  testWidgets('nothing playable, several songs', (tester) async {
    await pump(tester);
    await send(tester, const PlaybackNotice(titles: ['A', 'B'], stopped: true));
    expect(
      find.text(
        "Can't play these songs: their files are missing or can't be read.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('WI-062: songs the Cast device cannot play', (tester) async {
    await pump(tester);
    await send(
      tester,
      const PlaybackNotice(titles: ['A'], stopped: false, notCastable: true),
    );
    expect(
      find.text("Skipped “A”: the Cast device can't play its format."),
      findsOneWidget,
    );
    await send(
      tester,
      const PlaybackNotice(
        titles: ['A', 'B'],
        stopped: false,
        notCastable: true,
      ),
    );
    expect(
      find.text("Skipped 2 songs: the Cast device can't play their format."),
      findsOneWidget,
    );
    await send(
      tester,
      const PlaybackNotice(titles: ['A'], stopped: true, notCastable: true),
    );
    expect(
      find.text("Can't cast this song: the Cast device can't play its format."),
      findsOneWidget,
    );
  });
}
