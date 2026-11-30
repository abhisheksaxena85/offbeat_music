// Sort options and the text order of Library lists (WI-023).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';

void main() {
  group('sortKeyOf', () {
    test('ignores case, surrounding space and Latin accents', () {
      expect(sortKeyOf('  Élan Vital '), 'elan vital');
      expect(sortKeyOf('ÉCUME'), 'ecume');
      expect(sortKeyOf('Óvalo'), 'ovalo');
      expect(sortKeyOf('Straße'), 'strasse');
      expect(sortKeyOf('Æther Œuvre'), 'aether oeuvre');
      expect(sortKeyOf('Łódź'), 'lodz');
    });

    test('keeps other scripts as written', () {
      expect(sortKeyOf('राग यमन'), 'राग यमन');
      expect(sortKeyOf('東京'), '東京');
    });

    test('accented names sort with their letter, not after Z', () {
      final names = ['Zed', 'Élan', 'echo', 'Fable', 'Abba']..sort(compareText);
      expect(names, ['Abba', 'echo', 'Élan', 'Fable', 'Zed']);
    });

    test('equal keys still have a fixed order', () {
      expect(compareText('ABBA', 'abba'), isNot(0));
      expect(compareText('ABBA', 'abba'), -compareText('abba', 'ABBA'));
      expect(compareText('abba', 'abba'), 0);
    });
  });

  group('LibraryList', () {
    test('songs and albums offer every order; artists and playlists no '
        'artist order', () {
      expect(LibraryList.songs.sorts, LibrarySort.values);
      expect(LibraryList.albums.sorts, LibrarySort.values);
      for (final list in [LibraryList.artists, LibraryList.playlists]) {
        expect(list.sorts, [
          LibrarySort.recent,
          LibrarySort.alphabetical,
          LibrarySort.dateAdded,
        ]);
      }
    });

    test('the default order is recent and is offered by every list', () {
      for (final list in LibraryList.values) {
        expect(list.defaultSort, LibrarySort.recent);
        expect(list.sorts, contains(list.defaultSort));
      }
    });

    test('checkSort refuses an order the list does not offer', () {
      expect(
        () => LibraryList.artists.checkSort(LibrarySort.artist),
        throwsArgumentError,
      );
      LibraryList.songs.checkSort(LibrarySort.artist);
    });
  });
}
