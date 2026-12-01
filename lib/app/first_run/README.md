# app/first_run

First run (WI-026): Launch, Welcome, Choose your mode, Music access.
Routes live under `/start/...` (`AppRoutes`).

| File | What |
|---|---|
| `launch_page.dart` | S-01 Launch: `LaunchPage` (the mark and the name on the glow, always dark, from the first frame while start-up runs; moves on by itself; error block with "Try again" if start-up fails), `LaunchBrand`, `OffbeatMark` (the native splash draws the same mark: `android/app/src/main/res/drawable/splash_mark.xml`), `launchDestination` (Welcome until first run is finished, then the chosen mode's Home) |
| `welcome_page.dart` | S-02 Welcome, one version for both modes (no sign-in link, ADR-008): `WelcomePage`, `WelcomeSleeveFan` |
| `choose_mode_page.dart` | S-06 Choose your mode: `ChooseModePage` (stores the answer, opens Music access), `ModeAnswerCard` (the whole card is one button), `ModeHomePreview` (the mode's real Home, `modeHome` in `../router.dart`, scaled) |
| `music_access_page.dart`, `music_access_controller.dart` | S-03 Music access: one layout for both modes (asking, denied, scan card, failed scan); `MusicAccessController` asks for access, scans with progress, re-checks after the settings, finishes first run; `libraryCountsProvider` (songs and albums so far) |
| `sample_sleeves.dart` | `SampleSleeve`: the design's sample sleeves painted in code (moved here from the debug gallery, which re-exports it) |

Order: Launch → Welcome → Choose your mode → Music access → the mode's Home
(`mode-question.md` §1). Back: Music access → question → Welcome.
