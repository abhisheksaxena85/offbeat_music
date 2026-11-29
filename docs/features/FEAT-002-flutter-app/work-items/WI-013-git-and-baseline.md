# WI-013 — Initialise git and record the baseline

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Done |
| Depends on | — |
| Prompt | `../prompts/WI-013.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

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

- [x] AC1 — `git status` is clean after the baseline commit; `git log` shows the baseline commit and the WI-013 commit.
- [x] AC2 — `.gitignore` ignores `docs/**/design/node_modules/`, `docs/**/design/project/`, and Flutter build output; the design sources (`gen/`, `assets/`, `preview/`, `previews/`) are tracked.
- [x] AC3 — ARCHITECTURE.md records the Flutter and Dart versions (`flutter --version`), and the baseline `flutter analyze` / `flutter test` results.
- [x] AC4 — No file under `lib/`, `test/` or the platform folders changed.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic (not applicable: this WI adds no code)
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: snapshot ARCH-001; version stays 0 (changed during execution to 0 → 0.1, see the execution log)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-013: Initialise git and record the baseline`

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
| 2026-11-30 | Baseline checks run on the untouched template with Flutter 3.47.2 (framework revision d3b14c8769, the revision recorded in `.metadata`; Dart 3.13.2; DevTools 2.60.0). `flutter pub get --enforce-lockfile`: resolved, `pubspec.lock` unchanged. `dart format --output=none --set-exit-if-changed .`: 2 files, 0 changed. `flutter analyze`: No issues found. `flutter test`: 1 test, all passed. Where they ran: Flutter is not installed in the shell this session has on the owner's computer, so the SDK was fetched from the official repository at tag 3.47.2 into the session's own Linux workspace and the checks ran there on copies of `lib/`, `test/`, `pubspec.yaml`, `pubspec.lock` and `analysis_options.yaml` (hashes equal to the project's files before and after). The Flutter version installed on the owner's Mac could not be queried. |
| 2026-11-30 | Change of situation: while this WI was in progress the owner initialised git on their Mac and committed the whole tree as `3c45d1a` "Project Setup" (Abhishek, 2026-11-30 03:55:31 +0530, 328 files, branch `main`), then added the remote `origin` (GitHub). That commit already contains this WI as In Progress. Decision: it is adopted as the baseline commit. The prompt's step "first commit: Baseline: Flutter template and project docs" is therefore not executed, and the owner's commit is not amended, renamed or rewritten. |
| 2026-11-30 | For the record: at 03:56 IST this session ran `git init -b main` in the project folder, having seen no `.git` folder six minutes earlier. Git answered "Reinitialized existing Git repository" and ignored the branch option. Effect: none on history, branch or files; git rewrote `.git/config` with the same default values (the owner's remote settings were added after it and are intact). No further `git init` was run. |
| 2026-11-30 | Deviation from the prompt, to follow CLAUDE.md §4: the prompt says the ARCHITECTURE.md version "stays 0". CLAUDE.md §4 says every edit bumps the version, and two different texts both called v0 would be ambiguous. The version goes 0 → 0.1 (facts only, no structure change); v1 stays reserved for WI-014. The planning error was in the prompt. |
| 2026-11-30 | Not done on purpose: no `git push`. The WI-013 commit stays on the owner's local `main`; publishing to GitHub is the owner's call. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: `docs/architecture/history/ARCH-001-2026-11-30.md` (verbatim snapshot of ARCHITECTURE.md v0, taken before the edit)
- Files modified:
  - `.gitignore`: five lines appended (a comment and two rules: `docs/**/design/node_modules/`, `docs/**/design/project/`). Nothing removed or reordered.
  - `docs/architecture/ARCHITECTURE.md`: v0 → v0.1. Added the toolchain and version-control rows in §2, the new §2.1 "Baseline checks", one convention line in §5, one revision row. No structure change.
  - This WI file, `docs/work-items/BACKLOG.md` (status, next ARCH id → ARCH-002), `docs/changelog/CHANGELOG.md`; `docs/features/FEAT-002-flutter-app/requirement.md` (status line: In Progress).
- Files deleted: none
- Summary of change: the project is under git on branch `main`. The owner created the repository and the baseline commit `3c45d1a` "Project Setup" themselves while this WI was running; this WI adopted it, added the ignore rules for the design generator's output, and recorded the toolchain and the baseline check results in ARCHITECTURE.md.
- Baseline check results (Flutter 3.47.2, Dart 3.13.2, untouched template): `flutter pub get --enforce-lockfile` resolved with `pubspec.lock` unchanged · `dart format --output=none --set-exit-if-changed .` 2 files, 0 changed · `flutter analyze` No issues found · `flutter test` 1 test, passed.
- AC evidence:
  - AC1: on the baseline commit, `git status --short` printed nothing (checked twice, first at 03:56 IST and again just before `.gitignore` was edited, while no file of this WI had changed yet). The second half (the WI-013 commit in `git log`, clean status after it) is met by the commit that carries this text; a file cannot contain the hash of its own commit, so the hash and the clean status after it are reported to the owner at close-out.
  - AC2: `git check-ignore -v` matches `…/design/node_modules/x/index.js` (rule at `.gitignore:52`), `…/design/project/Main.dc.html` (`.gitignore:53`), `build/app.apk` (`/build/`, line 33) and `.dart_tool/package_config.json` (line 29); it matches none of `design/gen/kit.js`, `design/assets/urls.json`, `design/preview/check.js`, `design/previews/foundations.png`, `design/package.json`. `git ls-files` lists the generator's sources (9 files in `gen/`, 25 in `assets/`, 7 in `preview/`, 15 in `previews/`) and no `node_modules` or `project` path.
  - AC3: ARCHITECTURE.md §2 (Toolchain row) and §2.1.
  - AC4: `git diff --stat HEAD -- lib test android ios web macos linux windows pubspec.yaml pubspec.lock analysis_options.yaml` is empty; the sha256 of `lib/main.dart`, `test/widget_test.dart`, `pubspec.yaml`, `pubspec.lock` and `analysis_options.yaml` in the working tree equals the one in commit `3c45d1a`.
- Limits, stated plainly:
  - The checks ran in the session's Linux workspace with the Flutter release named in `.metadata`, not on the owner's Mac. The Mac's installed Flutter version is unverified. Confirm with `flutter --version && flutter analyze && flutter test`.
  - The baseline commit is the owner's `3c45d1a` "Project Setup", not a commit named as the prompt says. See the execution log.
  - ARCHITECTURE.md version is 0.1, not 0 as the prompt says. See the execution log.
- Git: this WI's commit is authored with the identity already used in this repository (Abhishek, as in `3c45d1a`), passed for that one command only; nothing was written to git config. The message ends with the Claude co-author and session lines. Not pushed.
- Follow-up WIs created: none.
