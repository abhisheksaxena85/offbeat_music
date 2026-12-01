// The router: since WI-026 `/start` is S-01 Launch, which moves on to
// Welcome once the app has started (on fakes here); Simple's Home is built
// (WI-030), Studio's is still a placeholder. Since WI-027 the shells need a finished first run
// (the redirects are tested in `routes/`).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/first_run/launch_page.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/features/home/presentation/simple/simple_home_page.dart';
import 'package:offbeat_music/features/home/presentation/studio/studio_home_page.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import 'startup/fake_startup.dart';

void main() {
  late ProviderContainer container;
  late GoRouter router;

  Future<void> pumpApp(WidgetTester tester, {AppMode? mode}) async {
    final app = FakeStartup(
      storedSettings: {
        if (mode != null) ...{
          'settings.firstRunComplete': true,
          'settings.appMode': mode.name,
        },
      },
    );
    container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.dispose();
    });
    router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OffbeatApp(),
      ),
    );
  }

  testWidgets('starts on S-01 Launch, then Welcome', (tester) async {
    await pumpApp(tester);

    expect(router.state.uri.path, AppRoutes.start);
    expect(find.byType(LaunchPage), findsOneWidget);

    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.welcome);
  });

  testWidgets('the simple Home is Simple Home (WI-030)', (tester) async {
    await pumpApp(tester, mode: AppMode.simple);
    await tester.pumpAndSettle();

    final location = AppRoutes.home(AppMode.simple);
    router.go(location);
    await tester.pumpAndSettle();

    expect(find.byType(SimpleHomePage), findsOneWidget);
    expect(router.state.uri.path, location);
  });

  testWidgets('the studio Home is Studio Home (WI-031)', (tester) async {
    await pumpApp(tester, mode: AppMode.studio);
    await tester.pumpAndSettle();

    final location = AppRoutes.home(AppMode.studio);
    router.go(location);
    await tester.pumpAndSettle();

    expect(find.byType(StudioHomePage), findsOneWidget);
    expect(router.state.uri.path, location);
  });

  testWidgets('an unknown location shows the error page', (tester) async {
    await pumpApp(tester, mode: AppMode.simple);
    await tester.pumpAndSettle();

    router.go('/s/unknown');
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
    expect(find.text('There is nothing at /s/unknown.'), findsOneWidget);
  });

  testWidgets('the app title comes from the localisation file', (tester) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final context = tester.element(find.byType(Scaffold));
    expect(app.onGenerateTitle!(context), 'Offbeat');
  });
}
