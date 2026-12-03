// The Cast receiver's player (WI-062, ADR-013), as the cast engine drives
// it. Pure Dart; the app's wraps flutter_chrome_cast's remote media client,
// tests use a fake.

/// One song sent to the receiver.
final class RemoteItem {
  const RemoteItem({
    required this.url,
    required this.contentType,
    required this.title,
    this.artist,
    this.album,
    this.artUrl,
    this.duration,
  });

  /// Where the receiver fetches it (the phone's file server).
  final Uri url;
  final String contentType;
  final String title;
  final String? artist;
  final String? album;
  final Uri? artUrl;
  final Duration? duration;

  @override
  bool operator ==(Object other) =>
      other is RemoteItem &&
      other.url == url &&
      other.contentType == contentType &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.artUrl == artUrl &&
      other.duration == duration;

  @override
  int get hashCode =>
      Object.hash(url, contentType, title, artist, album, artUrl, duration);

  @override
  String toString() => 'RemoteItem($title, $url)';
}

/// What the receiver's player is doing.
enum RemotePlayerState { idle, loading, buffering, playing, paused }

/// Why the receiver's player is idle.
enum RemoteIdleReason { none, finished, cancelled, interrupted, error }

/// One status of the receiver's player.
final class RemoteStatus {
  const RemoteStatus(
    this.state, {
    this.currentUrl,
    this.idleReason = RemoteIdleReason.none,
    this.duration,
  });

  static const idle = RemoteStatus(RemotePlayerState.idle);

  final RemotePlayerState state;

  /// The URL of the song it is on, null when none.
  final Uri? currentUrl;
  final RemoteIdleReason idleReason;
  final Duration? duration;

  @override
  bool operator ==(Object other) =>
      other is RemoteStatus &&
      other.state == state &&
      other.currentUrl == currentUrl &&
      other.idleReason == idleReason &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(state, currentUrl, idleReason, duration);

  @override
  String toString() =>
      'RemoteStatus(${state.name}, $currentUrl, ${idleReason.name})';
}

/// The receiver's player. Positions are whole seconds where the Cast plugin
/// sends them so (load, seek).
abstract interface class RemotePlayer {
  RemoteStatus get status;
  Stream<RemoteStatus> get statuses;

  /// The position in the current song, as last reported (about twice a
  /// second while playing).
  Duration get position;
  Stream<Duration> get positions;

  /// Replaces the receiver's queue with [items] and starts at the first, at
  /// [position]; plays when [play], else stays paused. [repeatOne] makes
  /// the receiver repeat the song.
  Future<void> load(
    List<RemoteItem> items, {
    Duration position = Duration.zero,
    bool play = false,
    bool repeatOne = false,
  });

  /// Adds [items] at the end of the receiver's queue; they play after the
  /// current song.
  Future<void> append(List<RemoteItem> items);

  Future<void> play();
  Future<void> pause();

  /// Moves within the current song, keeping play or pause.
  Future<void> seek(Duration position);

  /// Playback rate, 1.0 = normal.
  Future<void> setRate(double rate);

  /// Stops the receiver's playback (the session stays).
  Future<void> stop();
}
