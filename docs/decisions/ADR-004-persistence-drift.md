# ADR-004 — Persistence: drift and shared_preferences

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-020, WI-021 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

## Context

The app keeps a library index (thousands of tracks), playlists, likes, play history, stats, smart-playlist rules, tag overrides and equalizer presets, plus simple settings (mode, theme, first-run flag).

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. `shared_preferences` / JSON files only | Simple | No queries; history and stats would be slow |
| B. Hive / Isar | Fast key-value / object store | Weaker relational queries (stats, smart playlists); maintenance status of Isar has been uncertain |
| C. drift (SQLite) for data + `shared_preferences` for settings | Typed SQL, joins, full-text search (FTS5), migrations, in-memory DB for tests | Code generation |

## Decision

**Option C.** drift for everything relational, with FTS5 for search; `shared_preferences` for settings; artwork thumbnails cached as files in the app support folder.

Rules: every schema change is a numbered drift migration with a test; repositories return domain models, never drift rows.

## Consequences

- One database file per install; deleting the app's data resets it.
- WI-052 measures query times with a 10 000-track library.
