# WI-013 — Initialise git and record the baseline

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | In Progress |
| Depends on | — |
| Prompt | `../prompts/WI-013.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | — |

## 1. Objective

The project is a git repository with one baseline commit, the design generator's build output is ignored, and the current `flutter analyze` / `flutter test` results are recorded, so every later WI has a clean diff and a known starting point.

## 2. Scope

**In scope**
- `git init`, `.gitignore` additions, first commit of the current tree
- Recording the Flutter and Dart versions and baseline check results in ARCHITECTURE.md §2 (a revision row; snapshot first per CLAUDE.md §4)

**Out of scope**
- Any change to `lib/`, `test/` or platform folders
- Adding dependencies

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| .gitignore | Modify |
| docs/architecture/ARCHITECTURE.md | Modify (tooling facts and revision row only) |
| docs/architecture/history/ARCH-001-<date>.md | New (snapshot before the edit) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — `git status` is clean after the baseline commit; `git log` shows the baseline commit and the WI-013 commit.
- [ ] AC2 — `.gitignore` ignores `docs/**/design/node_modules/`, `docs/**/design/project/`, and Flutter build output; the design sources (`gen/`, `assets/`, `preview/`, `previews/`) are tracked.
- [ ] AC3 — ARCHITECTURE.md records the Flutter and Dart versions (`flutter --version`), and the baseline `flutter analyze` / `flutter test` results.
- [ ] AC4 — No file under `lib/`, `test/` or the platform folders changed.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: snapshot ARCH-001; version stays 0
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-013: Initialise git and record the baseline`

---

## 6. Before (filled when starting)

- Version control: the project folder is **not** a git repository (no `.git` folder; `git rev-parse` fails). 366 files outside `build/`, `.dart_tool/` and `.idea/`.
- Files and their current behaviour:
  - `.gitignore` (root): the Flutter template's file, unchanged (ignores `.dart_tool/`, `/build/`, `.idea/`, `*.iml`, `.DS_Store` and similar). It has no rule for the design generator's output: `docs/**/design/node_modules/` and `docs/**/design/project/` would be committed if someone runs `npm install` or `node gen/build.js` there. Neither folder exists in the project today.
  - `android/`, `ios/`, `linux/`, `macos/`, `windows/` each have the template's own `.gitignore` (unchanged; not touched by this WI).
  - `docs/architecture/ARCHITECTURE.md`: version 0 (baseline), last updated 2026-11-29. §2 says "Flutter, Dart SDK ^3.13.2" but records no Flutter version and no check results. Revision history has one row (v0, snapshot `ARCH-000-2026-11-29.md`).
  - `docs/architecture/history/`: `ARCH-000-2026-11-29.md` only.
  - `.metadata` records the Flutter revision that created the project: `d3b14c876900e553bc736ca19295fc09e3853e8e`, channel stable.
- `lib/main.dart` (122 lines), `test/widget_test.dart` (30 lines), `pubspec.yaml`, `pubspec.lock` (213 lines), `analysis_options.yaml` (38 lines): the untouched counter template. This WI must not change them.
- Current test status: not recorded anywhere yet. Measuring `flutter analyze` and `flutter test` on the untouched template is part of this WI; the results go into the execution log, "After" and ARCHITECTURE.md.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |

## 8. After (filled when closing)

_Not closed._
