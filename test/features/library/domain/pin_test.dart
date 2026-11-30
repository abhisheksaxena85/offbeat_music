// Pin targets (WI-023).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';

void main() {
  final targets = <PinTarget>[
    const LikedSongsPin(),
    AlbumPin(MediaId.mediaStore(101)),
    ArtistPin(MediaId.mediaStore(7)),
    const PlaylistPin(3),
  ];

  test('each target is stored as its kind and key and parses back', () {
    expect(
      [for (final t in targets) (t.kind.name, t.key)],
      [
        ('likedSongs', ''),
        ('album', 'ms:101'),
        ('artist', 'ms:7'),
        ('playlist', '3'),
      ],
    );
    for (final target in targets) {
      expect(PinTarget.tryParse(target.kind.name, target.key), target);
    }
  });

  test('targets are equal by kind and key only', () {
    expect(
      AlbumPin(MediaId.mediaStore(101)),
      AlbumPin(MediaId.mediaStore(101)),
    );
    expect(
      AlbumPin(MediaId.mediaStore(101)).hashCode,
      AlbumPin(MediaId.mediaStore(101)).hashCode,
    );
    expect(
      AlbumPin(MediaId.mediaStore(7)) == ArtistPin(MediaId.mediaStore(7)),
      isFalse,
    );
    expect(const PlaylistPin(3) == const PlaylistPin(4), isFalse);
  });

  test('malformed stored pins are refused', () {
    for (final (kind, key) in [
      ('genre', 'Jazz'),
      ('likedSongs', 'x'),
      ('album', '101'),
      ('artist', 'ms:'),
      ('playlist', '03'),
      ('playlist', '-1'),
      ('playlist', 'abc'),
    ]) {
      expect(PinTarget.tryParse(kind, key), isNull, reason: '$kind $key');
    }
  });

  test('a resolved item points back at its target', () {
    expect(const PinnedLikedSongs(trackCount: 4).target, const LikedSongsPin());
  });
}
