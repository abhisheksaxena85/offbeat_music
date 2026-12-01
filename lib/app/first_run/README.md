# app/first_run

First run (WI-026): Launch, Welcome, Choose your mode, Music access.
Routes live under `/start/...` (`AppRoutes`).

| File | What |
|---|---|
| `launch_page.dart` | S-01 Launch: `LaunchPage` (the mark and the name on the glow, always dark, from the first frame while start-up runs; moves on by itself; error block with "Try again" if start-up fails), `LaunchBrand`, `OffbeatMark` (the native splash draws the same mark: `android/app/src/main/res/drawable/splash_mark.xml`), `launchDestination` (Welcome until first run is finished, then the chosen mode's Home) |
| `welcome_page.dart` | S-02 Welcome, one version for both modes (no sign-in link, ADR-008): `WelcomePage`, `WelcomeSleeveFan` |
| `choose_mode_page.dart` | S-06 Choose your mode: `ChooseModePage` (stores the answer, opens Music access), `ModeAnswerCard` (the whole card is one button), `ModeHomePreview` (the mode's real Home layout, `SimpleHomeView` / `StudioHomeView`, filled with `ModePreviewSamples` under the fade and the mode's dock playing Second Summer, scaled; WI-054) |
| `mode_preview_samples.dart` | `ModePreviewSamples` (WI-054): the fixed content of S-06's previews, as the artboard's miniatures show it (`homePhone(v, DARK, {playing: 'Second Summer'})`): the design's sample sleeves and titles, "Good evening", Studio's moods, mixes and week, the playing track. Reads no provider (library, player, clock), so the previews look the same on first run, on every phone, at every hour |
| `music_access_page.dart`, `music_access_controller.dart` | S-03 Music access: one layout for both modes (asking, denied, scan card, failed scan); `MusicAccessController` asks for access, scans with progress, re-checks after the settings, finishes first run; `libraryCountsProvider` (songs and albums so far) |

Order: Launch → Welcome → Choose your mode → Music access → the mode's Home
(`mode-question.md` §1). Back: Music access → question → Welcome.

The design's sample sleeves (`SampleSleeve`, used by Welcome and the previews)
live in `lib/design/components/sleeves/` since WI-054.
