import 'package:flutter/widgets.dart';

import '../../../design/icons/offbeat_icons.dart';
import '../../../l10n/app_localizations.dart';
import '../../routes/route_table.dart';

/// The name and icon of each tab, the same in both modes' docks (`kit.js`
/// `K.dockA` / `K.dockB`: house, search, library, sliders-vertical, user).
extension ShellTabLook on ShellTab {
  String labelIn(AppLocalizations l10n) => switch (this) {
    ShellTab.home => l10n.tabHome,
    ShellTab.search => l10n.tabSearch,
    ShellTab.library => l10n.tabLibrary,
    ShellTab.studio => l10n.tabStudio,
    ShellTab.you => l10n.tabYou,
  };

  IconData get icon => switch (this) {
    ShellTab.home => OffbeatIcons.house,
    ShellTab.search => OffbeatIcons.search,
    ShellTab.library => OffbeatIcons.library,
    ShellTab.studio => OffbeatIcons.slidersVertical,
    ShellTab.you => OffbeatIcons.user,
  };
}
