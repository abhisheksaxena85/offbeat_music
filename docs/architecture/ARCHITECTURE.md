# Architecture — offbeat_music

**Version:** 0.1 (baseline, tooling facts added) · **Last updated:** 2026-11-30 · **Changed by:** WI-013

> This file describes the **current** system. Before editing, copy it to `history/ARCH-NNN-<date>.md` (CLAUDE.md §4).

## 1. Overview

Default Flutter starter app ("counter" demo). No product features implemented yet.

## 2. Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter, Dart SDK ^3.13.2 |
| Toolchain | Flutter 3.47.2, stable (framework revision `d3b14c8769`, engine hash `1cf1c4773f`), Dart 3.13.2, DevTools 2.60.0. This is the release recorded in `.metadata`, the one that created the project. The version installed on the owner's Mac was not queried (see §2.1) |
| Version control | git, branch `main`, remote `origin` on GitHub. Baseline commit: `3c45d1a` "Project Setup" (2026-11-30), made by the owner |
| Platforms | android, ios, web, macos, linux, windows |
| Dependencies | `cupertino_icons ^1.0.8` |
| Dev dependencies | `flutter_test`, `flutter_lints ^6.0.0` |
| State management | `StatefulWidget` / `setState` (template default) — not yet decided for the product |
| Navigation | Single `home:` route — not yet decided |
| Persistence / networking / audio | None |

### 2.1 Baseline checks (WI-013, 2026-11-30)

Run on the untouched template with the toolchain above. `lib/`, `test/`, `pubspec.yaml`, `pubspec.lock` and `analysis_options.yaml` were byte-identical to baseline commit `3c45d1a`.

| Check | Result |
|---|---|
| `flutter pub get --enforce-lockfile` | Resolved; `pubspec.lock` unchanged |
| `dart format --output=none --set-exit-if-changed .` | 2 files, 0 changed |
| `flutter analyze` | No issues found |
| `flutter test` | 1 test, passed |

Where they ran: in the planning session's Linux workspace, on copies of those files, because Flutter could not be reached on the owner's computer from that session. To confirm on the Mac: `flutter --version && flutter analyze && flutter test`.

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
- Version control: one commit per work item, message `WI-NNN: <title>` (CLAUDE.md §3.7). The design generator's output (`docs/**/design/node_modules/`, `docs/**/design/project/`) is ignored; its sources are tracked.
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
| 0.1 | 2026-11-30 | `history/ARCH-001-2026-11-30.md` (the file as it was before this change) | WI-013 | Toolchain versions, version control and baseline check results recorded. No structure change |
