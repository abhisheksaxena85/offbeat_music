// WI-051 (audit A1): Studio's labelled field (playlist editor, tag editor,
// smart playlist) — the input fills its 52 px box, so a tap anywhere in the
// box focuses it and it meets the 48 × 48 tap-target guideline.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_playlist_editor_view.dart';

import '../../../../design/components/controls/harness.dart';

void main() {
  for (final theme in [OffbeatTheme.dark, OffbeatTheme.light]) {
    testWidgets('${theme.brightness.name}: the input fills the 52 px box and '
        'takes a tap near its top edge', (tester) async {
      final handle = tester.ensureSemantics();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpControl(
        tester,
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PlaylistLabelledField(
                label: 'Name',
                controller: controller,
                maxLength: 100,
              ),
            ],
          ),
        ),
        theme: theme,
      );
      final box = tester.getRect(
        find.descendant(
          of: find.byType(PlaylistLabelledField),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(box.height, PlaylistLabelledField.height);
      // The box inside its 1 px hairline.
      expect(
        tester.getSize(find.byType(TextField)).height,
        PlaylistLabelledField.height - 2,
      );
      await tester.tapAt(Offset(box.center.dx, box.top + 4));
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  }
}
