# BUG-009 — Search results don't refresh while a scan changes the library

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-032 ("After", "Left for later"), WI-023 (library search), the library scan |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | none |
| Created | 2026-12-01 |
| Started | — |
| Closed | — |

## 1. Objective

Results (S-12 / S-73) that are on screen while a scan adds, changes or removes tracks show the new library without the user having to search again.

## 2. Steps to reproduce

1. Open Search → Results and search for something that matches (or doesn't yet match) tracks on the phone.
2. While Results is open, change the library: add or delete a matching file, or edit its tags, so a scan runs.
3. Results keeps the old list: new matches don't appear, and deleted tracks stay listed, until the words change or the search is submitted again.

## 3. Evidence

- WI-032 "After", "Left for later": "Search results do not refresh while a scan changes the library (search again)".
- Code: `lib/features/search/presentation/shared/search_screen_controller.dart`, `_search` (around line 379) reads `librarySearchProvider` once per query (`ref.read(...).search(text)`) and stores the result in the state. Nothing watches the library, so a scan doesn't trigger a new search. Browse tiles (`ref.watch(libraryGenresProvider)`) do follow the library.
- Not reproduced on a device in this session (no code run).

## 4. Suspected cause and options

- Cause: a one-off query per search; no library-change signal reaches the controller.
- Options: (A) the controller listens to a library-change signal (e.g. the scan's completion or the tracks stream) and re-runs the current search, debounced, keeping the scroll position; (B) re-run the search when Results comes back to the front; (C) a "Library updated, refresh" hint. A deleted track that is tapped before a refresh must not crash or play the wrong file (check what the player does).

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — With Results open, a scan that adds a matching track shows it, and one that removes a listed track drops it, without retyping (controller test on fakes).
- [ ] AC2 — The typed words, focus and chosen filter chip are kept across the refresh.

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
