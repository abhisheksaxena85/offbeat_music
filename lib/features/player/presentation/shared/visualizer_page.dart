import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/playback_providers.dart';
import '../../data/screen_awake_providers.dart';
import '../../domain/screen_awake.dart';
import '../studio/studio_visualizer_view.dart';
import 'now_playing_controller.dart';
import 'now_playing_parts.dart' show NowPlayingFrame;
import 'visualizer_bars.dart';
import 'visualizer_controller.dart';

// S-39 Visualizer (WI-060, ADR-011), Studio only: a full screen above the
// shell, opened from the Studio tab (`/x/studio/visualizer`) and from Now
// Playing's tools (`…/now-playing/visualizer`).

/// The Visualizer on the current track's accent and glow (Now Playing's
/// frame). While it is open the screen stays on and the spectra of the
/// playing and the next song are made (`visualizerFeedProvider`); closing
/// it stops both. [base] is where it was opened: Close goes back there.
class VisualizerPage extends ConsumerStatefulWidget {
  const VisualizerPage({super.key, required this.base});

  final String base;

  @override
  ConsumerState<VisualizerPage> createState() => _VisualizerPageState();
}

class _VisualizerPageState extends ConsumerState<VisualizerPage> {
  late final ScreenAwake _screen;

  @override
  void initState() {
    super.initState();
    _screen = ref.read(screenAwakeProvider);
    _keepOn(true);
  }

  @override
  void dispose() {
    _keepOn(false);
    super.dispose();
  }

  /// A phone that refuses leaves the screen as its settings say; the
  /// visualizer still works.
  void _keepOn(bool on) {
    unawaited(_screen.keepOn(on).catchError((Object _) {}));
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.base);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = ref.watch(nowPlayingActionsProvider);
    final clock = ref.watch(playbackClockProvider);
    return NowPlayingFrame(
      child: StudioVisualizerView(
        values: VisualizerValues(
          track: ref.watch(nowPlayingTrackProvider),
          playing: ref.watch(nowPlayingPlayingProvider),
        ),
        actions: VisualizerActions(
          onClose: _close,
          onPlayPause: () => unawaited(actions.playPause()),
        ),
        bars: VisualizerBars(
          feed: ref.watch(visualizerFeedProvider),
          now: clock.now,
        ),
      ),
    );
  }
}
