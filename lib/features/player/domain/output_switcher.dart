// Android's output switcher (WI-044 session 2: "Choose another device" on
// the Output sheet, S-37). Pure Dart.

/// How the switcher was opened; each Android version has its own supported
/// way (owner guidance 2026-12-02).
enum OutputSwitcherPath {
  /// `MediaRouter2.showSystemOutputSwitcher()`, Android 14 (API 34) and up.
  mediaRouter,

  /// System UI's media output dialog for this app, Android 12–13.
  systemUi,

  /// Settings' media output panel for this app, Android 11.
  settingsPanel,

  /// Android's Bluetooth settings: the last fallback, so the row never does
  /// nothing.
  bluetoothSettings,
}

/// Opens the system's output switcher, where the user moves this app's
/// sound to another output (Android lets no app do that itself). A port;
/// the app's is the Kotlin `OutputPlugin`, tests use a fake.
abstract interface class OutputSwitcher {
  /// Opens it and answers which way it was opened; throws when the phone
  /// has none of them.
  Future<OutputSwitcherPath> show();
}
