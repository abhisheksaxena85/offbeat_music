import 'package:flutter/material.dart';

import '../../../../design/components/music/list_row.dart';
import '../../../../design/tokens/typography.dart';
import '../shared/select_parts.dart';

/// Simple's Select mode, WI-046: reached only from a playlist's "Add
/// songs" (owner decision 2026-12-02: the Library's songs with one action,
/// "Add to `playlist`"). S-75 has no Simple artboard, so it is Studio's
/// layout in Simple's density: 60 px rows with 48 px sleeves and no
/// lengths, the title in display-l, and the bar in Simple's dock outline
/// (a stadium).
///
/// Draws only; [SelectModePage] fills [data].
class SimpleSelectView extends StatelessWidget {
  const SimpleSelectView({super.key, required this.data});

  final SelectModeData data;

  static const SelectLook look = SelectLook(
    density: OffbeatRowDensity.simple,
    titleStyle: OffbeatType.displayL,
    barShape: StadiumBorder(),
    lengths: false,
  );

  @override
  Widget build(BuildContext context) =>
      SelectModeScaffold(data: data, look: look);
}
