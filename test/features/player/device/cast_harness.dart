// WI-062 AC3 device check (emulator, as far as it allows): Cast starts and
// searches, and the phone's file server serves a song on the Wi-Fi address
// with ranges and its token, then stops. Not a unit test and not part of the
// app; `flutter test` does not run it.
//
//   adb shell pm grant com.invospec.offbeatmusic \
//     android.permission.ACCESS_LOCAL_NETWORK      # or answer the dialog
//   flutter run -d <device> -t test/features/player/device/cast_harness.dart \
//     --dart-define=URI=<a song's content URI> [--dart-define=SEARCH=10]
//
// Every line goes to the log with the prefix `HARNESS`
// (`adb logcat -s flutter | grep HARNESS`).
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:offbeat_music/features/player/data/channel_cast_media_server.dart';
import 'package:offbeat_music/features/player/data/chrome_cast_service.dart';
import 'package:offbeat_music/features/player/domain/cast_media_server.dart';

void log(String line) {
  // ignore: avoid_print
  print('HARNESS $line');
}

const String _uri = String.fromEnvironment('URI');
const int _search = int.fromEnvironment('SEARCH', defaultValue: 10);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('Cast check'))),
    ),
  );
  unawaited(_check());
}

Future<void> _check() async {
  await Future<void>.delayed(const Duration(seconds: 2));
  // 1. Cast: options from the app's provider, a search while listened.
  final cast = ChromeCastService();
  final started = await cast.start();
  log('cast start: $started');
  if (started) {
    final seen = <String>{};
    final sub = cast.devices().listen((devices) {
      for (final d in devices) {
        if (seen.add(d.id)) log('cast device: ${d.name} (${d.model})');
      }
    });
    await Future<void>.delayed(const Duration(seconds: _search));
    await sub.cancel();
    log('cast search ${_search}s: ${seen.length} device(s)');
  }

  // 2. The file server.
  final server = ChannelCastMediaServer();
  try {
    await server.start();
  } on CastServerUnavailable catch (e) {
    log('server start failed: ${e.reason}');
    log('done');
    return;
  }
  log('server started');
  if (_uri.isEmpty) {
    log('no URI given; done');
    await server.stop();
    return;
  }
  final served = await server.serve([
    CastMediaEntry(key: 'e0', source: Uri.parse(_uri)),
  ]);
  final media = served['e0']!;
  log(
    'served: castable ${media.castable}, ${media.contentType}, '
    'host ${media.url?.host}',
  );
  final url = media.url;
  if (url == null) {
    await server.stop();
    log('done');
    return;
  }
  final client = HttpClient();
  Future<void> get(String label, Uri target, {String? range}) async {
    try {
      final request = await client.getUrl(target);
      if (range != null) request.headers.set('Range', range);
      final response = await request.close();
      var bytes = 0;
      await for (final chunk in response) {
        bytes += chunk.length;
      }
      log(
        '$label: ${response.statusCode}, ${response.headers.contentType}, '
        'length ${response.headers.contentLength}, read $bytes, '
        'range ${response.headers.value('content-range')}',
      );
    } on Object catch (e) {
      log('$label: ${e.runtimeType} $e');
    }
  }

  await get('full', url);
  await get('range 100-199', url, range: 'bytes=100-199');
  await get('suffix -1000', url, range: 'bytes=-1000');
  final segments = [...url.pathSegments];
  segments[0] = '0' * 32;
  await get('wrong token', url.replace(pathSegments: segments));
  await server.stop();
  log('server stopped');
  await get('after stop', url);
  client.close(force: true);
  log('done');
}
