// audio_session 0.2.4 marks its device API (`getDevices`, `AudioDevice`,
// `AudioDeviceType`, `devicesChangedEventStream`) experimental; it is the
// only way the pinned packages read Android's outputs (ADR-006), and its use
// stays in this file behind [AudioOutputsSource] (WI-036).
// ignore_for_file: experimental_member_use

import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/audio_output.dart';

part 'audio_output_providers.g.dart';

/// The outputs connected now and whenever that changes, as [AudioOutput]s.
typedef AudioOutputsSource = Stream<List<AudioOutput>> Function();

/// The app's [AudioOutputsSource]: audio_session's output devices (Android
/// `AudioManager.getDevices`), read once and again on every change.
Stream<List<AudioOutput>> audioSessionOutputs() async* {
  final session = await AudioSession.instance;
  Future<List<AudioOutput>> read() async => [
    for (final device in await session.getDevices(includeInputs: false))
      if (device.isOutput) ?audioOutputOf(device),
  ];
  yield await read();
  await for (final _ in session.devicesChangedEventStream) {
    yield await read();
  }
}

/// [device] as an [AudioOutput]; null for outputs music never goes to
/// (the earpiece, telephony).
AudioOutput? audioOutputOf(AudioDevice device) {
  final name = device.name.trim().isEmpty ? null : device.name.trim();
  return switch (device.type) {
    AudioDeviceType.builtInSpeaker => AudioOutput.speaker,
    AudioDeviceType.wiredHeadset ||
    AudioDeviceType.wiredHeadphones => const AudioOutput(AudioOutputKind.wired),
    AudioDeviceType.bluetoothA2dp || AudioDeviceType.bluetoothLe => AudioOutput(
      AudioOutputKind.bluetooth,
      name: name,
    ),
    AudioDeviceType.usbAudio => AudioOutput(AudioOutputKind.usb, name: name),
    AudioDeviceType.builtInEarpiece ||
    AudioDeviceType.telephony ||
    AudioDeviceType.bluetoothSco ||
    AudioDeviceType.builtInMic ||
    AudioDeviceType.headsetMic ||
    AudioDeviceType.fmTuner ||
    AudioDeviceType.tvTuner ||
    AudioDeviceType.builtInSpeakerSafe ||
    AudioDeviceType.remoteSubmix ||
    AudioDeviceType.unknown => null,
    _ => const AudioOutput(AudioOutputKind.other),
  };
}

@Riverpod(keepAlive: true)
AudioOutputsSource audioOutputsSource(Ref ref) => audioSessionOutputs;

/// Where music plays now ([AudioOutput.choose] among the connected
/// outputs); the speaker until the first reading.
@riverpod
Stream<AudioOutput> currentAudioOutput(Ref ref) =>
    ref.watch(audioOutputsSourceProvider)().map(AudioOutput.choose).distinct();
