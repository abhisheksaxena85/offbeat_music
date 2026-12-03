# WI-056 — Icon package: upgrade or remove cupertino_icons

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-053 |
| Prompt | `../prompts/WI-056.prompt.md` |
| Related ADR | none |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

The `cupertino_icons` dependency (1.0.9, a template leftover) is no longer outdated: removed if the app does not use it, or upgraded to 2.0.0 with every use checked if it does.

## 2. Scope

**In scope**
- Find every use of `CupertinoIcons` in `lib/` and `test/` (the app's icons are Lucide via `flutter_lucide`, ADR-007).
- Owner decision (2026-12-03): if nothing uses it, remove `cupertino_icons` from `pubspec.yaml` (nothing then needs upgrading again); if something uses it, upgrade to `^2.0.0`, read its changelog for renamed or changed glyphs, and compare each affected screen with a screenshot.
- Close the BACKLOG "Upgrade `cupertino_icons`" row.

**Out of scope**
- Any other dependency upgrade (log each as Proposed).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| lib/** and test/** that use `CupertinoIcons` (only if it is used) | Modify |
| docs/architecture/ARCHITECTURE.md (pinned packages) + snapshot | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-056/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — `grep -rn CupertinoIcons lib test` result recorded; the package is removed (no uses) or at ^2.0.0 (uses checked with screenshots).
- [ ] AC2 — `flutter build appbundle --release` still succeeds; app size before/after recorded.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [ ] BACKLOG status = Done

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (1 session). |

## 8. After (filled when closing)

_Not closed._
