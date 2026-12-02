/// Which folders' music the library holds (S-24 include / exclude, Simple's
/// "Music folders" sheet; WI-045), from the stored settings
/// (`includedFolders`, `excludedFolders`).
///
/// Paths are `Folder.path` values (volume first); a rule covers the folder
/// and every folder below it. The library scanner leaves out the tracks the
/// rules do not allow, so a change takes effect with the next scan.
final class FolderRules {
  const FolderRules({this.included = const {}, this.excluded = const {}});

  /// No rules: every folder.
  static const FolderRules none = FolderRules();

  /// Folders whose music the library holds; empty means every folder.
  final Set<String> included;

  /// Folders left out, subfolders included. A folder in both sets is left
  /// out.
  final Set<String> excluded;

  bool get isEmpty => included.isEmpty && excluded.isEmpty;

  /// Whether a track in the folder at [folderPath] belongs in the library.
  /// A track whose folder is unknown is only left out when [included]
  /// names folders (it is in none of them).
  bool allows(String? folderPath) {
    if (folderPath == null) return included.isEmpty;
    if (isExcluded(folderPath)) return false;
    return included.isEmpty || included.any((p) => _isAtOrBelow(folderPath, p));
  }

  /// Whether [path] is left out by an exclude rule on it or on a folder
  /// above it.
  bool isExcluded(String path) => excluded.any((p) => _isAtOrBelow(path, p));

  /// The excluded folder at or above [path] (the rule that leaves it out),
  /// or null.
  String? excludedBy(String path) {
    for (final p in excluded) {
      if (_isAtOrBelow(path, p)) return p;
    }
    return null;
  }

  /// The excluded folders directly inside [parent] ([parent] null: the
  /// volumes' top folders), as their paths.
  Set<String> excludedChildrenOf(String? parent) => {
    for (final p in excluded)
      if (_parentOf(p) == parent) p,
  };

  /// These rules with [path] left out ([include] false) or taken back in
  /// ([include] true).
  ///
  /// Leaving a folder out drops the exclude rules below it (it covers
  /// them). Taking it back removes every exclude rule on it, below it and
  /// above it, so all its music comes back (a folder below an excluded one
  /// is never listed, its tracks being gone, so in practice the rule is on
  /// [path] itself). When [included] names folders and [path] is outside
  /// them, it is added to them.
  FolderRules withFolder(String path, {required bool include}) {
    if (!include) {
      return FolderRules(
        included: included,
        excluded: {
          for (final p in excluded)
            if (!_isAtOrBelow(p, path)) p,
          path,
        },
      );
    }
    final inside =
        included.isEmpty || included.any((p) => _isAtOrBelow(path, p));
    return FolderRules(
      included: inside ? included : {...included, path},
      excluded: {
        for (final p in excluded)
          if (!_isAtOrBelow(p, path) && !_isAtOrBelow(path, p)) p,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FolderRules &&
      _setEquals(other.included, included) &&
      _setEquals(other.excluded, excluded);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(included),
    Object.hashAllUnordered(excluded),
  );

  @override
  String toString() => 'FolderRules(in: $included, out: $excluded)';
}

/// Whether [path] is [folder] or a folder below it.
bool _isAtOrBelow(String path, String folder) =>
    path == folder || path.startsWith('$folder/');

String? _parentOf(String path) {
  final slash = path.lastIndexOf('/');
  return slash < 0 ? null : path.substring(0, slash);
}

bool _setEquals(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);
