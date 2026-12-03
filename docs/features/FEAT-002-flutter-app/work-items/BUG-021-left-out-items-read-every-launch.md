# BUG-021 — Items in an excluded folder are read again on every launch

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase) |
| Depends on | WI-045 (excluded folders, S-24) |
| Related | WI-045 (found there), WI-022 (scanner, per-file pass) |
| Prompt | To be written when this bug's turn comes in the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-04 |
| Started | — |
| Closed | — |

## 1. Objective

Items in a folder left out of the library (S-24, Settings → Music folders) are skipped before the per-file read on every scan, including the first scan of each launch, so a launch does not read every excluded file again.

## 2. Steps to reproduce

1. Pixel_8 API 37 emulator, a library with a folder of several tracks; leave that folder out in S-24.
2. Kill the app and launch it again (start-up incremental scan).
3. The scan's summary (`LibraryScanSummary`, "left out N") counts the excluded items again, and each was read by the per-file pass before being left out.

## 3. Evidence

- WI-045 execution log (2026-12-02): "MediaStore's cheap listing carries no folder, so items in an excluded folder look new to every incremental scan and would be read again (per-file pass) each time. Done inside this WI: the scanner remembers left-out items' dates for the app run, so they are read once per launch."
- BACKLOG Proposed row "Keep left-out items across launches" (2026-12-02, WI-045), taken into this item.

## 4. Suspected cause and options

- Cause: `MediaStoreReader.listItems` (`android/app/src/main/kotlin/com/invospec/offbeatmusic/library/MediaStoreReader.kt`) lists `_ID`, `DATE_MODIFIED`, `VOLUME_NAME` and `GENERATION_MODIFIED` only, no folder; `LibraryScanner` (`lib/features/library/data/source/library_scanner.dart`) keeps left-out items in `_leftOut`, in memory, for the app run only. (`RELATIVE_PATH` is already read in `readColumns`, i.e. during the per-file read.)
- Options (from the Proposed row): (A) store left-out ids and dates (a small table, schema v7, or a file beside the artwork cache) and add them to the baseline; (B) list `RELATIVE_PATH` in the Kotlin listing and skip excluded folders before the read (`MediaStoreReader`, `android/`); (C) leave as is.
- **Owner's chosen fix: option B** (list the folder in the cheap listing and skip excluded folders before the read).

## 5. Acceptance criteria (draft; confirmed when this bug starts)

- [ ] AC1 — The cheap listing carries each item's folder (API 29+ `RELATIVE_PATH`; older levels per the scanner's existing folder rule), and the scanner skips items in an excluded folder before the per-file read (test with a fake source counting reads).
- [ ] AC2 — After a relaunch, no excluded item is read again (test; emulator check with the scan summary).
- [ ] AC3 — Including a folder again brings its items in on the next scan (existing WI-045 tests stay green).

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-04 | Logged at the start of the bug-fix phase (owner prompt, bug-fix phase 1/16) from the BACKLOG Proposed row "Keep left-out items across launches" (WI-045); owner chose option B. Order: F-10 of 16. |
