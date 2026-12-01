// WI-034 session 1: the shared Album controller (S-20) on the seeded
// library of WI-023 (24 fictional albums of 10 tracks), and the
// CollectionPlayer behind its Play, Shuffle and track taps: every queue
// carries the album as its source (WI-055).
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/data/drift_album_repository.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/collection_player.dart';

import '../../data/seeded_library.dart';

/// One call [CollectionPlayer] made: shuffle set, or tracks played.
sealed class _Call {
  const _Call();
}

final class _Shuffle extends _Call {
  const _Shuffle(this.enabled);
  final bool enabled;

  @override
  bool operator ==(Object other) =>
      other is _Shuffle && other.enabled == enabled;

  @override
  int get hashCode => enabled.hashCode;

  @override
  String toString() => 'shuffle($enabled)';
}

final class _Play extends _Call {
  const _Play(this.ids, this.startIndex, this.source);
  final List<MediaId> ids;
  final int startIndex;
  final PlaySource source;

  @override
  bool operator ==(Object other) =>
      other is _Play &&
      other.startIndex == startIndex &&
      other.source == source &&
      _sameIds(other.ids, ids);

  @override
  int get hashCode => Object.hash(startIndex, source, Object.hashAll(ids));

  @override
  String toString() => 'play(${ids.length} tracks from $startIndex, $source)';
}

bool _sameIds(List<MediaId> a, List<MediaId> b) =>
    a.length == b.length &&
    [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((same) => same);

/// A [CollectionPlayer] over recording fakes.
CollectionPlayer _recording(List<_Call> calls, {math.Random? random}) =>
    CollectionPlayer(
      playTracks: (tracks, {startIndex = 0, source = PlaySource.other}) async =>
          calls.add(_Play([for (final t in tracks) t.id], startIndex, source)),
      setShuffle: (enabled) async => calls.add(_Shuffle(enabled)),
      random: random ?? math.Random(1),
    );

List<MediaId> _ids(List<Track> tracks) => [for (final t in tracks) t.id];

void main() {
  group('CollectionPlayer', () {
    final tracks = [for (var n = 0; n < 10; n++) seedTrack(0, n)];
    final source = AlbumPlaySource(seedAlbumId(0));

    test('Play: shuffle off, then the songs from the first, with the '
        'source', () async {
      final calls = <_Call>[];
      await _recording(calls).play(tracks, source);
      expect(calls, [const _Shuffle(false), _Play(_ids(tracks), 0, source)]);
    });

    test('Shuffle: shuffle on, then the songs from a random one', () async {
      final calls = <_Call>[];
      final starts = <int>{};
      final random = math.Random(7);
      for (var i = 0; i < 40; i++) {
        calls.clear();
        await _recording(calls, random: random).shuffle(tracks, source);
        expect(calls, hasLength(2));
        expect(calls.first, const _Shuffle(true));
        final play = calls.last as _Play;
        expect(play.ids, _ids(tracks));
        expect(play.source, source);
        expect(play.startIndex, inInclusiveRange(0, 9));
        starts.add(play.startIndex);
      }
      // Not always the first song.
      expect(starts.length, greaterThan(3));
    });

    test('a tapped song: the songs from it, shuffle left as it is', () async {
      final calls = <_Call>[];
      await _recording(calls).playFrom(tracks, tracks[3], source);
      expect(calls, [_Play(_ids(tracks), 3, source)]);
    });

    test('nothing for an empty list or a song not in it', () async {
      final calls = <_Call>[];
      final player = _recording(calls);
      await player.play(const [], source);
      await player.shuffle(const [], source);
      await player.playFrom(tracks, seedTrack(1, 0), source);
      expect(calls, isEmpty);
    });
  });

  group('AlbumController', () {
    late AppDatabase db;
    late ProviderContainer container;
    late List<_Call> calls;

    ProviderContainer containerFor(List<Override> overrides) {
      final created = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db), ...overrides],
        retry: (_, _) => null,
      );
      addTearDown(created.dispose);
      return created;
    }

    setUp(() async {
      db = await openSeededLibrary();
      calls = [];
      container = containerFor([
        collectionPlayerProvider.overrideWithValue(_recording(calls)),
      ]);
    });

    tearDown(() => db.close());

    /// The album [id]'s content once loaded and [where] holds.
    Future<AlbumContent?> content(
      MediaId id, {
      bool Function(AlbumContent?)? where,
    }) async {
      final provider = albumControllerProvider(id);
      final sub = container.listen(provider, (_, _) {});
      addTearDown(sub.close);
      for (var i = 0; i < 500; i++) {
        final value = container.read(provider);
        if (value is AsyncError) {
          Error.throwWithStackTrace(value.error!, value.stackTrace!);
        }
        if (value is AsyncData<AlbumContent?> &&
            (where == null || where(value.value))) {
          return value.value;
        }
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      fail('album $id did not load');
    }

    test('the album and its tracks in album order (disc, number, title), '
        'with the length added up', () async {
      final album = (await content(seedAlbumId(0)))!;
      expect(album.album.title, 'Low Tide Radio');
      expect(album.album.artist, 'Mira Solanke');
      expect(album.album.year, 2010);
      expect(_ids(album.tracks), [
        for (var n = 0; n < 10; n++) seedTrackId(0, n),
      ]);
      // 151 … 160 s.
      expect(album.length, const Duration(seconds: 1555));

      // Album 3: two discs, each numbered from 1.
      final discs = (await content(seedAlbumId(3)))!;
      expect(_ids(discs.tracks), [
        for (var n = 0; n < 10; n++) seedTrackId(3, n),
      ]);
    });

    test('a gone album reads as null; it follows a rescan that removes '
        'its tracks', () async {
      expect(await content(MediaId.mediaStore(99999)), isNull);

      final id = seedAlbumId(1);
      expect(await content(id), isNotNull);
      final tracks = DriftTrackRepository(db);
      for (var n = 0; n < 10; n++) {
        await tracks.delete(seedTrackId(1, n));
      }
      await DriftAlbumRepository(db).delete(id);
      expect(await content(id, where: (c) => c == null), isNull);
    });

    test('Play, Shuffle and a tapped track start the album with the album '
        'as the source', () async {
      final id = seedAlbumId(0);
      final album = (await content(id))!;
      final controller = container.read(albumControllerProvider(id).notifier);
      final source = AlbumPlaySource(id);

      await controller.play();
      expect(calls, [
        const _Shuffle(false),
        _Play(_ids(album.tracks), 0, source),
      ]);

      calls.clear();
      await controller.shuffle();
      expect(calls.first, const _Shuffle(true));
      expect((calls.last as _Play).source, source);
      expect((calls.last as _Play).ids, _ids(album.tracks));

      calls.clear();
      await controller.playTrack(album.tracks[6]);
      expect(calls, [_Play(_ids(album.tracks), 6, source)]);
    });

    test('before the album loads, the buttons do nothing', () async {
      final controller = container.read(
        albumControllerProvider(seedAlbumId(0)).notifier,
      );
      await controller.play();
      await controller.shuffle();
      expect(calls, isEmpty);
    });
  });
}
