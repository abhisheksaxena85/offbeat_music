# Architecture — offbeat_music

**Version:** 1.2 (owner decisions on open items) · **Last updated:** 2026-11-30 · **Changed by:** owner decisions of 2026-11-30 recorded in BACKLOG (no WI)

> This file describes the **current** system. Before editing, copy it to `history/ARCH-NNN-<date>.md` (CLAUDE.md §4).

## 1. Overview

Offbeat is an offline music player for Android and iOS with two modes, Simple and Studio (FEAT-002, FEAT-003). The counter demo is gone. The app starts into a Riverpod `ProviderScope` and a `go_router` router with three placeholder routes, themed with the Lamplight tokens (dark by default, light and system on request). No product feature is built yet: no audio, database tables or real screens.

## 2. Tech stack

| Area | Choice |
|---|---|
| Framework | Flutter 3.47.2 stable (framework `d3b14c8769`), Dart 3.13.2; `sdk: ^3.13.2` |
| Platforms (v1) | Android (`minSdk = flutter.minSdkVersion`, 24 in Flutter 3.47.2) and iOS (deployment target 15.0) — ADR-001. The web, macOS, Windows and Linux folders stay in the repo but are not built or tested in v1 |
| State management | Riverpod 3 with code generation — ADR-002 |
| Navigation | `go_router`, routes `/start`, `/s/...`, `/x/...` — ADR-003 |
| Persistence | drift (SQLite) for data, `shared_preferences` for settings — ADR-004. drift bundles SQLite through `sqlite3` 3.x build hooks; `sqlite3_flutter_libs` is not used (end-of-life) |
| Localisation | `flutter_localizations` + `intl`, ARB files in `lib/l10n/`, `flutter gen-l10n` (`generate: true`, `l10n.yaml`) |
| Theming and type | Material 3 `ThemeData` from the Lamplight tokens: `ColorScheme` + the `OffbeatColors` `ThemeExtension` (ADR-007). Bricolage Grotesque variable font bundled in `assets/fonts/` (no `google_fonts`, no run-time download); its OFL licence is registered with `LicenseRegistry` |
| Networking / audio | None. The app makes no network calls at run time (offline-only in v1) |
| Version control | git, branch `main`, remote `origin` on GitHub |

### 2.1 Pinned packages (resolved 2026-11-30, latest stable on pub.dev)

| Package | Constraint | Locked | Kind | Why |
|---|---|---|---|---|
| `flutter_riverpod` | `^3.5.0` | 3.5.0 | dependency | ADR-002 |
| `riverpod_annotation` | `^4.0.8` | 4.0.8 | dependency | ADR-002 |
| `go_router` | `^18.1.4` | 18.1.4 | dependency | ADR-003 (planned as 17.x; 18 is the current major) |
| `drift` | `^2.35.4` | 2.35.4 | dependency | ADR-004 (pulls `sqlite3` 3.5.2) |
| `shared_preferences` | `^2.5.6` | 2.5.6 | dependency | ADR-004 |
| `path_provider` | `^2.1.6` | 2.1.6 | dependency | ADR-004 (database and artwork folders) |
| `intl` | `^0.20.3` | 0.20.3 | dependency | Localisation |
| `flutter_localizations` | SDK | — | dependency | Localisation |
| `cupertino_icons` | `^1.0.8` | 1.0.9 | dependency | Template; 2.0.0 exists, not upgraded here |
| `riverpod_generator` | `^4.0.10` | 4.0.10 | dev | ADR-002 |
| `drift_dev` | `^2.35.3` | 2.35.3 | dev | ADR-004 |
| `build_runner` | `^2.17.1` | 2.17.1 | dev | Code generation |
| `flutter_lints` | `^6.0.0` | 6.0.0 | dev | Lints |
| `flutter_test` | SDK | — | dev | Tests |

WI-015 added no package.

### 2.2 Bundled assets

| Asset | Source | Licence | sha256 |
|---|---|---|---|
| `assets/fonts/BricolageGrotesque-Variable.ttf` (family `Bricolage Grotesque`; axes `wght` 200–800, `wdth` 75–100, `opsz` 12–96) | `github.com/google/fonts`, `ofl/bricolagegrotesque/BricolageGrotesque[opsz,wdth,wght].ttf`, commit `6ce172f74aa3` | SIL OFL 1.1 | `413e7357809ddd12fd80a96a8a396de0e401638d4acd3cb3e37532f0472ac682` |
| `assets/fonts/OFL.txt` | same folder and commit | — | `4b5a7d8f37f5602621c8a8d7358a6a2e71317e6c231c661e15aef0275d3e07ba` |

## 3. Code structure

Feature-first (ADR-001). Folders without code hold a short `README.md`.

```
lib/
  main.dart                 runApp(ProviderScope(OffbeatApp))
  app/
    app.dart                OffbeatApp: MaterialApp.router + themes + localisation delegates
    router.dart             routerProvider (@Riverpod keepAlive) → GoRouter
    router.g.dart           generated
    routes.dart             AppRoutes: /start, /s/home, /x/home
    placeholder_pages.dart  RoutePlaceholderPage (shows its location), RouteErrorPage
    first_run/              README — WI-026
    shells/simple/          README — Simple shell, WI-028
    shells/studio/          README — Studio shell, WI-029
  core/                     README — logging, errors, result types, platform channels
  design/                   README — design system (ADR-007)
    tokens/
      colors.dart           OffbeatColors (ThemeExtension): .dark / .light, design-direction.md §2.1 + glow fallback
      typography.dart       OffbeatType: the eight roles of §3, textTheme; withTabularFigures()
      spacing.dart          OffbeatSpacing (§4)
      radii.dart            OffbeatRadii (§4), sleeveFor(size)
      elevation.dart        OffbeatElevation: blur, translucency, light-only shadow (§4)
      motion.dart           OffbeatMotion: durations and curve (§6)
    theme/
      offbeat_theme.dart    OffbeatTheme.dark / .light (ThemeData), colorSchemeFor()
      theme_mode.dart       themeModeControllerProvider (@Riverpod keepAlive): ThemeMode, default dark
      theme_mode.g.dart     generated
      font_licences.dart    registerFontLicences() (idempotent, called by OffbeatApp)
  features/                 README — per-feature layout: data/ domain/ presentation/{shared,simple,studio}
  l10n/
    app_en.arb              English strings (template)
    app_localizations*.dart generated by flutter gen-l10n
assets/fonts/               Bricolage Grotesque variable TTF + OFL.txt (§2.2)
test/                       mirrors lib/
  app/router_smoke_test.dart
  design/                   colours (§2.1), contrast (§9), typography, tokens, themes; support.dart (hex, WCAG ratio)
l10n.yaml                   gen-l10n settings (output class AppLocalizations, non-nullable getter)
```

`integration_test/` (ADR-001) arrives with WI-052.

## 4. Modules

| Module | Responsibility | Status |
|---|---|---|
| `app` | App widget, router, (later) shells and first run | Skeleton: three placeholder routes and an error page; no redirects yet (WI-027) |
| `core` | Cross-cutting utilities | Empty |
| `design` | Tokens, theme, components | Tokens, dark and light themes, theme-mode provider (WI-015). Accent engine WI-016; components WI-017, WI-018 |
| `features/*` | Product features | None yet (first: WI-020, WI-021) |
| `l10n` | Strings | `appTitle`, `routeNotFoundTitle`, `routeNotFoundBody` |

## 5. Conventions

- **Lints:** `flutter_lints` plus `always_declare_return_types`, `avoid_print`, `prefer_const_constructors`, `prefer_const_constructors_in_immutables`, `prefer_const_declarations`, `prefer_const_literals_to_create_immutables`, `unawaited_futures` (`analysis_options.yaml`). `require_trailing_commas` is left out because it conflicts with the current `dart format` style.
- **Formatting:** `dart format`.
- **Code generation:** `dart run build_runner build -d` (Riverpod, drift) and `flutter gen-l10n` (also run by `flutter pub get` / builds). Generated files (`*.g.dart`, `lib/l10n/app_localizations*.dart`) are committed so the repo builds without running the generators.
- **Providers:** live next to the code that owns them; services are providers and are overridden with fakes in tests (ADR-002). Tests that need the router use a `ProviderContainer` with `UncontrolledProviderScope`.
- **Routes:** locations are constants in `AppRoutes`; no string literals in navigation calls.
- **Strings:** user-facing text comes from `AppLocalizations`.
- **Features:** logic, models and repositories exist once; only layouts differ by mode; features never import each other's `data/` (ADR-001).
- **Design tokens:** widgets read colours from `Theme.of(context).extension<OffbeatColors>()!` (or the `ColorScheme`) and type from `OffbeatType` / the text theme; no colour literals or ad-hoc font sizes in features. Token names follow `design-direction.md` (`bg`, `surface1…3`, `text1…3`, `line`, `brass`, `onAccent`, …). Spacing, radius, elevation and motion are constants (`OffbeatSpacing`, `OffbeatRadii`, `OffbeatElevation`, `OffbeatMotion`); they do not change with the theme.
- **Type styles:** weight is set with `fontWeight` only (the engine drives the `wght` axis from it, so `copyWith(fontWeight:)` works). Width and optical size are `FontVariation`s (`wdth`, `opsz` = font size); a style copied with a new `fontSize` keeps its old optical size. Times and counts use `withTabularFigures()` (`micro` has it already).
- **Version control:** one commit per work item, message `WI-NNN: <title>` (CLAUDE.md §3.7). The design generator's output (`docs/**/design/node_modules/`, `docs/**/design/project/`) is ignored; its sources are tracked.
- **Desktop plugin registrants:** `flutter pub get` rewrites `linux/`, `macos/` and `windows/` plugin registrant files when plugins change. Those folders are out of scope in v1 (ADR-001), but the regenerated files are committed (owner decision 2026-11-30; first commit `6167f7f`): whenever `pub get` changes them, they go into the commit of the WI that ran it, even though they are outside its file list.

## 6. Known gaps / open decisions

- Mode-aware redirects and the two shells (ADR-003): WI-027 to WI-029.
- Audio engine (ADR-006): WI-024.
- Music source on the device (ADR-005): spike WI-019.
- Accent from artwork, glow and data tone (ADR-007): WI-016. Until then the accent is brass and the glow its fixed fallback.
- The theme mode lives in memory only; it is persisted by the settings store (WI-021) and changed in Appearance (WI-039).
- Script fallback for titles the font does not cover (ADR-007 names Noto Sans) relies on the platform's font fallback; nothing extra is bundled. Owner decision 2026-11-30: keep it for now; WI-051 checks a Devanagari and a Tamil title on Android and iOS.
- Database schema (ADR-004): WI-020.

## Revision history

| Version | Date | Snapshot | Cause (WI / ADR) | Summary |
|---|---|---|---|---|
| 0 | 2026-11-29 | `history/ARCH-000-2026-11-29.md` | Project setup | Baseline: Flutter counter template |
| 0.1 | 2026-11-30 | `history/ARCH-001-2026-11-30.md` (the file as it was before this change) | WI-013 | Toolchain versions, version control and baseline check results recorded. No structure change |
| 1 | 2026-11-30 | `history/ARCH-002-2026-11-30.md` (v0.1, as it was before this change) | WI-014; ADR-001, ADR-002, ADR-003, ADR-004 | Counter removed. Feature-first structure, Riverpod 3 + codegen, go_router with placeholder routes, drift and shared_preferences pinned, localisation, stricter lints |
| 1.1 | 2026-11-30 | `history/ARCH-003-2026-11-30.md` (v1, as it was before this change) | WI-015; ADR-007 | Design layer added: `lib/design/tokens/` and `lib/design/theme/`, bundled Bricolage Grotesque in `assets/fonts/`, `OffbeatApp` wired to dark/light themes through `themeModeControllerProvider` (default dark). No package added |
| 1.2 | 2026-11-30 | `history/ARCH-004-2026-11-30.md` (v1.1, as it was before this change) | Owner decisions 2026-11-30 (BACKLOG Proposed table; no WI) | Desktop plugin registrants are now committed whenever `pub get` changes them; script fallback note points to the WI-051 check. No structure change |
