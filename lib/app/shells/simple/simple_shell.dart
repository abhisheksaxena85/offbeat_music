import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// The Simple mode shell (ADR-003): Home, Search and Library, each tab with
/// its own stack ([navigationShell]). A placeholder that shows only the
/// current tab: the tab bar and the fused dock come in WI-028.
class SimpleShell extends StatelessWidget {
  const SimpleShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => navigationShell;
}
