// Fakes for the home-screen widget bridge (WI-050): a store that records
// what is written and redrawn, and thumbnails that map artwork to paths.
import 'dart:async';

import 'package:offbeat_music/features/widgets/data/widget_store.dart';
import 'package:offbeat_music/features/widgets/data/widget_thumbnails.dart';

/// Records each write (the changed values) and each redraw; [values] is
/// the store as the widgets would read it.
class FakeWidgetStore implements HomeWidgetStore {
  final saves = <Map<String, Object>>[];
  final values = <String, Object>{};
  int redraws = 0;

  /// Thrown by the next [save], once.
  Object? failNext;

  /// When set, [save] waits for it before writing.
  Completer<void>? gate;

  @override
  Future<void> save(Map<String, Object> changed) async {
    final error = failNext;
    if (error != null) {
      failNext = null;
      throw error;
    }
    await gate?.future;
    saves.add(Map.of(changed));
    values.addAll(changed);
  }

  @override
  Future<void> redraw() async => redraws++;
}

/// `/thumbs/<last path segment>-<size>.png` for each artwork, null for
/// artwork listed in [unreadable]; records [keepOnly].
class FakeThumbnails implements WidgetThumbnails {
  final made = <(Uri, int)>[];
  final kept = <Set<String>>[];
  final unreadable = <Uri>{};

  @override
  Future<String?> thumbnail(Uri artwork, int size) async {
    made.add((artwork, size));
    if (unreadable.contains(artwork)) return null;
    return '/thumbs/${artwork.pathSegments.last}-$size.png';
  }

  @override
  Future<void> keepOnly(Set<String> paths) async => kept.add(paths);
}
