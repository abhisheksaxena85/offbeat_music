import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/colors.dart';
import '../../tokens/typography.dart';
import 'buttons.dart';
import 'pressable.dart';

/// Top bar of a pushed screen (`kit.js` `K.topBar`): 48 tall; a back button
/// at the left, an optional centred title in label type, and a right slot
/// (an icon button, a link, the mode switch). Empty slots keep 48 px so the
/// title stays centred.
///
/// The design pads the bar 8 at the sides around 44 px buttons; here the
/// buttons' targets are 48, so the padding is 6 and the circles stay where
/// the design draws them.
///
/// The back button is read as "Back" unless [backLabel] says otherwise.
/// Without [onBack] the left slot is empty.
class OffbeatTopBar extends StatelessWidget {
  const OffbeatTopBar({
    super.key,
    this.onBack,
    this.title,
    this.trailing,
    this.backIcon = OffbeatIcons.chevronLeft,
    this.backLabel,
  });

  final VoidCallback? onBack;
  final String? title;
  final Widget? trailing;
  final IconData backIcon;
  final String? backLabel;

  static const double height = 48;
  static const double sidePadding = 6;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    const empty = SizedBox(width: OffbeatPressable.minTarget);
    final title = this.title;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: height),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: sidePadding),
        child: Row(
          children: [
            if (onBack != null)
              OffbeatIconButton(
                icon: backIcon,
                semanticLabel:
                    backLabel ?? AppLocalizations.of(context).controlBack,
                onPressed: onBack,
              )
            else
              empty,
            if (title == null)
              // No title: the right slot may use all the width that is left
              // (the mode switch at large text sizes).
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: trailing ?? empty,
                ),
              )
            else ...[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: OffbeatType.label.copyWith(color: c.text1),
                  ),
                ),
              ),
              trailing ?? empty,
            ],
          ],
        ),
      ),
    );
  }
}
