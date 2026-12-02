# WI-048 — Listening stats

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-047 |
| Prompt | `../prompts/WI-048.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

Listening stats show minutes, top artists and tracks, and listening by day for a chosen period, with charts in the data tone.

## 2. Scope

**In scope**
- Periods: week, month, year
- Charts: day columns and ranked bars in the data tone (`design-direction.md` §2.5): one tone per screen, labels in text tokens, no colour-only meaning, accessible table alternative via semantics
- Day selection shows that day's minutes

**Out of scope**
- Anything not listed above

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-048/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Aggregation unit tests across period boundaries and time zones.
- [x] AC2 — Widget tests; chart semantics test; screenshot compared.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-048: Listening stats`

---

## 6. Before (filled when starting)

Started 2026-12-03 (session 1 of 3: Aggregation). No other WI In Progress; dependency WI-047 Done (2026-12-03); ADR-001, ADR-002, ADR-003, ADR-007 Accepted. Android only (ADR-009): iOS criteria are N/A (ADR-009).

Files that will change and what they do now:
- `lib/features/library/domain/library_listings.dart`, `data/drift_library_listings.dart`, `data/library_providers.dart`: plays are read for Studio Home's teaser (`listeningSince`: time since Monday and the top artist) and You's bars (`listeningPerDay`: time per local day); nothing returns the plays of a span with their tracks, top tracks or a track count.
- `lib/features/history/presentation/shared/you_controller.dart` (S-15, WI-040): `youWeekProvider` reads `listeningPerDayProvider` for Monday + 7 days; no top artists or track count (WI-040 decision: they belong to Listening stats).
- `lib/features/history/domain/`: play events, play-count rule and sources; no stats.
- `lib/app/routes/**`: "Listening stats" (S-62, `…/you/stats`) opens `RoutePlaceholderPage` (session 2–3 replace it; standing approval for `test/app/routes/route_table_test.dart`).
- `lib/features/library/presentation/shared/playlist_controller.dart`, `playlist_parts.dart`, `playlist_page.dart` (S-21, owner decision 2026-12-03 below): Studio's sort row and sort sheet read "Custom order" for a smart playlist's own order.
- `lib/l10n/app_en.arb`, `test/features/**`.

Baseline (2026-12-03, emulator closed): `flutter analyze` → No issues found (run after the S-21 label edit, before any stats code); `flutter test` → 2878 passed, 0 failed (03:37; the run overlapped the first stats edits of this session; nothing failed).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Started (session 1/3: Aggregation). Before recorded (analyze clean, 2878 tests passed). |
| 2026-12-03 | **Owner decision 2026-12-03 (BACKLOG row from WI-047, option A):** on a smart playlist's page (S-21) Studio's sort row and sort sheet name the rule's sort ("Newest first", …) in place of "Custom order": `PlaylistSubject.ruleSort` (`AppPlaylistSubject(playlist, ruleSort:)`, read from `smartPlaylistRuleProvider` in `PlaylistController`), `playlistSortLabel(sort, l10n, ruleSort:)` returns `smartSortLabel` for it (no new string), passed by `PlaylistSortRow` and `PlaylistSortSheet`. Tests: `playlist_controller_test` (ruleSort of a smart playlist, none for one without a rule), `studio_smart_playlist_test` (row and sheet read "Newest first", no "Custom order"). **Path note:** the approval named `lib/features/playlists/**`, but `playlistSortLabel` and the S-21 page live in `lib/features/library/presentation/shared/` (`playlist_controller.dart`, `playlist_parts.dart`, `playlist_page.dart`); changed there, as the decision intends (CLAUDE.md §6: user instruction followed, exception recorded). BACKLOG row closed. |
| 2026-12-03 | Aggregation: `lib/features/history/domain/listening_stats.dart` (pure Dart): `StatsPeriod` (week, month, year), `StatsRange` (calendar dates held as midnight UTC so they subtract to whole days; week Monday–Monday, month 1st–1st, year 1 January; `previous`; columns: 7 days, the month's 28–31 days, 12 months for a year; `columnOf`, `columnStart`; `readSpan`: two days more each side, so plays in any zone are read), `DayPart` (morning 05–12, afternoon 12–17, evening 17–22, night 22–05, `B-S62` "When you listen"), `ListeningStats.aggregate(range, plays, localTime)`: each play counts whole on the local date and hour it started (as History and You's bars count it); totals, per-column time, day parts, the previous period's total (`change`, "48 min more than last week"), plays, different tracks played (also removed ones), top 3 artists by listened time then name (the teaser's rule), top 5 tracks by plays, then listened time, title, id; removed tracks count toward time, plays and track count but are not ranked; `longestColumn`. The zone is a function (`LocalTime`, device zone by default) so tests run the same in any machine zone. Data: `LibraryListings.listenedPlays(from, until)` (every counted play in the span, oldest first, with its track and tag overrides, null when removed; watched) and `listenedPlaysProvider`. Provider: `presentation/shared/listening_stats_controller.dart` `listeningStatsProvider(period)` (the period holding Home's day, `homeDayProvider`, so it moves on at midnight). **One source:** `youWeekProvider` now reads `listeningStatsProvider(StatsPeriod.week)` (You's days = the stats' columns). `listeningPerDay` (WI-040) is no longer read by any screen; kept (tested, harmless) rather than removed in this session. Decisions (recommended option taken, owner rule): year columns are months (365 day columns cannot be read or tapped at 48 px); "than last week" compares with the whole previous period; top tracks rank by plays (artists by time, as drawn). |
| 2026-12-03 | Tests (AC1): `test/features/history/domain/listening_stats_test.dart` (24): ranges (week across month and year, a week with a clock change, month lengths incl. leap February, January's previous month, year columns, read span), period edges (Monday 00:00 in, Sunday 23:59:59.999 out; 1st of month; 1 January), time zones (one instant on a different day, week, month and year in India, UTC and New York; Tokyo's first minutes of Monday; Los Angeles' last hours of Sunday; London's 25-hour and 23-hour days), totals, rankings and ties, removed tracks, day-part edges, change up and down; `drift_library_listings_test` "listened plays" (3: span edges, overrides, removed track, follows plays and a clear, bad span refused); `test/features/history/presentation/shared/listening_stats_controller_test.dart` (4): today's ranges; **You's week equals the stats' week day by day, and Home's teaser gives the same total and top artist**; new plays show in both; **Clear history (WI-045) empties every period and You's week**. |
| 2026-12-03 | Verification (session 1, emulator closed): `dart format .` → 682 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 2909 passed, 0 failed (03:32). Unfinished by design: the charts (session 2) and the S-62 screen, route and screenshots (session 3). |
| 2026-12-03 | Session 1/3 done: owner decision on S-21 applied (smart playlist's sort row and sheet name the rule's sort); listening stats aggregation (minutes, top artists and tracks, track count, listening by day for week / month and by month for year, parts of the day, change against the period before) across time zones and period edges, from the counted plays; You's week now reads it (one source, tested; Home's teaser agrees); Clear history empties it (tested); next: session 2 — Charts |
| 2026-12-03 | Session 2/3 started (Charts). |
| 2026-12-03 | Charts: `lib/features/history/presentation/studio/stats_charts.dart` (in the feature, as You's `YouDayBars`; no `lib/design/` change, which is outside this WI's file list). `StatsAxis` (`B-S62` "2 h / 1 h / 0": the smallest top that holds the longest column, 10 / 20 / 30 min, 1 h, then even hours 2–80 ×10ⁿ, so the half line is whole; labels "2 h", "30 min", "0"; column height = share of the 120 px grid, whole pixels, at least 1). `StatsColumnChart`: grid lines (`line`, zero line `surface-3`) with micro `text-3` labels right-aligned in a column at least 22 wide (wider when a label or text × 2 needs it; columns start 6 after), 20 px columns with 4 px top corners in the data tone (60 % of the slot when a month's columns are narrower), the label row (micro `text-2`; picked: `text-1` bold, its own label, e.g. the day's number in a month), the picked column's time over it (else the longest column's, as drawn), kept inside the chart's edges. Picking: a tap or drag anywhere over the columns picks the one under the finger (the whole chart is the target, since a month's columns are narrower than 48), a tap on the picked one lets it go. **Accessible table:** the chart is one container node ("Listening per day …") with one button node per column ("Saturday, 1 hr 36 min", selected when picked, tap picks); grid labels and drawn times are excluded so nothing is read twice; no meaning by colour alone. `StatsRankedBar` (`hbar`): optional 36 px leading, name (body `text-1`, ellipsis) and value (body `text-2`, tabular), 6 px bar in the data tone as wide as its share, end corners 3 px, at least 44 tall (not tappable), one merged node "Mira Solanke, 2 hr 5 min"; at large text the value goes under the name instead of squeezing it (found by the 360 × text 2.0 test, fixed before close). `statsShares` (against the longest), `statsPercentages` (whole percents that add to 100 by largest remainder; `B-S62`'s 12/23/51/14). New strings: `statsAxisHours`, `statsAxisMinutes`, `statsAxisZero`. |
| 2026-12-03 | Tests (AC2, charts part): `test/features/history/presentation/studio/stats_charts_test.dart` (19): axis steps and labels, heights; shares and percentages; columns' heights and data tone, text never in the data tone, the longest's time; tap / tap-above-bar / tap-again picking with bold label; drag across columns; **chart semantics** (container label, a button per column with name, time, selected state and tap action, picking by the semantics tap; grid labels and drawn time not read); nothing played; a week and a 31-day month at 360 × 640 and 430 × 932, text × 1.0 and 2.0, no overflow and the time inside the chart; ranked bars (6 px, share width, data tone, ≥ 44, one node) at both sizes and scales. |
| 2026-12-03 | Verification (session 2, emulator closed): `dart format .` → 684 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 2928 passed, 0 failed (03:45). Unfinished by design: the S-62 screen, route, You's link, screenshots and close-out (session 3). |
| 2026-12-03 | Session 2/3 done: day-column chart (scale, grid, picking by tap and drag, the picked or longest column's time, a button per column for screen readers) and ranked bars in the data tone, with shares and percentages, tested at both sizes and text scales; next: session 3 — Screen and close |
| 2026-12-03 | Session 3/3 started (Screen and close). |
| 2026-12-03 | S-62 built (`B-S62-ListeningStats`, Studio only as the inventory says): `presentation/shared/listening_stats_page.dart` (`ListeningStatsPage`, `listeningStatsValues`), `presentation/studio/listening_stats_view.dart`; route `stats` builds it in place of the placeholder (`lib/app/routes/shell_routes.dart`); `test/app/routes/route_table_test.dart` expects it (standing approval 2026-12-02). 23 more strings (26 in all). Decisions (recommended option taken, owner rule): (1) **Top songs** (the WI asks for top tracks, the artboard draws none): a section between Top artists and When you listen, a 36 px sleeve and "N plays" per song, bars by plays; **the track count** (owner decision 2026-12-02: it lives here) at the end of its heading, "38 songs played". (2) **Artist faces**: the circle placeholder (no artist photos in the app, as Search and Album). (3) **Month labels**: the day number on the 1st, 8th, 15th, 22nd and 29th, any day's when picked; year: month letters. (4) **Week labels** "Mon"…"Sun" as drawn, "M" only when a label does not fit its column (360 px at text × 2). (5) **Nothing played**: "0 min", "Nothing played yet", a line instead of the three lists. (6) **The chart's screen-reader cells have no tap action**: with one, the 360 px week (41 px columns) and every month failed the 48 px target guideline; picking stays a whole-chart touch target and each cell already reads its time, so the table loses nothing (found by the layout test, changed before close). (7) A picked column resets when the period changes. |
| 2026-12-03 | Tests (AC2): `test/features/history/presentation/listening_stats_test.dart` (12): opened from You's week card, the artboard's copy with the library's artists and songs, change line, parts of the day as percentages, songs by plays; **You and S-62 show the same total**; picking a day and letting go; Month (30 columns, labels 1 / 8 / 15 / 22 / 29, a picked day) and Year (12 columns; the seed's June plays count); the chart's semantics on the screen (read-out, a cell per day); nothing played; a cleared history empties it at once; Back; 360 × 640 and 430 × 932 at text × 1.0 and 2.0 (no overflow, `androidTapTargetGuideline`, a month day picked, scrolled to the end). `stats_charts_test` +1 ("Mon" / "M" by room). `listening_stats_screenshots_test.dart` writes the comparison render. |
| 2026-12-03 | Screenshots: `screenshots/WI-048/B-S62-ListeningStats.png` (comparison render, artboard's sample data, Low Tide tone), `device-S62-week.png` and `device-S62-month-picked.png` (Pixel_8 API 37 emulator, Studio, light, real plays: 11 min this week, top artists and songs, "17 songs played"; Month with the 5th picked; no exception in logcat). Emulator closed before the final test run. |
| 2026-12-03 | Docs: ARCHITECTURE.md 1.52 → 1.53 (snapshot `history/ARCH-055-2026-12-03.md` first); `lib/features/history/README.md`, `lib/features/README.md` (folders code was added to); CHANGELOG entry; BACKLOG row Done. Generated files committed with this WI: `you_controller.g.dart`, `library_providers.g.dart`, `playlist_controller.g.dart`, `listening_stats_controller.g.dart`, `lib/l10n/app_localizations*.dart`. |
| 2026-12-03 | Final verification (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` → 688 files, 0 changed, exit 0; `flutter analyze` → No issues found; `flutter test` → 2942 passed, 0 failed (03:39). Closed: Done. Session 3/3 done: S-62 screen, route, screenshots compared, docs; WI-048 committed. |

## 8. After (filled when closing)

Closed 2026-12-03 (three sessions in one run; owner instruction: no questions, recommended options taken and logged above).

**Files created**
- `lib/features/history/domain/listening_stats.dart`
- `lib/features/history/presentation/shared/listening_stats_controller.dart` (+ `.g.dart`), `listening_stats_page.dart`
- `lib/features/history/presentation/studio/listening_stats_view.dart`, `stats_charts.dart`
- `test/features/history/domain/listening_stats_test.dart`, `test/features/history/presentation/shared/listening_stats_controller_test.dart`, `test/features/history/presentation/studio/stats_charts_test.dart`, `test/features/history/presentation/listening_stats_test.dart`, `test/features/history/presentation/listening_stats_screenshots_test.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-048/B-S62-ListeningStats.png`, `device-S62-week.png`, `device-S62-month-picked.png`; `docs/architecture/history/ARCH-055-2026-12-03.md`

**Files modified**
- `lib/features/library/domain/library_listings.dart` (`listenedPlays`, `ListenedPlay`), `data/drift_library_listings.dart`, `data/library_providers.dart` (+ `.g.dart`)
- `lib/features/history/presentation/shared/you_controller.dart` (+ `.g.dart`): You's week from `listeningStatsProvider`
- `lib/features/library/presentation/shared/playlist_controller.dart` (+ `.g.dart`), `playlist_parts.dart`, `playlist_page.dart` (S-21 owner decision; path note in the log)
- `lib/app/routes/shell_routes.dart`; `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`); `lib/features/history/README.md`, `lib/features/README.md`
- `test/app/routes/route_table_test.dart` (standing approval), `test/features/library/data/drift_library_listings_test.dart`, `test/features/library/presentation/shared/playlist_controller_test.dart`, `test/features/library/presentation/studio/studio_smart_playlist_test.dart`
- `docs/architecture/ARCHITECTURE.md`, `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md`, this file

**Files deleted:** none.

**Summary:** listening stats are one pure aggregation of the counted plays (local date and hour of each play's start, any zone, clock changes, period edges) read by both S-62 and You's week, so their totals are the same; S-62 shows Week / Month / Year with the change against the period before, day (or month) columns and ranked bars in the data tone, and reads as a table to a screen reader. A smart playlist's sort row names its rule's sort.

**Verification (final, emulator closed):** see the last log row (`dart format`, `flutter analyze`, `flutter test`).

**Acceptance criteria**
- AC1 — met: `listening_stats_test.dart` (24: week / month / year edges, Monday 00:00 and Sunday 23:59:59.999, month lengths and leap February, 1 January; India, UTC, New York, Tokyo, Los Angeles, London's 25- and 23-hour days; rankings, removed tracks, day parts), `drift_library_listings_test` "listened plays" (3), `listening_stats_controller_test` (4: You = stats week, Home's teaser agrees, Clear history empties).
- AC2 — met: widget tests (`listening_stats_test.dart` 12, `stats_charts_test.dart` 20), chart semantics tests (both files: container read-out, a cell per column with name, time and selected state, no duplicate reads, target guideline), screenshot `B-S62-ListeningStats.png` compared with the artboard (`previews/studio-6-personal.png`, `B-S62-ListeningStats.dc.html`).
- iOS simulator run and iOS screenshot — N/A (ADR-009).

**Differences from `B-S62-ListeningStats` (comparison render and emulator)**
- Artist faces are the circle placeholder, not photos — intentional (the app has no artist photos; as Search and Album).
- "Top songs" with "38 songs played" between Top artists and When you listen — intentional (WI scope: top tracks; owner decision 2026-12-02: the track count lives here).
- The period control's track is 52 tall (48 px targets on a 44 px pill) — intentional (owner rule: 48 × 48 targets; `OffbeatSegmentedControl`).
- Week labels became "Mon"…"Sun" as drawn — fixed (first render used "M"); they fall back to "M" only when they do not fit (360 px, text × 2) — intentional.
- Light theme on the emulator (its stored setting) with the playing sleeve's green data tone — intentional (data tone follows the playing track, §2.5).
- Month and Year, a picked day, and nothing played are not drawn on the artboard — built from the artboard's week pattern (intentional).
- No other visible difference: title, segment, total in display-xl, change line, 2 h / 1 h / 0 grid, 20 px columns with 4 px corners, the longest day's time over it, ranked bars 6 px with 3 px end corners, section spacing, dock with You selected.
