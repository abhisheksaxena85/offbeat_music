# BUG-022 — History and Listening stats show an empty artist for a song with no artist tag

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done (bug-fix phase 6/19) |
| Depends on | BUG-010 (its `displayArtist` helper) |
| Related | BUG-010 (found while fixing it), WI-040 (S-15 You, History, Listening stats) |
| Prompt | Owner's session prompt, 2026-12-04 (bug-fix phase 6/19): use `displayArtist` on every artist History (S-26) and Listening stats (top artists, top songs) show; files allowed: `lib/features/history/**` and its tests, this file, BACKLOG, CHANGELOG |
| Related ADR | none |
| Created | 2026-12-04 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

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

## 5. Acceptance criteria (confirmed by the owner 2026-12-04)

- [x] AC1 — Tests: a song with a blank artist reads "Unknown artist" in History and in both Listening stats lists (Top artists; Top songs, whose artist is in the row's screen-reader value, so none starts with ", ").
- [x] AC2 — `grep` finds no artist shown without the helper in those screens.

(The draft's AC2, "no screen-reader value starts with \", \"", is covered by the new AC1's Top songs check.)

## 6. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

---

## 7. Before (filled when starting)

2026-12-04, commit `3bc5cab`:

- `lib/features/history/presentation/studio/history_view.dart` `_PlayRow`: `subtitle: play.track.artist` — the stored artist, blank for a song with no artist tag, so the row's sub-line is empty.
- `lib/features/history/presentation/shared/listening_stats_page.dart` `listeningStatsValues`: Top artists `label: stats.topArtists[i].name` (a blank-tag artist's row has no name; the domain groups by `track.artist`, so all blank-tag songs add up under `''`); Top songs `semanticValue: '${…track.artist}, …'` (starts with ", " for a blank artist). Top songs shows no artist as text.
- `grep -rn "\.artist\b" lib/features/history` (non-generated): these three are the only artists the two screens show (`listening_stats.dart:258` is the domain's grouping key, `listening_stats_view.dart:304` is `OffbeatArtwork.artist`, `play_source.dart:89` is a kind).
- No test has a blank-artist song in History or Listening stats.
- `flutter analyze`: No issues found. `flutter test` (emulator closed, `adb devices` empty): 3319 passed, All tests passed (5 min 31 s).
- Not checked on the device: the bug was logged from the code (§3), never seen on the API 37 emulator, so the session's emulator check does not apply.

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-04 | Logged during BUG-010 (owner rule 2026-12-01). No code changed. |
| 2026-12-04 | Started (bug-fix phase 6/19, owner's prompt). ACs confirmed as the owner wrote them; BUG-024 added to the bug order after BUG-023 (owner). Option A applied. Not checked on the API 37 emulator: the bug was never seen there (logged from the code), so the device step does not apply; the comparison renders stand in. Done. |

## 9. After (filled when closing)

2026-12-04:

- Files modified: `lib/features/history/presentation/studio/history_view.dart` (`_PlayRow` sub-line `displayArtist(play.track.artist, l10n)`); `lib/features/history/presentation/shared/listening_stats_page.dart` (Top artists `label: displayArtist(name, l10n)`, Top songs `semanticValue: '${displayArtist(track.artist, l10n)}, …'`); both import BUG-010's `lib/features/library/presentation/shared/display_names.dart` (feature-to-feature, as Home already does; nothing from `lib/app/`).
- Tests: `test/features/history/presentation/history_test.dart` "BUG-022: a song with no artist tag reads \"Unknown artist\"" (the newest play's song 3/2 stored with a blank artist: its row's subtitle is "Unknown artist"; no row's subtitle is blank); `test/features/history/presentation/listening_stats_test.dart` "BUG-022: … in Top artists and Top songs" (the week's top song's artist blank: Top artists' first row "Unknown artist", second the seeded artist; that song's Top songs value "Unknown artist, 2 plays" and its screen-reader label "<title>, Unknown artist, 2 plays"; no ranked row has a blank label or a value starting with ","; no label contains ", , ").
- Renders: `history_screenshots_test.dart` and `listening_stats_screenshots_test.dart` gained a BUG-022 variant of the artboard render (`B-S26-History`: "Night Bus to Nowhere" with a blank artist; `B-S62-ListeningStats`: the second top artist named by `displayArtist('')`), written to `docs/features/FEAT-002-flutter-app/screenshots/BUG-022/` (`B-S26-History-blank-artist.png`, `B-S62-ListeningStats-blank-artist.png`). Compared with `B-S26-History` and `B-S62-ListeningStats`: identical except the one line reading "Unknown artist", which fits. The WI-045 and WI-048 renders, written again, are byte-identical (git shows no change).
- AC1: the two tests above pass. AC2: `grep -rn "\.artist\b\|topArtists\[i\]\.name" lib/features/history` (non-generated) → the three shown artists all go through `displayArtist` (`history_view.dart:216`, `listening_stats_page.dart:139`, `:150`); the rest are not shown text (`listening_stats.dart:258` the domain's grouping key, `listening_stats_view.dart:304` `OffbeatArtwork.artist`, `play_source.dart:89` a kind).
- Verification (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` → 0 changed; `flutter analyze` → No issues found; `flutter test` → 3323 passed, All tests passed (3319 before + 2 tests + 2 renders). The existing History layout test prints a hit-test warning on its "Cancel" tap at text × 2 (unchanged by this BUG; passes).
- Residual: the domain groups top artists by the stored string, so a tag of spaces and an empty tag would be two "Unknown artist" rows; WI-022 stores a missing tag as `''`, so not seen; not logged as a bug.
