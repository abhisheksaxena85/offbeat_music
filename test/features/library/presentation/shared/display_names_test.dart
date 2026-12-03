// BUG-010: a missing artist tag (stored blank, WI-022) is shown as
// "Unknown artist".
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/presentation/shared/display_names.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('a tagged artist is shown as tagged', () {
    expect(displayArtist('Mira Solanke', l10n), 'Mira Solanke');
  });

  test('null, empty or blank reads "Unknown artist"', () {
    for (final name in [null, '', '   ']) {
      expect(displayArtist(name, l10n), 'Unknown artist', reason: '"$name"');
      expect(isBlankArtist(name), isTrue);
    }
    expect(isBlankArtist('a'), isFalse);
  });

  test('"Album by" and "Song by" never end in "by"', () {
    expect(
      l10n.libraryAlbumBy(displayArtist('', l10n)),
      'Album by Unknown artist',
    );
    expect(
      l10n.searchSongBy(displayArtist(' ', l10n)),
      'Song by Unknown artist',
    );
  });
}
