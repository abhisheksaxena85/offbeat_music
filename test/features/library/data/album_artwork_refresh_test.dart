// BUG-017: an album first shown without artwork gets its cover once a later
// scan stores it, without a restart. The real scanner (fake music source,
// in-memory database, artwork cache in a temp folder) through the app's
// providers, drawn by OffbeatArtwork as every screen draws album covers.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/design/components/music/artwork.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/data/album_artwork_image.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/data/source/scan_providers.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/data/accent_providers.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';

import '../../../design/accent/images.dart';
import '../../../design/components/controls/harness.dart';
import '../../settings/support.dart';
import 'source/fake_music_source.dart';

void main() {
  final album = MediaId.mediaStore(10);
  final track = MediaId.mediaStore(1);

  late AppDatabase db;
  late Directory temp;
  late FakeMusicSource source;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    temp = await Directory.systemTemp.createTemp('album_artwork_refresh');
    source = FakeMusicSource(tracks: [sourceTrack(1)]);
    container = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        musicSourceProvider.overrideWithValue(source),
        artworkCacheProvider.overrideWith((ref) async => ArtworkCache(temp)),
        settingsRepositoryProvider.overrideWithValue(await freshStore()),
      ],
    );
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  Future<void> scan(WidgetTester tester) => tester.runAsync(() async {
    final scanner = await container.read(libraryScannerProvider.future);
    await scanner.scan().drain<void>();
  });

  // Lets the real file reads and decodes of the shown images go on (each
  // step needs real time, then a frame) until [done], at most ~2 s.
  Future<void> settleImages(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  // Whether the image [key]'s artwork shows now has loaded or failed.
  bool Function() loadOf(WidgetTester tester, Key key) {
    final image = tester
        .widget<Image>(
          find.descendant(of: find.byKey(key), matching: find.byType(Image)),
        )
        .image;
    var finished = false;
    image
        .resolve(ImageConfiguration.empty)
        .addListener(
          ImageStreamListener(
            (_, _) => finished = true,
            onError: (_, _) => finished = true,
          ),
        );
    return () => finished;
  }

  Finder placeholderIn(Key key) => find.descendant(
    of: find.byKey(key),
    matching: find.byIcon(OffbeatIcons.disc3),
  );

  testWidgets('a cover stored by a later scan replaces the placeholder '
      'without a restart', (tester) async {
    PaintingBinding.instance.imageCache.clear();
    // Built before the cover exists: the cache folder and a first scan.
    await tester.runAsync(() => container.read(artworkCacheProvider.future));
    await scan(tester);
    final file = (await tester.runAsync(
      () => container.read(artworkCacheProvider.future),
    ))!.fileFor(album, ArtworkSize.small);
    expect(file.existsSync(), isFalse);

    const versioned = ValueKey('versioned');
    const plain = ValueKey('plain');
    await pumpControl(
      tester,
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final covers = ref.watch(albumArtworkImagesProvider);
            return Column(
              children: [
                OffbeatArtwork(
                  key: versioned,
                  image: covers?.call(album),
                  size: 48,
                ),
                // What screens used before BUG-017: a plain FileImage.
                OffbeatArtwork(key: plain, image: FileImage(file), size: 48),
              ],
            );
          },
        ),
      ),
      theme: OffbeatTheme.dark,
    );
    final first = loadOf(tester, versioned);
    final firstPlain = loadOf(tester, plain);
    await settleImages(tester, () => first() && firstPlain());
    expect(first() && firstPlain(), isTrue);
    // Both tried the missing file and show the placeholder.
    expect(placeholderIn(versioned), findsOneWidget);
    expect(placeholderIn(plain), findsOneWidget);
    final before = container.read(albumArtworkImagesProvider)!(album);
    expect((before as AlbumArtworkImage).version, 0);

    // The file gets a picture; the next scan reads it and stores the cover.
    final cover = (await tester.runAsync(
      () => png(8, 8, (canvas, size) {
        canvas.drawRect(
          Offset.zero & size,
          ui.Paint()..color = const ui.Color(0xFF0F4C5C),
        );
      }),
    ))!;
    source.pictures[track] = SourceArtwork(small: cover, large: cover);
    source.put(sourceTrack(1, dateModified: DateTime.utc(2026, 12, 4)));
    await scan(tester);
    expect(file.existsSync(), isTrue);
    await tester.pump();
    final next = loadOf(tester, versioned);
    await settleImages(tester, next);
    expect(next(), isTrue);
    await tester.pump();

    // The screen's cover shows; same widget tree, no new app.
    expect(placeholderIn(versioned), findsNothing);
    final shown = tester
        .widget<Image>(
          find.descendant(
            of: find.byKey(versioned),
            matching: find.byType(Image),
          ),
        )
        .image;
    expect(
      (shown as ResizeImage).imageProvider,
      AlbumArtworkImage(file, version: 1),
    );
    // The cause: the plain FileImage keeps its failed load (same key).
    expect(placeholderIn(plain), findsOneWidget);
  });

  test('only a scan that changes an album\'s artwork raises its version, '
      'and it drops the accents kept from older covers', () async {
    final engine = container.read(accentEngineProvider);
    final scanner = await container.read(libraryScannerProvider.future);
    await scanner.scan().drain<void>();
    expect(container.read(albumArtworkVersionsProvider), isEmpty);

    // A palette kept for the album (none for its missing cover).
    await engine.paletteFor(album.value, null);
    expect(engine.isCached(album.value), isTrue);
    source.pictures[track] = picture('Ten');
    source.put(sourceTrack(1, dateModified: DateTime.utc(2026, 12, 4)));
    await scanner.scan().drain<void>();

    expect(container.read(albumArtworkVersionsProvider), {album.value: 1});
    expect(engine.isCached(album.value), isFalse);
    final image = container.read(albumArtworkImagesProvider)!(
      album,
      large: true,
    );
    expect(image, isA<AlbumArtworkImage>());
    expect((image as AlbumArtworkImage).version, 1);
    expect(image.file.path, endsWith('/large/ms_10'));
  });
}
