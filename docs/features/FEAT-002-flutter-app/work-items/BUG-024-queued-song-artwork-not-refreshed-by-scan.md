# BUG-024 — A queued song keeps its old artwork (and names) in the dock, Now Playing and the notification after a scan changes them (suspected)

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase, in the owner's order) |
| Depends on | — |
| Related | BUG-017 (found while fixing it; the screens' covers), WI-025 (queue items and the accent), WI-046 (`QueueControls.refresh`, used only after a tag edit) |
| Prompt | To be written when the owner orders it |
| Related ADR | none |
| Created | 2026-12-04 |
| Started | — |
| Closed | — |

## 1. Objective

When a scan stores a new cover (or new tags) for a song that is in the queue, the dock's sleeve, Now Playing, Up Next, the media notification and the accent show the new cover and names without the song having to be queued again or the app restarted.

## 2. Steps to reproduce (to be confirmed on the device)

1. Put a song with no picture on the phone; let Offbeat scan it; play it (it is now in the queue: dock, Now Playing, notification show the placeholder; the accent is Brass).
2. Replace the file with one that has a picture (or edit its tags), then Settings → "Scan for new music".
3. Home and Library show the new cover (BUG-017); the dock, Now Playing and the notification are expected to keep the placeholder and the old names.

## 3. Evidence

- Code only (2026-12-04, BUG-017): queue items are built once (`OffbeatMediaItems.fromTrack`, `artUri` from `albumArtworkFinderProvider`, null when the album has no thumbnail yet); `QueueControls.refresh(track)` rebuilds a queued item, but only the tag editor calls it (`tag_editor_page.dart`). Nothing calls it after a scan. The dock (`lib/app/shells/shared/dock_playback.dart`) and Now Playing (`now_playing_controller.dart`) draw `FileImage(File.fromUri(artUri))`, so a cover that *changes* at the same path also keeps its old decoded image (BUG-017's cause), and `accentPaletteProvider` follows the item's `artUri` (null → Brass).
- Not checked on the device.

## 4. Suspected cause and options

- Options: (A) after a scan that changed tracks or artwork (`ScanResult.changed` / `ScanResult.artworkChanged`), refresh the queued items whose track or album changed (`QueueControls.refresh` per track; one `updateQueue` if many), and give the dock / Now Playing image the album's artwork version (BUG-017's `AlbumArtworkImage`) or a versioned `artUri`; (B) only refresh the current item. Recommended: A.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — Reproduced (or ruled out) on the API 37 emulator with the steps in §2.
- [ ] AC2 — If reproduced: a test shows a queued song's item gets the cover a later scan stores; on the emulator the dock and Now Playing show it without a restart (screenshot).

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-04 | Logged during BUG-017 from reading the code (owner rule 2026-12-01). No code changed. |

## 9. After (filled when closing)
