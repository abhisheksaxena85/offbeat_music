import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/media_id.dart';

/// Regroups the songs named by WAV tags (ADR-015, WI-057): every stored
/// track whose artist id is `wav:` (set by the scan, `applyWavTags`) joins
/// the smallest artist id of the songs with that exact file artist name
/// whose id is not `wav:` (MediaStore's group of that name), else all `wav:`
/// songs with that name get `wav:<n>`, n the smallest MediaStore id among
/// them. Writes only the tracks whose id changes, in one transaction, and
/// returns how many. Tag edits are not looked at: they apply on top of the
/// file grouping (ADR-010).
Future<int> groupWavArtists(AppDatabase db) async {
  final named = await db
      .customSelect(
        "SELECT id, artist, artist_id FROM tracks WHERE artist_id LIKE 'wav:%'",
        readsFrom: {db.tracks},
      )
      .get();
  if (named.isEmpty) return 0;

  // The smallest MediaStore id per name among the `wav:` songs.
  final own = <String, int>{};
  for (final row in named) {
    final number = _number(row.read<String>('id'));
    if (number == null) continue;
    own.update(
      row.read<String>('artist'),
      (n) => math.min(n, number),
      ifAbsent: () => number,
    );
  }

  // The group of each name among the other songs.
  final joined = <String, String>{};
  final names = own.keys.toList();
  for (var start = 0; start < names.length; start += _chunk) {
    final chunk = names.sublist(start, math.min(start + _chunk, names.length));
    final rows = await db
        .customSelect(
          'SELECT artist, MIN(artist_id) AS group_id FROM tracks '
          "WHERE artist_id NOT LIKE 'wav:%' "
          'AND artist IN (${List.filled(chunk.length, '?').join(', ')}) '
          'GROUP BY artist',
          variables: [for (final name in chunk) Variable.withString(name)],
          readsFrom: {db.tracks},
        )
        .get();
    for (final row in rows) {
      joined[row.read<String>('artist')] = row.read<String>('group_id');
    }
  }

  final moves = <String, List<String>>{};
  for (final row in named) {
    final artist = row.read<String>('artist');
    final ownNumber = own[artist];
    if (ownNumber == null) continue;
    final target =
        joined[artist] ?? MediaId(MediaSource.wav, '$ownNumber').value;
    if (target != row.read<String>('artist_id')) {
      (moves[target] ??= []).add(row.read<String>('id'));
    }
  }
  if (moves.isEmpty) return 0;

  var moved = 0;
  await db.transaction(() async {
    for (final MapEntry(key: target, value: ids) in moves.entries) {
      for (var start = 0; start < ids.length; start += _chunk) {
        final chunk = ids.sublist(start, math.min(start + _chunk, ids.length));
        moved += await db.customUpdate(
          'UPDATE tracks SET artist_id = ? '
          'WHERE id IN (${List.filled(chunk.length, '?').join(', ')})',
          variables: [
            Variable.withString(target),
            for (final id in chunk) Variable.withString(id),
          ],
          updates: {db.tracks},
          updateKind: UpdateKind.update,
        );
      }
    }
  });
  return moved;
}

/// Ids per `IN (...)` list, well under SQLite's variable limit.
const int _chunk = 500;

/// The number of a MediaStore track id (`ms:42` → 42); null for others.
int? _number(String id) {
  final mediaId = MediaId.tryParse(id);
  if (mediaId == null || mediaId.source != MediaSource.mediaStore) return null;
  return int.parse(mediaId.sourceId);
}
