# WI-004 — Build the design canvas foundation (tokens, frame, components)

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-002, WI-003 |
| Prompt | `../prompts/WI-004.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

The Design artifact exists with shared tokens, phone frame and component kit, and a Foundations board that shows the colour system, type scale and core components both variants use.

## 2. Scope

**In scope**
- Create the Claude Design artifact
- Shared tokens matching `design-direction.md`
- Phone frame, icon set, shared components
- Foundations board

**Out of scope**
- Variant screens (WI-005, WI-006)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| Claude Design artifact (hosted, outside the repo) | New |
| docs/features/FEAT-001-music-player-ui-design/design/** | New (mirror of the canvas source files) |
| docs/features/FEAT-001-music-player-ui-design/design-artifact.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — The Design artifact exists and opens; its link is recorded in `design-artifact.md`.
- [x] AC2 — Canvas tokens equal the values in `design-direction.md`.
- [x] AC3 — Foundations board shows palette (dark and light), type scale and core components.
- [x] AC4 — Canvas source files are mirrored in `design/`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: no Design artifact exists; `design/` and `design-artifact.md` do not exist. Inputs: `design-direction.md` (WI-002), `screen-inventory.md` (WI-003). No Dart source is touched.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: Claude Design artifact "Offbeat music player: two design variants" (<https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC>) with the Foundations artboard and 24 uploaded sleeve / artist images; `design-artifact.md`; `design/` (README, package.json, `gen/` kit + data + sleeves + screens + build, `preview/` tools, `assets/` 24 SVG + urls.json, `previews/foundations.png`).
- Files modified: this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: design canvas created; shared kit written (tokens, type styles, icons, dock for both variants, rows, tiles, cards, chips, buttons, sheets, seek bar, phone frame); generated two-colour sleeves; Foundations board published (colour for dark and light, colour-from-music samples, type scale, shape rule, components).
- Deviations recorded:
  1. Icons on the canvas are Lucide (stroke icons) because the canvas format asks for inline stroke icons; `design-direction.md` §5 names Material Symbols Rounded. Not changed here because that file is outside this WI's allowed list. Logged as **WI-008**.
  2. Built artboard files (`project/*.dc.html`) are not copied into the repo; the generator that produces them is. `design/README.md` explains the rebuild.
  3. The canvas format advises against render checks unless the user asks. The project rules (CLAUDE.md §3.4) ask for verification of every WI, so the board was rendered offline and inspected.
- Verification: publish accepted by the canvas (version `1795978839-9814`); token check by script: 11 of 11 token rows and 10 of 10 sleeve rows in `design-direction.md` equal the kit values; Foundations board rendered offline and inspected (one overflow found and fixed: the shape row ran into the next column). **Not verified:** opening the live canvas in a browser (needs the owner's approval for claude.ai). Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 link in `design-artifact.md`, publish version above · AC2 token script · AC3 `design/previews/foundations.png` · AC4 `design/`.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: WI-008 (reconcile the icon family in `design-direction.md`).
