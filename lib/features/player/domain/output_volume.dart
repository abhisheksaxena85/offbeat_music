// The phone's media volume (WI-044: the Output sheet's slider, S-37).
// Pure Dart.

/// Android's music stream volume: [step] of [maxStep] (0 is silent).
final class OutputVolume {
  const OutputVolume(this.step, this.maxStep)
    : assert(maxStep > 0),
      assert(step >= 0 && step <= maxStep);

  final int step;
  final int maxStep;

  /// How loud, 0–1.
  double get fraction => step / maxStep;

  /// How loud in whole percent, as a screen reader says it.
  int get percent => (fraction * 100).round();

  @override
  bool operator ==(Object other) =>
      other is OutputVolume && other.step == step && other.maxStep == maxStep;

  @override
  int get hashCode => Object.hash(step, maxStep);

  @override
  String toString() => 'OutputVolume($step / $maxStep)';
}

/// Reads and sets the phone's media volume (a port; the app's is the
/// Kotlin `OutputPlugin`, tests use a fake).
abstract interface class OutputVolumeControl {
  /// The volume now and on every change, from this app or from the
  /// phone's own buttons.
  Stream<OutputVolume> watch();

  /// Sets the volume to [step] (clamped to 0 … max), without the system's
  /// volume panel.
  Future<void> set(int step);
}
