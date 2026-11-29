import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Stand-in for a screen that a later work item builds. Shows its location.
class RoutePlaceholderPage extends StatelessWidget {
  const RoutePlaceholderPage({required this.location, super.key});

  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(location, style: Theme.of(context).textTheme.titleLarge),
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
