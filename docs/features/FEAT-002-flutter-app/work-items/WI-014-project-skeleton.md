# WI-014 — Project skeleton, dependencies and architecture v1

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Ready |
| Depends on | WI-013; ADR-001, ADR-002, ADR-003, ADR-004 accepted |
| Prompt | `../prompts/WI-014.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-004 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The counter demo is gone. The app starts into an empty router with the folder structure, dependencies, lint rules, localisation and code generation that every later WI builds on, and ARCHITECTURE.md v1 describes it.

## 2. Scope

**In scope**
- Folder structure from ADR-001
- Dependencies: flutter_riverpod + riverpod_annotation (+ riverpod_generator, build_runner), go_router, drift (+ drift_dev), shared_preferences, path_provider, flutter_localizations / intl
- Stricter lints (add to `analysis_options.yaml`: prefer_const, always_declare_return_types, avoid_print, unawaited_futures, require_trailing_commas or the equivalent current set)
- `main.dart` with ProviderScope and `MaterialApp.router`; a router with placeholder routes `/start`, `/s/home`, `/x/home` showing the route name
- Localisation setup (`l10n.yaml`, `lib/l10n/app_en.arb`)
- Android `minSdk` and iOS deployment target from ADR-001
- ARCHITECTURE.md v1

**Out of scope**
- Theme, tokens and components (WI-015+)
- Audio, database tables and real screens

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock, analysis_options.yaml, l10n.yaml | Modify / New |
| lib/** (main.dart, app/, core/, design/, features/, l10n/ placeholders) | New / Modify |
| test/widget_test.dart | Remove (replaced) |
| test/app/router_smoke_test.dart | New |
| android/app/build.gradle(.kts), ios/Podfile, ios/Runner.xcodeproj (deployment target only) | Modify |
| docs/architecture/ARCHITECTURE.md, docs/architecture/history/ARCH-002-<date>.md | Modify / New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — `lib/` matches the structure in ADR-001 (empty folders hold a short `README.md` or a placeholder file).
- [ ] AC2 — The app launches on Android and iOS and shows the `/start` placeholder; no counter code remains.
- [ ] AC3 — A smoke test pumps the app and navigates to each placeholder route.
- [ ] AC4 — `dart run build_runner build -d` runs cleanly; generated files are committed.
- [ ] AC5 — ARCHITECTURE.md is v1: stack with pinned versions, code structure, modules table, conventions, revision row; the v0 text is preserved in `history/`.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: v0 → v1
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-014: Project skeleton, dependencies and architecture v1`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Prompt corrected before execution: `sqlite3_flutter_libs` removed from the dependency list (end-of-life since drift 2.35 / sqlite3 3.x); notes from a trial run added to the prompt. The trial run was discarded; nothing was committed. Status stays Ready. |

## 8. After (filled when closing)

_Not closed._
