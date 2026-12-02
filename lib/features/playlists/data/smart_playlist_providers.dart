import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/playlist.dart';
import '../domain/playlist_repository.dart';
import '../domain/smart_playlist_rule.dart';
import '../domain/smart_playlist_rule_repository.dart';
import 'drift_smart_playlist_rule_repository.dart';
import 'like_providers.dart';
import 'smart_playlist_engine.dart';

part 'smart_playlist_providers.g.dart';

// Smart playlists for the screens (WI-047): the stored rules, the songs
// they give (kept current) and saving a smart playlist with its rules in
// one step.

/// "Now" for "Added within" (tests replace it).
@Riverpod(keepAlive: true)
DateTime Function() smartPlaylistClock(Ref ref) => DateTime.now;

@Riverpod(keepAlive: true)
SmartPlaylistRuleRepository smartPlaylistRuleRepository(Ref ref) =>
    DriftSmartPlaylistRuleRepository(ref.watch(appDatabaseProvider));

/// The rule of the smart playlist [playlistId]; null when it has none.
@riverpod
Stream<SmartPlaylistRule?> smartPlaylistRule(Ref ref, int playlistId) =>
    ref.watch(smartPlaylistRuleRepositoryProvider).watchForPlaylist(playlistId);

/// The songs of the smart playlist [playlistId] as its rule gives them
/// (sorted, cut to its limit), kept current; none while it has no rule.
@riverpod
Stream<SmartPlaylistResult> smartPlaylistTracks(
  Ref ref,
  int playlistId,
) async* {
  // A saved rule rebuilds this provider, which drops the old query.
  final rule = await ref.watch(smartPlaylistRuleProvider(playlistId).future);
  if (rule == null) {
    yield SmartPlaylistResult.empty;
    return;
  }
  yield* watchSmartPlaylistRule(
    ref.watch(appDatabaseProvider),
    rule,
    clock: ref.watch(smartPlaylistClockProvider),
  );
}

/// The songs a rule being edited gives (S-52's live count and list),
/// before it is saved: [rule]'s playlist id only seeds the random sort.
@riverpod
Stream<SmartPlaylistResult> smartPlaylistPreview(
  Ref ref,
  SmartPlaylistRule rule,
) => watchSmartPlaylistRule(
  ref.watch(appDatabaseProvider),
  rule,
  clock: ref.watch(smartPlaylistClockProvider),
);

/// Saves smart playlists: the playlist and its rule in one transaction.
final class SmartPlaylistEditing {
  SmartPlaylistEditing(this._db, this._playlists, this._rules);

  final AppDatabase _db;
  final PlaylistRepository _playlists;
  final SmartPlaylistRuleRepository _rules;

  /// Creates a smart playlist called [name] with these rules; returns it.
  Future<Playlist> create({
    required String name,
    required SmartMatch match,
    required List<SmartCondition> conditions,
    int? limit,
    SmartSort sort = SmartSort.newestFirst,
  }) => _db.transaction(() async {
    final playlist = await _playlists.create(name: name, isSmart: true);
    await _rules.save(
      SmartPlaylistRule(
        playlistId: playlist.id,
        match: match,
        conditions: conditions,
        limit: limit,
        sort: sort,
      ),
    );
    return playlist;
  });

  /// Renames [playlist] to [name] (when it changed) and replaces its rule
  /// with [rule].
  Future<void> update(
    Playlist playlist, {
    required String name,
    required SmartPlaylistRule rule,
  }) => _db.transaction(() async {
    if (name != playlist.name) {
      await _playlists.update(
        Playlist(
          id: playlist.id,
          name: name,
          description: playlist.description,
          coverPath: playlist.coverPath,
          isSmart: true,
          createdAt: playlist.createdAt,
          updatedAt: playlist.updatedAt,
        ),
      );
    }
    await _rules.save(rule);
  });
}

@riverpod
SmartPlaylistEditing smartPlaylistEditing(Ref ref) => SmartPlaylistEditing(
  ref.watch(appDatabaseProvider),
  ref.watch(playlistRepositoryProvider),
  ref.watch(smartPlaylistRuleRepositoryProvider),
);
