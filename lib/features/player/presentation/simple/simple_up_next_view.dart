import 'package:flutter/material.dart';

import '../shared/lyrics_parts.dart';
import '../shared/up_next_parts.dart';

/// Simple's Up Next (`A-S32-UpNext`): the sheet with its two tabs, shuffle,
/// repeat and the sleep timer; on Up next, the now-playing row and the
/// rows to come (reorder, swipe to remove); on Lyrics, the words
/// ([LyricsView]).
class SimpleUpNextView extends StatelessWidget {
  const SimpleUpNextView({
    super.key,
    required this.tab,
    required this.onTab,
    required this.navigation,
  });

  final UpNextTab tab;
  final ValueChanged<UpNextTab> onTab;
  final UpNextNavigation navigation;

  @override
  Widget build(BuildContext context) {
    return UpNextSheetFrame(
      header: UpNextHeader(tab: tab, onTab: onTab, navigation: navigation),
      slivers: [
        switch (tab) {
          UpNextTab.upNext => const UpNextQueue(),
          UpNextTab.lyrics => const LyricsView(),
        },
      ],
    );
  }
}
