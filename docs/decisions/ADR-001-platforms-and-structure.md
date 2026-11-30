# ADR-001 — Platforms and code structure

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-014 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

> **Amended by ADR-009 (2026-11-30): Offbeat is Android only.** Where this record mentions iOS, iPhone or the iOS simulator, ADR-009 takes precedence.

## Context

ARCHITECTURE.md v0 is the Flutter counter template with six platform folders and no structure decided (§6 "Known gaps"). The designs are phone screens (390 × 844) for two modes that share most data and logic but differ in layout.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. Layer-first (`lib/data`, `lib/domain`, `lib/ui`) | Familiar | One feature is spread across three trees; two modes double the `ui` tree |
| B. Feature-first, mode-specific widgets inside each feature | A feature's data, logic and both layouts sit together; shared logic exists once | Needs a rule for what is shared |
| C. Two separate apps or packages per mode | Strong separation | Duplicated logic; a mode switch would mean two engines |

## Decision

**Option B.** v1 targets **Android and iOS** only.

```
lib/
  main.dart                 entry: bootstrap, ProviderScope, audio service init
  app/                      app widget, router, shells (simple/, studio/), first run
  core/                     logging, errors, result types, platform channels, utils
  design/                   tokens, theme, typography, accent engine, components
  features/<feature>/
    data/                   repositories, data sources, database tables
    domain/                 models and pure logic
    presentation/
      shared/               widgets used by both modes
      simple/               Simple mode layouts
      studio/               Studio mode layouts
  l10n/                     ARB files
test/                       mirrors lib/
integration_test/           end-to-end flows (WI-052)
```

Rules:
- Logic, models and repositories exist **once**; only layouts differ by mode.
- A screen that exists in both modes has one route and one controller, and picks its layout from the current mode.
- `features/` never import each other's `data/` directly; they go through providers.
- Android: `minSdk` 24 or the Flutter default, whichever is higher (needed for media APIs); iOS: 15.0.
- Web, macOS, Windows and Linux folders stay untouched and are not built or tested in v1.

## Consequences

- ARCHITECTURE.md v0 → v1 in WI-014 (snapshot ARCH-001 first).
- The counter demo is removed.
- Risk: the shared/simple/studio split needs discipline; WI reviews check that logic is not duplicated.
