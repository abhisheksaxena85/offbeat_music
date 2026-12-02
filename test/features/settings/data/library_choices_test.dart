// WI-040 session 1: the Library's choices (list, order per list, layout)
// in the settings store, one set per mode (carried over from WI-033 / 039).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

void main() {
  test(
    'a new install: Playlists, default orders, list, in both modes',
    () async {
      final settings = await freshStore();
      for (final mode in AppMode.values) {
        expect(settings.libraryListIn(mode), SettingsDefaults.libraryList);
        expect(settings.librarySortsIn(mode), SettingsDefaults.librarySorts);
        expect(settings.libraryLayoutIn(mode), SettingsDefaults.libraryLayout);
      }
      expect(SettingsDefaults.libraryList, LibraryList.playlists);
      expect(SettingsDefaults.librarySorts, isEmpty);
      expect(SettingsDefaults.libraryLayout, LibraryLayout.list);
    },
  );

  test('each mode keeps its own choices, under fixed keys', () async {
    final settings = await freshStore();
    await settings.setLibraryListIn(AppMode.studio, LibraryList.songs);
    await settings.setLibrarySortIn(
      AppMode.studio,
      LibraryList.albums,
      LibrarySort.artist,
    );
    await settings.setLibrarySortIn(
      AppMode.studio,
      LibraryList.songs,
      LibrarySort.alphabetical,
    );
    await settings.setLibraryLayoutIn(AppMode.studio, LibraryLayout.grid);
    await settings.setLibraryListIn(AppMode.simple, LibraryList.artists);

    expect(settings.libraryListIn(AppMode.studio), LibraryList.songs);
    expect(settings.librarySortsIn(AppMode.studio), {
      LibraryList.albums: LibrarySort.artist,
      LibraryList.songs: LibrarySort.alphabetical,
    });
    expect(settings.libraryLayoutIn(AppMode.studio), LibraryLayout.grid);
    expect(settings.libraryListIn(AppMode.simple), LibraryList.artists);
    expect(settings.librarySortsIn(AppMode.simple), isEmpty);
    expect(settings.libraryLayoutIn(AppMode.simple), LibraryLayout.list);

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(
      {for (final key in prefs.getKeys()) key: prefs.get(key)},
      {
        'settings.libraryList.studio': 'songs',
        'settings.librarySorts.studio':
            '{"albums":"artist","songs":"alphabetical"}',
        'settings.libraryLayout.studio': 'grid',
        'settings.libraryList.simple': 'artists',
      },
    );
  });

  test('the choices survive an app restart', () async {
    final before = await freshStore();
    await before.setLibraryListIn(AppMode.studio, LibraryList.albums);
    await before.setLibrarySortIn(
      AppMode.studio,
      LibraryList.albums,
      LibrarySort.dateAdded,
    );
    await before.setLibraryLayoutIn(AppMode.studio, LibraryLayout.grid);
    await before.setLibraryListIn(AppMode.simple, LibraryList.songs);

    final after = await restartApp();

    expect(after.libraryListIn(AppMode.studio), LibraryList.albums);
    expect(after.librarySortsIn(AppMode.studio), {
      LibraryList.albums: LibrarySort.dateAdded,
    });
    expect(after.libraryLayoutIn(AppMode.studio), LibraryLayout.grid);
    expect(after.libraryListIn(AppMode.simple), LibraryList.songs);
  });

  test('picking a new order for a list replaces only that list', () async {
    final settings = await freshStore();
    await settings.setLibrarySortIn(
      AppMode.studio,
      LibraryList.albums,
      LibrarySort.artist,
    );
    await settings.setLibrarySortIn(
      AppMode.studio,
      LibraryList.artists,
      LibrarySort.alphabetical,
    );
    await settings.setLibrarySortIn(
      AppMode.studio,
      LibraryList.albums,
      LibrarySort.recent,
    );
    expect(settings.librarySortsIn(AppMode.studio), {
      LibraryList.albums: LibrarySort.recent,
      LibraryList.artists: LibrarySort.alphabetical,
    });
  });

  test(
    'an order the list does not offer is refused, nothing written',
    () async {
      final settings = await freshStore();
      expect(
        () => settings.setLibrarySortIn(
          AppMode.studio,
          LibraryList.artists,
          LibrarySort.artist,
        ),
        throwsArgumentError,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      expect(prefs.getKeys(), isEmpty);
    },
  );

  test('values that cannot be read back fall back to the defaults', () async {
    final settings = await freshStore({
      'settings.libraryList.studio': 'downloads',
      'settings.libraryLayout.studio': 3,
      'settings.librarySorts.studio': 'not json',
      'settings.libraryList.simple': true,
      'settings.librarySorts.simple': '["albums"]',
      'settings.libraryLayout.simple': 'carousel',
    });
    for (final mode in AppMode.values) {
      expect(settings.libraryListIn(mode), SettingsDefaults.libraryList);
      expect(settings.librarySortsIn(mode), SettingsDefaults.librarySorts);
      expect(settings.libraryLayoutIn(mode), SettingsDefaults.libraryLayout);
    }
  });

  test('unreadable or unoffered orders are left out, the rest kept', () async {
    final settings = await freshStore({
      'settings.librarySorts.studio':
          '{"albums":"artist","artists":"artist","folders":"recent",'
          '"songs":7,"playlists":"alphabetical"}',
    });
    final sorts = settings.librarySortsIn(AppMode.studio);
    expect(sorts, {
      LibraryList.albums: LibrarySort.artist,
      LibraryList.playlists: LibrarySort.alphabetical,
    });
    expect(() => sorts[LibraryList.songs] = LibrarySort.recent, throwsError);
  });

  test('a write the platform refuses throws, naming the key', () async {
    final settings = SharedPreferencesSettingsRepository(
      RefusingPreferences(const {}),
    );
    await expectLater(
      settings.setLibraryListIn(AppMode.studio, LibraryList.songs),
      throwsA(
        isA<SettingsWriteException>().having(
          (e) => e.key,
          'key',
          SettingsKeys.libraryList(AppMode.studio),
        ),
      ),
    );
    await expectLater(
      settings.setLibraryLayoutIn(AppMode.simple, LibraryLayout.grid),
      throwsA(isA<SettingsWriteException>()),
    );
    await expectLater(
      settings.setLibrarySortIn(
        AppMode.studio,
        LibraryList.songs,
        LibrarySort.artist,
      ),
      throwsA(isA<SettingsWriteException>()),
    );
    expect(settings.libraryListIn(AppMode.studio), LibraryList.playlists);
  });
}

/// Any error (an unmodifiable map throws [UnsupportedError]).
final Matcher throwsError = throwsA(isA<Error>());
