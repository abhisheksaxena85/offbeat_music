/// A folder that holds music (S-24, Studio).
///
/// Keyed by [path]: the storage volume's name first (MediaStore
/// `VOLUME_NAME`: `external_primary` for the phone, e.g. `1234-abcd` for a
/// memory card), then the folder on it, segments joined by `/`, with no
/// leading or trailing slash (e.g.
/// `external_primary/Music/Mira Solanke/Low Tide Radio`). A volume is a
/// top folder, so the same folder on the phone and on a card stays two
/// folders (WI-022). Use [Folder.normalizePath] on paths from the source
/// (`MediaStore` `RELATIVE_PATH` ends with `/`).
final class Folder {
  const Folder({required this.path, required this.trackCount})
    : assert(path != ''),
      assert(trackCount >= 0);

  /// [path] in the stored form: separators unified to `/`, empty segments
  /// dropped. Throws [ArgumentError] when nothing is left.
  static String normalizePath(String raw) {
    final segments = raw
        .replaceAll(r'\', '/')
        .split('/')
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty);
    final path = segments.join('/');
    if (path.isEmpty) {
      throw ArgumentError.value(raw, 'raw', 'A folder path needs a name');
    }
    return path;
  }

  final String path;

  /// Tracks directly in this folder (not in its subfolders).
  final int trackCount;

  /// Last segment of [path], shown as the row title.
  String get name => path.substring(path.lastIndexOf('/') + 1);

  /// The enclosing folder's path, or null for a volume (a top folder).
  String? get parentPath {
    final slash = path.lastIndexOf('/');
    return slash < 0 ? null : path.substring(0, slash);
  }

  @override
  bool operator ==(Object other) =>
      other is Folder && other.path == path && other.trackCount == trackCount;

  @override
  int get hashCode => Object.hash(path, trackCount);

  @override
  String toString() => 'Folder("$path", $trackCount)';
}
