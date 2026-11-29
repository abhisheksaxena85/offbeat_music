# WI-012 — Use the owner's names for the two modes on the canvas and in the documents

| Field | Value |
|---|---|
| Feature | FEAT-003 |
| Status | Done |
| Depends on | WI-010, WI-011 |
| Prompt | `../prompts/WI-012.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

The canvas and the living documents say "Simple mode" and "Studio mode", the names the owner uses, and state once how they map to Variant A "Acoustic" and Variant B "Studio".

Origin: goal G4 of FEAT-003. The owner's message of 2026-11-30 calls the two designs "studio mode" and "simple mode"; the canvas still labels the left block "Acoustic".

## 2. Scope

**In scope**
- The thirteen block titles on the canvas ("Acoustic: first run" and so on): wording only
- `design-artifact.md`: how the canvas is organised, counts, a revision note
- `screen-inventory.md`: the legend and a revision row
- `design/README.md` if it names the blocks
- A short glossary in `mode-question.md`

**Out of scope**
- File names and artboard file names (`A-…`, `B-…`, `variant-a-acoustic.md`): renaming them would break links and history
- Artboard titles inside the files, and any artboard content
- Closed work items, prompts and changelog entries (CLAUDE.md §4: history is not rewritten)
- The canvas title

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/design/gen/build.js | Modify (title wording) |
| docs/features/FEAT-001-music-player-ui-design/design-artifact.md | Modify |
| docs/features/FEAT-001-music-player-ui-design/screen-inventory.md | Modify |
| docs/features/FEAT-001-music-player-ui-design/design/README.md | Modify |
| docs/features/FEAT-003-mode-question/mode-question.md | Modify |
| Canvas: `project/canvas.json` | Modify (text of thirteen notes) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — The thirteen block titles read "Simple mode: <group>" or "Studio mode: <group>". Their positions and sizes are unchanged.
- [x] AC2 — The mapping (Simple mode = Variant A "Acoustic"; Studio mode = Variant B "Studio") is stated in `design-artifact.md`, in the inventory legend and in `mode-question.md`.
- [x] AC3 — No artboard file changes: the build differs from the previous one only in `canvas.json`, and there only in the `text` of the thirteen notes.
- [x] AC4 — Closed work items, prompts and changelog entries are untouched.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Canvas before this WI: version `1795984016-d989`, 74 artboards, 14 notes (13 block titles and the sticky beside S-06). Checked on 2026-11-30 03:30 IST: unchanged since it was published in WI-011.
- The thirteen block titles, as they read now (id: text):
  - `t-A-first`: Acoustic: first run · `t-A-main`: Acoustic: main destinations · `t-A-collections`: Acoustic: collections · `t-A-playback`: Acoustic: playback · `t-A-personal`: Acoustic: personal · `t-A-states`: Acoustic: system surfaces and states
  - `t-B-first`: Studio: first run · `t-B-main`: Studio: main destinations · `t-B-collections`: Studio: collections · `t-B-playback`: Studio: playback · `t-B-tools`: Studio: sound tools · `t-B-personal`: Studio: personal · `t-B-states`: Studio: system surfaces and states
- Files and their current behaviour:
  - `design/gen/build.js` names the two blocks "Acoustic" and "Studio" when it writes the row titles.
  - `design-artifact.md`, "How the canvas is organised": "In every row the **Acoustic** (Variant A) screens are on the left and the **Studio** (Variant B) screens are on the right". Its revision table has one row (WI-010) and does not yet list the version published in WI-011.
  - `screen-inventory.md` legend: "**A** = Variant A "Acoustic" (clean, simple, compact) · **B** = Variant B "Studio" (feature-rich, advanced)". The mode names appear only in the rows added by WI-010 and WI-011.
  - `mode-question.md` uses the mode names throughout but has no glossary.
  - `design/README.md` does not name the blocks.
- A hash of every work-item and prompt file and of the changelog is kept, to show afterwards that closed items were not edited.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Published to the canvas: version `1795989725-9250` over `1795984016-d989` (1 file: `canvas.json`). The index was read again right before publishing; it was byte-identical to the one published in WI-010, and the thirteen text changes were applied to that copy. |
| 2026-11-30 | `design/README.md` does not name the blocks, so it needed no change. `design-artifact.md` also got the revision row for the version published in WI-011 (announced in WI-011's log), and one correction to an edit made in WI-010: the paragraph about the S-06 previews had been inserted between a sentence ending in a colon and the table it introduces; it now follows the table, wording unchanged. |
| 2026-11-30 | Left as it is, by scope: the Foundations artboard labels the two docks "Dock, Acoustic" and "Dock, Studio", and artboard titles inside the files end in "(Acoustic)" or "(Studio)" (the canvas shows them without that ending). "Acoustic" stays the design name of the Simple layout; the "Names" sections say so. |
| 2026-11-30 | Verified and closed. Status → Done. |
| 2026-11-30 | Note added after closing, before the documents were synced to the project folder: three wording clarifications in `mode-question.md` (the lines in "How it was checked" now say which work item they belong to; the kit source is given with its full relative path). No content changed. |

## 8. After (filled when closing)

- Files created: none
- Files modified:
  - Canvas: `project/canvas.json` (the `text` of thirteen title notes)
  - Generator: `design/gen/build.js` (the two block names used for the row titles, and one comment)
  - Documents: `design-artifact.md` (new "Names" section, organisation bullet, two revision rows, one paragraph moved below its table), `screen-inventory.md` (legend, revision row), `docs/features/FEAT-003-mode-question/mode-question.md` (new "Names" section, one line in "How it was checked")
  - This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: the thirteen row titles on the canvas now read "Simple mode: …" (six rows) and "Studio mode: …" (seven rows). The documents state once that Simple mode is Variant A "Acoustic" and Studio mode is Variant B "Studio", and say where the older names remain and why.
- Verification:
  - File-by-file comparison with the previous build: only `canvas.json` differs; all 74 artboard files are byte-identical.
  - Canvas index before and after: everything outside `notes` identical (boards, order, title, launch); the same 14 note ids; 13 notes differ and only in `text`; the sticky beside S-06 is untouched. Each title keeps its `x`, `y`, `kind` and `maxW`.
  - Closed records: a hash of all 24 work-item and prompt files taken before and after shows no change except this WI's own file; the changelog only gains entries.
  - The repo copy of the generator, built in a clean folder, reproduces the published build byte for byte.
  - Not verified: how the longer titles render on the real canvas. A title wider than its row shrinks to fit there (canvas rule); the narrowest row is "personal" in Simple mode (900 px for "Simple mode: personal"). Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 the note-by-note comparison (13 texts, positions and sizes identical) · AC2 "Names" in `design-artifact.md`, the inventory legend, "Names" in `mode-question.md` · AC3 file-by-file comparison · AC4 the hash comparison of closed records.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
