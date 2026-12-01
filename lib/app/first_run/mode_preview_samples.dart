import 'package:flutter/painting.dart';

import '../../design/components/sleeves/sample_sleeves.dart';
import '../../features/home/presentation/shared/daily_mixes.dart';
import '../../features/home/presentation/shared/home_content.dart';
import '../../features/home/presentation/shared/home_moods.dart';
import '../../features/library/domain/album.dart';
import '../../features/library/domain/library_listings.dart';
import '../../features/library/domain/media_id.dart';
import '../../features/library/domain/track.dart';
import '../shells/shared/dock_playback.dart';

/// What S-06's mode previews show (WI-054): each Home filled as the
/// artboard's miniatures are (`homePhone(v, DARK, {playing: 'Second
/// Summer'})` in `design/gen/s_core.js`), with the design's sample sleeves
/// and titles, so the screen where people choose a mode shows a full Home
/// on first run, before any music is found.
///
/// Fixed values only: nothing here reads the library, the player or the
/// clock. The layouts are the real ones (`SimpleHomeView`,
/// `StudioHomeView`), so where a Home section differs from the artboard by
/// an owner decision (WI-030, WI-031) the preview follows the Home:
/// Simple's shelf is "Recently added" and its list "Recently played";
/// Studio's mixes carry generated titles.
abstract final class ModePreviewSamples {
  /// The artboard's greeting.
  static const HomeGreeting greeting = HomeGreeting.evening;

  /// The track both docks play: Second Summer, the brass sleeve, so the
  /// screen has one accent (`mode-question.md` §3).
  static const DockTrack playing = DockTrack(
    title: 'Second Summer',
    artist: 'Brass Monsoon',
    artwork: SampleSleeve('summer'),
  );

  /// How far into [playing] the docks are (`kit.js` docks: 38 %).
  static const double progress = 0.38;

  /// Simple's Home (`A-S10-Home`): six tiles, the three mix cards on the
  /// shelf, the three tracks in the list.
  static final HomeContent simple = HomeContent(
    jumpBackIn: [
      HomeAlbumTile(_album('lowtide'), _at),
      HomeLikedSongsTile(_at),
      HomeAlbumTile(_album('mix-monday'), _at),
      HomeAlbumTile(_album('nightbus'), _at),
      HomeAlbumTile(_album('kitchen'), _at),
      HomeAlbumTile(_album('mix-drive'), _at),
    ],
    recentlyAdded: [
      _album('mix-monday'),
      _album('mix-rain'),
      _album('mix-late'),
    ],
    recentlyPlayed: [_track('marine'), _track('velvet'), _track('tinroof')],
  );

  /// Studio's Home (`B-S10-Home`): four tiles, "New for you" and two
  /// tracks.
  static final HomeContent studio = HomeContent(
    jumpBackIn: [
      HomeAlbumTile(_album('lowtide'), _at),
      HomeLikedSongsTile(_at),
      HomeAlbumTile(_album('mix-monday'), _at),
      HomeAlbumTile(_album('nightbus'), _at),
    ],
    recentlyAdded: [_album('velvet'), _album('smallhours'), _album('tinroof')],
    recentlyPlayed: [_track('marine'), _track('velvet')],
  );

  /// Studio's chips: "For you" and the four moods.
  static const List<HomeMood> moods = HomeMood.values;

  /// Studio's three mixes; their covers are the view's first three mix
  /// sleeves (`mix-monday`, `mix-rain`, `mix-late`, as on the artboard).
  static const List<DailyMix> mixes = [
    DailyMix(
      id: 'genre:indie',
      kind: GenreMixKind('Indie'),
      tracks: [],
      leadArtists: ['Mira Solanke', 'Juno Varela', 'Riya Fontaine'],
    ),
    DailyMix(
      id: 'genre:folk',
      kind: GenreMixKind('Folk'),
      tracks: [],
      leadArtists: ['Little Ember Choir', 'Okonkwo Bell'],
    ),
    DailyMix(
      id: 'library:1',
      kind: LibraryMixKind(1),
      tracks: [],
      leadArtists: ['Kavya Meridian', 'Brass Monsoon', 'The Slow Tuesdays'],
    ),
  ];

  /// Studio's stats teaser: "6 hr 12 min this week", "Mostly Mira Solanke".
  static const ListeningSummary week = ListeningSummary(
    Duration(hours: 6, minutes: 12),
    'Mira Solanke',
  );

  /// The sample sleeve of a sample album; null for any other id.
  static ImageProvider? artworkOf(MediaId albumId, {bool large = false}) {
    for (final (index, (sleeve, _, _, _)) in _albums.indexed) {
      if (_albumId(index) == albumId) return SampleSleeve(sleeve);
    }
    return null;
  }

  /// Sample albums: sleeve, title, artist (the line under a card), and the
  /// length of the title track (`data.js`). The artboard's playlists are
  /// albums here: Home's tiles and shelves hold albums (WI-030).
  static const List<(String, String, String, Duration)> _albums = [
    ('lowtide', 'Low Tide Radio', 'Mira Solanke', Duration.zero),
    ('mix-monday', 'Monday, gently', 'Soft, slow starts', Duration.zero),
    ('nightbus', 'Night Bus to Nowhere', 'Juno Varela', Duration.zero),
    ('kitchen', 'Kitchen Dancing', 'Asha & The Offbeats', Duration.zero),
    ('mix-drive', 'Long drive', 'You', Duration.zero),
    ('mix-rain', 'Rain on the window', 'For grey skies', Duration.zero),
    ('mix-late', 'Late shift', 'After midnight', Duration.zero),
    (
      'velvet',
      'Velvet Static',
      'Riya Fontaine',
      Duration(minutes: 3, seconds: 55),
    ),
    ('smallhours', 'Small Hours', 'Okonkwo Bell', Duration.zero),
    (
      'tinroof',
      'Tin Roof Rain',
      'Little Ember Choir',
      Duration(minutes: 3, seconds: 20),
    ),
    (
      'marine',
      'Marine Drive, 2 a.m.',
      'Kavya Meridian',
      Duration(minutes: 3, seconds: 47),
    ),
  ];

  /// The plays and dates the content claims; never shown.
  static final DateTime _at = DateTime.utc(2026, 12, 1, 20);

  static MediaId _albumId(int index) => MediaId.mediaStore(index + 1);

  static int _indexOf(String sleeve) {
    final index = _albums.indexWhere((album) => album.$1 == sleeve);
    assert(index >= 0, 'no sample album "$sleeve"');
    return index;
  }

  static Album _album(String sleeve) {
    final index = _indexOf(sleeve);
    final (_, title, artist, _) = _albums[index];
    return Album(
      id: _albumId(index),
      title: title,
      artist: artist,
      artistId: MediaId.mediaStore(100 + index),
      trackCount: 10,
    );
  }

  /// The title track of a sample album.
  static Track _track(String sleeve) {
    final index = _indexOf(sleeve);
    final album = _album(sleeve);
    return Track(
      id: MediaId.mediaStore(1000 + index),
      uri: '',
      title: album.title,
      artist: album.artist,
      artistId: album.artistId,
      album: album.title,
      albumId: album.id,
      duration: _albums[index].$4,
      dateAdded: _at,
      dateModified: _at,
    );
  }
}
