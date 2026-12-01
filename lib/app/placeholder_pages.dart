import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Stand-in for a screen that a later work item builds. Shows its location
/// and, when given, which screen of the inventory it stands in for.
class RoutePlaceholderPage extends StatelessWidget {
  const RoutePlaceholderPage({
    required this.location,
    this.screen,
    this.header,
    super.key,
  });

  final String location;

  /// The screen's inventory ID and name, e.g. `S-20 Album`.
  final String? screen;

  /// Shown at the top, above the location; the page then scrolls. (Now
  /// Playing's sleeve used it from WI-028 until WI-036 built the screen.)
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (screen case final screen?) ...[
            Text(screen, style: textTheme.bodyMedium),
            const SizedBox(height: 8),
          ],
          Text(
            location,
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
    final header = this.header;
    return Scaffold(
      body: header == null
          ? Center(child: text)
          : SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [header, text],
                ),
              ),
            ),
    );
  }
}

/// Shown when the router is asked for a location it does not have.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({required this.location, super.key});

  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.routeNotFoundTitle, style: textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                l10n.routeNotFoundBody(location),
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
