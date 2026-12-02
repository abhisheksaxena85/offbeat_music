// WI-051 (audit A2): the album header's details line ("2010, 10 songs,
// 26 min") is `text-3` on Ink, as drawn, and `text-2` on Bone, where the
// album's glow under it took `text-3` below 4.5:1. The audit test
// (`test/app/a11y/accessibility_guidelines_test.dart`) measures it on the
// real page in both modes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_parts.dart';

void main() {
  for (final (theme, tokens, want) in [
    (OffbeatTheme.dark, OffbeatColors.dark, OffbeatColors.dark.text3),
    (OffbeatTheme.light, OffbeatColors.light, OffbeatColors.light.text2),
  ]) {
    testWidgets('${theme.brightness.name}: the details line colour', (
      tester,
    ) async {
      late Color colour;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              colour = AlbumHeader.detailsColor(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(colour, want);
      expect(tokens.text2, isNot(tokens.text3));
    });
  }
}
