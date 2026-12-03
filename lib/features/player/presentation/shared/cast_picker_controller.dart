import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../design/icons/offbeat_icons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/data/source/scan_providers.dart';
import '../../data/cast_providers.dart';
import '../../domain/cast.dart';

part 'cast_picker_controller.g.dart';

// S-37 Output's Cast devices (WI-063, ADR-013; hidden by ADR-008 until
// now): the receivers on the Wi-Fi as rows under the phone's outputs,
// connect and disconnect, the receiver's volume, and one line saying what
// is going on (searching, nothing found, asking for Nearby devices, a
// problem). Studio only, Android only.

/// How long the sheet says "Looking for Cast devices…" before saying none
/// were found (the SDK usually finds a device within a few seconds).
const Duration castSearchWindow = Duration(seconds: 8);

/// How long a tap waits before the line explains the Nearby devices
/// question: Android's dialog only shows when the permission is not
/// granted, and then it takes longer than this to answer; when it is
/// granted the server starts at once and no line flashes.
const Duration castAskingDelay = Duration(milliseconds: 300);

/// The receiver's volume in the sheet's slider: 0–20, Cast's own 5 % step.
const int castVolumeSteps = 20;

/// Where a Cast device's row is.
enum CastRowState {
  /// Not in use: a tap casts to it.
  idle,

  /// Tapped: Wi-Fi and Nearby devices are being checked, or the device is
  /// being asked for a session.
  connecting,

  /// Music plays on it: a tap stops casting.
  connected,

  /// Stopping.
  disconnecting,
}

/// One Cast device row.
@immutable
final class CastRow {
  const CastRow(this.device, this.state);

  final CastDevice device;
  final CastRowState state;

  bool get current => state == CastRowState.connected;

  @override
  bool operator ==(Object other) =>
      other is CastRow && other.device == device && other.state == state;

  @override
  int get hashCode => Object.hash(device, state);

  @override
  String toString() => 'CastRow(${device.name}, ${state.name})';
}

/// The rows for the [found] devices, given the [session] and the device
/// being prepared ([pending]). The session's device stays listed even when
/// the search no longer reports it (a busy receiver may drop out of it).
List<CastRow> castRowsOf(
  List<CastDevice> found,
  CastSessionState session,
  CastDevice? pending,
) {
  final devices = [...found];
  final active = session.device;
  if (session.isActive &&
      active != null &&
      !devices.any((d) => d.id == active.id)) {
    devices.add(active);
  }
  CastRowState stateOf(CastDevice device) {
    if (session.isActive && session.device?.id == device.id) {
      return switch (session.connection) {
        CastConnection.connecting => CastRowState.connecting,
        CastConnection.connected => CastRowState.connected,
        CastConnection.disconnecting => CastRowState.disconnecting,
        CastConnection.off => CastRowState.idle,
      };
    }
    if (pending?.id == device.id) return CastRowState.connecting;
    return CastRowState.idle;
  }

  return [for (final device in devices) CastRow(device, stateOf(device))];
}

/// The one line under the Cast rows.
sealed class CastNotice {
  const CastNotice();
}

/// No device yet, still looking.
final class CastSearching extends CastNotice {
  const CastSearching();

  @override
  bool operator ==(Object other) => other is CastSearching;

  @override
  int get hashCode => (CastSearching).hashCode;
}

/// No device found within [castSearchWindow]: a hint about the Wi-Fi.
final class CastNoneFound extends CastNotice {
  const CastNoneFound();

  @override
  bool operator ==(Object other) => other is CastNoneFound;

  @override
  int get hashCode => (CastNoneFound).hashCode;
}

/// Android asks for Nearby devices now, to cast to [device]: why.
final class CastAsking extends CastNotice {
  const CastAsking(this.device);

  final CastDevice device;

  @override
  bool operator ==(Object other) =>
      other is CastAsking && other.device == device;

  @override
  int get hashCode => Object.hash(CastAsking, device);
}

/// A [problem] to tell.
final class CastProblemNotice extends CastNotice {
  const CastProblemNotice(this.problem);

  final CastProblem problem;

  @override
  bool operator ==(Object other) =>
      other is CastProblemNotice && other.problem == problem;

  @override
  int get hashCode => Object.hash(CastProblemNotice, problem);
}

/// The line to show, or null for none: the Nearby devices question first,
/// then a problem, then the search (only while nothing is found).
CastNotice? castNoticeOf({
  required bool anyFound,
  required bool searchTimedOut,
  required CastDevice? asking,
  required CastProblem? problem,
}) {
  if (asking != null) return CastAsking(asking);
  if (problem != null) return CastProblemNotice(problem);
  if (anyFound) return null;
  return searchTimedOut ? const CastNoneFound() : const CastSearching();
}

/// What the Cast section shows besides the rows.
@immutable
final class CastPickerState {
  const CastPickerState({
    this.pending,
    this.asking = false,
    this.searchTimedOut = false,
  });

  /// The device tapped, while its connect is being prepared.
  final CastDevice? pending;

  /// The Nearby devices question is (probably) on screen for [pending].
  final bool asking;

  /// [castSearchWindow] has passed since the sheet opened.
  final bool searchTimedOut;

  CastPickerState copyWith({
    CastDevice? Function()? pending,
    bool? asking,
    bool? searchTimedOut,
  }) => CastPickerState(
    pending: pending == null ? this.pending : pending(),
    asking: asking ?? this.asking,
    searchTimedOut: searchTimedOut ?? this.searchTimedOut,
  );

  @override
  bool operator ==(Object other) =>
      other is CastPickerState &&
      other.pending == pending &&
      other.asking == asking &&
      other.searchTimedOut == searchTimedOut;

  @override
  int get hashCode => Object.hash(pending, asking, searchTimedOut);
}

/// The Cast section's own state and actions, while the sheet is open.
@riverpod
class CastPickerController extends _$CastPickerController {
  Timer? _search;
  Timer? _asking;

  @override
  CastPickerState build() {
    _search = Timer(castSearchWindow, () {
      state = state.copyWith(searchTimedOut: true);
    });
    ref.onDispose(() {
      _search?.cancel();
      _asking?.cancel();
    });
    return const CastPickerState();
  }

  /// A Cast device's row was tapped: stops casting when it is the one in
  /// use, else casts to it. The first time, Android asks for Nearby
  /// devices before anything is sent (owner decision 2026-12-04); refused,
  /// the phone plays on and the line says how to allow it.
  Future<void> tap(CastDevice device) async {
    final session = ref.read(castServiceProvider).session;
    if (session.isActive && session.device?.id == device.id) {
      if (session.connection != CastConnection.disconnecting) {
        await ref.read(castServiceProvider).disconnect();
      }
      return;
    }
    if (state.pending != null) return;
    ref.read(castProblemsProvider.notifier).clear();
    state = state.copyWith(pending: () => device, asking: false);
    _asking?.cancel();
    _asking = Timer(castAskingDelay, () {
      if (!ref.mounted || state.pending?.id != device.id) return;
      // Still not handed to the device: Android's question is up.
      if (!ref.read(castServiceProvider).session.isActive) {
        state = state.copyWith(asking: true);
      }
    });
    try {
      await ref.read(castHandoverProvider).connect(device);
    } finally {
      _asking?.cancel();
      if (ref.mounted) {
        state = state.copyWith(pending: () => null, asking: false);
      }
    }
  }

  /// A phone output's row was tapped: back to the phone (stops casting).
  Future<void> playOnPhone() async {
    final service = ref.read(castServiceProvider);
    final connection = service.session.connection;
    if (connection == CastConnection.off ||
        connection == CastConnection.disconnecting) {
      return;
    }
    await service.disconnect();
  }

  /// Sets the receiver's volume to [step] of [castVolumeSteps].
  Future<void> setVolume(int step) => ref
      .read(castServiceProvider)
      .setVolume(step.clamp(0, castVolumeSteps) / castVolumeSteps);

  /// Opens the app's page in the phone's settings (to allow Nearby
  /// devices after a refusal).
  Future<void> openSettings() async {
    try {
      await ref.read(musicSourceProvider).openSettings();
    } on Exception {
      // No settings page to open: the line still says where to look.
    }
  }
}

/// Whether [device] is a speaker (a Nest or Home speaker, a speaker with
/// Cast built in) rather than a screen, from its model; screens when the
/// model does not say.
bool castDeviceIsSpeaker(CastDevice device) {
  final model = device.model?.toLowerCase();
  if (model == null || model.contains('hub') || model.contains('tv')) {
    return false;
  }
  const speakerWords = ['audio', 'home', 'speaker', 'mini', 'max', 'sound'];
  return speakerWords.any(model.contains);
}

/// A Cast device's icon (`B-S37`: speaker, tv).
IconData castDeviceIcon(CastDevice device) =>
    castDeviceIsSpeaker(device) ? OffbeatIcons.speaker : OffbeatIcons.tv;

/// A Cast device row's second line: what it is when idle (`B-S37`: "Wi-Fi
/// speaker", "Cast"), else where its connection is.
String castRowText(AppLocalizations l10n, CastRow row) => switch (row.state) {
  CastRowState.idle =>
    castDeviceIsSpeaker(row.device)
        ? l10n.outputCastKindSpeaker
        : l10n.outputCastKindScreen,
  CastRowState.connecting => l10n.outputCastConnecting,
  CastRowState.connected => l10n.outputCastConnected,
  CastRowState.disconnecting => l10n.outputCastDisconnecting,
};

/// The line's words for [notice].
String castNoticeText(AppLocalizations l10n, CastNotice notice) =>
    switch (notice) {
      CastSearching() => l10n.outputCastSearching,
      CastNoneFound() => l10n.outputCastNoneFound,
      CastAsking(:final device) => l10n.outputCastAsking(device.name),
      CastProblemNotice(:final problem) => switch (problem) {
        CastNoWifi() => l10n.outputCastNoWifi,
        CastAccessRefused() => l10n.outputCastRefused,
        CastConnectFailed(:final device) => l10n.outputCastFailed(device.name),
        CastConnectionLost(:final device) => l10n.outputCastLost(device.name),
      },
    };
