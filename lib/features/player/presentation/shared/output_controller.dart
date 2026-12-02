import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../design/icons/offbeat_icons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/audio_output_providers.dart';
import '../../data/output_volume_providers.dart';
import '../../domain/audio_output.dart';
import '../../domain/output_switcher.dart';

part 'output_controller.g.dart';

// S-37 Output (WI-044), Studio only: where sound plays now among the
// outputs Android has connected, and the phone's media volume. Android
// does not let an app send its music to another output; the system's
// output switcher does that ("Choose another device", session 2). Cast
// targets are hidden (ADR-008).

/// A row of the sheet: a connected [output], and whether music plays on
/// it now ([current]).
@immutable
final class OutputRow {
  const OutputRow(this.output, {required this.current});

  final AudioOutput output;
  final bool current;

  @override
  bool operator ==(Object other) =>
      other is OutputRow && other.output == output && other.current == current;

  @override
  int get hashCode => Object.hash(output, current);

  @override
  String toString() => 'OutputRow($output${current ? ', current' : ''})';
}

/// The sheet's rows for [connected] outputs (as Android lists them): the
/// phone's speaker first (always there), then each other output once, in
/// Android's order; the one music plays on ([AudioOutput.choose]) marked
/// current.
List<OutputRow> outputRowsOf(Iterable<AudioOutput> connected) {
  final current = AudioOutput.choose(connected);
  final outputs = <AudioOutput>{AudioOutput.speaker, ...connected};
  return [
    for (final output in outputs) OutputRow(output, current: output == current),
  ];
}

/// The connected outputs as rows, now and whenever they change.
@riverpod
Stream<List<OutputRow>> outputRows(Ref ref) => ref
    .watch(audioOutputsSourceProvider)()
    .map(outputRowsOf)
    .distinct(listEquals);

/// A row's name: "This phone", wired headphones, or a Bluetooth or USB
/// device's own name (its kind when it has none).
String outputName(AppLocalizations l10n, AudioOutput output) =>
    switch (output.kind) {
      AudioOutputKind.speaker => l10n.outputThisPhone,
      AudioOutputKind.wired => l10n.nowPlayingOutputWired,
      AudioOutputKind.bluetooth => output.name ?? l10n.outputBluetoothDevice,
      AudioOutputKind.usb => output.name ?? l10n.nowPlayingOutputUsb,
      AudioOutputKind.other => l10n.nowPlayingOutputOther,
    };

/// A row's second line: what kind of output it is.
String outputKindText(AppLocalizations l10n, AudioOutput output) =>
    switch (output.kind) {
      AudioOutputKind.speaker => l10n.outputKindSpeaker,
      AudioOutputKind.wired => l10n.outputKindWired,
      AudioOutputKind.bluetooth => l10n.outputKindBluetooth,
      AudioOutputKind.usb => l10n.outputKindUsb,
      AudioOutputKind.other => l10n.outputKindOther,
    };

/// A row's icon (`B-S37`: smartphone, headphones, speaker).
IconData outputIcon(AudioOutput output) => switch (output.kind) {
  AudioOutputKind.speaker => OffbeatIcons.smartphone,
  AudioOutputKind.wired || AudioOutputKind.bluetooth => OffbeatIcons.headphones,
  AudioOutputKind.usb || AudioOutputKind.other => OffbeatIcons.speaker,
};

/// What the sheet does.
final class OutputActions {
  const OutputActions(this._ref);

  final Ref _ref;

  /// Sets the phone's media volume to [step]; a refusal leaves the slider
  /// where the phone's volume is.
  Future<void> setVolume(int step) async {
    try {
      await _ref.read(outputVolumeControlProvider).set(step);
    } on Exception {
      // Android refused (a fixed-volume device): the volume stream keeps
      // showing the phone's real volume.
    }
  }

  /// Opens Android's output switcher ("Choose another device"); the sheet
  /// stays open behind it and its rows follow the output chosen there.
  /// Answers how it opened, or null when the phone has no way to (the last
  /// fallback, Bluetooth settings, is on every phone, so this is not
  /// expected).
  Future<OutputSwitcherPath?> chooseAnotherDevice() async {
    try {
      return await _ref.read(outputSwitcherProvider).show();
    } on Exception {
      return null; // PlatformException `unavailable`, no plugin
    } on StateError {
      return null; // an answer this app does not know
    }
  }
}

@riverpod
OutputActions outputActions(Ref ref) => OutputActions(ref);
