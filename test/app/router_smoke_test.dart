import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes.dart';

void main() {
  late ProviderContainer container;
  late GoRouter router;

  Future<void> pumpApp(WidgetTester tester) async {
    container = ProviderContainer();
    addTearDown(container.dispose);
    router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OffbeatApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts on the /start placeholder', (tester) async {
    await pumpApp(tester);

    expect(find.text(AppRoutes.start), findsOneWidget);
    expect(router.state.uri.path, AppRoutes.start);
  });

  testWidgets('navigates to each placeholder route', (tester) async {
    await pumpApp(tester);

    for (final location in const [
      AppRoutes.simpleHome,
      AppRoutes.studioHome,
      AppRoutes.start,
    ]) {
      router.go(location);
      await tester.pumpAndSettle();

      expect(find.text(location), findsOneWidget, reason: location);
      expect(router.state.uri.path, location);
    }
  });

  testWidgets('an unknown location shows the error page', (tester) async {
    await pumpApp(tester);

    router.go('/s/unknown');
    await tester.pumpAndSettle();

    expect(find.text('Page not found'), findsOneWidget);
    expect(find.text('There is nothing at /s/unknown.'), findsOneWidget);
  });

  testWidgets('the app title comes from the localisation file', (tester) async {
    await pumpApp(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final context = tester.element(find.byType(Scaffold));
    expect(app.onGenerateTitle!(context), 'Offbeat');
  });
}
