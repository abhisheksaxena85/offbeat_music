// Smart playlists for the screens (WI-047): the watched rule, the songs it
// gives (none without a rule, a saved rule taking over), the editor's
// preview, and saving a smart playlist with its rule in one transaction.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_smart_playlist_rule_repository.dart';
import 'package:offbeat_music/features/playlists/data/smart_playlist_engine.dart';
import 'package:offbeat_music/features/playlists/data/smart_playlist_providers.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule_repository.dart';

import '../../library/data/seeded_library.dart';

/// "Late shift", the seed's smart playlist (no rule yet).
const int _lateShift = 4;

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await openSeededLibrary();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        smartPlaylistClockProvider.overrideWithValue(
          () => seedStart.add(const Duration(days: 30)),
        ),
      ],
      retry: (_, _) => null,
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// The value of [provider] once loaded and [where] holds.
  Future<T> valueOf<T>(
    ProviderListenable<AsyncValue<T>> provider, {
    bool Function(T)? where,
  }) async {
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    for (var i = 0; i < 500; i++) {
      final value = container.read(provider);
      if (value is AsyncError<T>) {
        Error.throwWithStackTrace(value.error, value.stackTrace);
      }
      if (value is AsyncData<T> && (where == null || where(value.value))) {
        return value.value;
      }
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    fail('$provider did not load');
  }

  test(
    'no rule: no songs; a saved rule, then a changed one, take over',
    () async {
      expect(
        await valueOf(smartPlaylistTracksProvider(_lateShift)),
        SmartPlaylistResult.empty,
      );
      final rules = DriftSmartPlaylistRuleRepository(db);
      await rules.save(
        SmartPlaylistRule(
          playlistId: _lateShift,
          conditions: const [GenreCondition('Indie')],
        ),
      );
      final indie = await valueOf(
        smartPlaylistTracksProvider(_lateShift),
        where: (r) => r.matched > 0,
      );
      expect(indie.matched, 60);
      expect(indie.tracks.first.id, seedTrackId(20, 9)); // Newest first.

      await rules.save(
        SmartPlaylistRule(
          playlistId: _lateShift,
          conditions: const [LikedCondition()],
          limit: 2,
        ),
      );
      final liked = await valueOf(
        smartPlaylistTracksProvider(_lateShift),
        where: (r) => r.matched == 4,
      );
      expect(liked.tracks, hasLength(2));

      await rules.delete(_lateShift);
      expect(
        await valueOf(
          smartPlaylistTracksProvider(_lateShift),
          where: (r) => r.matched == 0,
        ),
        SmartPlaylistResult.empty,
      );
    },
  );

  test('the rule provider follows saves and deletes', () async {
    expect(await valueOf(smartPlaylistRuleProvider(_lateShift)), isNull);
    final rule = SmartPlaylistRule(
      playlistId: _lateShift,
      match: SmartMatch.any,
      conditions: const [AddedWithinCondition(10, PeriodUnit.days)],
      sort: SmartSort.random,
    );
    await DriftSmartPlaylistRuleRepository(db).save(rule);
    expect(
      await valueOf(
        smartPlaylistRuleProvider(_lateShift),
        where: (r) => r != null,
      ),
      rule,
    );
  });

  test('the preview counts a rule not saved yet, with the clock', () async {
    final preview = await valueOf(
      smartPlaylistPreviewProvider(
        SmartPlaylistRule(
          playlistId: 0,
          conditions: const [AddedWithinCondition(10, PeriodUnit.days)],
        ),
      ),
    );
    expect(preview.matched, 40); // Albums 20–23.
  });

  test('create: a smart playlist and its rule; update: the name and the '
      'rule', () async {
    final editing = container.read(smartPlaylistEditingProvider);
    final created = await editing.create(
      name: 'Rainy evenings',
      match: SmartMatch.all,
      conditions: const [
        GenreCondition('Indie'),
        PlayCountCondition(CountComparison.fewerThan, 5),
      ],
      limit: 50,
    );
    expect(created.isSmart, isTrue);
    expect(created.name, 'Rainy evenings');
    final rules = DriftSmartPlaylistRuleRepository(db);
    expect(
      await rules.forPlaylist(created.id),
      SmartPlaylistRule(
        playlistId: created.id,
        conditions: const [
          GenreCondition('Indie'),
          PlayCountCondition(CountComparison.fewerThan, 5),
        ],
        limit: 50,
      ),
    );

    final changed = SmartPlaylistRule(
      playlistId: created.id,
      match: SmartMatch.any,
      conditions: const [LikedCondition()],
      sort: SmartSort.title,
    );
    await editing.update(created, name: 'Liked, A to Z', rule: changed);
    final stored = await DriftPlaylistRepository(db).byId(created.id);
    expect(stored!.name, 'Liked, A to Z');
    expect(stored.isSmart, isTrue);
    expect(await rules.forPlaylist(created.id), changed);
  });

  test('a rule that cannot be saved leaves no playlist behind', () async {
    final before = (await DriftPlaylistRepository(db).all()).length;
    final editing = SmartPlaylistEditing(
      db,
      DriftPlaylistRepository(db),
      _FailingRules(),
    );
    await expectLater(
      editing.create(
        name: 'Never',
        match: SmartMatch.all,
        conditions: const [],
      ),
      throwsA(isA<StateError>()),
    );
    expect(await DriftPlaylistRepository(db).all(), hasLength(before));
  });
}

final class _FailingRules implements SmartPlaylistRuleRepository {
  @override
  Future<void> save(SmartPlaylistRule rule) async =>
      throw StateError('disk full');

  @override
  Future<bool> delete(int playlistId) async => false;

  @override
  Future<SmartPlaylistRule?> forPlaylist(int playlistId) async => null;

  @override
  Stream<SmartPlaylistRule?> watchForPlaylist(int playlistId) =>
      Stream.value(null);
}
