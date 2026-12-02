import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/smart_playlist_rule.dart';
import '../domain/smart_playlist_rule_repository.dart';
import 'smart_condition_json.dart';

/// [SmartPlaylistRuleRepository] on the `smart_playlist_rules` table; the
/// conditions are stored as JSON (`smart_condition_json.dart`).
class DriftSmartPlaylistRuleRepository implements SmartPlaylistRuleRepository {
  DriftSmartPlaylistRuleRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> save(SmartPlaylistRule rule) => _db.transaction(() async {
    final playlist = await (_db.select(
      _db.playlists,
    )..where((p) => p.id.equals(rule.playlistId))).getSingleOrNull();
    if (playlist == null) {
      throw ArgumentError.value(
        rule.playlistId,
        'rule.playlistId',
        'No such playlist',
      );
    }
    await _db
        .into(_db.smartPlaylistRules)
        .insertOnConflictUpdate(
          SmartPlaylistRulesCompanion.insert(
            playlistId: Value(rule.playlistId),
            match: rule.match.name,
            conditionsJson: jsonEncode(encodeSmartConditions(rule.conditions)),
            songLimit: Value(rule.limit),
            sort: rule.sort.name,
          ),
        );
  });

  @override
  Future<SmartPlaylistRule?> forPlaylist(int playlistId) async {
    final row = await _byPlaylist(playlistId).getSingleOrNull();
    return row == null ? null : _read(row);
  }

  @override
  Stream<SmartPlaylistRule?> watchForPlaylist(int playlistId) =>
      _byPlaylist(playlistId)
          .watchSingleOrNull()
          .map((row) => row == null ? null : _read(row));

  SimpleSelectStatement<$SmartPlaylistRulesTable, SmartPlaylistRuleRow>
  _byPlaylist(int playlistId) =>
      _db.select(_db.smartPlaylistRules)
        ..where((r) => r.playlistId.equals(playlistId));

  static SmartPlaylistRule _read(SmartPlaylistRuleRow row) => SmartPlaylistRule(
    playlistId: row.playlistId,
    match: SmartMatch.values.byName(row.match),
    conditions: decodeSmartConditions(jsonDecode(row.conditionsJson)),
    limit: row.songLimit,
    sort: SmartSort.values.byName(row.sort),
  );

  @override
  Future<bool> delete(int playlistId) async {
    final removed = await (_db.delete(
      _db.smartPlaylistRules,
    )..where((r) => r.playlistId.equals(playlistId))).go();
    return removed > 0;
  }
}
