import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/startup/app_startup.dart';

void main() {
  // Timed from here: the time to S-01 (first frame) and to ready (WI-026).
  final timeline = StartupTimeline();
  WidgetsFlutterBinding.ensureInitialized();

  // Nothing is awaited before the first frame: S-01 Launch shows at once
  // while OffbeatApp starts the app (app/startup/app_startup.dart): the
  // database, the settings store and the background audio service (WI-024;
  // the notification, lock screen and headset buttons reach the same
  // handler as the screens), then the last session (paused), the play
  // history and a rescan when access is already granted.
  runApp(
    ProviderScope(
      overrides: [
        startupTimelineProvider.overrideWithValue(timeline),
        ...startedServiceOverrides,
      ],
      child: const OffbeatApp(),
    ),
  );
  unawaited(
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then(
      (_) => timeline.mark(StartupTimeline.firstFrame),
    ),
  );
}
