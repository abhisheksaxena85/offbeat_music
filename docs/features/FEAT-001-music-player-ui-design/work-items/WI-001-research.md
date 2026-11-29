# WI-001 — Research the music-player design landscape and user needs

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | none |
| Prompt | `../prompts/WI-001.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

A sourced research note that shows what leading players do in 2025–2026, what users ask for and complain about, and what that implies for colour, UX and UI.

## 2. Scope

**In scope**
- Web research, sources dated 2025–2026 preferred
- Synthesis into patterns, pitfalls and numbered implications
- Source list with links

**Out of scope**
- Design decisions (WI-002)
- Screen list (WI-003)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/research.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — `research.md` covers: 2026 landscape, what users want and complain about, patterns that work, pitfalls, colour findings.
- [x] AC2 — Every finding links to its source; anecdotal evidence (forum posts, comments) is labelled as such.
- [x] AC3 — Ends with numbered implications (I-1 …) that WI-002 and WI-003 can reference.
- [x] AC4 — At least 12 distinct sources, most dated 2025–2026.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: `research.md` does not exist yet. No Dart source is touched.
- Current test status: not applicable (no code change). Baseline `test/widget_test.dart` untouched.
- Note: the web searches that feed this WI were run on 2026-11-29/30 while scoping the plan; the write-up and verification happen here.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: `docs/features/FEAT-001-music-player-ui-design/research.md`
- Files modified: this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: research note covering the 2025–26 landscape (Apple Music, YouTube Music, Spotify, Qobuz, Material 3 Expressive, local players), 12 listener needs, 7 patterns, 7 pitfalls, colour/theme/ergonomics evidence, and 17 numbered implications (I-1 … I-17).
- Verification (script): 39 sources defined, all 39 referenced in the body, no undefined references; 30 of 39 dated 2025–2026; 17 implications; every source row carries a link. Anecdotal evidence is marked `A`. Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 §2–§6 · AC2 `[S-n]` on every finding + level column · AC3 §7 · AC4 39 sources, 30 recent.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
