// The phone's file server for casting (WI-062, ADR-013): a Cast receiver
// fetches the queued songs and their pictures from it over the Wi-Fi. Pure
// Dart; the app's is the Kotlin `CastServerPlugin`, tests use a fake.

/// What a served file is.
enum CastMediaKind { audio, image }

/// A file to serve: [key] names it in its URL (letters, digits, `-`, `_`),
/// [source] is where it is on the phone (a `content://` URI or a file).
final class CastMediaEntry {
  const CastMediaEntry({
    required this.key,
    required this.source,
    this.kind = CastMediaKind.audio,
  });

  final String key;
  final Uri source;
  final CastMediaKind kind;

  @override
  bool operator ==(Object other) =>
      other is CastMediaEntry &&
      other.key == key &&
      other.source == source &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(key, source, kind);

  @override
  String toString() => 'CastMediaEntry($key, $source, ${kind.name})';
}

/// How an entry is served: its URL and type, or that the receiver cannot
/// play it ([castable] false: a format the Default Media Receiver does not
/// play, such as ALAC, or a file that cannot be read; then [url] is null).
final class CastServedMedia {
  const CastServedMedia({
    required this.key,
    required this.contentType,
    required this.castable,
    this.url,
  });

  final String key;
  final String contentType;
  final bool castable;
  final Uri? url;

  @override
  bool operator ==(Object other) =>
      other is CastServedMedia &&
      other.key == key &&
      other.contentType == contentType &&
      other.castable == castable &&
      other.url == url;

  @override
  int get hashCode => Object.hash(key, contentType, castable, url);

  @override
  String toString() =>
      'CastServedMedia($key, $contentType, castable: $castable, $url)';
}

/// Thrown by [CastMediaServer.start] when the phone has no Wi-Fi address.
final class CastServerUnavailable implements Exception {
  const CastServerUnavailable(this.reason);
  final String reason;

  @override
  String toString() => 'CastServerUnavailable($reason)';
}

/// The file server. Runs only between [start] and [stop] (while a cast
/// session is active); each start makes a new random token, so URLs from an
/// earlier session stop working.
abstract interface class CastMediaServer {
  /// Starts on the phone's Wi-Fi address (running already: nothing);
  /// throws [CastServerUnavailable] when there is none.
  Future<void> start();

  /// Makes [entries] the served set (replacing the earlier one) and answers
  /// how each is served, by key.
  Future<Map<String, CastServedMedia>> serve(List<CastMediaEntry> entries);

  /// Stops: nothing is served any more. Stopped already: nothing.
  Future<void> stop();
}
