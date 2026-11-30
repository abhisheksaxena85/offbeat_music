/// What plays after the end of an item, as the repeat button shows it
/// (WI-025). Pure Dart.
enum RepeatMode {
  /// The next item; playback ends after the last.
  off,

  /// The next item, and the first after the last.
  all,

  /// The same item again.
  one;

  /// The mode one tap on the repeat button moves to: off → all → one → off.
  RepeatMode get next => values[(index + 1) % values.length];
}
