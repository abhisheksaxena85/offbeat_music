# features/history

Play history (see `lib/features/README.md` and `docs/architecture/ARCHITECTURE.md` §3 for `domain/` and `data/`): play events, the play-count rule (WI-025) and where each play was started from (WI-055).

## presentation/ — S-15 You (WI-040)

Studio only: one page, one layout (`presentation/studio/`). Opened as the `/x/you` tab; the screens it opens go below it.

| File | Holds |
|---|---|
| `shared/you_controller.dart` (+ `.g.dart`) | `YouWeek` (Monday 00:00 local, the time listened each day, `listened`, `longestDay`), `youWeekProvider`: this week from Home's day (`homeDayProvider`, `startOfWeek`; moves on at midnight) and `listeningPerDayProvider` (`features/library`), so new plays show at once |
| `shared/you_page.dart` | `YouPage`: the week (an empty week until it is read), the stored theme on Appearance; links to Listening stats (S-62; also the week card), History (S-26), Appearance (S-61), Settings (S-60). `youDayLetters` (narrow weekdays, intl), `youWeekChartLabel` (the longest day and its time, or "Nothing played yet") |
| `studio/you_view.dart` | `B-S15-You`: `YouValues`, `YouActions`, `YouView` (avatar circle, "You", "Listening on this phone"; "This week"; "More" with four `OffbeatNavRow`s), `YouWeekCard` (one link: caption, time in display-l with tabular figures, chevron, bars), `YouDayBars` (14 px bars, 3 px top corners, in the accent palette's data tone, `design-direction.md` §2.5; height = share of the longest day's 56 px, at least 1). The artboard's "Sign in" is hidden (ADR-008). No top artists or track count: `B-S15-You` draws neither (WI-040 decision; Listening stats, WI-048) |
