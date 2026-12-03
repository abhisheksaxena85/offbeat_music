# Architecture Decision Records

One file per decision: `ADR-NNN-<kebab-name>.md`, copied from `../_templates/ADR_TEMPLATE.md`.

Write an ADR whenever a work item would change existing architecture or existing behaviour, or introduce a foundational choice (state management, routing, storage, audio engine, backend). ADRs in `Proposed` status need the user's confirmation before implementation.

| ID | Title | Status | Date | Related WI |
|---|---|---|---|---|
| ADR-001 | Platforms and code structure | Accepted (amended by ADR-009, ADR-014) | 2026-11-30 | WI-014 |
| ADR-002 | State management: Riverpod | Accepted | 2026-11-30 | WI-014 |
| ADR-003 | Navigation and the two-mode shell | Accepted | 2026-11-30 | WI-014, WI-027 |
| ADR-004 | Persistence: drift and shared_preferences | Accepted | 2026-11-30 | WI-020, WI-021 |
| ADR-005 | Music source: local library through platform channels | Accepted (amended by ADR-009, ADR-014, ADR-015) | 2026-11-30 | WI-019, WI-022 |
| ADR-006 | Audio engine: just_audio, audio_service, audio_session | Accepted (amended by ADR-009, ADR-011, ADR-013, ADR-014) | 2026-11-30 | WI-024, WI-041…WI-044 |
| ADR-007 | Theming, typography, icons and colour from artwork | Accepted | 2026-11-30 | WI-015…WI-018 |
| ADR-008 | Design elements deferred or reduced in v1 | Accepted (amended by ADR-009, ADR-011 to ADR-013) | 2026-11-30 | WI-026…WI-050 |
| ADR-009 | Android only | Accepted (amended by ADR-014: Android and macOS) | 2026-11-30 | WI-019…WI-053 |
| ADR-010 | Tag edits move a song between albums and artists | Accepted | 2026-12-02 | WI-046 |
| ADR-011 | Audio effects and the visualizer on Android | Accepted | 2026-12-03 | WI-058…WI-060 |
| ADR-012 | Voice search with on-device recognition only | Accepted | 2026-12-03 | WI-061, WI-067 |
| ADR-013 | Cast to Google Cast devices from a local server | Accepted | 2026-12-03 | WI-062, WI-063 |
| ADR-014 | Offbeat on macOS (Windows withdrawn) | Accepted | 2026-12-03 | WI-064…WI-068 |
| ADR-015 | WAV songs named by their tags join artists by name | Accepted | 2026-12-03 | WI-057 |
