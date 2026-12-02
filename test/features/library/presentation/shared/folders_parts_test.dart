// WI-045: what Folders (S-24) and Simple's Music folders sheet say about
// folders and files, and which folders the sheet lists.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/folder_rules.dart';
import 'package:offbeat_music/features/library/domain/folder_tree.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/folders_parts.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

const _card = '0b11-1d24';
const _internal = StorageVolume(
  id: StorageVolume.internalId,
  kind: StorageKind.internal,
);
const _sd = StorageVolume(id: _card, kind: StorageKind.removable);

Track _track({String? mime, int? size, String? file}) => Track(
  id: MediaId.mediaStore(1),
  uri: 'content://media/external/audio/media/1',
  title: 'Chai at midnight',
  artist: 'Mira Solanke',
  artistId: MediaId.mediaStore(2),
  album: 'Demos',
  albumId: MediaId.mediaStore(3),
  duration: const Duration(minutes: 3),
  dateAdded: DateTime.utc(2026),
  dateModified: DateTime.utc(2026),
  folderPath: 'external_primary/Music/Demos',
  fileName: file,
  mimeType: mime,
  sizeBytes: size,
);

FolderNode _node(String path, int tracks) =>
    FolderNode(path: path, trackCount: tracks, folderCount: 0);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('volume names: Phone, SD card, SD card 2', () {
    expect(storageVolumeName(_internal, l10n), 'Phone');
    expect(storageVolumeName(_sd, l10n), 'SD card');
    expect(
      storageVolumeName(
        const StorageVolume(id: 'b', kind: StorageKind.removable, number: 2),
        l10n,
      ),
      'SD card 2',
    );
    expect(folderDisplayName(_card, _sd, l10n), 'SD card');
    expect(folderDisplayName('$_card/Music', _sd, l10n), 'Music');
  });

  test('counts as the artboard writes them', () {
    expect(folderSummary(5, 2, l10n), '5 folders, 2 songs');
    expect(folderSummary(1, 0, l10n), '1 folder');
    expect(folderSummary(0, 1, l10n), '1 song');
    expect(
      folderRowDetails(
        const FolderNode(
          path: 'x/Low Tide Radio',
          trackCount: 8,
          folderCount: 0,
          soleArtist: 'Mira Solanke',
        ),
        l10n,
      ),
      'Mira Solanke, 8 songs',
    );
    expect(folderRowDetails(_node('x/Demos', 3), l10n), '3 songs');
  });

  test('a file: format and size, either alone when the other is unknown', () {
    expect(
      folderFileDetails(_track(mime: 'audio/flac', size: 28400000), l10n),
      'FLAC, 28.4 MB',
    );
    expect(
      folderFileDetails(_track(mime: 'audio/mpeg', size: 120400000), l10n),
      'MP3, 120 MB',
    );
    expect(
      folderFileDetails(_track(size: 1100000, file: 'idea.m4b'), l10n),
      'M4B, 1.1 MB',
    );
    expect(folderFileDetails(_track(size: 820000), l10n), '820 KB');
    expect(folderFileDetails(_track(mime: 'audio/flac'), l10n), 'FLAC');
    expect(folderFileDetails(_track(), l10n), isNull);
  });

  group('musicFolderChoices', () {
    final roots = [
      FolderRoot(volume: _internal, folder: _node('external_primary', 25)),
      FolderRoot(volume: _sd, folder: _node(_card, 10)),
    ];
    FolderContents contents(StorageVolume volume, List<FolderNode> folders) =>
        FolderContents(
          volume: volume,
          path: volume.id,
          folders: folders,
          tracks: const [],
        );
    final top = {
      'external_primary': contents(_internal, [
        _node('external_primary/Music', 20),
        _node('external_primary/Download', 5),
      ]),
      _card: contents(_sd, [_node('$_card/Music', 10)]),
    };

    test('the top folders of every volume, volume by volume, A to Z', () {
      final choices = musicFolderChoices(
        roots: roots,
        topFolders: top,
        rules: FolderRules.none,
      );
      expect(choices, const [
        MusicFolderChoice(
          path: 'external_primary/Download',
          volume: _internal,
          included: true,
          songs: 5,
        ),
        MusicFolderChoice(
          path: 'external_primary/Music',
          volume: _internal,
          included: true,
          songs: 20,
        ),
        MusicFolderChoice(
          path: '$_card/Music',
          volume: _sd,
          included: true,
          songs: 10,
        ),
      ]);
    });

    test('every folder left out is listed, off, wherever it is', () {
      final choices = musicFolderChoices(
        roots: roots,
        topFolders: {
          ...top,
          'external_primary': contents(_internal, [
            _node('external_primary/Music', 20),
          ]),
        },
        rules: const FolderRules(
          excluded: {
            'external_primary/Download',
            'external_primary/Music/Demos',
          },
        ),
      );
      expect(
        [for (final c in choices) (c.path, c.included, c.songs)],
        [
          ('external_primary/Download', false, null),
          ('external_primary/Music', true, 20),
          ('external_primary/Music/Demos', false, null),
          ('$_card/Music', true, 10),
        ],
      );
    });

    test('a volume left out entirely is still listed', () {
      final choices = musicFolderChoices(
        roots: [roots.first],
        topFolders: top,
        rules: const FolderRules(excluded: {_card}),
      );
      expect(choices.last.path, _card);
      expect(choices.last.volume.kind, StorageKind.removable);
      expect(choices.last.included, isFalse);
    });
  });
}
