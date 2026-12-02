import 'package:flutter/material.dart';

import '../../../../design/components/music/list_row.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/typography.dart';
import '../shared/select_parts.dart';

/// Studio's Select mode (S-75 `B-S75-SelectMode`), WI-046: the top bar
/// ("Leave select mode", the count, Select all), the list's name in
/// display-m with the selected length under it, 52 px checkbox rows with
/// 40 px sleeves and each song's length, and the bulk bar on the dock's
/// surface (28 px corners, as Studio's dock) where the dock was.
///
/// Draws only; [SelectModePage] fills [data] (tests and the comparison
/// screenshot build it with fictional data).
class StudioSelectView extends StatelessWidget {
  const StudioSelectView({super.key, required this.data});

  final SelectModeData data;

  static final SelectLook look = SelectLook(
    density: OffbeatRowDensity.studio,
    titleStyle: OffbeatType.displayM,
    barShape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(OffbeatRadii.sheet),
    ),
    lengths: true,
  );

  @override
  Widget build(BuildContext context) =>
      SelectModeScaffold(data: data, look: look);
}
