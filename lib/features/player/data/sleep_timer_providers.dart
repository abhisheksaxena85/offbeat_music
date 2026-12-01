import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/sleep_timer_state.dart';
import 'audio_providers.dart';
import 'sleep_timer.dart';

part 'sleep_timer_providers.g.dart';

// The sleep timer for screens (WI-038). The timer itself belongs to the
// audio handler (`OffbeatAudioHandler.sleepTimer`), so it runs on with the
// app in the background; screens read its state here and set it through
// [sleepTimerProvider].

/// The handler's sleep timer.
@Riverpod(keepAlive: true)
SleepTimer sleepTimer(Ref ref) => ref.watch(audioHandlerProvider).sleepTimer;

/// The sleep timer's state: the current one, then each change.
@riverpod
Stream<SleepTimerState> sleepTimerState(Ref ref) async* {
  final timer = ref.watch(sleepTimerProvider);
  yield timer.state;
  yield* timer.states;
}

/// The time a running countdown has left, moving every second while it is
/// watched; null when no countdown runs (off, or end of track).
@riverpod
Stream<Duration?> sleepTimerRemaining(Ref ref) {
  final timer = ref.watch(sleepTimerProvider);
  final state = ref.watch(sleepTimerStateProvider).value ?? timer.state;
  if (state is! SleepTimerCountdown) return Stream.value(null);
  final controller = StreamController<Duration?>();
  void tick() => controller.add(state.remainingAt(timer.now()));
  tick();
  final ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  ref.onDispose(() {
    ticker.cancel();
    unawaited(controller.close());
  });
  return controller.stream;
}
