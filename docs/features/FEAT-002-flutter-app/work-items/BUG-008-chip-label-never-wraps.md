# BUG-008 — `OffbeatChip` never wraps or shortens its label, so a chip wider than the screen scrolls sideways

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-032 (found in session 2; "After", "Left for later"), the design kit's chips (`lib/design/components/controls/chips.dart`) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | none |
| Created | 2026-12-01 |
| Started | — |
| Closed | — |

## 1. Objective

A chip whose label is wider than the space it has (large text, a long "Did you mean" suggestion) stays inside the screen and its whole label can still be read, without a sideways scroll.

## 2. Steps to reproduce

1. Search Results in either mode (S-12 / S-73) on a narrow phone (360 × 640), text size × 2.
2. Search for misspelt words whose suggestion is long, so the No results state shows a "Did you mean" chip wider than the screen.
3. The chip runs past the screen edge and has to be scrolled sideways to read the end of its label.

## 3. Evidence

- WI-032 session 2 log: "at text × 2 a 'Did you mean' chip wider than the screen overflowed (`OffbeatChip` keeps its label on one line); it now scrolls sideways". WI-032 "After", "Left for later": "a 'Did you mean' chip wider than the screen scrolls because `OffbeatChip` never wraps its label".
- Code: `lib/design/components/controls/chips.dart` (around line 87): the label is a `Text` with `softWrap: false` and no `maxLines` or `overflow`, in a `Row(mainAxisSize: min)`. `lib/features/search/presentation/shared/search_parts.dart` (around lines 515–528) wraps each suggestion chip in a `ConstrainedBox(maxWidth)` + horizontal `SingleChildScrollView`, a workaround for the overflow.
- Not re-checked on a device in this session (no code run).

## 4. Suspected cause and options

- Cause: `OffbeatChip` was built for short labels (filters, moods) and has no rule for a label longer than its width.
- Options: (A) `OffbeatChip` takes a max width and wraps its label to a second line (the stadium shape grows; check against `design-direction.md`); (B) one line with an ellipsis, and the full label for screen readers; (C) keep the scroll, but only in Search. A and B change a shared design component (filter and mood chips too), so check their screenshots stay identical at normal text size. Remove the search workaround afterwards.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — At 360 × 640, text × 2, a long suggestion chip stays inside the screen with no sideways scroll, and its label can be read (wrapped, or ellipsised with the full label in semantics).
- [ ] AC2 — Every existing chip screenshot at text × 1 is unchanged.

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Opened `Deferred` under the owner rule of 2026-12-01 from WI-032's "After" (left for later). No code changed. |

## 9. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
