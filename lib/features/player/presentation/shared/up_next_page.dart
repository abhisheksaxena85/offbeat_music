import 'package:flutter/material.dart';

import '../../../settings/domain/settings_values.dart';
import '../simple/simple_up_next_view.dart';
import '../studio/studio_up_next_view.dart';
import 'up_next_parts.dart';

/// S-32 Up Next and S-33 Lyrics (WI-037): one sheet over Now Playing with
/// both as tabs (`A-S32` / `B-S32`), opened on [tab] (the route: `up-next`
/// or `lyrics`); switching tabs stays in the sheet. One controller set
/// (`up_next_controller.dart`) and the mode's layout ([SimpleUpNextView],
/// [StudioUpNextView]).
class UpNextSheet extends StatefulWidget {
  const UpNextSheet({
    super.key,
    required this.mode,
    required this.tab,
    required this.navigation,
  });

  final AppMode mode;
  final UpNextTab tab;
  final UpNextNavigation navigation;

  @override
  State<UpNextSheet> createState() => _UpNextSheetState();
}

class _UpNextSheetState extends State<UpNextSheet> {
  late UpNextTab _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    void onTab(UpNextTab tab) => setState(() => _tab = tab);
    return UpNextAccent(
      child: switch (widget.mode) {
        AppMode.simple => SimpleUpNextView(
          tab: _tab,
          onTab: onTab,
          navigation: widget.navigation,
        ),
        AppMode.studio => StudioUpNextView(
          tab: _tab,
          onTab: onTab,
          navigation: widget.navigation,
        ),
      },
    );
  }
}
