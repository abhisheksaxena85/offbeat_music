import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../data/screen_awake_providers.dart';
import '../../domain/screen_awake.dart';
import '../studio/studio_car_mode_view.dart';
import 'now_playing_controller.dart';
import 'now_playing_parts.dart' show NowPlayingFrame;

// S-40 Car mode (WI-044), Studio only: a full screen above the shell at
// `…/car-mode`, opened from the Studio tab and Settings.

/// Car mode on the current track's accent and glow (Now Playing's frame);
/// the screen stays on while it is open. [base] is where it was opened:
/// Leave goes back there.
class CarModePage extends ConsumerStatefulWidget {
  const CarModePage({super.key, required this.base});

  final String base;

  @override
  ConsumerState<CarModePage> createState() => _CarModePageState();
}

class _CarModePageState extends ConsumerState<CarModePage> {
  late final ScreenAwake _screen;

  String get _location => ShellScreens.carMode.locationUnder(widget.base);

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

  /// A phone that refuses leaves the screen as its settings say; Car mode
  /// still works.
  void _keepOn(bool on) {
    unawaited(_screen.keepOn(on).catchError((Object _) {}));
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.base);
    }
  }

  @override
  Widget build(BuildContext context) {
    final track = ref.watch(nowPlayingTrackProvider);
    final actions = ref.watch(nowPlayingActionsProvider);
    return NowPlayingFrame(
      child: StudioCarModeView(
        values: CarModeValues(
          track: track,
          next: ref.watch(nowPlayingNextProvider),
          playing: ref.watch(nowPlayingPlayingProvider),
          liked: ref.watch(nowPlayingLikedProvider),
          position: ref.watch(
            nowPlayingProgressProvider.select((p) => p.position),
          ),
          castingTo: ref.watch(nowPlayingCastTargetProvider)?.name,
        ),
        actions: CarModeActions(
          onLeave: _leave,
          onPlayPause: () => unawaited(actions.playPause()),
          onPrevious: () => unawaited(actions.previous()),
          onNext: () => unawaited(actions.next()),
          onLike: track?.trackId == null
              ? null
              : () => unawaited(actions.toggleLike()),
          onUpNext: () =>
              context.push(ShellScreens.upNext.locationUnder(_location)),
        ),
      ),
    );
  }
}
