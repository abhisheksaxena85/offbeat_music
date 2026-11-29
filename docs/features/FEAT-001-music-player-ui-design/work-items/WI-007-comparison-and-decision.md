# WI-007 — Comparison and variant decision

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-005, WI-006 |
| Prompt | `../prompts/WI-007.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

A side-by-side comparison of the two variants, a clearly-labelled recommendation, and the user's decision recorded so implementation can be planned.

## 2. Scope

**In scope**
- Comparison table
- Recommendation with reasons
- Record the user's decision
- Log the follow-up implementation feature

**Out of scope**
- Implementing the chosen variant

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/decision.md | New |
| docs/work-items/BACKLOG.md | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — `decision.md` compares the variants: screens, features, navigation, density, build effort, risks.
- [x] AC2 — A recommendation is given and marked as a recommendation, not a decision.
- [x] AC3 — The user's decision is recorded verbatim with its date.
- [x] AC4 — A follow-up implementation feature is logged as `Proposed` in BACKLOG.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: both variants are on the canvas (version `1795980417-f880`) and described in `variant-a-acoustic.md` and `variant-b-studio.md`. `decision.md` does not exist. No Dart source is touched.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Blocked: waiting for the owner to choose a variant (decision.md §6); everything else in this WI is complete |
| 2026-11-30 | Resumed: the owner has decided (message of 2026-11-30). Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: `docs/features/FEAT-001-music-player-ui-design/decision.md`
- Files modified: `docs/work-items/BACKLOG.md` (FEAT-002 logged as Proposed, then its description updated to cover both modes; status lines), `docs/changelog/CHANGELOG.md`
- Summary: side-by-side comparison, the case for each variant, a third path (Acoustic first, Studio tools later), a recommendation marked as such, and the questions the decision depends on. The owner then decided: **both designs ship as two modes of one app (Simple = Variant A, Studio = Variant B), and the app asks each person which mode they want.** The decision is recorded verbatim in `decision.md` §6 with its date, together with what it means and what follows (§8).
- AC evidence: AC1 `decision.md` §1–§3 · AC2 §4 · AC3 `decision.md` §6 (owner's words, 2026-11-30) · AC4 FEAT-002 row in BACKLOG.
- The decision differs from the recommendation in §4. That is recorded in §6; nothing in the recommendation was changed after the fact.
- Follow-up: the mode question is new design work and is planned as FEAT-003 (CLAUDE.md §1). WI-009 is now needed (Studio is in) and moves from `Proposed` to `Ready`.
- Verification: artboard counts (26 and 46) and feature rows cross-checked against `boards.json`, `variant-a-acoustic.md` and `variant-b-studio.md`; the owner's words in §6 compared character for character with the message. Flutter checks not applicable (no Dart source touched).
