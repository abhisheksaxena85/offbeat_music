// WI-035 session 1: the shared Playlist controller (S-21) on the seeded
// library of WI-023 ("Monday, gently" = playlist 1, the first four songs of
// album 0; four liked songs in the library): the route ids it reads, the
// orders Studio offers, Play / Shuffle / a row in the order shown with the
// list as the queue's source (WI-055), reorder (also past an entry whose
// song left the library), remove and undo for a playlist and Liked songs.
// WI-047: a smart playlist's songs from its rule; Select mode's bulk
// remove and undo.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/collection_player.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_parts.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_smart_playlist_rule_repository.dart';
import 'package:offbeat_music/features/playlists/domain/like.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';

import '../../data/seeded_library.dart';

const int _monday = 1;

/// What the recording [CollectionPlayer] was asked to play.
typedef _Played = ({List<MediaId> ids, int start, PlaySource source});

void main() {
  group('PlaylistSubject.parse', () {
    test('a number, liked, mix:<id>; anything else is nothing', () {
      expect(PlaylistSubject.parse('7'), isA<AppPlaylistRef>());
      expect((PlaylistSubject.parse('7')! as AppPlaylistRef).id, 7);
      expect(PlaylistSubject.parse('liked'), isA<LikedSongsRef>());
      expect(
        (PlaylistSubject.parse('mix:genre:jazz')! as DailyMixRef).mixId,
        'genre:jazz',
      );
      for (final id in ['', '-1', '007', 'mix:', 'ms:3', 'Liked']) {
        expect(PlaylistSubject.parse(id), isNull, reason: id);
      }
    });
  });

  group('PlaylistCover.mosaicAlbums', () {
    test('the first four different albums, in order', () {
      final tracks = [
        seedTrack(0, 0),
        seedTrack(0, 1),
        seedTrack(5, 0),
        seedTrack(0, 2),
        seedTrack(2, 0),
        seedTrack(9, 0),
        seedTrack(11, 0),
      ];
      expect(PlaylistCover.mosaicAlbums(tracks), [
        seedAlbumId(0),
        seedAlbumId(5),
        seedAlbumId(2),
        seedAlbumId(9),
      ]);
      expect(PlaylistCover.mosaicAlbums(tracks.take(2)), [seedAlbumId(0)]);
    });
  });

  group('PlaylistController', () {
    late AppDatabase db;
    late ProviderContainer container;
    late List<_Played> played;
    late List<bool> shuffles;

    setUp(() async {
      db = await openSeededLibrary();
      played = [];
      shuffles = [];
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          collectionPlayerProvider.overrideWithValue(
            CollectionPlayer(
              playTracks:
                  (tracks, {startIndex = 0, source = PlaySource.other}) async =>
                      played.add((
                        ids: [for (final t in tracks) t.id],
                        start: startIndex,
                        source: source,
                      )),
              setShuffle: (enabled) async => shuffles.add(enabled),
              random: math.Random(1),
            ),
          ),
        ],
        retry: (_, _) => null,
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    /// The list [id]'s content once loaded and [where] holds.
    Future<PlaylistContent?> content(
      String id, {
      bool Function(PlaylistContent?)? where,
    }) async {
      final provider = playlistControllerProvider(id);
      final sub = container.listen(provider, (_, _) {});
      addTearDown(sub.close);
      for (var i = 0; i < 500; i++) {
        final value = container.read(provider);
        if (value is AsyncError) {
          Error.throwWithStackTrace(value.error!, value.stackTrace!);
        }
        if (value is AsyncData<PlaylistContent?> &&
            (where == null || where(value.value))) {
          return value.value;
        }
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      fail('playlist $id did not load');
    }

    PlaylistController controller(String id) =>
        container.read(playlistControllerProvider(id).notifier);

    List<MediaId> ids(PlaylistContent content, [PlaylistSort? sort]) => [
      for (final item in content.itemsIn(sort)) item.track.id,
    ];

    Future<List<String>> stored(int playlistId) async => [
      for (final e in await DriftPlaylistRepository(db).entries(playlistId))
        e.trackId.value,
    ];

    test('an app playlist: its songs in order, with their entries; Studio '
        'offers Custom order first; drag and remove allowed', () async {
      final monday = (await content('$_monday'))!;
      final subject = monday.subject as AppPlaylistSubject;
      expect(subject.playlist.name, 'Monday, gently');
      expect(ids(monday), [for (var n = 0; n < 4; n++) seedTrackId(0, n)]);
      expect(monday.items.first.entry?.position, 0);
      expect(monday.defaultSort, PlaylistSort.custom);
      expect(subject.sorts, [
        PlaylistSort.custom,
        PlaylistSort.alphabetical,
        PlaylistSort.artist,
        PlaylistSort.album,
        PlaylistSort.dateAdded,
      ]);
      expect(subject.source, const PlaylistPlaySource(_monday));
      expect(playlistCanReorder(monday, PlaylistSort.custom), isTrue);
      expect(playlistCanReorder(monday, PlaylistSort.alphabetical), isFalse);
      expect(subject.canRemove, isTrue);
    });

    test('a smart playlist without a rule: no songs, read-only', () async {
      final late = (await content('4'))!;
      expect((late.subject as AppPlaylistSubject).playlist.isSmart, isTrue);
      expect(late.items, isEmpty);
      expect(late.subject.canReorder, isFalse);
      expect(late.subject.canRemove, isFalse);
      expect(late.subject.ruleSort, isNull);
    });

    test(
      'a smart playlist (WI-047): the songs its rule gives, in its sort '
      'and limit, kept current; plays carry the playlist as source',
      () async {
        await DriftSmartPlaylistRuleRepository(db).save(
          SmartPlaylistRule(
            playlistId: 4,
            conditions: const [LikedCondition()],
            sort: SmartSort.title,
            limit: 3,
          ),
        );
        final late = (await content('4', where: (c) => c!.items.isNotEmpty))!;
        expect(late.items, hasLength(3));
        final titles = [for (final item in late.items) item.track.title];
        expect([...titles]..sort(compareText), titles);
        expect(late.items.first.entry, isNull);
        expect(late.items.first.addedAt, late.items.first.track.dateAdded);
        expect(late.subject.source, const PlaylistPlaySource(4));
        expect(late.subject.canRemove, isFalse);
        // Owner decision 2026-12-03: its own order is named by its rule.
        expect(late.subject.ruleSort, SmartSort.title);

        await controller('4').play(null);
        expect(played.single.source, const PlaylistPlaySource(4));
        expect(played.single.ids, ids(late));

        // A fourth and fifth like: still three (the limit), but the list
        // follows the new likes.
        await DriftSmartPlaylistRuleRepository(db).save(
          SmartPlaylistRule(
            playlistId: 4,
            conditions: const [LikedCondition()],
            sort: SmartSort.title,
          ),
        );
        final all = (await content('4', where: (c) => c!.items.length == 4))!;
        expect(all.items, hasLength(4));
        await DriftLikeRepository(
          db,
        ).save(Like(trackId: seedTrackId(2, 2), likedAt: DateTime.utc(2026)));
        final more = (await content('4', where: (c) => c!.items.length == 5))!;
        expect(ids(more), contains(seedTrackId(2, 2)));
      },
    );

    test('removeItems (Select mode\'s Remove): several entries go at once; '
        'undo puts each back at its place', () async {
      final monday = (await content('$_monday'))!;
      final taking = [monday.items[1], monday.items[3]];
      final removals = await controller('$_monday').removeItems(taking);
      expect(removals, hasLength(2));
      expect(removals, everyElement(isA<EntryRemoval>()));
      expect(await stored(_monday), [
        seedTrackId(0, 0).value,
        seedTrackId(0, 2).value,
      ]);
      expect(ids(controller('$_monday').state.value!), [
        seedTrackId(0, 0),
        seedTrackId(0, 2),
      ]);

      await undoRemovals(
        DriftPlaylistRepository(db),
        DriftLikeRepository(db),
        removals.reversed.toList(),
      );
      expect(await stored(_monday), [
        for (var n = 0; n < 4; n++) seedTrackId(0, n).value,
      ]);
    });

    test('removeItems in Liked songs unlikes; undo likes again with the '
        'times; a smart playlist or a mix takes nothing out', () async {
      final liked = (await content('liked'))!;
      final likes = DriftLikeRepository(db);
      final before = [
        for (final item in liked.items) await likes.forTrack(item.track.id),
      ];
      final removals = await controller('liked')
          .removeItems(liked.items.take(2).toList());
      expect(removals, hasLength(2));
      expect(await likes.forTrack(liked.items[0].track.id), isNull);
      expect(await likes.forTrack(liked.items[1].track.id), isNull);

      await undoRemovals(DriftPlaylistRepository(db), likes, removals);
      expect([
        for (final item in liked.items) await likes.forTrack(item.track.id),
      ], before);

      await DriftSmartPlaylistRuleRepository(db).save(
        SmartPlaylistRule(playlistId: 4, conditions: const [LikedCondition()]),
      );
      final smart = (await content('4', where: (c) => c!.items.isNotEmpty))!;
      expect(await controller('4').removeItems(smart.items), isEmpty);
      expect(await likes.forTrack(smart.items.first.track.id), isNotNull);
    });

    test('orders: A to Z by title, artist then title, album then disc and '
        'number; ties keep the playlist order', () async {
      await DriftPlaylistRepository(db)
          .insert(_monday, [seedTrackId(23, 0), seedTrackId(3, 5)]);
      final monday = (await content(
        '$_monday',
        where: (c) => c?.items.length == 6,
      ))!;
      final tracks = monday.tracks;
      List<MediaId> sortedBy(int Function(Track, Track) compare) =>
          [...tracks.indexed]
              .toList()
              .sorted((a, b) {
                final c = compare(a.$2, b.$2);
                return c != 0 ? c : a.$1.compareTo(b.$1);
              })
              .map((e) => e.$2.id)
              .toList();

      expect(
        ids(monday, PlaylistSort.alphabetical),
        sortedBy((a, b) => compareText(a.title, b.title)),
      );
      expect(
        ids(monday, PlaylistSort.artist),
        sortedBy((a, b) {
          final c = compareText(a.artist, b.artist);
          return c != 0 ? c : compareText(a.title, b.title);
        }),
      );
      expect(
        ids(monday, PlaylistSort.album),
        sortedBy((a, b) {
          final c = compareText(a.album, b.album);
          return c != 0 ? c : (a.trackNumber ?? 0) - (b.trackNumber ?? 0);
        }),
      );
      // Date added: the two added now come first, then the seeded ones.
      expect(ids(monday, PlaylistSort.dateAdded).take(2).toSet(), {
        seedTrackId(23, 0),
        seedTrackId(3, 5),
      });
      expect(ids(monday, PlaylistSort.custom), ids(monday));
    });

    test('Play, Shuffle and a row: the songs in the order shown, as the '
        'playlist', () async {
      final monday = (await content('$_monday'))!;
      final az = ids(monday, PlaylistSort.alphabetical);

      await controller('$_monday').play(PlaylistSort.alphabetical);
      await controller('$_monday').shuffle(null);
      await controller('$_monday').playAt(PlaylistSort.alphabetical, 2);

      expect(shuffles, [false, true]);
      expect(played[0].ids, az);
      expect(played[0].start, 0);
      expect(played[1].ids, ids(monday));
      expect(played[2].ids, az);
      expect(played[2].start, 2);
      expect(
        {for (final p in played) p.source},
        {const PlaylistPlaySource(_monday)},
      );
    });

    test('move: shown at once, then stored', () async {
      await content('$_monday');
      final moving = controller('$_monday').move(0, 2);
      expect(
        ids(container.read(playlistControllerProvider('$_monday')).value!),
        [
          seedTrackId(0, 1),
          seedTrackId(0, 2),
          seedTrackId(0, 0),
          seedTrackId(0, 3),
        ],
      );
      await moving;
      expect(await stored(_monday), [
        seedTrackId(0, 1).value,
        seedTrackId(0, 2).value,
        seedTrackId(0, 0).value,
        seedTrackId(0, 3).value,
      ]);
    });

    test('move past an entry whose song left the library: the song lands '
        'right after the one it was dropped below', () async {
      // Stored: 0/0, gone, 0/1, 0/2, 0/3 (the gone one is not shown).
      await db
          .into(db.playlistEntries)
          .insert(
            PlaylistEntriesCompanion.insert(
              playlistId: _monday,
              trackId: 'ms:99999',
              position: 4,
              addedAt: DateTime.utc(2026, 2, 1),
            ),
          );
      final repository = DriftPlaylistRepository(db);
      final gone = (await repository.entries(_monday)).last;
      await repository.move(gone.id, 1);
      final monday = (await content(
        '$_monday',
        where: (c) => c?.items.length == 4,
      ))!;
      expect(ids(monday), [for (var n = 0; n < 4; n++) seedTrackId(0, n)]);

      // 0/3 dropped after 0/0 (shown index 3 → 1).
      await controller('$_monday').move(3, 1);
      expect(await stored(_monday), [
        seedTrackId(0, 0).value,
        seedTrackId(0, 3).value,
        'ms:99999',
        seedTrackId(0, 1).value,
        seedTrackId(0, 2).value,
      ]);
    });

    test(
      'remove and undo: the entry goes, then comes back at its place',
      () async {
        await content('$_monday');
        final removal = await controller('$_monday').remove(null, 1);
        expect(removal, isA<EntryRemoval>());
        expect(await stored(_monday), hasLength(3));

        await controller('$_monday').undo(removal!);
        expect(await stored(_monday), [
          for (var n = 0; n < 4; n++) seedTrackId(0, n).value,
        ]);
      },
    );

    test('remove in A to Z takes out the song shown at that index', () async {
      final monday = (await content('$_monday'))!;
      final az = monday.itemsIn(PlaylistSort.alphabetical);
      await controller('$_monday').remove(PlaylistSort.alphabetical, 0);
      expect(await stored(_monday), isNot(contains(az.first.track.id.value)));
    });

    test('undo after the playlist was deleted does nothing', () async {
      await content('$_monday');
      final removal = await controller('$_monday').remove(null, 0);
      await DriftPlaylistRepository(db).delete(_monday);
      await controller('$_monday').undo(removal!);
      expect(await stored(_monday), isEmpty);
    });

    test(
      'Liked songs: newest like first, Date added first among the '
      'orders, no drag; remove unlikes, undo likes again with its time',
      () async {
        final liked = (await content('liked'))!;
        expect(liked.subject, const LikedSongsSubject());
        expect(ids(liked), [
          seedTrackId(23, 9),
          seedTrackId(9, 1),
          seedTrackId(4, 4),
          seedTrackId(0, 0),
        ]);
        expect(liked.defaultSort, PlaylistSort.dateAdded);
        expect(ids(liked, PlaylistSort.dateAdded), ids(liked));
        expect(playlistCanReorder(liked, PlaylistSort.dateAdded), isFalse);
        expect(liked.subject.source, PlaySource.liked);

        final likes = DriftLikeRepository(db);
        final before = await likes.forTrack(seedTrackId(9, 1));
        final removal = await controller('liked').remove(null, 1);
        expect(removal, isA<LikeRemoval>());
        expect(await likes.forTrack(seedTrackId(9, 1)), isNull);

        await controller('liked').undo(removal!);
        expect(await likes.forTrack(seedTrackId(9, 1)), before);
      },
    );

    test('a playlist that is not there, and an id that names nothing: '
        'null', () async {
      expect(await content('999'), isNull);
      expect(await content('nothing'), isNull);
    });

    test('a mix not among today\'s is null (a mix in the app: '
        'studio_playlist_test)', () async {
      expect(await content('mix:genre:no such genre'), isNull);
    });
  });
}

extension<T> on List<T> {
  List<T> sorted(int Function(T, T) compare) => [...this]..sort(compare);
}
