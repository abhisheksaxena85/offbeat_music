import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Waveforms kept on the phone (WI-036): one small file per track and
/// version of its file in `<app support>/waveforms/`, one byte per level
/// (0–255), so a track's waveform is made once and not again until the file
/// changes. Written beside its place and renamed over it, so a reader never
/// sees half a file.
final class WaveformCache {
  WaveformCache(this.folder);

  /// The cache in the app's support folder.
  static Future<WaveformCache> inAppSupport() async {
    final support = await getApplicationSupportDirectory();
    return WaveformCache(Directory('${support.path}/waveforms'));
  }

  final Directory folder;

  /// The file for [trackId] (a `MediaId` value) whose file was last changed
  /// at [modified].
  File fileFor(String trackId, DateTime modified) {
    final safe = trackId.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
    return File(
      '${folder.path}/${safe}_${modified.toUtc().millisecondsSinceEpoch}',
    );
  }

  /// Bytes the files in the cache take (WI-039, Settings' Storage); 0 when
  /// the folder does not exist.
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

  /// Empties the cache (WI-039, Settings' "Clear cache").
  Future<void> clear() async {
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  /// The stored levels, or null when there are none (or the file cannot be
  /// read).
  Future<List<double>?> read(String trackId, DateTime modified) async {
    try {
      final bytes = await fileFor(trackId, modified).readAsBytes();
      if (bytes.isEmpty) return null;
      return [for (final b in bytes) b / 255];
    } on FileSystemException {
      return null;
    }
  }

  /// Stores [levels] (0–1) and removes the track's older versions.
  Future<void> write(
    String trackId,
    DateTime modified,
    List<double> levels,
  ) async {
    await folder.create(recursive: true);
    final file = fileFor(trackId, modified);
    final name = file.uri.pathSegments.last;
    final prefix = name.substring(0, name.lastIndexOf('_') + 1);
    await for (final old in folder.list()) {
      final oldName = old.uri.pathSegments.last;
      if (old is File && oldName.startsWith(prefix) && oldName != name) {
        await old.delete();
      }
    }
    final part = File('${file.path}.part');
    await part.writeAsBytes(
      Uint8List.fromList([
        for (final level in levels) (level.clamp(0.0, 1.0) * 255).round(),
      ]),
      flush: true,
    );
    await part.rename(file.path);
  }
}
