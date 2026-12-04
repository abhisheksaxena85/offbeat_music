import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/database_provider.dart';
import '../../../player/data/accent_providers.dart';
import '../../../settings/data/settings_providers.dart';
import '../../domain/folder_rules.dart';
import '../library_providers.dart';
import 'library_scanner.dart';
import 'media_store_music_source.dart';
import 'music_source.dart';

part 'scan_providers.g.dart';

// The phone's music library and the scanner that copies it into the
// database (WI-022), as providers (WI-026). Start-up rescans with them when
// access is already granted; Music access (S-03) asks for access and runs
// the first scan. Tests override musicSourceProvider with a fake, and
// appDatabaseProvider / artworkCacheProvider as for the other library
// providers.

/// The phone's music library: MediaStore through the app's own plugin
/// (channel `offbeat/music_library`).
@Riverpod(keepAlive: true)
MusicSource musicSource(Ref ref) => MediaStoreMusicSource();

/// The app's one library scanner (one scan at a time; a second listener
/// while a scan runs gets a `StateError`). Every scan that reads the music
/// stores when it finished (`lastScanAtSettingProvider`, WI-039: Settings'
/// "Scan for new music"), whoever started it. Every scan follows the
/// stored folder rules (WI-045: S-24 include / exclude).
@Riverpod(keepAlive: true)
Future<LibraryScanner> libraryScanner(Ref ref) async => LibraryScanner(
  ref.watch(appDatabaseProvider),
  ref.watch(musicSourceProvider),
  artwork: await ref.watch(artworkCacheProvider.future),
  onFinished: (result) {
    _recordScan(ref);
    _recordArtwork(ref, result);
  },
  folderRules: () => _storedFolderRules(ref),
);

/// The folder rules in the settings store; none (every folder) when the
/// store is not loaded (tests of the scanner alone), so a scan never fails
/// on it.
FolderRules _storedFolderRules(Ref ref) {
  try {
    return FolderRules(
      included: ref.read(includedFoldersSettingProvider),
      excluded: ref.read(excludedFoldersSettingProvider),
    );
  } on Object catch (error) {
    debugPrint('Folder rules not read: $error');
    return FolderRules.none;
  }
}

/// Whether album artwork could not be stored (WI-052: storage full), for
/// the Library's banner. Set by a scan that could not store some artwork;
/// cleared by a full scan that stored it all ("Try again"). Kept in memory
/// only: after a restart the banner shows again when a scan meets the same
/// problem.
@Riverpod(keepAlive: true)
class ArtworkNotStored extends _$ArtworkNotStored {
  @override
  bool build() => false;

  /// Takes what [result] says about the artwork.
  void record(ScanResult result) {
    if (result.artworkNotStored > 0) {
      state = true;
    } else if (result.full) {
      state = false;
    }
  }
}

void _recordArtwork(Ref ref, ScanResult result) {
  try {
    ref.read(artworkNotStoredProvider.notifier).record(result);
    final changed = result.artworkChanged;
    if (changed.isEmpty) return;
    // BUG-017: screens showing these albums load their covers again, and
    // no accent is kept from an older cover (the engine is keyed by album;
    // the current track's is computed again when it is next asked for).
    ref.read(albumArtworkVersionsProvider.notifier).bump(changed);
    ref.read(accentEngineProvider).clear();
  } on Object catch (error) {
    // Only a display: never fails the scan.
    debugPrint('Artwork state not kept: $error');
  }
}

/// Stores the time a scan finished. Only a display (Settings), so a store
/// that refuses it, or is not loaded (tests of the scanner alone), never
/// fails the scan.
void _recordScan(Ref ref) {
  Future<void> record() =>
      ref.read(lastScanAtSettingProvider.notifier).set(DateTime.now());
  unawaited(
    Future<void>.sync(record).catchError((Object error) {
      debugPrint('Last scan time not stored: $error');
    }),
  );
}
