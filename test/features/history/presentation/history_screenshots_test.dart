// WI-045 session 3: comparison render of `B-S26-History`: the real Studio
// view on the artboard's 390 × 844 phone with the artboard's sample plays
// (four today, four yesterday, "Salt in the Wiring" playing), the Low Tide
// accent, the bundled fonts and Studio's dock on the Home tab. Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-045/ with
// --dart-define=WRITE_SCREENSHOTS=true.
// BUG-022: the same with "Night Bus to Nowhere" missing its artist tag
// (stored blank): its row reads "Unknown artist"; written to
// docs/features/FEAT-002-flutter-app/screenshots/BUG-022/.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/history/presentation/studio/history_view.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-045';

/// The artboard's rows (`gen/s_studio.js` `history`, `gen/data.js`):
/// title, artist, sample sleeve (null: not in the app's sample set), day
/// (0 today, 1 yesterday), hour, minute.
const List<(String, String, String?, int, int, int)> _drawn = [
  ('Salt in the Wiring', 'Mira Solanke', 'lowtide', 0, 21, 42),
  ('Tin Roof Rain', 'Little Ember Choir', 'tinroof', 0, 21, 38),
  ('Small Hours', 'Okonkwo Bell', 'smallhours', 0, 20, 15),
  ('Chai at Midnight', 'Kavya Meridian', 'marine', 0, 20, 11),
  ('Night Bus to Nowhere', 'Juno Varela', 'nightbus', 1, 23, 5),
  ('Paper Lanterns', 'The Slow Tuesdays', 'lanterns', 1, 19, 20),
  ('Half Past Blue', 'Tomás Ferreira Quintet', null, 1, 19, 14),
  ('Loose Change', 'Cassette Uncle', null, 1, 8, 2),
];

const String _bug022Directory =
    'docs/features/FEAT-002-flutter-app/screenshots/BUG-022';

final DateTime _today = DateTime(2026, 12, 2);

/// The artboard's plays; row [blankArtist] (if any) has no artist tag.
List<PlayedTrack> _plays({int? blankArtist}) => [
  for (final (i, (title, artist, _, day, hour, minute)) in _drawn.indexed)
    PlayedTrack(
      playId: 100 - i,
      playedAt: DateTime(2026, 12, 2 - day, hour, minute),
      track: Track(
        id: MediaId.mediaStore(i + 1),
        uri: 'content://media/external/audio/media/${i + 1}',
        title: title,
        artist: i == blankArtist ? '' : artist,
        artistId: MediaId.mediaStore(50 + i),
        album: title,
        albumId: MediaId.mediaStore(i + 1),
        duration: const Duration(minutes: 3),
        dateAdded: DateTime.utc(2026),
        dateModified: DateTime.utc(2026),
      ),
    ),
];

ImageProvider? _artworkOf(MediaId albumId) {
  final i = int.parse(albumId.value.split(':').last) - 1;
  final sleeve = _drawn[i].$3;
  return sleeve == null ? null : SampleSleeve(sleeve);
}

void main() {
  setUpAll(loadScreenshotFonts);

  Widget view({int? blankArtist}) {
    void noop() {}
    return HistoryView(
      history: AsyncData(_plays(blankArtist: blankArtist)),
      today: _today,
      artworkOf: _artworkOf,
      currentTrackId: MediaId.mediaStore(1),
      actions: HistoryActions(
        onBack: noop,
        onClear: noop,
        onPlay: (_) {},
        onRetry: noop,
      ),
    );
  }

  testWidgets('BUG-022: a play with no artist tag reads "Unknown artist"', (
    tester,
  ) async {
    await captureArtboard(
      tester,
      'B-S26-History-blank-artist',
      AppMode.studio,
      view(blankArtist: 4),
      directory: _bug022Directory,
      tab: ShellTab.home,
      check: () {
        expect(find.text('Night Bus to Nowhere'), findsOneWidget);
        expect(find.text('Juno Varela'), findsNothing);
        expect(find.text('Unknown artist'), findsOneWidget);
      },
    );
  });

  testWidgets('B-S26-History', (tester) async {
    void noop() {}
    await captureArtboard(
      tester,
      'B-S26-History',
      AppMode.studio,
      HistoryView(
        history: AsyncData(_plays()),
        today: _today,
        artworkOf: _artworkOf,
        currentTrackId: MediaId.mediaStore(1),
        actions: HistoryActions(
          onBack: noop,
          onClear: noop,
          onPlay: (_) {},
          onRetry: noop,
        ),
      ),
      directory: _directory,
      tab: ShellTab.home,
      check: () {
        expect(find.text('History'), findsOneWidget);
        expect(find.text('Clear'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Yesterday'), findsOneWidget);
        expect(find.text('9:42 pm'), findsOneWidget);
        expect(find.text('8:02 am'), findsOneWidget);
      },
    );
  });
}
