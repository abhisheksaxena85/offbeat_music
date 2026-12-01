import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// The Studio mode shell (ADR-003): Home, Search, Library, Studio and You,
/// each tab with its own stack ([navigationShell]). A placeholder that shows
/// only the current tab: the tab bar and the mini-player come in WI-029.
class StudioShell extends StatelessWidget {
  const StudioShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => navigationShell;
}
