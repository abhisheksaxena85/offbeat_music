import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/domain/play_source.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/domain/track.dart';
import '../../../player/data/queue_providers.dart';
import 'home_content.dart';

part 'home_controller.g.dart';

// The shared Home controller (S-10, WI-030): Simple's Home and Studio's
// (WI-031) show the same greeting and lists from these providers; only their
// layouts differ (ADR-001). Everything comes from the library's watched
// lists, so Home refreshes while a scan fills the library and after every
// counted play.

/// The clock and the one-shot timer the greeting changes with; tests
/// override [homeClockProvider] to move time themselves.
final class HomeClock {
  const HomeClock({this.now = DateTime.now, this.timer = Timer.new});

  /// Local time.
  final DateTime Function() now;
  final Timer Function(Duration duration, void Function() callback) timer;
}

@Riverpod(keepAlive: true)
HomeClock homeClock(Ref ref) => const HomeClock();

/// The greeting for now ([HomeGreeting.at]); changes by itself at the next
/// boundary while Home is shown.
@riverpod
HomeGreeting homeGreeting(Ref ref) {
  final clock = ref.watch(homeClockProvider);
  final now = clock.now();
  final timer = clock.timer(
    HomeGreeting.nextChangeAfter(now).difference(now),
    ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
  return HomeGreeting.at(now);
}

/// Home's lists ([HomeContent]) and what Home does with them.
@riverpod
class HomeController extends _$HomeController {
  @override
  Future<HomeContent> build() async {
    // Every list is watched before the first await (a list that changes
    // rebuilds Home); a failing list fails Home with its own error.
    final sources = ref.watch(
      recentSourcesProvider(limit: HomeLimits.jumpBackIn).future,
    );
    final albums = ref.watch(
      recentlyPlayedAlbumsProvider(limit: HomeLimits.jumpBackIn).future,
    );
    final liked = ref.watch(likedSongsLastPlayedProvider.future);
    final added = ref.watch(
      recentlyAddedAlbumsProvider(limit: HomeLimits.recentlyAdded).future,
    );
    final played = ref.watch(
      recentlyPlayedProvider(limit: HomeLimits.recentlyPlayed).future,
    );
    // Handles every list's error and rethrows the first one as it is.
    await Future.wait([sources, albums, liked, added, played]);
    return HomeContent(
      jumpBackIn: jumpBackInTiles(
        await albums,
        await liked,
        sources: await sources,
      ),
      recentlyAdded: await added,
      recentlyPlayed: await played,
    );
  }

  /// Plays "Recently played" from [track] (a tapped row): the list as Home
  /// shows it becomes the queue, started from [PlaySource.other] (a list of
  /// songs, WI-055). A track no longer in the list (it moved since the row
  /// was drawn) plays on its own.
  Future<void> playRecentlyPlayed(Track track) async {
    final shown = state.value?.recentlyPlayed ?? const <Track>[];
    final index = shown.indexWhere((t) => t.id == track.id);
    final controls = ref.read(queueControlsProvider);
    if (index < 0) {
      await controls.playTracks([track], source: PlaySource.other);
    } else {
      await controls.playTracks(
        shown,
        startIndex: index,
        source: PlaySource.other,
      );
    }
  }
}
