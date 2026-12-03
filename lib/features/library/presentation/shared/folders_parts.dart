import '../../../../l10n/app_localizations.dart';
import '../../domain/folder_rules.dart';
import '../../domain/folder_tree.dart';
import '../../domain/track.dart';
import 'album_quality.dart';
import 'display_names.dart';

// What S-24 Folders (WI-045) and Simple's "Music folders" sheet (Settings)
// show about folders and files, in words. Pure Dart.

/// A storage volume as people know it: "Phone", "SD card", "SD card 2".
String storageVolumeName(StorageVolume volume, AppLocalizations l10n) =>
    switch (volume.kind) {
      StorageKind.internal => l10n.foldersPhone,
      StorageKind.removable =>
        volume.number == null
            ? l10n.foldersSdCard
            : l10n.foldersSdCardNumber(volume.number!),
    };

/// A folder's name: its volume's name for a volume's top folder.
String folderDisplayName(
  String path,
  StorageVolume volume,
  AppLocalizations l10n,
) => path.contains('/')
    ? path.substring(path.lastIndexOf('/') + 1)
    : storageVolumeName(volume, l10n);

/// A folder row's sub-line: "Mira Solanke, 8 songs" when one artist has
/// every song below it, else "3 songs".
String folderRowDetails(FolderNode folder, AppLocalizations l10n) {
  final songs = l10n.foldersSongCount(folder.trackCount);
  final artist = folder.soleArtist;
  return artist == null
      ? songs
      : l10n.foldersArtistSongs(displayArtist(artist, l10n), songs);
}

/// The header's count: "5 folders, 2 songs"; either part alone when the
/// other is none, and "0 songs" for a folder with neither.
String folderSummary(int folders, int songs, AppLocalizations l10n) {
  if (folders == 0) return l10n.foldersSongCount(songs);
  if (songs == 0) return l10n.foldersFolderCount(folders);
  return l10n.foldersSummary(
    l10n.foldersFolderCount(folders),
    l10n.foldersSongCount(songs),
  );
}

/// A file row's sub-line: format and size, "FLAC, 28.4 MB". The format is
/// the one the album badge names, else the file's extension; either part
/// is left out when unknown (both: null).
String? folderFileDetails(Track track, AppLocalizations l10n) {
  final format =
      AudioFormat.ofMimeType(track.mimeType)?.label ?? _extensionOf(track);
  final bytes = track.sizeBytes;
  final size = bytes == null || bytes <= 0 ? null : fileSizeText(bytes, l10n);
  if (format == null) return size;
  if (size == null) return format;
  return l10n.foldersFileDetails(format, size);
}

/// A file's size in decimal units, as Android shows it: "28.4 MB" (one
/// decimal under 100 MB), "120 MB", "820 KB".
String fileSizeText(int bytes, AppLocalizations l10n) {
  if (bytes >= 1000 * 1000) {
    final mb = bytes / (1000 * 1000);
    return l10n.foldersSizeMb(
      mb >= 100 ? mb.round().toString() : mb.toStringAsFixed(1),
    );
  }
  return l10n.foldersSizeKb((bytes / 1000).ceil().toString());
}

String? _extensionOf(Track track) {
  final name = track.fileName;
  if (name == null) return null;
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return null;
  return name.substring(dot + 1).toUpperCase();
}

/// One row of Simple's "Music folders" sheet (WI-045).
final class MusicFolderChoice {
  const MusicFolderChoice({
    required this.path,
    required this.volume,
    required this.included,
    this.songs,
  });

  /// `Folder.path`.
  final String path;
  final StorageVolume volume;

  /// Whether its music is in the library (the switch).
  final bool included;

  /// Songs in it and below it; null for a folder left out (not in the
  /// library, so not counted).
  final int? songs;

  @override
  bool operator ==(Object other) =>
      other is MusicFolderChoice &&
      other.path == path &&
      other.volume == volume &&
      other.included == included &&
      other.songs == songs;

  @override
  int get hashCode => Object.hash(path, volume, included, songs);

  @override
  String toString() =>
      'MusicFolderChoice("$path", ${included ? 'in' : 'out'}, $songs)';
}

/// The folders Simple's sheet lists: the folders at the top of each
/// volume ("Music", "Download"), and every folder left out (wherever it
/// is, so it can be taken back in). Volume by volume (as [roots] are
/// ordered; volumes only known from a rule last), then A to Z.
///
/// [topFolders] holds each root's contents by its path (missing while it
/// loads).
List<MusicFolderChoice> musicFolderChoices({
  required List<FolderRoot> roots,
  required Map<String, FolderContents?> topFolders,
  required FolderRules rules,
}) {
  final volumes = {for (final root in roots) root.volume.id: root.volume};
  final removable = [
    for (final root in roots)
      if (root.volume.kind == StorageKind.removable) root.volume.id,
  ];
  StorageVolume volumeOf(String path) {
    final id = path.split('/').first;
    return volumes[id] ?? StorageVolume.of(id, [...removable, id]);
  }

  final byPath = <String, MusicFolderChoice>{};
  for (final root in roots) {
    for (final folder in topFolders[root.folder.path]?.folders ?? const []) {
      byPath[folder.path] = MusicFolderChoice(
        path: folder.path,
        volume: root.volume,
        included: !rules.isExcluded(folder.path),
        songs: folder.trackCount,
      );
    }
  }
  for (final path in rules.excluded) {
    byPath[path] = MusicFolderChoice(
      path: path,
      volume: volumeOf(path),
      included: false,
    );
  }
  final order = [for (final root in roots) root.volume.id];
  int rank(MusicFolderChoice choice) {
    final index = order.indexOf(choice.volume.id);
    return index < 0 ? order.length : index;
  }

  return byPath.values.toList()..sort((a, b) {
    final byVolume = rank(a).compareTo(rank(b));
    if (byVolume != 0) return byVolume;
    final volumeId = a.volume.id.compareTo(b.volume.id);
    if (volumeId != 0) return volumeId;
    return a.path.toLowerCase().compareTo(b.path.toLowerCase());
  });
}
