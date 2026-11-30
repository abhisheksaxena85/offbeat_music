import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_database.dart';

part 'database_provider.g.dart';

/// The app's database, shared by every feature's `data/` layer (ADR-004).
///
/// The app opens it once (`AppDatabase.openDefault()`, WI-026) and overrides
/// this provider with it; tests override it with
/// `AppDatabase(NativeDatabase.memory())`. Whoever opens the database closes
/// it.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) => throw StateError(
  'appDatabaseProvider was not overridden: open the database with '
  'AppDatabase.openDefault() and override the provider.',
);
