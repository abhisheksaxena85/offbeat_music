import 'smart_playlist_rule.dart';

/// Stores the rules of smart playlists (S-52; ADR-004), one per playlist.
/// `smart_playlist_engine.dart` (WI-047) turns them into track lists.
abstract interface class SmartPlaylistRuleRepository {
  /// Adds [rule], or replaces the rule of its playlist.
  ///
  /// Throws [ArgumentError] when there is no playlist with its id.
  Future<void> save(SmartPlaylistRule rule);

  /// The rule of the playlist with [playlistId], or null when it has none.
  Future<SmartPlaylistRule?> forPlaylist(int playlistId);

  /// [forPlaylist], kept current (WI-047): a new value whenever the rule is
  /// saved or removed.
  Stream<SmartPlaylistRule?> watchForPlaylist(int playlistId);

  /// Removes the rule of the playlist with [playlistId]. Returns false when
  /// it had none. Deleting the playlist removes its rule too.
  Future<bool> delete(int playlistId);
}
