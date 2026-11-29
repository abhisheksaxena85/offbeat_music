# Architecture — offbeat_music

**Version:** 0 (baseline) · **Last updated:** 2026-11-29 · **Changed by:** project setup

> This file describes the **current** system. Before editing, copy it to `history/ARCH-NNN-<date>.md` (CLAUDE.md §4).

## 1. Overview

Default Flutter starter app ("counter" demo). No product features implemented yet.

## 2. Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter, Dart SDK ^3.13.2 |
| Platforms | android, ios, web, macos, linux, windows |
| Dependencies | `cupertino_icons ^1.0.8` |
| Dev dependencies | `flutter_test`, `flutter_lints ^6.0.0` |
| State management | `StatefulWidget` / `setState` (template default) — not yet decided for the product |
| Navigation | Single `home:` route — not yet decided |
| Persistence / networking / audio | None |

## 3. Code structure

```
lib/
  main.dart        MyApp (MaterialApp) → MyHomePage (StatefulWidget counter)
test/
  widget_test.dart default counter smoke test
```

## 4. Modules

| Module | Responsibility | Status |
|---|---|---|
| — | — | — |

## 5. Conventions

- Lints: `flutter_lints` (see `analysis_options.yaml`).
- Formatting: `dart format`.
- Folder structure for features: to be decided by the first feature's ADR.

## 6. Known gaps / open decisions

- Folder structure (feature-first vs layer-first)
- State management approach
- Routing approach
- Audio playback library, storage, backend

## Revision history

| Version | Date | Snapshot | Cause (WI / ADR) | Summary |
|---|---|---|---|---|
| 0 | 2026-11-29 | `history/ARCH-000-2026-11-29.md` | Project setup | Baseline: Flutter counter template |
