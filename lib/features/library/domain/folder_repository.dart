import 'folder.dart';

/// Stores the folders that hold music, keyed by their normalised path
/// (`Folder.normalizePath`) (ADR-004).
abstract interface class FolderRepository {
  /// Adds [folder], or replaces the stored folder with the same path.
  Future<void> save(Folder folder);

  /// The folder at [path] (exact match), or null when there is none.
  Future<Folder?> byPath(String path);

  /// Every folder, in no particular order.
  Future<List<Folder>> all();

  /// Removes the folder at [path]. Returns false when there was none.
  Future<bool> delete(String path);
}
