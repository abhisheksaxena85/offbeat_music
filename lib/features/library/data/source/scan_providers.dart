import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/database_provider.dart';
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
/// while a scan runs gets a `StateError`).
@Riverpod(keepAlive: true)
Future<LibraryScanner> libraryScanner(Ref ref) async => LibraryScanner(
  ref.watch(appDatabaseProvider),
  ref.watch(musicSourceProvider),
  artwork: await ref.watch(artworkCacheProvider.future),
);
