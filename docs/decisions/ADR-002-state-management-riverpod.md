# ADR-002 — State management: Riverpod

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-014 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

## Context

The app has long-lived state (playback, queue, library, settings, mode) that many screens read, plus per-screen state. ARCHITECTURE.md v0 uses `setState` only.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. `setState` + `InheritedWidget` | No dependency | Does not scale to streams, async loading and overrides in tests |
| B. Bloc | Explicit events, mature | More boilerplate per screen |
| C. Riverpod 3 (`flutter_riverpod`, with `riverpod_annotation` and code generation) | Async and stream providers, easy test overrides, no `BuildContext` needed in services | Code generation step (already needed for the database) |

## Decision

**Option C: Riverpod 3 with code generation.** At planning time the current major versions were Riverpod 3.x; WI-014 pins the latest stable versions and records them in ARCHITECTURE.md.

Rules: providers live next to the feature that owns them; services (audio, database, scanner) are exposed as providers and overridden with fakes in tests; widgets never call platform code directly.

## Consequences

- `build_runner` becomes part of the workflow (`dart run build_runner build -d`).
- Generated files (`*.g.dart`) are committed so the repo builds without running the generator.
