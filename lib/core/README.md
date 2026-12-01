# core

Cross-cutting code with no feature or UI of its own (ADR-001): logging,
errors, result types, platform channels, utilities.

Now here:

- `database/` — the local database (ADR-004, WI-020): `AppDatabase` (drift,
  schema v5: v1 from WI-020, `library_scan_marks` added by WI-022, `pins`
  added by WI-023, `saved_queues` / `saved_queue_entries` /
  `playback_sessions` by WI-025, `source_kind` / `source_id` on
  `play_events` and `playback_sessions` by WI-055), the FTS5 search index in `search.drift`,
  `storedDateTime`, every table in `tables/`, and `appDatabaseProvider`
  (`database_provider.dart`, WI-023): the one database every feature's
  `data/` reads, overridden with the opened database by the app (WI-026)
  and with an in-memory one by tests. Tables hold primitive columns only, so
  `core` imports no feature code; each feature's `data/` maps rows to its
  models.
