import 'track.dart';

/// What kind of storage a volume is; the screen names it ("Internal
/// storage", "SD card") from this, never from the raw volume id.
enum StorageKind {
  /// The phone's own shared storage (MediaStore `external_primary`).
  internal,

  /// A memory card or USB drive (MediaStore names it by its id, e.g.
  /// `0b11-1d24`).
  removable,
}

/// A storage volume: the top of the folder tree (S-24). Folder paths start
/// with [id] (`Folder.path`).
final class StorageVolume {
  const StorageVolume({required this.id, required this.kind, this.number})
    : assert(number == null || number > 0);

  /// The volume from its MediaStore name [id]. [removableIds] are the ids of
  /// every removable volume in the library: when there are two or more,
  /// each gets a [number] (1, 2, … in id order) so "SD card 1" and "SD card
  /// 2" can be told apart.
  factory StorageVolume.of(String id, Iterable<String> removableIds) {
    if (id == internalId) {
      return StorageVolume(id: id, kind: StorageKind.internal);
    }
    final ordered = removableIds.toSet().toList()..sort();
    final index = ordered.indexOf(id);
    return StorageVolume(
      id: id,
      kind: StorageKind.removable,
      number: ordered.length < 2 || index < 0 ? null : index + 1,
    );
  }

  /// MediaStore's name for the phone's own shared storage.
  static const String internalId = 'external_primary';

  /// MediaStore volume name; also the first segment of every folder path on
  /// the volume. Not for display.
  final String id;
  final StorageKind kind;

  /// Position among the removable volumes when there are two or more; null
  /// otherwise (and for internal storage).
  final int? number;

  @override
  bool operator ==(Object other) =>
      other is StorageVolume &&
      other.id == id &&
      other.kind == kind &&
      other.number == number;

  @override
  int get hashCode => Object.hash(id, kind, number);

  @override
  String toString() =>
      'StorageVolume($id, ${kind.name}${number == null ? '' : ' $number'})';
}

/// One folder in the folder tree, with what it holds below it.
final class FolderNode {
  const FolderNode({
    required this.path,
    required this.trackCount,
    required this.folderCount,
    this.soleArtist,
  }) : assert(trackCount >= 0),
       assert(folderCount >= 0);

  /// `Folder.path`, volume first.
  final String path;

  /// Tracks in this folder and every folder below it.
  final int trackCount;

  /// Folders directly inside this one.
  final int folderCount;

  /// The artist of every track below this folder, when they all share one
  /// ("Mira Solanke, 8 songs"); null when there are several or none.
  final String? soleArtist;

  /// Last segment of [path]: the folder's name. For a volume's top folder
  /// this is the volume id; show the [StorageVolume] instead.
  String get name => path.substring(path.lastIndexOf('/') + 1);

  @override
  bool operator ==(Object other) =>
      other is FolderNode &&
      other.path == path &&
      other.trackCount == trackCount &&
      other.folderCount == folderCount &&
      other.soleArtist == soleArtist;

  @override
  int get hashCode => Object.hash(path, trackCount, folderCount, soleArtist);

  @override
  String toString() => 'FolderNode("$path", $trackCount, $folderCount)';
}

/// One root of the folder tree: a volume and its top folder.
final class FolderRoot {
  const FolderRoot({required this.volume, required this.folder});

  final StorageVolume volume;
  final FolderNode folder;

  @override
  bool operator ==(Object other) =>
      other is FolderRoot && other.volume == volume && other.folder == folder;

  @override
  int get hashCode => Object.hash(volume, folder);

  @override
  String toString() => 'FolderRoot($volume, $folder)';
}

/// What one folder holds (S-24): its subfolders and its own tracks.
final class FolderContents {
  const FolderContents({
    required this.volume,
    required this.path,
    required this.folders,
    required this.tracks,
  });

  /// The volume the folder is on (the first crumb).
  final StorageVolume volume;

  /// `Folder.path` of this folder.
  final String path;

  /// Folders directly inside, A to Z by name.
  final List<FolderNode> folders;

  /// Tracks directly in this folder, A to Z by file name (title when the
  /// file name is unknown).
  final List<Track> tracks;

  /// The folder names from below the volume down to this folder ("Music",
  /// "Albums"); empty for the volume's top folder. With the volume's name in
  /// front they make the crumb trail.
  List<String> get namesBelowVolume {
    final segments = path.split('/');
    return segments.sublist(1);
  }

  @override
  bool operator ==(Object other) =>
      other is FolderContents &&
      other.volume == volume &&
      other.path == path &&
      _listEquals(other.folders, folders) &&
      _listEquals(other.tracks, tracks);

  @override
  int get hashCode => Object.hash(
    volume,
    path,
    Object.hashAll(folders),
    Object.hashAll(tracks),
  );

  @override
  String toString() =>
      'FolderContents("$path", ${folders.length} folders, '
      '${tracks.length} tracks)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The folder tree for browsing by folder (S-24, Studio).
///
/// Streams emit at once and again whenever the library changes.
abstract interface class FolderTree {
  /// One root per storage volume that holds music: internal storage first,
  /// then removable volumes in id order.
  Stream<List<FolderRoot>> roots();

  /// What the folder at [path] holds, or null when there is no such folder.
  Stream<FolderContents?> contents(String path);

  /// Every track in the folder at [path] and the folders below it, in
  /// folder order ("Play folder", WI-045): the folder's own tracks as
  /// [contents] lists them, then each subfolder's the same way, A to Z.
  /// Empty when there is no such folder.
  Future<List<Track>> tracksBelow(String path);
}
