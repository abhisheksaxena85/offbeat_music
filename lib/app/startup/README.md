# app/startup

Start-up (WI-026), off the first frame: `main.dart` runs the app at once
(S-01 Launch shows) and `OffbeatApp` starts it through these providers.

| Provider | Does |
|---|---|
| `appServicesProvider` | Opens the database (and migrates it), loads the settings store, starts the audio service (after the settings, which it reads); the database in parallel with the other two. No automatic retry: S-01 shows the error and "Try again" |
| `startedServiceOverrides` | Overrides `appDatabaseProvider`, `settingsRepositoryProvider` and `audioHandlerProvider` with what `appServicesProvider` opened (used by `main.dart` and tests) |
| `appReadyProvider` | After the services: starts the play recorder, the equalizer sync (`equalizerSyncProvider`, WI-041: the current output's equalizer settings play from then on) and the playback settings sync (`playbackSettingsSyncProvider`, WI-042: speed, normalise volume, gapless), restores the last session (paused; a failed restore is logged and skipped), starts the home-screen widgets' data bridge (`homeWidgetSyncProvider`, WI-050: the widgets show the restored session or "Nothing playing", then follow playback), marks ready, then starts `startupRescanProvider` |
| `startupRescanProvider` | Rescans the library only when access is already granted; start-up never asks |
| `appStartupStepsProvider` | How each service is opened: `AppStartupSteps.device()` on the phone (settings and audio are kept once started, so "Try again" repeats only what failed), fakes in tests (`test/app/startup/fake_startup.dart`) |
| `startupTimelineProvider` | `StartupTimeline`: time of each step from the start of `main` (first frame, database, settings, audio, ready, rescan), printed outside release builds as `Offbeat start-up: <step> <ms> ms` |
