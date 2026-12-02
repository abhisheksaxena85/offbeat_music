// WI-051 (audit A8): a screen reader reads Now Playing's title before its
// artist. The artist link's 48 px target reaches up over the title's line,
// so ordered by position alone the artist came first.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';

import '../../../../design/components/controls/harness.dart';

/// The labels of [node] and below, in the order a screen reader visits them.
List<String> _readingOrder(SemanticsNode node) => [
  if (node.label.isNotEmpty) node.label,
  for (final child in node.debugListChildrenInOrder(
    DebugSemanticsDumpOrder.traversalOrder,
  ))
    ..._readingOrder(child),
];

void main() {
  for (final textScale in textScales) {
    testWidgets('title, then artist, then Like (text scale $textScale)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        NowPlayingTitleBlock(
          track: const NowPlayingTrack(
            id: 'ms:1',
            title: 'Salt in the Wiring',
            artist: 'Mira Solanke',
            album: 'Low Tide Radio',
            duration: Duration(minutes: 3),
          ),
          liked: false,
          onLike: () {},
          onOpenArtist: () {},
        ),
        theme: OffbeatTheme.light,
        textScale: textScale,
      );
      final order = _readingOrder(
        tester
            .renderObject(find.byType(NowPlayingTitleBlock))
            .owner!
            .semanticsOwner!
            .rootSemanticsNode!,
      );
      expect(
        order.where(
          (l) =>
              const ['Salt in the Wiring', 'Mira Solanke', 'Like'].contains(l),
        ),
        ['Salt in the Wiring', 'Mira Solanke', 'Like'],
        reason: '$order',
      );
      handle.dispose();
    });
  }
}
