// Keeping the screen on (WI-044: Car mode, S-40). Pure Dart.

/// Keeps the phone's screen from turning off while the app is in front. A
/// port; the app's is the Kotlin `ScreenPlugin`, tests use a fake.
abstract interface class ScreenAwake {
  /// Keeps the screen on ([on]) or lets it turn off again as set in the
  /// phone's settings.
  Future<void> keepOn(bool on);
}
