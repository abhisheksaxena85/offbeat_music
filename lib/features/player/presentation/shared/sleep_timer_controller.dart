import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../settings/data/settings_providers.dart';
import '../../../settings/domain/settings_repository.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/sleep_timer.dart';
import '../../data/sleep_timer_providers.dart';
import '../../domain/sleep_timer_state.dart';

part 'sleep_timer_controller.g.dart';

// The sleep timer sheet's logic (S-36, WI-038), once for both modes.

/// The preset lengths, in the artboards' order.
const List<Duration> sleepTimerPresets = [
  Duration(minutes: 15),
  Duration(minutes: 30),
  Duration(minutes: 45),
  Duration(hours: 1),
  Duration(minutes: 90),
  Duration(hours: 2),
];

/// A length as a preset names it: "15 min", "90 min", "1 hour", "2 hours".
String sleepTimerLengthLabel(Duration length, AppLocalizations l10n) {
  final minutes = length.inMinutes;
  return minutes >= 60 && minutes % 60 == 0
      ? l10n.sleepTimerHours(minutes ~/ 60)
      : l10n.sleepTimerMinutes(minutes);
}

/// The time a countdown has left, in whole minutes rounded up: "24 min",
/// "1 hour", "1 hr 5 min".
String sleepTimerTimeLeft(Duration left, AppLocalizations l10n) {
  const minute = Duration.microsecondsPerMinute;
  final minutes = (left.inMicroseconds + minute - 1) ~/ minute;
  if (minutes < 60) return l10n.sleepTimerMinutes(minutes);
  final hours = minutes ~/ 60, rest = minutes % 60;
  return rest == 0
      ? l10n.sleepTimerHours(hours)
      : l10n.sleepTimerHoursMinutes(hours, rest);
}

/// The sheet's summary, also Simple's note on Now Playing: "No timer
/// set", "Music stops when this track ends", "Music stops in 24 min".
String sleepTimerSummary(
  SleepTimerState state,
  Duration? left,
  AppLocalizations l10n,
) => switch (state) {
  SleepTimerOff() => l10n.sleepTimerOffSummary,
  SleepTimerEndOfTrack() => l10n.sleepTimerEndSummary,
  SleepTimerCountdown() => l10n.sleepTimerCountdownSummary(
    sleepTimerTimeLeft(left ?? state.length, l10n),
  ),
};

/// Studio's Timer tool label: "Timer", the time left ("24 min"), or
/// "Track end".
String sleepTimerToolLabel(
  SleepTimerState state,
  Duration? left,
  AppLocalizations l10n,
) => switch (state) {
  SleepTimerOff() => l10n.nowPlayingToolTimer,
  SleepTimerEndOfTrack() => l10n.sleepTimerToolEnd,
  SleepTimerCountdown() => sleepTimerTimeLeft(left ?? state.length, l10n),
};

/// What the sheet's controls do. Studio's countdowns fade out when its
/// "Fade out" setting is on; Simple's never do (B-S36 only).
final class SleepTimerActions {
  SleepTimerActions(this._ref);

  final Ref _ref;

  SleepTimer get _timer => _ref.read(sleepTimerProvider);

  bool _fadeOut(AppMode mode) =>
      mode == AppMode.studio && _ref.read(sleepTimerFadeOutSettingProvider);

  /// Starts a countdown of [length] (a preset), replacing any timer.
  void pick(Duration length, AppMode mode) =>
      _timer.start(length, fadeOut: _fadeOut(mode));

  /// "When this track ends".
  void endOfTrack() => _timer.stopAtEndOfTrack();

  /// "Turn timer off".
  Future<void> turnOff() => _timer.cancel();

  /// Studio's Custom stepper: five minutes more ([steps] 1) or less (-1)
  /// within the stored limits; stores the new length and starts it.
  Future<void> stepCustom(int steps) async {
    const step = SettingsLimits.sleepTimerStepMinutes;
    final current = _ref.read(sleepTimerCustomMinutesSettingProvider);
    final minutes = (current + steps * step).clamp(
      SettingsLimits.sleepTimerMinMinutes,
      SettingsLimits.sleepTimerMaxMinutes,
    );
    if (minutes != current) {
      await _ref
          .read(sleepTimerCustomMinutesSettingProvider.notifier)
          .set(minutes);
    }
    _timer.start(Duration(minutes: minutes), fadeOut: _fadeOut(AppMode.studio));
  }

  /// Studio's "Fade out": stored, and applied to a running countdown.
  Future<void> setFadeOut(bool enabled) async {
    await _ref.read(sleepTimerFadeOutSettingProvider.notifier).set(enabled);
    _timer.setFadeOut(enabled);
  }
}

@riverpod
SleepTimerActions sleepTimerActions(Ref ref) => SleepTimerActions(ref);
