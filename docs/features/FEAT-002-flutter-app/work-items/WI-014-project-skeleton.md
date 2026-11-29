# WI-014 — Project skeleton, dependencies and architecture v1

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Done |
| Depends on | WI-013; ADR-001, ADR-002, ADR-003, ADR-004 accepted |
| Prompt | `../prompts/WI-014.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-004 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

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

- [x] AC1 — `lib/` matches the structure in ADR-001 (empty folders hold a short `README.md` or a placeholder file).
- [x] AC2 — The app launches on Android and iOS and shows the `/start` placeholder; no counter code remains.
- [x] AC3 — A smoke test pumps the app and navigates to each placeholder route.
- [x] AC4 — `dart run build_runner build -d` runs cleanly; generated files are committed.
- [x] AC5 — ARCHITECTURE.md is v1: stack with pinned versions, code structure, modules table, conventions, revision row; the v0 text is preserved in `history/`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: v0 → v1
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-014: Project skeleton, dependencies and architecture v1`

---

## 6. Before (filled when starting)

Toolchain on the owner's Mac: Flutter 3.47.2 stable (framework `d3b14c8769`), Dart 3.13.2, the same release as the 2026-11-30 trial run, so the prompt's trial notes hold. Working tree clean at `854f6fb`.

| File | Current state |
|---|---|
| `pubspec.yaml` / `pubspec.lock` | Template: `cupertino_icons ^1.0.8`; dev `flutter_test`, `flutter_lints ^6.0.0`. No generation or localisation settings |
| `analysis_options.yaml` | `include: package:flutter_lints/flutter.yaml`; excludes `build/` and the six platform folders; no extra rules |
| `l10n.yaml` | Does not exist |
| `lib/main.dart` | Counter template: `MyApp` (`MaterialApp`, `home:`) → `MyHomePage` (`StatefulWidget`, `setState` counter). Only file in `lib/` |
| `test/widget_test.dart` | "Counter increments smoke test" |
| `android/app/build.gradle.kts` | `minSdk = flutter.minSdkVersion` (24 in Flutter 3.47.2), which meets ADR-001 |
| `ios/Runner.xcodeproj/project.pbxproj` | `IPHONEOS_DEPLOYMENT_TARGET = 15.0` in all three build configurations, which meets ADR-001. No `ios/Podfile` exists yet |
| `docs/architecture/ARCHITECTURE.md` | v0.1 (WI-013): counter template, no structure decided |

Checks before any change:

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | Formatted 2 files (0 changed) |
| `flutter analyze` | No issues found (run with `HOME` set to a temporary folder, see the execution log) |
| `flutter test` | 1 test, all passed |

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Prompt corrected before execution: `sqlite3_flutter_libs` removed from the dependency list (end-of-life since drift 2.35 / sqlite3 3.x); notes from a trial run added to the prompt. The trial run was discarded; nothing was committed. Status stays Ready. |
| 2026-11-30 | Started. Dependencies checked: WI-013 Done; ADR-001 to ADR-004 Accepted; no other WI In Progress. |
| 2026-11-30 | `flutter analyze` fails on the owner's Mac before reading any code: `~/.dartServer` is a macOS Alias file, not a folder, so the analysis server cannot create its state folder (`FileSystemException ... errno = 20`). This is outside the repo and was left untouched. Workaround used for every analyze run in this WI: `PUB_CACHE=$HOME/.pub-cache HOME=<temporary folder> flutter analyze`. The owner may want to replace the alias with a real folder. |
| 2026-11-30 | Versions checked on pub.dev through `flutter pub add` / `flutter pub outdated`: every new package resolved to its latest stable release, identical to the trial run (go_router is 18.x, not the 17.x named at planning; ADR-003 names no major, so no deviation). `cupertino_icons` (template) stays at 1.0.9 though 2.0.0 exists: out of scope, logged as Proposed. |
| 2026-11-30 | `flutter pub get` rewrote three desktop plugin registrants (`linux/flutter/generated_plugins.cmake`, `windows/flutter/generated_plugins.cmake`: `jni` added; `macos/Flutter/GeneratedPluginRegistrant.swift`: `SharedPreferencesPlugin` added). They are outside this WI's file list and ADR-001 keeps those folders untouched, so they were restored with `git restore` before the commit. They come back on every `pub get`; logged as Proposed for the owner to decide. |
| 2026-11-30 | No `ios/Podfile` was created: the iOS build needed none, so that file stays absent. `android/` and `ios/` are unchanged (minSdk 24 and iOS 15.0 already meet ADR-001). |

## 8. After (filled when closing)

**Created**
- `l10n.yaml`; `lib/l10n/app_en.arb`; generated `lib/l10n/app_localizations.dart`, `lib/l10n/app_localizations_en.dart`
- `lib/app/app.dart` (`OffbeatApp`: `MaterialApp.router`, localisation delegates, title from `AppLocalizations`)
- `lib/app/router.dart` (`routerProvider`, `@Riverpod(keepAlive: true)`, disposes the router) and generated `lib/app/router.g.dart`
- `lib/app/routes.dart` (`AppRoutes.start`, `.simpleHome`, `.studioHome`)
- `lib/app/placeholder_pages.dart` (`RoutePlaceholderPage`, `RouteErrorPage`)
- README placeholders: `lib/app/first_run/`, `lib/app/shells/simple/`, `lib/app/shells/studio/`, `lib/core/`, `lib/design/`, `lib/features/`
- `test/app/router_smoke_test.dart` (4 tests)
- `docs/architecture/history/ARCH-002-2026-11-30.md` (snapshot of v0.1)

**Modified**
- `pubspec.yaml` / `pubspec.lock`: dependencies listed in ARCHITECTURE.md §2.1; `flutter: generate: true`
- `analysis_options.yaml`: seven extra lint rules
- `lib/main.dart`: counter replaced by `runApp(ProviderScope(child: OffbeatApp()))`
- `docs/architecture/ARCHITECTURE.md`: v0.1 → v1

**Deleted**
- `test/widget_test.dart` (counter test)

**Verification (2026-11-30, Flutter 3.47.2 on the owner's Mac)**

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | Formatted 9 files (0 changed), exit 0 |
| `flutter analyze` (with the `HOME` workaround in the log) | No issues found |
| `flutter test` | 4 tests, all passed |
| `dart run build_runner build -d` | Built cleanly; a second run plus `flutter gen-l10n` and `dart format` left the generated files byte-identical |
| `flutter build apk --debug` | Built `build/app/outputs/flutter-apk/app-debug.apk` |
| `flutter build ios --debug --no-codesign` | Built `build/ios/iphoneos/Runner.app` |

**Acceptance criteria evidence**
- AC1: `lib/` has `main.dart`, `app/` (with `first_run/`, `shells/simple/`, `shells/studio/`), `core/`, `design/`, `features/`, `l10n/`, as in ADR-001; folders without code hold a README. `features/README.md` records the per-feature `data/ domain/ presentation/{shared,simple,studio}` layout because no feature exists yet. `integration_test/` belongs to WI-052.
- AC2: Debug build installed and launched on an iPhone 17 simulator (iOS) and the Pixel 8 emulator (Android); both showed the `/start` placeholder (screenshots checked in the session, not committed). `grep -ri counter lib test` finds nothing.
- AC3: `router_smoke_test.dart` pumps `OffbeatApp`, checks `/start` first, then `go()`es to `/s/home`, `/x/home` and back to `/start`, checking the text and router location each time. It also covers the error page for an unknown location and the localised app title.
- AC4: see the build_runner row above; `lib/app/router.g.dart` and the l10n output are committed.
- AC5: ARCHITECTURE.md v1 has the stack with pinned versions (§2.1), code structure (§3), modules (§4), conventions (§5) and a revision row; v0.1 is preserved in `history/ARCH-002-2026-11-30.md` (v0 was already in `ARCH-000`).
