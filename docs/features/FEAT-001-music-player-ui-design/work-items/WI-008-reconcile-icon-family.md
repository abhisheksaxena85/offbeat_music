# WI-008 — Reconcile the icon family in design-direction.md

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-004 |
| Prompt | `../prompts/WI-008.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

`design-direction.md` names the icon family that the canvas actually uses (Lucide), and the change is recorded so the earlier choice is not lost.

Origin: discovered during WI-004. The design canvas asks for inline stroke icons, so the kit uses Lucide; the direction document (closed under WI-002) names Material Symbols Rounded.

## 2. Scope

**In scope**
- §5 Iconography and the icon line in §10 of `design-direction.md`
- A new "Revision history" section at the end of that document

**Out of scope**
- Any other section of `design-direction.md`
- The canvas and the kit (already on Lucide)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/design-direction.md | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — §5 names Lucide, with the stroke weight and the rule for active and "on" states.
- [x] AC2 — The icon line in §10 matches §5.
- [x] AC3 — A "Revision history" section records the date, what changed, the previous value, the reason and this WI.
- [x] AC4 — No other part of the document changed.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: `design-direction.md` §5 currently reads:

  > **Material Symbols Rounded**, weight 400, 24 px grid. Outline by default; **filled** for the active tab and for "on" states (liked, shuffle on). Available to Flutter as a package, so no custom icon work is needed.
  > 
  > ---

  and §10 has the line "Icons: Material Symbols Rounded."
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: none
- Files modified: `docs/features/FEAT-001-music-player-ui-design/design-direction.md` (§5 Iconography, the icon line in §10, new "Revision history" section); this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: the direction document now names Lucide as the icon family, matching the canvas; the previous choice (Material Symbols Rounded) is preserved in the revision table and in this WI's "Before" section.
- Verification: a diff against the pre-change copy shows changes only in §5, the §10 icon line and the appended revision section. Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 §5 · AC2 §10 · AC3 "Revision history" · AC4 diff.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
