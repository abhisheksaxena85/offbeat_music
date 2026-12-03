import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/spectrum.dart';

/// Spectra kept on the phone (WI-059): one file per track and version of
/// its file in `<app support>/spectra/`, written by the Kotlin plugin
/// ([Spectrum.decode]'s format, ≈ 24 B × 20 × seconds: 144 KB for 5
/// minutes). A file of another format version reads as none, so it is made
/// again; a track's older versions are removed before a new one is made.
final class SpectrumCache {
  SpectrumCache(this.folder);

  /// The cache in the app's support folder.
  static Future<SpectrumCache> inAppSupport() async {
    final support = await getApplicationSupportDirectory();
    return SpectrumCache(Directory('${support.path}/spectra'));
  }

  final Directory folder;

  /// The file for [trackId] (a `MediaId` value) whose file was last changed
  /// at [modified].
  File fileFor(String trackId, DateTime modified) => File(
    '${folder.path}/${_prefix(trackId)}${modified.toUtc().millisecondsSinceEpoch}',
  );

  /// What follows a track's prefix: its file's time, maybe half-written.
  static final _version = RegExp(r'^\d+(\.part)?$');

  static String _prefix(String trackId) =>
      '${trackId.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_')}_';

  /// The stored spectrum, or null when there is none (or it is of another
  /// version, or cannot be read).
  Future<Spectrum?> read(String trackId, DateTime modified) async {
    try {
      return Spectrum.decode(await fileFor(trackId, modified).readAsBytes());
    } on FileSystemException {
      return null;
    }
  }

  /// Makes room for [trackId]'s spectrum: creates the folder and removes
  /// the track's other versions and any half-written file of it. Answers
  /// the path to write to.
  Future<String> prepare(String trackId, DateTime modified) async {
    await folder.create(recursive: true);
    final file = fileFor(trackId, modified);
    final name = file.uri.pathSegments.last;
    final prefix = _prefix(trackId);
    await for (final old in folder.list()) {
      final oldName = old.uri.pathSegments.last;
      if (old is File &&
          oldName != name &&
          oldName.startsWith(prefix) &&
          _version.hasMatch(oldName.substring(prefix.length))) {
        try {
          await old.delete();
        } on FileSystemException {
          // Removed meanwhile.
        }
      }
    }
    return file.path;
  }

  /// Bytes the files in the cache take (Settings' Storage); 0 when the
  /// folder does not exist.
  Future<int> sizeBytes() async {
    if (!await folder.exists()) return 0;
    var total = 0;
    await for (final entity in folder.list(recursive: true)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } on FileSystemException {
          // Removed meanwhile.
        }
      }
    }
    return total;
  }

  /// Empties the cache (Settings' "Clear cache").
  Future<void> clear() async {
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}
