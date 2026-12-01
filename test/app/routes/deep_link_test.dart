// The `offbeat://now-playing` deep link (WI-027): Android hands the router
// the whole URI, as the initial location on a cold start and as a pushed
// route while the app runs. While Now Playing is a placeholder, the link
// opens that placeholder in the stored mode's shell, above its Home.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/first_run/launch_page.dart';
import 'package:offbeat_music/app/placeholder_pages.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/deep_links.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import 'support.dart';

const link = 'offbeat://now-playing';

void main() {
  late GoRouter router;
  late ProviderContainer container;

  String location() => router.state.uri.path;

  Future<void> launch(
    WidgetTester tester, {
    AppMode? mode,
    String? platformRoute,
  }) async {
    (:container, :router) = await launchApp(
      tester,
      mode: mode,
      platformRoute: platformRoute,
    );
  }

  /// What Android sends when the link arrives while the app runs.
  Future<void> pushLink(WidgetTester tester, String uri) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': uri, 'state': null}),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  // Now Playing is built (WI-036): its page, in the mode, opened above
  // the mode's Home.
  bool showsNowPlaying(AppMode mode) => find
      .byWidgetPredicate(
        (w) =>
            w is NowPlayingPage &&
            w.mode == mode &&
            w.base == AppRoutes.home(mode),
      )
      .evaluate()
      .isNotEmpty;

  test('recognises only offbeat://now-playing', () {
    expect(DeepLinks.isNowPlaying(Uri.parse(link)), isTrue);
    expect(DeepLinks.isNowPlaying(Uri.parse('$link/')), isTrue);
    expect(DeepLinks.isNowPlaying(Uri.parse('offbeat://library')), isFalse);
    expect(DeepLinks.isNowPlaying(Uri.parse('https://now-playing')), isFalse);
    expect(DeepLinks.isNowPlaying(Uri.parse('/s/home/now-playing')), isFalse);
  });

  for (final mode in AppMode.values) {
    testWidgets('while the app runs, the link opens Now Playing above the '
        '${mode.name} Home', (tester) async {
      await launch(tester, mode: mode);
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.home(mode));

      await pushLink(tester, link);

      expect(location(), AppRoutes.nowPlaying(mode));
      expect(showsNowPlaying(mode), isTrue);

      router.pop();
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.home(mode));
    });

    testWidgets('a cold start from the link goes through Launch, then opens '
        'Now Playing above the ${mode.name} Home', (tester) async {
      await launch(tester, mode: mode, platformRoute: link);

      expect(location(), AppRoutes.start);
      expect(find.byType(LaunchPage), findsOneWidget);

      await tester.pumpAndSettle();
      expect(location(), AppRoutes.nowPlaying(mode));
      expect(showsNowPlaying(mode), isTrue);

      router.pop();
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.home(mode));
    });
  }

  testWidgets('before first run is finished, a cold start from the link '
      'shows Welcome and forgets the link', (tester) async {
    await launch(tester, platformRoute: link);
    await tester.pumpAndSettle();
    expect(location(), AppRoutes.welcome);

    // First run finishes (as Music access does) and goes Home.
    await container.read(appModeSettingProvider.notifier).set(AppMode.simple);
    await container.read(firstRunCompleteSettingProvider.notifier).set(true);
    router.go(AppRoutes.simpleHome);
    await tester.pumpAndSettle();
    expect(location(), AppRoutes.simpleHome);
  });

  testWidgets('before first run is finished, the link opens /start', (
    tester,
  ) async {
    await launch(tester);
    await tester.pumpAndSettle();
    expect(location(), AppRoutes.welcome);

    await pushLink(tester, link);

    // Launch, already started, moves straight on to Welcome.
    expect(location(), AppRoutes.welcome);
  });

  testWidgets('another offbeat:// link shows the error page', (tester) async {
    await launch(tester, mode: AppMode.simple);
    await tester.pumpAndSettle();

    await pushLink(tester, 'offbeat://elsewhere');

    expect(find.byType(RouteErrorPage), findsOneWidget);
  });
}
