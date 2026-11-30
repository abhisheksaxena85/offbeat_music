# core

Cross-cutting code with no feature or UI of its own (ADR-001): logging,
errors, result types, platform channels, utilities.

Now here:

- `database/` — the local database (ADR-004, WI-020): `AppDatabase` (drift,
  schema v2: v1 from WI-020, `library_scan_marks` added by WI-022), the FTS5 search index in `search.drift`, `storedDateTime`, and
  every table in `tables/`. Tables hold primitive columns only, so `core`
  imports no feature code; each feature's `data/` maps rows to its models.
