# BUG-022 — History and Listening stats show an empty artist for a song with no artist tag

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase, in the owner's order) |
| Depends on | BUG-010 (its `displayArtist` helper) |
| Related | BUG-010 (found while fixing it), WI-040 (S-15 You, History, Listening stats) |
| Prompt | To be written when the owner orders it |
| Related ADR | none |
| Created | 2026-12-04 |
| Started | — |
| Closed | — |

## 1. Objective

The Studio History list and Listening stats show "Unknown artist" for a song or artist with no artist tag, as every other screen does since BUG-010.

## 2. Steps to reproduce

1. Studio mode, a song with no artist tag (the API 37 emulator's album "a004"), played for 30 s so it is recorded.
2. You → History: the song's row has an empty sub-line.
3. You → Listening stats: "Top artists" can show a row with no name; the screen-reader value of a "Top songs" row starts with ", ".

## 3. Evidence

- Code (2026-12-04): `lib/features/history/presentation/studio/history_view.dart` (`subtitle: play.track.artist`), `lib/features/history/presentation/shared/listening_stats_page.dart` (`label: stats.topArtists[i].name`; `semanticValue: '${…track.artist}, …'`). Not seen on the device yet.
- BUG-010's session prompt limited its files to Library, Search, Home, player, playlists, widgets, shells and music components; `lib/features/history/**` was outside it, so these three places were left as they were.

## 4. Suspected cause and options

- Cause: these screens show the stored (blank) artist; BUG-010 routed every other screen through `displayArtist` (`lib/features/library/presentation/shared/display_names.dart`).
- Options: (A) route the three places through `displayArtist(name, l10n)` (three one-line changes, plus a test with a blank-artist play). Recommended: A.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — A blank-artist song's History row and Listening stats rows read "Unknown artist" (test).
- [ ] AC2 — No screen-reader value starts with ", ".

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
| 2026-12-04 | Logged during BUG-010 (owner rule 2026-12-01). No code changed. |

## 9. After (filled when closing)
