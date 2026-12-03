// WI-052: host side of `integration_test/large_library_perf_test.dart`.
// Writes each traced action as `build/<key>.timeline_summary.json` (frame
// build and raster times, percentiles) and the rest of the report as
// `build/large_library_perf.json`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    if (data == null) return;
    final rest = <String, Object?>{};
    for (final entry in data.entries) {
      final value = entry.value;
      if (value is Map<String, dynamic> && value.containsKey('traceEvents')) {
        final summary = TimelineSummary.summarize(Timeline.fromJson(value));
        await summary.writeTimelineToFile(
          entry.key,
          pretty: true,
          includeSummary: true,
        );
      } else {
        rest[entry.key] = value;
      }
    }
    await File('build/large_library_perf.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(rest));
  },
);
