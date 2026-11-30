import 'dart:async';

import 'package:offbeat_music/features/player/domain/source_availability.dart';

/// A [SourceAvailability] in memory: every source can be opened except those
/// in [missing]. Each check is recorded in [checks].
final class FakeSourceAvailability implements SourceAvailability {
  /// Sources that cannot be opened.
  Set<Uri> missing = {};

  /// When set, [canOpen] throws it (the platform check failed).
  Object? error;

  /// The sources of each check, in order.
  final checks = <List<Uri>>[];

  /// When set, every check waits for it before answering (from [missing]
  /// as it is then).
  Completer<void>? hold;

  @override
  Future<List<bool>> canOpen(List<Uri> sources) async {
    checks.add(List.unmodifiable(sources));
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return [for (final uri in sources) !missing.contains(uri)];
  }
}
