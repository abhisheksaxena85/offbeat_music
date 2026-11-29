# WI-002 — Define the design direction (colour, type, shape, motion, UX principles)

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-001 |
| Prompt | `../prompts/WI-002.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

One recommended design language for Offbeat, with tokens ready for implementation and every choice traced to the research.

## 2. Scope

**In scope**
- Colour system for dark and light themes with hex tokens
- Typography, shape, spacing, elevation, motion
- UX principles
- Accent alternatives considered

**Out of scope**
- Screen layouts (WI-005, WI-006)
- Flutter ThemeData (implementation feature)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/design-direction.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — Colour tokens (hex) for dark and light themes; contrast ratios computed by script; all text pairs meet WCAG AA (4.5:1 body, 3:1 large text and UI parts).
- [x] AC2 — Typography scale using font families available to Flutter.
- [x] AC3 — Shape, spacing, elevation and motion rules defined.
- [x] AC4 — Numbered UX principles, each citing a research implication (I-n).
- [x] AC5 — Accent-colour alternatives listed with the reason for the pick.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: `design-direction.md` does not exist yet. `research.md` (WI-001) is the only input. No Dart source is touched.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: `docs/features/FEAT-001-music-player-ui-design/design-direction.md`
- Files modified: this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: design language "Lamplight" defined: warm charcoal / bone neutrals, accent and glow derived from the current artwork with a brass fallback and a readability guard, Bricolage Grotesque type scale, shape-by-role, spacing, elevation, Material Symbols Rounded icons, motion tokens, 13 UX principles, voice, and implementation notes.
- Deviation from first draft, recorded for traceability: an early idea of a fixed acid-lime accent on near-black was dropped during the design review because it is the most common current look and sits close to an existing brand; it is listed under "alternatives considered".
- Verification (script `contrast.py`, WCAG 2.x formula): 73 colour pairs computed, 73 pass, 0 fail. Two values were adjusted to pass (dark `text-3` → `#988F84`, light `ok` → `#1A6E3D`). 13 of 13 UX principles cite a research implication. Font and icon families are open-licensed and usable in Flutter. Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 §2 + §9 · AC2 §3 · AC3 §4, §6 · AC4 §7 · AC5 §2.4.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
