// WI-022 manual device check (AC5): runs the real Android music source and
// scanner on an emulator or phone and prints what they did. Not a unit test
// and not part of the app; `flutter test` does not run it.
//
//   flutter run -d <device> -t test/features/library/data/source/device/library_scan_harness.dart
//
// On launch it checks access, asks for it when missing (the system dialog
// appears), scans into its own database file
// (`<app support>/library_scan_harness.sqlite`, not the app's) and artwork
// folder (`<app support>/library_scan_harness_artwork`), prints the table
// counts, a few tracks, what came through per format (tags, genre, artwork)
// and the sidecar lyrics found, then scans again (expect no changes).
// "Scan again" and "Full scan" repeat it. Every line goes to the log with the
// prefix `HARNESS` (`adb logcat -s flutter | grep HARNESS`).
//
// `--dart-define=EMULATE_SDK=29` reads MediaStore as on Android 10 (no
// GENRE column, so genres come from the files; no generations), `=28` also
// takes folders from file paths; each level gets its own database and
// artwork folder. Test library: `make_scan_audio.py` next to this file.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart'
    show BooleanExpressionOperators, OrderingTerm, TableInfo;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/data/source/media_store_music_source.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:path_provider/path_provider.dart';

const int _emulateSdk = int.fromEnvironment('EMULATE_SDK');

void main() => runApp(const _HarnessApp());

class _HarnessApp extends StatelessWidget {
  const _HarnessApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Library scan harness',
    theme: ThemeData(colorSchemeSeed: Colors.brown, useMaterial3: true),
    home: const _HarnessPage(),
  );
}

class _HarnessPage extends StatefulWidget {
  const _HarnessPage();

  @override
  State<_HarnessPage> createState() => _HarnessPageState();
}

class _HarnessPageState extends State<_HarnessPage> {
  final List<String> _lines = [];
  AppDatabase? _db;
  LibraryScanner? _scanner;
  MediaStoreMusicSource? _source;
  ArtworkCache? _artwork;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    unawaited(_db?.close());
    super.dispose();
  }

  void _log(String line) {
    debugPrint('HARNESS $line');
    if (mounted) setState(() => _lines.add(line));
  }

  Future<void> _start() async {
    final folder = await getApplicationSupportDirectory();
    const suffix = _emulateSdk == 0 ? '' : '_sdk$_emulateSdk';
    final db = AppDatabase(
      NativeDatabase.createInBackground(
        File('${folder.path}/library_scan_harness$suffix.sqlite'),
      ),
    );
    _db = db;
    final source = MediaStoreMusicSource(
      emulateSdk: _emulateSdk == 0 ? null : _emulateSdk,
    );
    final artwork = ArtworkCache(
      Directory('${folder.path}/library_scan_harness_artwork$suffix'),
    );
    _source = source;
    _artwork = artwork;
    _scanner = LibraryScanner(db, source, artwork: artwork);
    _log(
      'start: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}'
      '${_emulateSdk == 0 ? '' : ', reading as API $_emulateSdk'}',
    );
    await _run(askAccess: true);
    await _formats();
    await _lyrics();
    await _fileTimes();
    await _run();
  }

  Future<void> _run({bool askAccess = false, bool full = false}) async {
    final scanner = _scanner;
    if (scanner == null || _busy) return;
    setState(() => _busy = true);
    try {
      var access = await scanner.checkAccess();
      _log('checkAccess: ${access.name}');
      if (!access.canRead && askAccess) {
        access = await scanner.requestAccess();
        _log('requestAccess: ${access.name}');
      }
      ScanProgress? last;
      await for (final event in scanner.scan(full: full)) {
        switch (event) {
          case ScanProgress():
            last = event;
          case ScanFinished(:final result):
            if (last != null) _log('progress: $last');
            _log('result: $result');
        }
      }
      await _report();
    } on Object catch (error) {
      _log('error: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _report() async {
    final db = _db!;
    Future<int> count(TableInfo<dynamic, Object?> table) async {
      final rows = await db
          .customSelect('SELECT COUNT(*) AS n FROM ${table.actualTableName}')
          .getSingle();
      return rows.read<int>('n');
    }

    _log(
      'tables: tracks ${await count(db.tracks)}, albums '
      '${await count(db.albums)}, artists ${await count(db.artists)}, '
      'genres ${await count(db.genres)}, folders ${await count(db.folders)}',
    );
    for (final mark in await db.select(db.libraryScanMarks).get()) {
      _log('mark: ${mark.volume} v=${mark.version} g=${mark.generation}');
    }
    final sample =
        await (db.select(db.tracks)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(3))
            .get();
    for (final t in sample) {
      _log(
        'track ${t.id}: "${t.title}" / ${t.artist} / ${t.album} / '
        '${t.genre} / #${t.trackNumber} disc ${t.discNumber} / '
        '${t.durationMs} ms / ${t.folderPath} / ${t.fileName} / '
        '${t.mimeType} / ${t.bitrate} bps / ${t.sampleRate} Hz / '
        'modified ${t.dateModified.toIso8601String()}',
      );
    }
    final folders = await db.select(db.folders).get();
    _log('folders: ${folders.map((f) => '${f.path}(${f.trackCount})')}');
    _log(
      'top folders (volumes): '
      '${[for (final f in folders)
        if (!f.path.contains('/')) f.path]}',
    );
  }

  // What came through per MIME type: tags (a title taken from the file name
  // means the title tag did not), genre, and album artwork in both sizes.
  Future<void> _formats() async {
    final db = _db!;
    final artwork = _artwork!;
    final tracks = await db.select(db.tracks).get();
    final byMime = <String, List<TrackRow>>{};
    for (final t in tracks) {
      (byMime[t.mimeType ?? '?'] ??= []).add(t);
    }
    final artOf = <String, bool>{};
    Future<bool> hasArt(String albumId) async {
      final cached = artOf[albumId];
      if (cached != null) return cached;
      final id = MediaId.parse(albumId);
      final has =
          await artwork.find(id, ArtworkSize.small) != null &&
          await artwork.find(id, ArtworkSize.large) != null;
      return artOf[albumId] = has;
    }

    for (final MapEntry(key: mime, value: list) in byMime.entries) {
      var titleTag = 0, artist = 0, album = 0, genre = 0, number = 0;
      var year = 0, duration = 0, art = 0;
      for (final t in list) {
        final base = (t.fileName ?? '').replaceAll(RegExp(r'\.[^.]*$'), '');
        if (t.title != base) titleTag++;
        if (t.artist.isNotEmpty) artist++;
        if (t.album.isNotEmpty) album++;
        if (t.genre != null) genre++;
        if (t.trackNumber != null) number++;
        if (t.year != null) year++;
        if (t.durationMs > 0) duration++;
        if (await hasArt(t.albumId)) art++;
      }
      _log(
        'format $mime: ${list.length} tracks; title tag $titleTag, artist '
        '$artist, album $album, genre $genre, track no. $number, year $year, '
        'duration $duration, album artwork $art',
      );
    }
    final albums = await db.select(db.albums).get();
    var withArt = 0, bytes = 0;
    final sizes = <String>{};
    for (final a in albums) {
      if (!await hasArt(a.id)) continue;
      withArt++;
      for (final size in ArtworkSize.values) {
        final file = (await artwork.find(MediaId.parse(a.id), size))!;
        final data = await file.readAsBytes();
        bytes += data.length;
        final codec = await ui.instantiateImageCodec(data);
        final frame = await codec.getNextFrame();
        sizes.add(
          '${size.name} ${frame.image.width}x${frame.image.height}'
          '${data[0] == 0x89 ? ' png' : ' jpeg'}',
        );
        frame.image.dispose();
        codec.dispose();
      }
    }
    _log(
      'artwork: $withArt of ${albums.length} albums, '
      '${(bytes / 1024).round()} KiB; thumbnails seen: ${sizes.toList()..sort()}',
    );
  }

  // Sidecar lyrics of every first track (the test library puts a `.lrc`
  // next to each).
  Future<void> _lyrics() async {
    final db = _db!;
    final source = _source!;
    final firsts = await (db.select(
      db.tracks,
    )..where((t) => t.trackNumber.equals(1))).get();
    final stopwatch = Stopwatch()..start();
    final found = <String, int>{};
    final perMime = <String, String>{};
    for (final t in firsts) {
      final lyrics = await source.lyrics(MediaId.parse(t.id));
      found.update(lyrics.kind.name, (n) => n + 1, ifAbsent: () => 1);
      perMime.putIfAbsent(
        t.mimeType ?? '?',
        () => '${lyrics.kind.name} "${lyrics.text.split('\n').first}"',
      );
    }
    _log(
      'lyrics: ${firsts.length} first tracks in ${stopwatch.elapsedMilliseconds} '
      'ms: $found',
    );
    perMime.forEach((mime, line) => _log('lyrics $mime: $line'));
  }

  // Cost of one file read of the per-file pass (MediaMetadataRetriever), per
  // MIME type: 20 tracks of different albums each, picture at both sizes.
  Future<void> _fileTimes() async {
    final db = _db!;
    final source = _source!;
    final tracks = await (db.select(
      db.tracks,
    )..where((t) => t.trackNumber.equals(2) | t.trackNumber.isNull())).get();
    final byMime = <String, List<TrackRow>>{};
    for (final t in tracks) {
      final list = byMime[t.mimeType ?? '?'] ??= [];
      if (list.length < 20) list.add(t);
    }
    for (final MapEntry(key: mime, value: list) in byMime.entries) {
      final stopwatch = Stopwatch()..start();
      var pictures = 0;
      for (final t in list) {
        if (await source.artwork(MediaId.parse(t.id), ArtworkSize.large) !=
            null) {
          pictures++;
        }
      }
      _log(
        'file read $mime: ${(stopwatch.elapsedMilliseconds / list.length).toStringAsFixed(1)} '
        'ms each over ${list.length} files, $pictures with a picture',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Library scan harness (WI-022)')),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: _busy ? null : () => _run(askAccess: true),
                  child: const Text('Scan again'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _run(full: true),
                  child: const Text('Full scan'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                for (final line in _lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      line,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
