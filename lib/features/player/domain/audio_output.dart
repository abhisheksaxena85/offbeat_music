// Where the sound goes (WI-036: Studio's output chip on Now Playing; the
// Output screen, S-37, shows more in WI-044). Pure Dart.

/// The kind of an audio output.
enum AudioOutputKind {
  /// The phone's own speaker.
  speaker,

  /// Wired headphones or a headset.
  wired,

  /// A Bluetooth audio device.
  bluetooth,

  /// A USB audio device.
  usb,

  /// Anything else (HDMI, a dock, a line out, a hearing aid…).
  other,
}

/// The output Android plays music to: its kind and, for a Bluetooth or USB
/// device, the device's own name.
final class AudioOutput {
  const AudioOutput(this.kind, {this.name});

  /// The phone's speaker.
  static const AudioOutput speaker = AudioOutput(AudioOutputKind.speaker);

  final AudioOutputKind kind;

  /// The device's name (`AudioDeviceInfo.getProductName()`), when it has a
  /// useful one; null for the speaker and wired headphones.
  final String? name;

  /// The key settings kept per output are stored under (WI-041: the
  /// equalizer, "Saved for …"): the kind, and for a named Bluetooth or USB
  /// device its name too (`bluetooth:Studio Buds`), so each pair of
  /// headphones keeps its own; `speaker`, `wired`, `other` otherwise.
  String get routeId => switch (kind) {
    AudioOutputKind.bluetooth ||
    AudioOutputKind.usb when name != null => '${kind.name}:$name',
    _ => kind.name,
  };

  /// The output music goes to among [connected] outputs (kind and name),
  /// as Android routes media: a Bluetooth device, else USB audio, else wired
  /// headphones, else another output, else the speaker.
  static AudioOutput choose(Iterable<AudioOutput> connected) {
    for (final kind in const [
      AudioOutputKind.bluetooth,
      AudioOutputKind.usb,
      AudioOutputKind.wired,
      AudioOutputKind.other,
    ]) {
      for (final output in connected) {
        if (output.kind == kind) return output;
      }
    }
    return speaker;
  }

  @override
  bool operator ==(Object other) =>
      other is AudioOutput && other.kind == kind && other.name == name;

  @override
  int get hashCode => Object.hash(kind, name);

  @override
  String toString() => 'AudioOutput(${kind.name}, $name)';
}
